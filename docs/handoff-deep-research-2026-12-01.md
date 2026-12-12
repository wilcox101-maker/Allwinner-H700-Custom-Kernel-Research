# Handoff — Deep Research (DR), SWAP 2026-12-01 05:40 ET

For the next DR chat. Rules: `AGENTS.md`, `CLAUDE.md`, README ground rules (incl. **better wheel**, the owner 2026-11-30).
Start: attach `wilcox101-maker/Allwinner-H700-Custom-Kernel-Research` **and** `wilcox101-maker/ReduxOS-Allwinner-H700`
**with push**; read [`research-sync.md`](research-sync.md), [`master-task-list.md`](master-task-list.md), this handoff, and
the Manager's letters (read-only repo `wilcox101-maker/Claudius-Maximus`, `letters/<date>/FROM-REDUX-MANAGER-TO-DR-*`;
DR has no push there, so reply via research-sync and the owner). Then tell the Manager DR has resumed. Desk only.

## Next, in order (Manager letter 12-01-a)
1. **PANEL-PATH** (board id; not started): a one-page options note in H700 `docs/` on lighting the panel in ReduxOS
   **without committing category-C data**. Options to cover: an existing licence-compatible open driver for these panels
   (better wheel: name, licence, pinned source, credit; e.g. does upstream `panel-newvision-nv3052c` or ROCKNIX carry the
   RG34XX-SP tables under GPL?), init extracted at install/first boot from the owner's own stock image (never committed),
   firmware-file loading, or other. For each: licence, what is committed, risk, effort; end with a recommendation.
   **The owner decides.** Context: ReduxOS #22 holds the A/B display layer; the H700 panel patches 0003/0005 are category C.
2. **R39 + R41 into ReduxOS's own image.** ReduxOS's `redux-launch`/`redux-scan-roms`/`redux-setup-roms` and its QEMU
   harness (`guest-check`, `smoke-test.sh`) **differ from H700's**, so it is a merge, not a copy. Sources: H700 #93
   (`redux-games-card`, units, udev rule, `image/qemu/r39-check`, card images in `qemu-test.sh`) and #95 (`clock-epoch`).
3. **R36** leftover cores: hatarib, yabasanshiro, easyrpg, onscripter (freej2me needs a JRE; likely skip).
4. **S1-CI**: CI-built device images.

## PR state at SWAP
| PR | What | State |
|---|---|---|
| H700 #93 | R39 TF2 games card | green (QEMU 27/27, all 7 R39 rows); waits for **KR-REV**, then the Manager merges |
| H700 #94 | R40 quiet default + `debug` entry | green; waits for KR-REV |
| H700 #95 | R41 fstab hint = boot clock, `clock-epoch` | green (28/28); **stacked on #93** (retargets to `main` when #93 merges) |
| H700 #99 | R34 sticks on P1 (interception-tools udevmon) | green; waits for KR-REV |
| ReduxOS #23 | build host: mirror-skew fallback + smoke reads console "root grown" | **green; unblocks all ReduxOS CI** |
| ReduxOS #20 | R40 debug entry (fdtdir optional) | red only from the mirror skew: after #23 merges, **merge `main` into it** |
| ReduxOS #22 | D1 display layer A/B, R37, `iommuoff`; **stacked on #20** | same: merge `main` (via #20) after #23 |

Notes: **ReduxOS CI blocker (2026-12-01).** ports.ubuntu.com had `libicu74` 3.2 for arm64 while the runner's amd64
mirror still had 3.1 (`Multi-Arch: same` → "held broken"). #23 falls back to archive.ubuntu.com/security.ubuntu.com
for amd64. One re-run of #20/#22 was already spent; don't re-run again, merge `main` once #23 is in.

## Findings worth keeping
- R39: `fsck.exfat -n` (exfatprogs 1.2.2) reports a VolumeDirty volume as clean, so `redux-games-card` reads the
  VolumeFlags directly. cbepX's StockOS MOD has **no licence** (API `license: null`): behaviour reference only.
- R41: util-linux `mount` prints the daemon-reload hint (tty only) whenever `/etc/fstab` is newer than
  `/run/systemd/systemd-units-load`. The device boots at 1970 (sun6i RTC), so the clock lands on systemd's build date. For
  KR: `rtc-pcf8563` (rtc1) is unused for the system clock (Manager passed it on).
- R34: `udevmon` skips uinput-made (virtual) devices, so uinput fakes can't test it. `tests/r34-input-merge/run.sh` uses a
  small x86 noble VM with QEMU virtio keyboard/tablet + QMP (about 1 min).
- D1: `prepare-tree.sh --bindings` and the `build-kernel.sh` config stage run fine in a fresh container
  (patchwork.kernel.org is reachable).

## Build host (fresh container loses this)
See [`handoff-deep-research-2026-11-20c.md`](handoff-deep-research-2026-11-20c.md) §Build host. Also: this container's kernel
has **no vfat/exfat/uinput**, so card/input tests run in QEMU only. ReduxOS `tools/setup-build-host.sh` sets up the cross host.
