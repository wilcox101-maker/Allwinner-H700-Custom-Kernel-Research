<!-- Submitted by the owner to Claudius, 2026-12-01 18:37 ET: "For your Consideration for future development". Filed by Claudius as a proposal; not adopted. -->

## Claudius review (2026-12-01) — status: **deferred to after v1** (the owner 18:41: "No effort to develop RAM based boot for ResuxOS v1"); kept for reference

- **Verdict:** sound direction; Phase 1 (ro ext4 root + tmpfs overlay + journaled `data` p3) is the right size of step. Phase 2 stays "later".
- **Timing:** not before DISPLAY-FREEZE is understood and bench 4 is done. Desk/QEMU work (R44) may start when DR/KR have capacity.
- **Bench evidence from 12-01 that bears on it (device, the owner):**
  - TF2 games card (FAT32) had lost cluster chains from an interrupted write (`chkdsk` freed 128 clusters; no bad sectors) and R39 mounted it `ro` — supports §3.3 and §6.6 (D4).
  - R7 grew root 1,372,585,984 → 63,579,357,184 bytes on first boot — the §5.1 change (grow p3, not p2) applies as written.
  - The persistent journal and a debug service writing to `/boot` were what made today's no-UART diagnosis possible. With `/boot` ro and a volatile journal, keep an explicit **debug/bench** boot label that makes the journal persistent on p3 and allows a diag drop.
  - The Wi-Fi bench route put an iwd profile in `/var/lib/iwd` on the image; under this design that path is a p3 bind (§5.3), so bench tooling must write to p3.
  - RetroArch logged `Saved config` on exit — consistent with §5.3's "written on exit" assumption.
- **Cheap add for bench 4 (read-only):** K-RO0, `cat /sys/kernel/debug/mmc0/ios`, settles A7.
- **Who decides:** D1 (adopt), D2 (initramfs vs shim) and D3 (security updates) change the boot chain/update path → **The owner**. D4–D6 → Redux Manager. D7 → KR via K1.

---

# White paper: a read-only TF1 system with RAM-backed writes for ReduxOS on the Allwinner H700

**Status:** draft for review by Claudius (overseer), routed to the Redux Manager, Kernel Research (KR) and Deep Research (DR).
**Date:** 2026-12-01 · **Scope:** ReduxOS (Ubuntu 24.04 LTS "noble" arm64 userspace, mainline kernel, mainline u-boot) on Anbernic H700 handhelds, first target RG34XX-SP.
**Evidence level:** desk research only. Nothing in this paper has run on an H700. Every number that matters is listed in §9 for measurement.

### How to read the tags
| Tag | Meaning |
|---|---|
| **[S]** | Stated by an external source (listed in §12) |
| **[R]** | Taken from the ReduxOS research repo (`Allwinner-H700-Custom-Kernel-Research`, `main`, read 2026-12-01) |
| **[E]** | Engineering estimate. Plausible, not measured |
| **[U]** | Unverified. Must be measured or checked before it is relied on |

---

## 1. Summary

**Recommendation:** mount the ReduxOS system on TF1 read-only, put all runtime writes in RAM (overlayfs upper layer on tmpfs, plus the existing zram swap), and send the few writes that must survive a reboot to one small journaled `data` partition. Do **not** copy the system into RAM, and do **not** preload games into RAM.

**Why:** the failure players actually see on these devices is a card that won't boot after a hard reset or a flat battery. A read-only system partition removes most of that risk at almost no cost. The speed ideas evaluated alongside it (RAM-resident system, game preload, USB boot) don't help in real use, because emulation on the H700 is limited by the CPU and GPU, not by the SD card (§4).

**What it is not:** a complete fix. Writes that must persist (saves, settings, logs kept for debugging) can still be hit by a power cut, and an SD card's own controller can corrupt data during a power loss whatever the filesystem does (§8).

**Cost to the current design:** small but not zero. It touches R1 (card layout), R7 (image build and first boot), R8 (apt updates need a maintenance mode), R13 (journald and `/tmp` defaults) and R20 (an initramfs, or a small init shim, is needed). Details in §6.

