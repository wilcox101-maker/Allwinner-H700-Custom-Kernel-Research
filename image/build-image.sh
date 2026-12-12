#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# R7 prototype: build a ReduxOS card image for the Anbernic RG34XX-SP: Ubuntu 24.04 (noble) arm64
# packages plus our kernel and boot setup. Named ReduxOS, not Ubuntu (Q7; R9 §2).
#
#   mmdebstrap (rootfs from image/packages.txt)  ->  chroot stage (kernel .deb, overlays, extlinux
#   via u-boot-menu)  ->  genimage (MBR: u-boot @ 8 KiB, FAT32 /boot @ 16 MiB, ext4 root)
#
# usage: sudo [KERNEL_DEB=linux-image-…rg34xxsp….deb | KERNEL=ubuntu] [UBOOT_BIN=u-boot-rg34xxsp-<dram>-<ver>.bin]
#             [SOURCE_DATE_EPOCH=…] [OUT=out] image/build-image.sh
#   KERNEL_DEB  our kernel package (KR R10/R17). Default if neither is given: error.
#   KERNEL=ubuntu  Ubuntu's linux-image-6.8.0-149-generic + modules-extra + initramfs, for QEMU tests only.
#   UBOOT_BIN   SPL+u-boot for the board's DRAM type, from scripts/build-uboot.sh (R1/R3). The image is
#               then named …-uboot-<dram>.img and checked by image/check-boot-layout.py. Without it the
#               image has NO bootloader and can only be tested in QEMU.
#   Injected at build, never committed (each from its tools/ script): PCSX_CORE=<.so> (build-pcsx-core.sh),
#   OSK_POINTER=<bin> (build-osk-pointer.sh), CORES_DIR=<dir of *_libretro.so> (build-libretro-cores.sh,
#   build-redux-exec-core.sh; R36), PORTMASTER_ZIP=<zip> (fetch-portmaster.sh; R36).
#   RETROARCH_DEB=<deb> (build-retroarch.sh; R33): lean upstream RetroArch instead of noble's.
#   RA_SLIM=0   keep retroarch-assets (~440 MB of fonts) for the xmb/ozone menus; default 1 = shim (R33/R36).
# Writes only under $OUT. It never touches a block device: writing the image to a card is a separate,
# deliberate step (see docs/r7-image-tooling.md). Publishing it needs the source bundle from
# image/release-sources.sh (R9). Needs: mmdebstrap genimage dosfstools mtools e2fsprogs
# qemu-user-static + binfmt (non-arm64 hosts), rsync.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); REPO=$(dirname "$HERE")
OUT=${OUT:-$PWD/out}; MIRROR=${MIRROR:-https://ports.ubuntu.com/ubuntu-ports}
SUITE=noble; DISK_SIG=${DISK_SIG:-0x48373030}          # "H700": fixed so PARTUUIDs are reproducible
BOOT_MB=${BOOT_MB:-256}
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git -C "$REPO" log -1 --format=%ct 2>/dev/null || date +%s)}
[ "$(id -u)" = 0 ] || { echo "run as root (mmdebstrap root mode, chroot, genimage)" >&2; exit 1; }
if [ -n "${KERNEL_DEB:-}" ]; then KMODE=deb; KERNEL_DEB=$(readlink -f "$KERNEL_DEB")
elif [ "${KERNEL:-}" = ubuntu ]; then KMODE=ubuntu
else echo "set KERNEL_DEB=<our kernel .deb> or KERNEL=ubuntu (QEMU only)" >&2; exit 2; fi
STAMP=$(date -u -d "@$SOURCE_DATE_EPOCH" +%Y%m%d)
# The u-boot binary is DRAM-specific (R1 §4: LPDDR3 settings put 1.2 V on 1.1 V LPDDR4), so the image
# name must say which one it carries. Take it from scripts/build-uboot.sh's file name and, when present,
# check it against the .config written next to the binary.
UBOOT_DRAM=""
if [ -n "${UBOOT_BIN:-}" ]; then
	UBOOT_BIN=$(readlink -f "$UBOOT_BIN")
	case "$(basename "$UBOOT_BIN")" in
	u-boot-rg34xxsp-lpddr4-*.bin) UBOOT_DRAM=lpddr4 ;;
	u-boot-rg34xxsp-lpddr3-*.bin) UBOOT_DRAM=lpddr3 ;;
	*) echo "UBOOT_BIN must be a u-boot-rg34xxsp-<lpddr4|lpddr3>-<ver>.bin from scripts/build-uboot.sh" >&2; exit 2 ;;
	esac
	UBOOT_NOTICES=$(ls "$(dirname "$UBOOT_BIN")"/u-boot-rg34xxsp-*-NOTICES.txt 2>/dev/null | head -1)
	[ -f "$UBOOT_NOTICES" ] || { echo "no u-boot-rg34xxsp-*-NOTICES.txt next to $UBOOT_BIN (R9: rerun scripts/build-uboot.sh)" >&2; exit 2; }
	if [ -f "${UBOOT_BIN%.bin}.config" ] &&
	   ! grep -q "^CONFIG_SUNXI_DRAM_H616_${UBOOT_DRAM^^}=y" "${UBOOT_BIN%.bin}.config"; then
		echo "$(basename "$UBOOT_BIN"): its .config is not ${UBOOT_DRAM^^}" >&2; exit 2
	fi
