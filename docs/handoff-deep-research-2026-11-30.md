# Handoff — Deep Research (DR), SWAP 2026-11-30 afternoon

For the next DR chat. Rules: `AGENTS.md`, `CLAUDE.md`, README ground rules. DR works only on the H700 project.
Start: attach `wilcox101-maker/Allwinner-H700-Custom-Kernel-Research` **and** `wilcox101-maker/ReduxOS-Allwinner-H700`
**with push**; read [`research-sync.md`](research-sync.md), [`master-task-list.md`](master-task-list.md) and this handoff;
then tell the Manager DR has resumed. Questions go to the Manager.

## Role (the owner, Q12, 2026-11-21)
The **Redux CFW Owner leads ReduxOS**. DR keeps the **build pipeline** and the **KMS OSK** (cage + wvkbd +
`redux-osk-pointer`, doc [`reduxos-osk.md`](reduxos-osk.md)) and supports the Owner at the Manager's discretion.
Device sessions are the owner's; no tool writes a card.

## State
- Research `main` = `12fa9a9`: **#80 merged** (R33.1 bench-1 fixes) + #81 (KR's R37/R38 row corrections).
- **R37** (black panel): `&mixer0 { iommus = <&iommu 0>; }` in `dts/sun50i-h700-redux-display.dtsi`. Test-only DTB
  `...-redux-panel-iommu-off.dtb` (IOMMU + cedrus off) is boot entry **`iommuoff`** ("l1 iommu-off (test only)"),
  appended by `h700-kernel-fallback` after `u-boot-update`.
- **R38** (firstboot): `h700-firstboot.service` runs on `ConditionPathExists=!/var/lib/reduxos/firstboot-done`,
  prints to console; smoke reads console as well as the journal.
- Card boot line has device debug: `earlycon=uart8250,mmio32,0x05000000 loglevel=8 ignore_loglevel` (`etc/default/u-boot`).
  QEMU must not get earlycon: `qemu-test.sh` and `rollback-test.sh` strip it (71ee825; a CI hang before that).
- CI smoke on 71ee825: **20/20**, root grown on first boot. Everything is desk/QEMU — bench 2 is the owner's.

## Image delivered (private, Claude Files)
`reduxos-r33.1-c2232fe-lpddr4.img.zst` — img sha256 `08bd541fcd9f81a244fa70ac7c338270d0f21a87d6ac2659fb48cb3830f00e4d`,
zst `20ca49d600cac714afdbeab14078091a00ee0402f30c9a094ea432a0a24ac347`; plus `R33.1-c2232fe-SHA256SUMS` and `-NOTES.md`.
71ee825 changed only the QEMU harness, so the image content is the merged content. The Manager copies it to
`ReduxOS-builds\2026-11-30\` (DR's folder access there was declined).

## ReduxOS repo (public, clean-room)
Pipeline (#4/#5/#6/#8), kernel + u-boot + TF-A (#13/#14) and the firstboot stamp (#15) merged. **Not yet ported:** R37
mixer IOMMU, the iommu-off test DTB/label, the card debug line and the QEMU earlycon strip — port when the Owner/Manager
asks (all category A/B). Clean-room: A + B public, **C (stock-copied data) excluded**.

## Open
- Bench 2 (the owner): panel lights? `iommuoff` entry for A/B; first-boot lines on a freshly written card; TF2 probe.
- Panel path proposal (firmware-loaded panel init for ReduxOS) — with the Manager.
- R36 cores left: hatarib, yabasanshiro, easyrpg, onscripter. R34/R35 device-blocked on bench time.

## Build host (fresh container loses this)
See [`handoff-deep-research-2026-11-20c.md`](handoff-deep-research-2026-11-20c.md) §Build host. binfmt keeps vanishing:
`mountpoint -q /proc/sys/fs/binfmt_misc || mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc;
cat /usr/lib/binfmt.d/qemu-aarch64.conf > /proc/sys/fs/binfmt_misc/register`. Disk is tight (~650 MB free at SWAP);
The owner cleared only `out-r331-lpddr4` — **ask before deleting anything else**.