---

## 2. Scope and assumptions

| # | Assumption | Basis |
|---|---|---|
| A1 | Userspace is Ubuntu 24.04 noble arm64 built with mmdebstrap; init is systemd 255 | [R] README, R5, R13 |
| A2 | Kernel is mainline (currently 7.4-rc2, `97d73c8`) with ReduxOS patches, packaged as noble `.deb`s | [R] STATUS, R24 |
| A3 | Boot chain is BROM → SPL at 8 KiB → TF-A BL31 → u-boot v2026.10, `extlinux.conf` on a 256 MiB FAT32 `BOOT` partition, then ext4 root as partition 2, **no initramfs** | [R] R1, R20, R24 |
| A4 | Updates are apt-based (Ubuntu archive plus a signed ReduxOS repo), with u-boot boot-count kernel rollback; no A/B root in v0.x | [R] R8 |
| A5 | Saves and states live on the TF2 games card (`/roms/saves`, `/roms/states`), FAT32 or exFAT; a dirty card is mounted read-only | [R] R39 (`reduxos-games-card.md`) |
| A6 | RAM tiers: T512 and T1G (revised boards, **LPDDR3 as reported**) and T2G (original board, LPDDR4) | [R] R13 |
| A7 | TF1 runs in SD High Speed mode (4-bit, 50 MHz, **25 MB/s bus ceiling**) because the board does not appear to wire 1.8 V signalling | [E][U]: confirm with `/sys/kernel/debug/mmc0/ios` |

> **Discrepancy to resolve:** the request that started this paper described "1 GB and 2 GB DDR4 variants". R13 records the 1 GB board as **LPDDR3** ("as reported", to be confirmed by K1 `MemTotal`). Nothing in this design depends on the DRAM type, but the tier table should be confirmed before it is published.

---

## 3. The problem, as it shows up in real use

1. **Power loss corrupts the boot card.** Users and CFW maintainers report it repeatedly. The muOS team notes that the reset button cuts power to the whole system without a clean shutdown, so corruption can happen with any OS **[S]**. iFixit lists SD card corruption as a cause of an RG35XXSP that won't boot **[S]**. On these devices the battery running flat has the same effect.
2. **The card itself is weak.** microSD controllers lack the safeguards of an SSD, so cards are more prone to corruption and outright failure **[S]**. Flash erases whole blocks before rewriting them, which leaves a short window where a power cut can lose data beyond the file being written **[S]**. Power-fault studies of flash devices found bit corruption, shorn writes, metadata corruption and total device failure in most devices tested **[S]** (those studies covered SSDs; SD cards have simpler controllers, so expect them to be no better **[E]**).
3. **FAT and exFAT have no journal.** They provide neither journaling nor atomic updates, so an interrupted write can leave the filesystem inconsistent **[S]**. This matters for the TF2 games card, which holds the saves (A5).
4. **Storage speed is not the gameplay bottleneck.** TF1 delivers roughly 18–23 MB/s sequential **[E]**. The PSP's UMD drive peaked at 1.375 MB/s **[S]**, so the card is already more than ten times faster than the original hardware. PPSSPP's developer notes that the OS page cache already holds the parts of an ISO a game reads **[S]**.

---

## 4. Options evaluated and rejected