fi
NAME=reduxos-rg34xxsp-noble-$STAMP-$KMODE${UBOOT_DRAM:+-uboot-$UBOOT_DRAM}
ROOT="root=PARTUUID=$(printf '%08x' $((DISK_SIG)))-02"
log() { printf '== %s\n' "$*"; }

# a failed earlier run can leave the /boot tmpfs (and mmdebstrap mounts) behind
awk -v r="$OUT/rootfs/" 'index($2, r) == 1 {print $2}' /proc/mounts | sort -r | while read -r m; do umount -l "$m"; done
rm -rf "$OUT/rootfs" "$OUT/tmp" "$OUT/genimage"; mkdir -p "$OUT/rootfs" "$OUT/tmp" "$OUT/genimage"
PKGS=$(grep -v '^\s*#' "$HERE/packages.txt" | grep . | paste -sd,)
# R33: two ways to get a lean RetroArch, both through a local apt source (copy://, generated here; no
# binary in the repo):
#  - RETROARCH_DEB=<.deb> from tools/build-retroarch.sh: upstream RetroArch built for KMS/GLES only (no Qt,
#    X11, Wayland, PulseAudio, JACK, SDL; no asset pack). It Provides retroarch + libretro-frontend.
#  - otherwise noble's retroarch, whose hard dependency on retroarch-assets (~440 MB of fonts) is met by a
#    tiny generated shim (R36); RA_SLIM=0 keeps the real assets (xmb/ozone menus).
LOCAL_SRC=()
L="$OUT/tmp/localrepo"; mkdir -p "$L"
if [ -n "${RETROARCH_DEB:-}" ]; then
	[ -f "$RETROARCH_DEB" ] || { echo "RETROARCH_DEB not found: $RETROARCH_DEB" >&2; exit 1; }
	cp "$RETROARCH_DEB" "$L/"
	PKGS="$PKGS,"; PKGS=${PKGS/,retroarch,/,reduxos-retroarch,}; PKGS=${PKGS/,retroarch-assets,/,}; PKGS=${PKGS%,}
elif [ "${RA_SLIM:-1}" = 1 ]; then
	S="$OUT/tmp/ra-slim"; mkdir -p "$S/DEBIAN"
	printf '%s\n' "Package: reduxos-retroarch-slim" "Version: 1.0" "Architecture: all" \
	  "Maintainer: ReduxOS <noreply@example.invalid>" "Provides: retroarch-assets (= 1.20.0+reduxos1)" \
	  "Conflicts: retroarch-assets" "Description: ReduxOS shim: retroarch without the asset/font pack" \
	  " rgui needs no assets; install retroarch-assets for the xmb/ozone menus." > "$S/DEBIAN/control"
	mkdir -p "$S/usr/share/doc/reduxos-retroarch-slim"
	printf '%s\n' "Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/" \
	  "Upstream-Name: reduxos-retroarch-slim" "Source: image/build-image.sh (ReduxOS)" "" \
	  "Files: *" "Copyright: ReduxOS contributors" "License: GPL-2.0-only" \
	  " On Debian systems, the full text is in /usr/share/common-licenses/GPL-2." \
	  > "$S/usr/share/doc/reduxos-retroarch-slim/copyright"
	dpkg-deb --root-owner-group -Zxz --build "$S" "$L/reduxos-retroarch-slim_1.0_all.deb" >/dev/null
	PKGS="$PKGS,reduxos-retroarch-slim"; PKGS=${PKGS/,retroarch-assets,/,}
