# R39–R41: kernel-side pre-check for DR's TF2 mount, boot-line and fstab PRs

KR, 2026-11-30, 22:45 ET. Asked for in Claudius letter 11-30-g (via the owner). **Desk only**: no hardware was used,
and no kernel was built for this note. Configs read at H700 `main` `3d246b7` and ReduxOS `main` `aa0c578`.

## Status of the review
At 22:45 ET DR had **not yet opened** the R39 (TF2 mount), R40 (boot line), R41 (fstab) or D1 port PRs:
ReduxOS PRs go up to #19 (merged), and the H700 repo has no open PRs. This note records the kernel-side
facts now, so the PR review only has to check DR's userspace against them.

## 1. Filesystems on the TF2 games card
The two `rg34xxsp.config` files match (only comments differ): H700 `config/rg34xxsp.config` and ReduxOS
`kernel/config/rg34xxsp.config`.

| Need | Config | State |
|---|---|---|
| FAT32 (bench-2 card: vfat, label `TF2`) | `CONFIG_VFAT_FS=y` | built in |
| exFAT (SDXC cards formatted on a PC) | `CONFIG_EXFAT_FS=m` | module. It is set in `rg34xxsp.config`, so the R17 trim keeps it. It loads on demand through `request_module("fs-exfat")`, which needs kmod in the image (it is part of noble's base). |
| FAT 8.3 names | `CONFIG_NLS_CODEPAGE_437=y` | built in (also in arm64 defconfig) |
| FAT long names, default `iocharset` | `CONFIG_NLS_ISO8859_1=y` | built in. `FAT_DEFAULT_IOCHARSET` stays at its default, `"iso8859-1"`. |
| UTF-8 long names on FAT | `CONFIG_NLS_UTF8` | **not set** (neither file sets it, and arm64 defconfig doesn't either) |

**Finding for R39:** with what is built today, a vfat mount uses `iso8859-1`, so any long name outside Latin-1
(Japanese ROM titles on a stock card, for example) shows as `?` in `/roms`. `iocharset=utf8` would **fail to
mount**, because there is no `nls_utf8`. Two fixes; pick one:
- **(A, recommended)** R39 mounts vfat with the `utf8` option (`-o utf8,…`). It needs no kernel change, because
  FAT's `utf8` option uses the kernel's built-in UTF-8 conversion rather than an NLS table.
- (B) Add `CONFIG_FAT_DEFAULT_UTF8=y` (or `CONFIG_NLS_UTF8=y`) to both `rg34xxsp.config` files. This needs a
  kernel rebuild.

exFAT needs nothing extra: its default iocharset is `utf8`, which it handles itself.

Also suggested for the R39 mount options (a recommendation, not a kernel requirement): `noatime` (fewer writes to the card) and `uid`/`gid`/`fmask`/`dmask` for the `player` user (FAT has
no owners). Leave out `flush` and `sync`: they cost a lot on SD cards.

## 2. TF2 insert and remove reach udev
- The `&mmc2` node (`dts/sun50i-h700-anbernic-rg34xx-sp-redux.dts`) has `broken-cd` and no `cd-gpios`. The MMC
  core therefore sets `MMC_CAP_NEEDS_POLL` and rescans the slot about once a second (`mmc_rescan`).
- **Insert:** the rescan finds the card, `mmc_add_card` registers it, and the `mmcblk2` and `mmcblk2pN` block
  devices are added. These are ordinary `add` uevents, and udev sees them. The same path produced `mmcblk2` at
  boot on bench 2 [V for boot; hot insert not tested].
- **Remove:** the poll's card-alive check (CMD13) fails, the card is removed, and `remove` uevents follow
  [desk only]. Detection waits up to about a second for the next poll, which is fine for a games card.
- `CONFIG_DEVTMPFS=y` is set, and `UEVENT_HELPER` is off, which is right: systemd-udevd gets the events over
  netlink.
- So R39 can rely on udev rules or systemd `.mount`/`.automount` units, triggered by `ID_FS_LABEL=TF2` or by a
  path such as `/dev/disk/by-path/platform-4022000.mmc-part1`. **Recommendation:** match the device path and
  any FAT or exFAT filesystem, not the label alone; a user's own card won't be labelled `TF2`.
- On removal R39 must unmount lazily (`umount -l`) or have the `.mount` stop when its device goes (systemd's
  default `BindsTo=` the device unit does this). A frontend holding files open must not leave a stale mount.

**For the bench-3 sheet (still unchecked, KR letter 11-30-b):**
1. With TF2 **empty**, the `fatal err update clk timeout` lines don't recur after boot. Polling powers the slot
   about once a second, so watch `dmesg -w` for about a minute.
2. Hot insert of a FAT card, then an exFAT card: `udevadm monitor -k -u` shows the `add` events, and `/roms`
   mounts with UTF-8 names intact.
3. Hot remove while the frontend is open: `remove` events appear, the mount goes away, and nothing hangs.

## 3. R40 (boot line) and R41 (fstab), kernel side
- **R40:** `quiet`, a default `loglevel` and no `earlycon` are command-line only; no kernel change is needed.
  Keep a separate debug label (`earlycon loglevel=8 ignore_loglevel`) for UART sessions. The CI QEMU harness
  already strips the device `earlycon` (DR's #80 fix), so its smoke test is unaffected either way.
- **R41:** nothing in the kernel writes `/etc/fstab`. The "fstab has been modified" hint comes from
  `mount(8)` comparing the file's mtime with systemd's last generator run, so it is purely userspace. KR has no
  kernel-side input; DR's investigation stands.

## Sources
- [`fs/fat/Kconfig`](https://raw.githubusercontent.com/torvalds/linux/master/fs/fat/Kconfig)
  (`FAT_DEFAULT_IOCHARSET` defaults to `"iso8859-1"`, `FAT_DEFAULT_UTF8` defaults to n) and
  [`arch/arm64/configs/defconfig`](https://raw.githubusercontent.com/torvalds/linux/master/arch/arm64/configs/defconfig)
  (`NLS_CODEPAGE_437`, `NLS_ISO8859_1` and `MMC_SUNXI` are y, `NLS_UTF8` isn't set). These were read at
  `master` on 2026-11-30, not at our pin `97d73c8`. Neither part normally changes, but this is to be confirmed
  in the built `.config` when the PRs come in.
- Bench 2 evidence: `research-sync.md`, Claudius entries 14:40 and 14:50 ET, 2026-11-30.