| Option | Verdict | Reason |
|---|---|---|
| **Copy the whole system into RAM at boot** | Rejected as the default | The kernel page cache already keeps hot system files in RAM. Copying ~200–300 MB of compressed system at ~20 MB/s adds roughly 10–15 s to boot **[E]** and pins RAM that T512/T1G need. LibreELEC does expand its SYSTEM image into RAM on devices with more than 1 GB **[S]**, so it is an option for T2G only, if measurement shows a benefit (§9, K-RO7) |
| **Preload games into RAM** | Rejected | The original media was slower than TF1 (§3.4). PPSSPP documents its own "Cache full ISO in RAM" option as mainly for hard drives that spin down **[S]**, and a user test on several games found no difference **[S]**. PSP and Dreamcast stutter on the H700 is CPU- and GPU-bound **[E]** |
| **Flush batched writes on a low-battery interrupt** | Rejected | The H700 + AXP717 fuel gauge is unreliable; muOS publishes a write-up on why battery levels are "just a guess" **[S]**. Flush on suspend, on menu exit and on a timer instead |
| **Boot from USB (via the OTG port or a hub)** | Rejected for daily use | The boot ROM can't boot from USB mass storage. U-Boot's USB setup costs ~1–3 s, which cancels USB 2.0's throughput gain for a ~30 MB kernel and initramfs **[E]**. A USB SSD holding game *content* is fine and needs nothing from this design |
| **FEL / fastboot RAM-only boot** | Development only | Useful for kernel bring-up (R2 FEL kit **[R]**); not a product boot path |

---

## 5. Proposed architecture

### 5.1 Card layout (TF1)

| Region | Size | Filesystem | Mounted | Contents | Change from R1 |
|---|---|---|---|---|---|
| 8 KiB | ≤ 1016 KiB | raw | — | SPL + BL31 + u-boot | none |
| p1 at 16 MiB | 256 MiB | FAT32 `BOOT` | **read-only** at runtime; rw only in maintenance mode | `extlinux/`, kernels, DTBs, `uboot.env` | mount option only (§6.4) |
| p2 | content + headroom (no first-boot growth) | ext4 `rootfs` (Phase 1) or squashfs image (Phase 2) | **read-only** (overlay lower) | the noble system | was grown to the card on first boot; now fixed size |
| p3 | rest of card | ext4 `data`, label `REDUXDATA` | **rw**, `noatime,commit=…` (§6.5) | persistent state (§5.3) | **new** |

Partition 3 gets the first-boot growth that p2 gets today (R7 `h700-firstboot` **[R]**). Root no longer grows.

### 5.2 Boot flow

```
BROM → SPL → BL31 → u-boot → extlinux.conf (FAT p1)
  → kernel + DTB (+ initramfs in option A)
  → mount p2 read-only            (lower)
  → mount tmpfs, size-capped      (upper + work)
  → mount overlayfs on /          (lower + upper)
  → mount p3 at /data (rw), bind persistent paths (§5.3)
  → systemd → zram swap (R13) → frontend
```

### 5.3 Write policy: where every write goes

| Data | Where it lives | Survives reboot? | Notes |
|---|---|---|---|
| System files (`/usr`, `/etc` as shipped) | p2, read-only | yes (immutable) | changed only by updates (§6.3) |
| Runtime scratch (`/var/tmp`, caches, `/var/lib/apt/lists` between updates) | overlay upper (tmpfs) | **no** | capped, see §7 |
| `/tmp` | overlay or its own tmpfs, **capped** | no | R13 keeps `/tmp` on disk to avoid competing with games for RAM **[R]**. On a read-only root "on disk" becomes "in RAM", so it needs a hard size cap (§6.4) |
| Journal | RAM (`Storage=volatile`) by default; persistent in a debug mode | no / yes | changes R13's `Storage=persistent` (§6.4) |
| User settings (`/home/player`, RetroArch config overrides, Wi-Fi credentials under `/var/lib/iwd`) | p3 via bind mounts | yes | written on change; RetroArch normally saves its config on exit **[E]** |
| Time anchor (`/var/lib/systemd/timesync`) | p3 | yes | timesyncd uses the mtime of `clock` to keep time roughly monotonic on boards without a battery-backed RTC **[S]**. Without persistence, every boot without Wi-Fi falls back to the build date. Whether the H700's RTC keeps time while the device is off is **[U]** |
| Boot-trial state (`uboot.env`) | p1 | yes | written by u-boot and `fw_setenv` only during a kernel trial (R8 **[R]**); p1 must be writable for those writes (§6.3) |
| SSH host keys, `machine-id` | p3 (bind) | yes | today generated on first boot into root (R7 **[R]**) |
| **Saves and states** | TF2 games card (A5) | yes | unchanged by this design. FAT/exFAT has no journal, so see §6.6 |

