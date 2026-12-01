#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# R23 boot smoke test: boot a COPY of a ReduxOS image in QEMU (via qemu-test.sh, which injects r7-check)
# and fail unless the boot reached a healthy multi-user system. Used by CI (.github/workflows/image-smoke.yml)
# and runnable by hand. The original image is not changed; nothing touches a card or block device.
#
# usage: sudo image/qemu/smoke-test.sh IMAGE.img [MB]       boot and check (MB default 512, the smallest tier)
#        image/qemu/smoke-test.sh --check-log LOG [KMODE]    only check an existing qemu-test.sh log
#   KMODE  deb (our kernel, default; the kernel release must end in -rg34xxsp) or ubuntu
# Writes <image>.smoke-<MB>.txt (and appends to $GITHUB_STEP_SUMMARY when set). Exit 0 = all checks passed.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)

if [ "${1:-}" = --check-log ]; then
	LOG=$2; KMODE=${3:-deb}; REPORT=/dev/null
else
	IMG=$(readlink -f "$1"); MB=${2:-512}
	case "$IMG" in *-ubuntu*.img) KMODE=ubuntu ;; *) KMODE=deb ;; esac
	"$HERE/qemu-test.sh" "$IMG" "$MB"
	LOG="${IMG%.img}.qemu-$MB.log"; REPORT="${IMG%.img}.smoke-$MB.txt"
fi
[ -f "$LOG" ] || { echo "no log: $LOG" >&2; exit 1; }

# r7-check's lines arrive on the console as "[ time] r7-check[pid]: text"; keep the text only.
OUT=$(sed -n 's/^.*r7-check\[[0-9]*\]: //p' "$LOG" | tr -d '\r')
section() { printf '%s\n' "$OUT" | awk -v s="== $1" 'index($0, s) == 1 {on = 1; print; next} /^== |^R7END/ {on = 0} on'; }

set +e   # every check runs; the exit status is decided at the end
PASS=0; FAIL=0; RESULTS=
check() {   # check <name> <ok:0/1> <detail>
	if [ "$2" = 0 ]; then PASS=$((PASS + 1)); RESULTS+="| PASS | $1 | $3 |"$'\n'
	else FAIL=$((FAIL + 1)); RESULTS+="| **FAIL** | $1 | $3 |"$'\n'; fi
}
has() { printf '%s\n' "$OUT" | grep -qE "$1"; }

has '^R7BEGIN$' && has '^R7END$'; check "boot reached multi-user, check ran" $? "R7BEGIN/R7END in the console log"
sys=$(printf '%s\n' "$OUT" | sed -n 's/^== system: //p' | head -1)
[ "$sys" = running ]; check "systemd state is running" $? "${sys:-none}"
# h700-firstboot prints to the console as well as the journal: accept either
fb=$( { section firstboot; grep -a 'h700-firstboot: root grown' "$LOG"; } | grep -o -m1 'root grown: [0-9]* -> [0-9]* bytes' || true)
[ -n "$fb" ]; check "first boot grew the root filesystem" $? "${fb:-no 'root grown' line}"
root=$(section disk | awk '$NF == "/" && /ext4/ {print $(NF-3)}' | head -1)
root_gib=$(section disk | awk '$1 ~ /^\/dev\/root/ {print $2}' | head -1)
[[ "$root_gib" =~ ^[2-9]\.?[0-9]*G$ ]]; check "root filesystem is ≥ 2 GiB after growth" $? "${root_gib:-?} (partition ${root:-?})"
keys=$(printf '%s\n' "$OUT" | sed -n 's/^== ssh host keys: //p')
[ "${keys:-0}" -ge 3 ]; check "SSH host keys generated" $? "${keys:-0} keys"
mid=$(printf '%s\n' "$OUT" | sed -n 's/^== machine-id: //p')
[[ "$mid" =~ ^[0-9a-f]{32}$ ]]; check "machine-id initialised" $? "${mid:-none}"
fst=$(printf '%s\n' "$OUT" | sed -n 's/^== fstab: //p')
printf '%s' "$fst" | grep -q 'unchanged=yes newer-than-unit-load=no clock-epoch=2'
check "fstab unchanged by first boot, not newer than systemd's unit load: no daemon-reload hint (R41)" $? "${fst:-none}"
has '^== apt: apt [0-9]'; check "apt installed" $? "$(printf '%s\n' "$OUT" | sed -n 's/^== apt: //p')"
svc=$(section services | sed -n 2p)
[ "$svc" = "active active active active active active" ]
check "networkd, iwd, earlyoom, resolved, zram, ssh.socket active" $? "${svc:-none}"
section network | grep -qE '^ *[0-9]+ (eth0|en[a-z0-9]+) +ether +routable +configured'
check "wired network configured (routable)" $? "$(section network | grep -E 'eth0|en[a-z0-9]' | head -1 | tr -s ' ')"
fw=$(printf '%s\n' "$OUT" | sed -n 's/^== firewall: //p')
[ "$fw" = "active 1" ]; check "firewall active, inbound policy drop (ReduxOS)" $? "${fw:-none}"
rl=$(printf '%s\n' "$OUT" | sed -n 's/^== sshd: //p')
[ "$rl" = "yes rootpw=L rootkeys=none" ]; check "root SSH allowed but no root credential shipped (locked, no key)" $? "permitrootlogin ${rl:-?}"
fe=$(printf '%s\n' "$OUT" | sed -n 's/^== frontend: //p')
printf '%s' "$fe" | grep -q 'player=yes' && printf '%s' "$fe" | grep -q 'ra=yes' && printf '%s' "$fe" | grep -qE 'cores=[1-9]'
check "frontend present (player, retroarch, cores)" $? "${fe:-none}"
printf '%s' "$fe" | grep -q 'autologin player'
check "tty1 autologins the player user (ReduxOS)" $? "$(printf '%s' "$fe" | grep -o 'autologin player' || echo missing)"
raf=$(printf '%s\n' "$OUT" | sed -n 's/^== ra-features: //p')
ok=0; for f in KMS EGL OpenGLES UDEV ALSA; do printf '%s' "$raf" | grep -qiE "(^| )$f-[^ ]*:yes" || ok=1; done
check "RetroArch runs on the A53 with KMS/EGL/GLES/udev/ALSA (R33)" $ok "$(printf '%s' "$raf" | cut -c1-160)"
r36=$(printf '%s\n' "$OUT" | sed -n 's/^== r36: //p')
if printf '%s' "$r36" | grep -q 'cores='; then
	printf '%s' "$r36" | grep -q 'load_fail=0 ' && ! printf '%s\n' "$OUT" | grep -q '^== r36-fail:'
	check "every libretro core loads on the emulated A53 (R36)" $? "${r36%% exec=*} $(printf '%s\n' "$OUT" | sed -n 's/^== r36-fail: //p' | head -3 | paste -sd';')"
	printf '%s' "$r36" | grep -qE 'exec=ok .*scan=[1-9]lists/[1-9]'
	check "launcher core + playlist scanner work (R36)" $? "$(printf '%s' "$r36" | grep -oE 'exec=[^ ]+ scan=[^ ]+')"
	printf '%s' "$r36" | grep -qE 'svc=active,active ports=link saves=player:player'
	check "games tree owned by player, ports link, R36 services (R36)" $? "$(printf '%s' "$r36" | grep -oE 'svc=.*')"