fi
if ls "$L"/*.deb >/dev/null 2>&1; then
	(cd "$L" && dpkg-scanpackages --multiversion . /dev/null > Packages 2>/dev/null)
	LOCAL_SRC=("deb [trusted=yes] copy://$L ./")
fi
[ "$KMODE" = ubuntu ] && PKGS="$PKGS,initramfs-tools,linux-image-6.8.0-149-generic,linux-modules-extra-6.8.0-149-generic"

# Our kernel boots without an initramfs (R18, KR R20 boot-path check); only Ubuntu's QEMU-test kernel needs one.
INITRD_HOOK=()
[ "$KMODE" = ubuntu ] && INITRD_HOOK=(--setup-hook='mkdir -p "$1/etc/initramfs-tools/conf.d" && echo MODULES=list > "$1/etc/initramfs-tools/conf.d/h700.conf" && printf "virtio_blk\nvirtio_pci\next4\n" > "$1/etc/initramfs-tools/modules"')

log "1. rootfs ($SUITE, $(echo "$PKGS" | tr , '\n' | wc -l) packages requested, kernel: $KMODE)"
# /boot is mounted from a separate tmpfs while packages install, so u-boot-menu sees a separate
# /boot (as on the card) and writes FAT-relative paths; its content becomes the FAT partition.
mmdebstrap --variant=minbase --arch=arm64 --components=main,universe \
  --include="$PKGS" \
  --aptopt='APT::Install-Recommends "false"' \
  --dpkgopt='path-exclude=/usr/share/doc/*' --dpkgopt='path-include=/usr/share/doc/*/copyright' \
  --dpkgopt='path-exclude=/usr/share/man/*' --dpkgopt='path-exclude=/usr/share/locale/*' \
  --dpkgopt='path-include=/usr/share/locale/locale.alias' \
  --dpkgopt='force-confdef' --dpkgopt='force-confold' \
  --setup-hook='mkdir -p "$1/boot" && mount -t tmpfs -o size=512m h700boot "$1/boot"' \
  --setup-hook='mkdir -p "$1/etc/kernel" && printf "do_symlinks = no\n" > "$1/etc/kernel-img.conf"' \
  "${INITRD_HOOK[@]}" \
  --setup-hook="mkdir -p \"\$1/etc/default\" && sed 's|@ROOT@|$ROOT|' '$HERE/overlay/etc/default/u-boot' > \"\$1/etc/default/u-boot\"" \
  --customize-hook="cp -a '$REPO/config/rootfs/.' '$HERE/overlay/.' \"\$1/\" && sed -i 's|@ROOT@|$ROOT|' \"\$1/etc/default/u-boot\"" \
  --customize-hook='[ -z "'"${KERNEL_DEB:-}"'" ] || { cp "'"${KERNEL_DEB:-/dev/null}"'" "$1/tmp/kernel.deb" && chroot "$1" dpkg -i /tmp/kernel.deb && rm -f "$1/tmp/kernel.deb"; }' \
  --customize-hook='chroot "$1" u-boot-update && chroot "$1" /usr/local/sbin/h700-kernel-fallback' \
  --customize-hook='echo rg34xxsp > "$1/etc/hostname"; printf "127.0.1.1\trg34xxsp\n" >> "$1/etc/hosts"' \
  --customize-hook='printf "LABEL=rootfs\t/\text4\tdefaults,noatime\t0\t1\nLABEL=BOOT\t/boot\tvfat\tdefaults,noatime,umask=0077\t0\t2\n" > "$1/etc/fstab"' \
  --customize-hook='# R41: the device boots with its clock at 1970 (sun6i RTC), which systemd only advances to its own build date, older than
    # /etc/fstab: mount then claims "fstab has been modified" though nothing edited it. /usr/lib/clock-epoch (systemd >= 247)
    # moves the boot clock to the image date; fstab is clamped to the same time, so the systemd unit-load stamp is always newer.
    : > "$1/usr/lib/clock-epoch" && touch -d "@$SOURCE_DATE_EPOCH" "$1/usr/lib/clock-epoch" "$1/etc/fstab"' \
  --customize-hook='printf "[Match]\nName=en* eth*\n[Network]\nDHCP=yes\n" > "$1/etc/systemd/network/20-wired.network"; mkdir -p "$1/etc/iwd"; printf "[General]\nEnableNetworkConfiguration=true\n[Network]\nNameResolvingService=systemd\n" > "$1/etc/iwd/main.conf"' \
  --customize-hook='chroot "$1" systemctl enable systemd-networkd iwd earlyoom nftables h700-firstboot.service h700-boot-ok.service triggerhappy.service reduxos-audio-init.service reduxos-roms-setup.service reduxos-playlists.service reduxos-games-card-guard.service reduxos-games-card-repair.path udevmon.service' \
  --customize-hook='chroot "$1" systemctl disable motd-news.timer e2scrub_all.timer e2scrub_reap.service 2>/dev/null || true' \
  --customize-hook='G=$(for g in sudo adm video render input audio; do chroot "$1" getent group $g >/dev/null && printf "%s," $g; done); chroot "$1" useradd -m -s /bin/bash -G "${G%,}" admin && echo admin:redux | chroot "$1" chpasswd && chroot "$1" passwd -e admin' \
  --customize-hook='PG=$(for g in video render input audio; do chroot "$1" getent group $g >/dev/null && printf "%s," $g; done); chroot "$1" useradd -m -s /bin/bash -G "${PG%,}" player && chroot "$1" passwd -l player && cp "$1/etc/skel-player/.bash_profile" "$1/home/player/.bash_profile" && chroot "$1" chown player:player /home/player/.bash_profile && rm -rf "$1/etc/skel-player"' \
  --customize-hook='rm -f "$1"/etc/ssh/ssh_host_* "$1/var/lib/dbus/machine-id"' \
  --customize-hook='chroot "$1" passwd -l root >/dev/null && rm -f "$1/root/.ssh/authorized_keys"' \
  --customize-hook='[ -z "'"${PCSX_CORE:-}"'" ] || { install -D -m 0644 "'"${PCSX_CORE:-/dev/null}"'" "$1/usr/lib/aarch64-linux-gnu/libretro/pcsx_rearmed_libretro.so" && echo "injected pcsx_rearmed core"; }' \
  --customize-hook='[ -z "'"${OSK_POINTER:-}"'" ] || { install -D -m 0755 "'"${OSK_POINTER:-/dev/null}"'" "$1/usr/local/bin/redux-osk-pointer" && echo "injected redux-osk-pointer"; }' \
  --customize-hook='[ -z "'"${CORES_DIR:-}"'" ] || { D="'"${CORES_DIR:-/nonexistent}"'"; L="$1/usr/lib/aarch64-linux-gnu/libretro"; mkdir -p "$L" "$1/usr/share/doc/reduxos-cores"; for f in "$D"/*_libretro.so; do install -m 0644 "$f" "$L/"; done; [ -d "$D/licences" ] && cp -a "$D/licences/." "$1/usr/share/doc/reduxos-cores/"; cp "$D/BUILD-SUMMARY.tsv" "$1/usr/share/doc/reduxos-cores/" 2>/dev/null; echo "injected $(ls "$D"/*_libretro.so | wc -l) source-built cores"; }' \
  --customize-hook='[ -z "'"${PORTMASTER_ZIP:-}"'" ] || { mkdir -p "$1/opt/tools" && unzip -q -o "'"${PORTMASTER_ZIP:-/dev/null}"'" -d "$1/opt/tools/" && install -D -m 0644 "'"$REPO"'/config/portmaster/launch_hooks.txt" "$1/opt/tools/PortMaster/reduxos/launch_hooks.txt" && chroot "$1" chown -R player:player /opt/tools/PortMaster && echo "injected PortMaster $(cat "$1/opt/tools/PortMaster/version")"; }' \
  --customize-hook='chroot "$1" dpkg-query -W -f="\${Package}\t\${Version}\t\${Installed-Size}\n" > "$1/root/manifest.tsv"' \
  --customize-hook='mkdir -p "'"$OUT/tmp/boot"'" && cp -a "$1/boot/." "'"$OUT/tmp/boot"'/" && umount "$1/boot"' \
  "$SUITE" "$OUT/rootfs" \
  "deb $MIRROR $SUITE main universe" "deb $MIRROR $SUITE-updates main universe" "deb $MIRROR $SUITE-security main universe" "${LOCAL_SRC[@]}"

log "2. stage /boot content into the rootfs tree for genimage"
# mmdebstrap empties /etc/machine-id at the end; systemd only runs ConditionFirstBoot= units when it
# reads "uninitialized" (or the file is missing), so set it after mmdebstrap.
echo uninitialized > "$OUT/rootfs/etc/machine-id"
rm -rf "$OUT/rootfs/boot"; mkdir -p "$OUT/rootfs/boot"; cp -a "$OUT/tmp/boot/." "$OUT/rootfs/boot/"
cp "$OUT/rootfs/root/manifest.tsv" "$OUT/$NAME.manifest.tsv"
# Our identity file. /etc/os-release stays as Ubuntu's base-files ships it (unmodified package, R9 §2).
printf 'NAME="ReduxOS"\nID=reduxos\nBUILD_ID=%s\nIMAGE_ID=%s\nBASE="Ubuntu 24.04 LTS (noble) packages"\nHOME_URL="https://github.com/wilcox101-maker/Allwinner-H700-Custom-Kernel-Research"\nUBOOT=%s\n' \
	"$STAMP" "$NAME" "$(basename "${UBOOT_BIN:-none}" .bin)" > "$OUT/rootfs/etc/reduxos-release"
# R9: the bootloader's licence notices (BSD/ISC/… terms require them with the binary)
if [ -n "$UBOOT_DRAM" ]; then
	install -D -m 0644 "$UBOOT_NOTICES" "$OUT/rootfs/usr/share/doc/reduxos-bootloader/NOTICES.txt"
fi
# R9: source package list for image/release-sources.sh, then the licence checks (fail = no image)
dpkg-query --admindir="$OUT/rootfs/var/lib/dpkg" -W -f='${source:Package}\t${source:Version}\n' | LC_ALL=C sort -u > "$OUT/$NAME.sources.tsv"
"$HERE/check-licences.sh" "$OUT/rootfs"
"$HERE/check-display.sh" "$OUT/rootfs"
"$HERE/check-hardening.sh" "$OUT/rootfs"
ROOT_KB=$(du -sxk --exclude=./boot "$OUT/rootfs" | cut -f1)
ROOT_MB=$(( ROOT_KB / 1024 * 120 / 100 + 64 ))           # content + 20 % + 64 MiB; grown on first boot
log "   root content $((ROOT_KB / 1024)) MiB -> partition $ROOT_MB MiB; /boot $(du -sm "$OUT/rootfs/boot" | cut -f1) MiB of $BOOT_MB"

log "3. genimage"
UBOOT_PART=""
if [ -n "${UBOOT_BIN:-}" ]; then
	cp "$UBOOT_BIN" "$OUT/genimage/u-boot-sunxi-with-spl.bin"
	UBOOT_PART=$'\tpartition u-boot {\n\t\tin-partition-table = false\n\t\timage = "u-boot-sunxi-with-spl.bin"\n\t\toffset = 8K\n\t\tsize = 1016K\n\t}'
fi
sed -e "s|@BOOT_MB@|$BOOT_MB|" -e "s|@ROOT_MB@|$ROOT_MB|" -e "s|@IMAGE@|$NAME.img|" -e "s|@DISK_SIG@|$DISK_SIG|" \
    "$HERE/genimage.cfg.in" | awk -v u="$UBOOT_PART" '{ if ($0 == "@UBOOT_PART@") { if (u != "") print u } else print }' \
    > "$OUT/genimage.cfg"
genimage --config "$OUT/genimage.cfg" --rootpath "$OUT/rootfs" --tmppath "$OUT/genimage/tmp" \
         --inputpath "$OUT/genimage" --outputpath "$OUT/genimage" >"$OUT/genimage.log" 2>&1 \
  || { tail -20 "$OUT/genimage.log"; exit 1; }
mv "$OUT/genimage/$NAME.img" "$OUT/"
if [ -n "$UBOOT_DRAM" ]; then
	log "4. boot layout check (SPL at 8 KiB, FAT at 16 MiB, DTBs, fw_env)"
	python3 -I "$HERE/check-boot-layout.py" "$OUT/$NAME.img" "$UBOOT_BIN" | tee "$OUT/$NAME.boot-layout.txt" ||
		{ echo "boot layout check failed; image left at $OUT/$NAME.img for inspection" >&2; exit 1; }
fi
(cd "$OUT" && sha256sum "$NAME.img" > "$NAME.img.sha256")
log "done: $OUT/$NAME.img ($(du -h --apparent-size "$OUT/$NAME.img" | cut -f1)); $ROOT"
log "before publishing: image/release-sources.sh $OUT/$NAME.sources.tsv (R9: the image's source bundle)"
