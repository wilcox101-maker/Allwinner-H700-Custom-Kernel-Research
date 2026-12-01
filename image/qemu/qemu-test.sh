#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-only
# usage: sudo qemu-test.sh IMAGE.img [MB] -> IMAGE.qemu-<MB>.log
# Boots a COPY of the image in QEMU (virt, Cortex-A53), kernel/initrd taken from its FAT partition,
# root from its partition 2 by PARTUUID. The copy is enlarged to 3 GiB to exercise first-boot growth,
# and gets r7-check injected (debugfs) so it reports and powers off. The original image is not changed.
set -euo pipefail
IMG=$(readlink -f "$1"); MB=${2:-1024}; HERE=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp --reflink=auto "$IMG" "$W/disk.img"; truncate -s 3G "$W/disk.img"
read -r P1 P2 < <(sfdisk -d "$W/disk.img" | awk -F'start= *' '/start=/{split($2,a,",");printf "%s ", a[1]} END{print ""}')
mcopy -n -i "$W/disk.img@@$((P1*512))" ::/vmlinuz "$W/vmlinuz" 2>/dev/null || \
  mcopy -n -i "$W/disk.img@@$((P1*512))" "::/$(mdir -b -i "$W/disk.img@@$((P1*512))" :: | grep -m1 '/vmlinuz-' | sed 's|.*/||')" "$W/vmlinuz"
INITRD=(); if mcopy -n -i "$W/disk.img@@$((P1*512))" ::/initrd.img "$W/initrd" 2>/dev/null; then INITRD=(-initrd "$W/initrd"); fi
P2END=$(sfdisk -d "$W/disk.img" | awk -F'size= *' '/img2/{split($2,a,",");print a[1]}')
dd if="$W/disk.img" of="$W/p2" bs=512 skip="$P2" count="$P2END" status=none
debugfs -w -R "write $HERE/r7-check /usr/local/sbin/r7-check" "$W/p2" >/dev/null 2>&1
debugfs -w -R "sif /usr/local/sbin/r7-check mode 0100755" "$W/p2" >/dev/null 2>&1
debugfs -w -R "write $HERE/r36-check.py /usr/local/sbin/r36-check.py" "$W/p2" >/dev/null 2>&1
debugfs -w -R "sif /usr/local/sbin/r36-check.py mode 0100755" "$W/p2" >/dev/null 2>&1
debugfs -w -R "write $HERE/r39-check /usr/local/sbin/r39-check" "$W/p2" >/dev/null 2>&1
debugfs -w -R "sif /usr/local/sbin/r39-check mode 0100755" "$W/p2" >/dev/null 2>&1
printf '[Unit]\nAfter=multi-user.target\n[Service]\nType=simple\nExecStart=/usr/local/sbin/r7-check\nStandardOutput=journal+console\n[Install]\nWantedBy=multi-user.target\n' > "$W/r7-check.service"
debugfs -w -R "write $W/r7-check.service /etc/systemd/system/r7-check.service" "$W/p2" >/dev/null 2>&1
debugfs -w -R "symlink /etc/systemd/system/multi-user.target.wants/r7-check.service /etc/systemd/system/r7-check.service" "$W/p2" >/dev/null 2>&1
# R41: the image's fstab, to prove first boot leaves it unchanged
debugfs -R "cat /etc/fstab" "$W/p2" 2>/dev/null | sha256sum | cut -c1-64 > "$W/fstab.sha"
debugfs -w -R "write $W/fstab.sha /usr/local/sbin/r41-fstab.sha" "$W/p2" >/dev/null 2>&1
dd if="$W/p2" of="$W/disk.img" bs=512 seek="$P2" conv=notrunc status=none
APPEND=$(mtype -i "$W/disk.img@@$((P1*512))" ::/extlinux/extlinux.conf | awk '/^[ \t]*append/{sub(/^[ \t]*append /,""); print; exit}' | sed -E 's/console=ttyS0,115200/console=ttyAMA0/; s/ quiet//; s/ earlycon(=[^ ]*)?//')
# The card's earlycon names the H700 UART (mmio32 0x05000000), which QEMU virt does not have: an early write
# there hangs the guest before the console starts, so it is stripped. loglevel/ignore_loglevel are kept.
# R39: two test "games cards" for image/qemu/r39-check (virtio disks; r39-check gives them the TF2 slot path).
#  tf2vfat : MBR, partition 1 FAT32 label TF2, stock layout (Roms/GBA/test.gba, saves_RA, states_RA), dirty bit set
#  tf2exfat: partitionless exFAT label TF2, empty, clean
truncate -s 255M "$W/c1p"; mkfs.vfat -F 32 -n TF2 "$W/c1p" >/dev/null
mmd -i "$W/c1p" ::/Roms ::/Roms/GBA ::/saves_RA ::/states_RA; printf 'r39\n' > "$W/t.gba"; mcopy -i "$W/c1p" "$W/t.gba" ::/Roms/GBA/test.gba
printf '\x01' | dd of="$W/c1p" bs=1 seek=$((0x41)) count=1 conv=notrunc status=none   # FAT32 dirty bit (as after a power loss)
truncate -s 256M "$W/card-vfat.img"; echo 'start=2048, type=c' | sfdisk -q "$W/card-vfat.img"
dd if="$W/c1p" of="$W/card-vfat.img" bs=1M seek=1 conv=notrunc status=none; rm -f "$W/c1p"
truncate -s 256M "$W/card-exfat.img"; mkfs.exfat -L TF2 "$W/card-exfat.img" >/dev/null
CARDS=(-drive "file=$W/card-vfat.img,format=raw,if=none,id=c1" -device virtio-blk-device,drive=c1,serial=tf2vfat
       -drive "file=$W/card-exfat.img,format=raw,if=none,id=c2" -device virtio-blk-device,drive=c2,serial=tf2exfat)
OUTLOG="${IMG%.img}.qemu-$MB.log"
# R41: start the guest clock where the device's sun6i RTC starts (bench 1: 1970-02-10), not at the host's time.
timeout 3600 qemu-system-aarch64 -M virt -cpu cortex-a53 -smp 4 -m "$MB" -nographic -no-reboot -rtc base=1970-02-10T11:00:51 \
  -kernel "$W/vmlinuz" "${INITRD[@]}" -append "$APPEND" \
  -drive "file=$W/disk.img,format=raw,if=none,id=hd0" -device virtio-blk-device,drive=hd0,serial=root "${CARDS[@]}" \
  -netdev user,id=n0 -device virtio-net-device,netdev=n0 > "$OUTLOG" 2>&1 || true
echo "log: $OUTLOG"