### 5.4 Two implementation phases

| Phase | Lower layer | Update path | Effort | When |
|---|---|---|---|---|
| **Phase 1** | ext4 p2 mounted read-only | apt as in R8, run in a maintenance boot that mounts p2 rw | low | v0.x |
| **Phase 2 (optional)** | squashfs image (zstd or lz4) on p2, LibreELEC-style **[S]**, optionally A/B | image-based (RAUC supports squashfs slots, U-Boot environment boot selection, and has a U-Boot bootmeth **[S]**) | high | only if field data shows apt updates breaking, or if the image size reduction matters |

Phase 1 delivers almost all of the reliability gain. Phase 2 mainly adds atomic updates and a smaller image.

---

## 6. Ubuntu 24.04 implementation

### 6.1 Option A (recommended for Phase 1): `overlayroot` with an initramfs
- `overlayroot` is in noble `main` (0.48, source `cloud-initramfs-tools`) **[S]**. It adds a hook to an initramfs-tools initramfs that mounts an overlayfs over a read-only root; the writes can go to tmpfs, a block device, or a dm-crypt device **[S]**.
- **Cost:** ReduxOS currently boots without an initramfs (R20 **[R]**), so this adds `initramfs-tools` and an initrd to every kernel package. Estimated +3–8 MB on `/boot` per kernel and well under 1 s of extra boot time **[E][U]**. R8's `/boot` budget (256 MiB, ~12 MB per kernel **[R]**) has room.
- Behaviour checked in the overlayroot source (`git.launchpad.net/cloud-initramfs-tools`, tag `debian/0.48` = noble, and current `0.58ubuntu`) **[S]**:
  - tmpfs mode lets the upper layer grow to **half of available memory** by default. ReduxOS must cap it (§6.4).
  - `swap=0` (the default) **only comments out swap lines in `/etc/fstab`**, and swap files are always disabled. R13's zram swap is created by `zram-generator`, not by fstab, so it should be unaffected. Confirm `zram0` is active on the device (K-RO3) **[U]**.
  - `recurse=0` stops overlayroot from also overlaying other mounts, which keeps `/data` genuinely writable.
  - `overlayroot=disabled` (in the config or on the kernel command line) turns it off, which is what the maintenance boot needs (§6.3). The package also ships `overlayroot-chroot` for editing the lower layer.
  - **A tmpfs `size=` parameter exists only from 0.54 onwards** (added February 2026, LP #2139105). It is **not in noble's 0.48**. Whether noble-updates carries it is **[U]**. Because overlayroot is an architecture-independent shell package, ReduxOS could ship a newer build in its own apt repo; otherwise use the fallback in §6.4.
- Known issue: Launchpad bug 2042034, "overlayroot does not work with Linux 6.5" (boot stops on read-only filesystem errors) **[S]**. No changelog entry up to 0.58 references it, so its status with a 7.x kernel is **[U]**. Test in QEMU first (R18/R23 harness **[R]**).

Example `/etc/overlayroot.local.conf` **[E]** (values to tune in K-RO3; `size=` needs overlayroot ≥ 0.54):
```
overlayroot="tmpfs:swap=1,recurse=0,size=96M"
overlayroot_cfgdisk="disabled"
```

### 6.2 Option B: init shim, no initramfs
Keep R20's no-initramfs boot. Point the kernel at a small shell script (`init=/usr/lib/reduxos/ro-init`) that mounts the tmpfs, the overlay and `/data`, `pivot_root`s, then `exec /sbin/init`. It's smaller and faster than option A, but ReduxOS has to own the code and its failure modes, and `overlayroot-chroot` and the documented tooling are lost. **Choose B only if K-RO1 shows option A's initramfs costs a noticeable amount of boot time.**

### 6.3 Updates (impact on R8)
- apt can't write to a read-only lower layer, and changes made to the upper (tmpfs) layer disappear at reboot. Updates therefore need a **maintenance boot**: an extra `extlinux.conf` entry with `overlayroot=disabled`, which mounts p2 and p1 read-write, runs apt, then reboots. overlayroot supports `overlayroot=disabled` and ships `overlayroot-chroot` (§6.1 **[S]**). How the chroot helper behaves on this layout is **[U]**.
- An ext4 filesystem mounted read-only still replays a dirty journal at mount time. p2 can only be left dirty by a maintenance boot that loses power, so that case belongs in K-RO6 **[E]**.
- R8's kernel hooks (`zz-u-boot-menu`, `zzz-h700-fallback`) write to `/boot` and run `fw_setenv`. They run unchanged inside the maintenance boot.
- **`h700-boot-ok.service` writes on a normal boot after a trial** (it clears `upgrade_available` and may copy `extlinux-fallback.conf` over `extlinux.conf` **[R]**). p1 must be writable at that moment: remount p1 rw for that service only, then back to ro. This is the one runtime write to p1.
- `unattended-upgrades` for `-security` (R8 **[R]**) can't run in the normal boot. Either schedule it to trigger a maintenance boot on mains power, or drop automatic security updates for v0.x and surface "updates available" in the frontend. **Decision needed (§10, D3).**

### 6.4 Configuration changes (Phase 1)
| File | Setting | Replaces |
|---|---|---|
| `/etc/fstab` | p1 `/boot vfat ro,noatime,flush 0 0`; p3 `/data ext4 rw,noatime,commit=30 0 2` | p1 rw |
| `/etc/fstab` | `tmpfs /tmp tmpfs size=64M,mode=1777,nosuid,nodev 0 0` (T512: 32M) **[E]** | `/tmp` on disk (R13) |
| `journald.conf.d/60-h700.conf` | `Storage=volatile`, `RuntimeMaxUse=16M`; a debug toggle drops in `Storage=persistent` with `/var/log/journal` on p3 **[S]** | `Storage=persistent`, `SystemMaxUse=32M` (R13) |
| `overlayroot.local.conf` | tmpfs upper capped (see §7) | — |
| bind mounts (systemd `.mount` units) | `/data/home` → `/home`, `/data/iwd` → `/var/lib/iwd`, `/data/timesync` → `/var/lib/systemd/timesync`, `/data/ssh` → host keys, `/data/machine-id` | first-boot writes into root (R7) |
| R7 `h700-firstboot` | grow **p3** instead of p2; create the `/data` tree | grow p2 |
| `/etc/systemd/zram-generator.conf` | unchanged (R13: `min(ram,1024)`, zstd) | — |

How to cap the overlay tmpfs: overlayroot's tmpfs grows to half of available memory by default. `overlayroot=tmpfs:size=…` exists only in overlayroot 0.54 and later, not noble's 0.48 **[S]**. Choose one: (1) ship overlayroot ≥ 0.54 from the ReduxOS repo; (2) a small early unit that remounts the upper tmpfs with `size=` (tmpfs supports changing `size` on remount **[S]**; the mount point it uses is **[U]**); (3) option B, which sets the size itself.

### 6.5 Filesystem choice for `data` (p3)
- **ext4**, journaled, with `commit=30` to cut journal write frequency **[E]**. The ext4 journal replays to consistent metadata after a power cut **[S]**.
- **Not f2fs** for now: it is designed for flash and Android has used it for years **[S]**, but the Arch wiki warns its fsck is weak and can lose data after sudden power loss, and advises another filesystem where power losses are frequent **[S]**. Handhelds lose power often.
- `data=journal` would also protect file contents, at a write-speed cost **[S]**. Only worth it if K-RO5 shows torn settings files.
- Settings writers should use write-to-temp + `fsync` + `rename`. RetroArch's own config write behaviour is **[U]**.

### 6.6 Saves on TF2 (outside this design, but the next-largest risk)
Saves on FAT/exFAT can still be corrupted by a power cut **[S]**. R39 already mounts FAT32 with `flush` and detects dirty cards **[R]**. Options for the Redux Manager to decide (§10, D4):
1. **Keep saves on TF2** (stock-compatible, portable to a PC). Use RetroArch's SRAM autosave interval so saves reach the card promptly. `flush` is a vfat mount option; whether the in-kernel exFAT driver offers an equivalent is **[U]**.
2. **Saves on p3 (ext4, journaled)** with an optional sync copy to TF2. More robust, but less portable, and it breaks the stock card layout.

---

## 7. RAM budget by tier

Inputs: R13's measured base system (~33 MB of process memory; ~820 MB free of 956 MB on T1G in QEMU **[R]**) and these estimates **[E]**: overlay upper 16–64 MB in normal use; `/tmp` 32–64 MB cap; volatile journal 16 MB cap.

| Item | T512 | T1G | T2G |
|---|---|---|---|
| Overlay upper (tmpfs) cap **[E]** | 48 MB | 96 MB | 192 MB |
| `/tmp` cap **[E]** | 32 MB | 64 MB | 64 MB |
| Journal (volatile) cap | 16 MB | 16 MB | 16 MB |
| Worst-case RAM added by this design | ~96 MB | ~176 MB | ~272 MB |
| Typical RAM added (caps are ceilings, tmpfs only uses what it stores) **[E]** | 10–30 MB | 10–30 MB | 10–30 MB |
| zram swap (R13, unchanged) | ~453 MiB device | ~950 MiB device | 1 GiB device |

- The caps are ceilings. tmpfs pages can be swapped out under memory pressure (kernel tmpfs documentation **[S]**), here to zram, so a busy overlay degrades to swapping before it fails. Confirm on the ReduxOS kernel config **[U]**.
- On T512 the design adds pressure. R13's design target (frontend plus core under ~250 MB resident on T512 **[R]**) should be re-checked with the overlay caps in place (K-RO4).
- A full overlay upper returns `ENOSPC` to whatever is writing. The frontend should watch `/` free space and warn before it runs out (§10, D5).

---

## 8. Risks and limits

| # | Risk | Likelihood | Effect | Mitigation |
|---|---|---|---|---|
| R1 | p3 or TF2 corrupted by a power cut during a write | medium | lost settings or saves; the OS still boots | ext4 journal on p3; R39 dirty-card handling on TF2; few, batched writes |
| R2 | Card controller (FTL) corrupts blocks during a power cut, even outside the file being written **[S]** | low–medium, varies by card **[E]** | could reach p2 despite ro mount | read-only p2 means no writes to its blocks, which lowers but doesn't remove the risk (FTL wear-levelling/GC is opaque **[S]**); recommend known-brand cards; recovery ladder (R8) |
| R3 | overlayroot regression on noble + 7.x kernel (LP 2042034) | unknown **[U]** | boot halts | QEMU test before hardware; option B as fallback |
| R4 | Upper tmpfs fills (runaway logs, cache) | low | writes fail with ENOSPC; possible frontend errors | caps; volatile journal limits; free-space watcher |
| R5 | apt run in a normal boot (by a user over SSH) "succeeds" into tmpfs and vanishes at reboot | medium | confusion, partial state | wrap apt with a guard that refuses outside maintenance mode |
| R6 | Security updates delayed (no unattended-upgrades in normal boot) | certain unless D3 resolved | exposure window | D3 |
| R7 | Overlay `/etc` edits look persistent but aren't | medium | lost user tweaks | ship ReduxOS settings in `/data`; document; frontend shows "changes not saved" for system paths |
| R8 | Extra boot time from the initramfs (option A) | low | < 1 s **[E]** | measure K-RO1; option B |

---

## 9. Validation plan (device tasks, after current bench work)

| ID | Test | Pass criterion |
|---|---|---|
| K-RO0 | Confirm TF1 bus mode: `cat /sys/kernel/debug/mmc0/ios` | records timing and clock; updates A7 |
| K-RO1 | Boot time, power-on to frontend: rw root vs option A vs option B, 10 boots each | option A adds < 1 s median |
| K-RO2 | **Power-pull test**: cut power at random points (menu, in game, during settings save, during save-state write), 100 cycles per build | rw-root baseline vs ro-root: ro-root shows **zero** unbootable cards; count p3/TF2 fsck repairs |
| K-RO3 | Overlay caps and swap: `free`, `swapon --show`, `df /` under a 60 min session per tier | `zram0` active with overlayroot; upper < cap |
| K-RO4 | T512 headroom with caps (R13 K12 combined) | frontend + core + overlay within R13 targets; earlyoom quiet |
| K-RO5 | Write volume to TF1: `/sys/block/mmcblk0/stat` sectors written over a 60 min session, rw vs ro | ro-root cuts p1/p2 writes to ~0; report p3 writes |
| K-RO6 | Update path: maintenance boot, `apt upgrade` with a new kernel, R8 rollback trial | R8 QEMU results reproduce on device with ro root |
| K-RO7 | (T2G only, optional) Phase 2 squashfs in RAM vs on card: boot time, menu latency | adopt only if a user-visible gain exists |

---

## 10. Decisions requested

| ID | Decision | Options | Recommendation |
|---|---|---|---|
| D1 | Adopt a read-only root for v0.x? | yes / later | **Yes, Phase 1**, after K-RO2 shows a gain over the baseline |
| D2 | Overlay mechanism | A: overlayroot + initramfs / B: init shim | **A**, falling back to B if K-RO1 or R3 fails |
| D3 | Security updates with a ro root | maintenance boot on mains power / manual only | maintenance boot on mains power, prompted by the frontend |
| D4 | Save location | TF2 (stock-compatible) / p3 ext4 + optional TF2 sync | **TF2** for v0.x (compatibility), revisit after K-RO2 save-corruption counts |
| D5 | Overlay-full behaviour | warn / auto-reboot / ignore | warn in the frontend at 80 % of the cap |
| D6 | Phase 2 (squashfs, image updates, A/B) | now / later / never | **later**, only on field evidence |
| D7 | Tier table DRAM types (T1G LPDDR3 vs LPDDR4) | confirm with K1 | confirm before publishing |

---

## 11. Audit record (2026-12-01)

Every **[S]** claim was rechecked against the source listed in §12, and every **[R]** claim against the repo docs named in it. Corrections made during the audit:

| # | Earlier statement | Correction | Basis |
|---|---|---|---|
| C1 | Preloading PSP games into RAM fixes stutter on 2 GB units (stated in the chat before this paper) | **Withdrawn.** Storage isn't the bottleneck (§3.4, §4) | UMD rate; PPSSPP docs and developer |
| C2 | zram swap of 256 MB with lz4 on 1 GB (stated in the chat) | **Superseded by R13**: `min(ram,1024)` MiB with zstd, lz4 as fallback, already tested in QEMU. This paper doesn't change R13's zram settings | R13 |
| C3 | Flush batched writes on low battery | **Withdrawn** (§4) | muOS fuel-gauge write-up |
| C4 | overlayroot can cap its tmpfs with a size option | **Only from 0.54**; noble ships 0.48 (§6.1) | overlayroot source |
| C5 | overlayroot's `swap=0` might disable zram | **Unlikely**: it only edits fstab swap lines; device check still listed (K-RO3) | overlayroot source |
| C6 | Saves need a new write-through partition | **Saves already live on TF2** (R39). The paper now treats them as a separate decision (D4) | `reduxos-games-card.md` |
| C7 | 1 GB and 2 GB variants are both DDR4 | **R13 lists T1G as LPDDR3**, as reported. Flagged as D7 | R13 |

Known gaps: nothing measured on hardware. Card behaviour under power loss varies by brand and can't be settled from the desk.

---

## 12. Sources

External:
- muOS community: reset button and corruption — https://community.muos.dev/t/reset-console-no-choice-now-this/372
- muOS: microSD card health — https://community.muos.dev/t/microsd-card-health/329/1
- muOS: zram vs swapfile — https://community.muos.dev/t/difference-between-using-swapfile-or-zram/315
- muOS: battery levels on H700 + AXP717 — https://community.muos.dev/t/why-battery-levels-are-just-a-guess/368
- iFixit: RG35XXSP won't boot — https://www.ifixit.com/Troubleshooting/Anbernic_RG35XXSP/Will+Not+Boot+Up/625360
- Hackaday: preventing flash memory corruption (FTL) — https://hackaday.com/2016/08/03/single-board-revolution-preventing-flash-memory-corruption
- Zheng et al., SSD behaviour under power faults (FAST 2013 / TOCS 2016) — https://www.ece.iastate.edu/~mai/docs/papers/2016TOCS-SSDFault.pdf
- embeddedTS: preventing filesystem corruption in embedded Linux — https://www.embeddedts.com/assets/preventing-filesystem-corruption-in-embedded-linux
- Arch wiki, file systems (FAT/exFAT: no journaling or atomicity; ext4 data journaling) — https://wiki.archlinux.org/title/File_systems
- Arch wiki, F2FS known issues — https://wiki.archlinux.org/title/F2fs
- ext4 vs F2FS power-loss comparison — https://blog.lemaker.org/ext4-vs-f2fs-sbc-root-filesystems-power-loss-performance-switch/
- Ubuntu `overlayroot` package description — https://code.launchpad.net/ubuntu/oracular/+package/overlayroot ; noble 0.48 — https://answers.launchpad.net/ubuntu/noble/amd64/overlayroot
- overlayroot configuration (tmpfs grows to ½ memory) — https://wiki.ubuntuusers.de/overlayroot/
- overlayroot swap and recurse options — https://spin.atomicobject.com/protecting-ubuntu-root-filesystem/
- overlayroot source, tags `debian/0.48` (noble) to `0.58ubuntu`, including commit `ceb0e91` (tmpfs size, LP #2139105) — https://git.launchpad.net/cloud-initramfs-tools
- Launchpad bug 2042034 — https://bugs.launchpad.net/bugs/2042034
- LibreELEC: SYSTEM squashfs, expanded into RAM on > 1 GB devices — https://forum.libreelec.tv/thread/29360-error-compiling-le-9-2-8-15-without-squashfs
- Linux kernel squashfs documentation — https://docs.kernel.org/filesystems/squashfs.html
- Linux kernel tmpfs documentation (tmpfs pages can be swapped) — https://docs.kernel.org/filesystems/tmpfs.html
- squashfs-tools-ng decompression benchmark (lz4, zstd fastest) — https://git.infraroot.at/squashfs-tools-ng.git/tree/doc/benchmark.txt
- RAUC (squashfs, U-Boot, atomic A/B) — https://github.com/rauc/rauc ; U-Boot RAUC bootmeth — https://docs.u-boot.org/en/v2025.10/develop/bootstd/rauc.html
- journald.conf `Storage=` — https://www.freedesktop.org/software/systemd/man/latest/journald.conf.html
- systemd-timesyncd clock file (noble) — https://manpages.ubuntu.com/manpages/noble/man8/systemd-timesyncd.8.html
- zram-generator (noble) — https://manpages.ubuntu.com/manpages/noble/man8/zram-generator.8.html
- PSP UMD transfer rate — https://bafybeiemxf5abjwjbikoz4mc3a3dla6ual3jsgpdr4cjr3oz3evfyavhwq.ipfs.4everland.io/wiki/Sony_PSP.html
- PPSSPP: Cache full ISO in RAM (docs and forum) — https://ppsspp.org/docs/settings/system ; https://forums.ppsspp.org/showthread.php?tid=19159
- Mainline u-boot H700 support (RG35XX-2024, LPDDR4) — https://lists.denx.de/pipermail/u-boot/2024-October/567745.html

ReduxOS research repo (read 2026-12-01): `docs/STATUS.md`, `r1-boot-chain.md`, `r7-image-tooling.md`, `r8-update-rollback.md`, `r13-ram-tier-defaults.md`, `r20-builtin-trim.md`, `r24-image-with-uboot.md`, `reduxos-games-card.md`.