fi
# R39: TF2 games card (virtio test cards given the TF2 slot path; hot-remove = virtio unbind). Desk only.
r39() { printf '%s\n' "$OUT" | sed -n "s/^== r39-$1: //p" | head -1; }
for k in "a-boot|no card at boot: /roms read-only, nothing written to root, 'No games card' shown" \
	 "b-vfat-dirty|dirty FAT32 card mounted read-only, games readable, writes refused" \
	 "b-vfat-repair|repair only on the player's request, then read-write; saves go to saves_RA" \
	 "c-vfat-remove|hot-remove (FAT32): no stale mounts, back to the read-only no-card tree" \
	 "d-exfat|exFAT card read-write, stock layout created (Roms/<SYSTEM>, saves_RA, states_RA)" \
	 "e-exfat-dirty|exFAT pulled while dirty: reinsert read-only, repair on request, data kept" \
	 "f-exfat-remove|hot-remove (exFAT): no stale mounts"; do
	v=$(r39 "${k%%|*}"); [ "${v%% *}" = ok ]; check "games card (R39): ${k#*|}" $? "${v:-no r39-${k%%|*} line}"
done
kver=$(printf '%s\n' "$OUT" | sed -n 's/^== kernel: //p')
if [ "$KMODE" = deb ]; then [[ "$kver" == *-rg34xxsp ]]; else [ -n "$kver" ]; fi
check "kernel is ours ($KMODE)" $? "${kver:-none}"
section extlinux | grep -qE '^\s*fdtdir /dtb-'; check "extlinux uses fdtdir (u-boot-menu)" $? \
	"$(section extlinux | grep -m1 fdtdir | tr -d '\t')"
bad=$(grep -E 'Kernel panic|Oops|BUG:|Call trace:|segfault' "$LOG" | head -3 || true)
[ -z "$bad" ]; check "no panic/oops/BUG/segfault in the log" $? "${bad:-none}"
# DNS through QEMU user networking depends on the host network: reported, not failed.
dns=$(section network | grep -c 'ports.ubuntu.com: [0-9]' || true)
RESULTS+="| info | DNS lookup of ports.ubuntu.com | $([ "$dns" -gt 0 ] && echo resolved || echo 'not resolved (host network)') |"$'\n'
avail=$(section mem | awk '/^Mem:/ {print $NF " MB available of " $2}')
RESULTS+="| info | memory | ${avail:-?} |"$'\n'

{
	echo "### ReduxOS QEMU boot smoke test: $PASS passed, $FAIL failed"
	echo
	echo "Log: \`$(basename "$LOG")\`. QEMU virt + Cortex-A53, TCG; not the RG34XX-SP hardware."
	echo
	echo "| Result | Check | Detail |"; echo "|---|---|---|"
	printf '%s' "$RESULTS"
} | tee "$REPORT" | { if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then tee -a "$GITHUB_STEP_SUMMARY"; else cat; fi; }
[ "$FAIL" -eq 0 ]
