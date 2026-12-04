# Kernel Research (KR) handoff — 2026-12-01 (12:58 ET)

Repo copy of the Project doc `claude/handoff-kernel-research-2026-12-01b.md`, written at the owner's SWAP. It replaces
[`handoff-kernel-research-2026-11-15.md`](handoff-kernel-research-2026-11-15.md) as KR's newest handoff in this repo.

## Rules that carry over
- The Owner leads ReduxOS; the chain is Owner → Manager → Claudius → the owner.
- Branch `claude/<topic>` + PR into `main`. The Manager or Claudius merges; KR never self-merges.
- KR is read-only on Redux CFW and ReduxOS. Stock security material stays private.
- **Standing order (Claudius TO-ALL 12-01-a):** the owner relays nothing. KR fetches its own mail from Claudius-Maximus
  `letters/<today>/` and reads research-sync "Manager → KR" lines. Keep one 30-min `send_later` mail check (2 h between
  23:00 and 06:00 ET). Answer by a research-sync line in a docs PR. Tell the owner only about decisions, device steps or
  blockers.
- Name the board id (`rg34xxsp`) in every branch, PR and commit. KR-REV on any DR kernel/DT PR comes first.
- Run `TZ=America/New_York date` **before** writing a research-sync stamp; three stamps were wrong on 12-01.

## Done on 12-01, all desk only
- **KR-REV:** H700 #93/#94/#95/#99 and ReduxOS #22/#24/#25 approved. **ReduxOS #30 (S1-CI)** approved once
  `image (lpddr4)` is green (#129). Its "lpddr3 green" leg had only skipped every step.
- **Bench-4 blocker (#129):** ReduxOS `uboot/config/rg34xxsp.config` still sets `PE6_LOW` to the panel-less
  `-redux.dtb` after PANEL-A, so v1 units stay dark even with the owner's panel file. It should be `-redux-panel.dtb`.
  That fix is the Owner's or DR's.
- [`bench4-kit.md`](bench4-kit.md) (#130), [`r42-desk-notes.md`](r42-desk-notes.md) (#131),
  [`bench3-vrec-template.md`](bench3-vrec-template.md) (#122). TF2 is `mmcblk2`.
- **R43** PCF8563 clock (#111): in `main`, not yet in ReduxOS. Port it after bench 3 accepts it.
- **ReduxDS** (private, the owner's PC, `dcf541c`, 21/21 tests):
  - ARM7 map and IPC, touch pointer, SPU;
  - 3D first pass plus the `testroms/gx3d` test ROM;
  - cart slot and saves;
  - the `reduxds-handheld` frontend (KMS/evdev/ALSA, arm64 cross-build, never run on a device).

  `PROVENANCE.md` is current. ReduxDS stays private.

## Next
1. #131 until merged (on a research-sync conflict, merge `main` in, keeping both entries in time order).
2. ReduxDS dynarec planning (background), unless KR-REV or mail comes first.
3. After bench 3: `[V]` lines from the read-out, then R43 acceptance.
4. After the PE6_LOW fix and an S1-CI card: bench 4.

## Tooling notes
- The ReduxOS API is not available to KR (`add_repo` push refused), so CI logs can't be read. Read the code by
  anonymous git (`git fetch origin pull/N/head:prN`).
- Container paths do not carry over to a new chat: re-clone Linux sparsely (`drivers/gpu/drm`, `drivers/bluetooth`)
  and reinstall `gcc-arm-none-eabi`, `gcc-aarch64-linux-gnu` and `libasound2-dev` as needed.
- ReduxDS sync: edit in the container, `device_commit_files` to the PC folder, then `git commit` there with `device_bash`.
- `delete_trigger` is refused. The old chat's last mail check still fires into the old chat at 13:02 ET; the new chat
  starts its own.

## Opener (inside the H700 Project)
> HELLO, KR. Attach wilcox101-maker/Allwinner-H700-Custom-Kernel-Research and wilcox101-maker/redux-work with push
> access, read claude/handoff-kernel-research-2026-12-01b.md, then report in at most 5 lines.
