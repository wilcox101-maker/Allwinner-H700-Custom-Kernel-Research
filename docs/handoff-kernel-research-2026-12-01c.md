# Kernel Research (KR) handoff — 2026-12-01c (20:30 ET)

Repo copy of the Project doc `claude/handoff-kernel-research-2026-12-01c.md`. It replaces
[`handoff-kernel-research-2026-12-01.md`](handoff-kernel-research-2026-12-01.md) for current state; the role, chain,
repo and tooling rules there still apply: Owner → Manager → Claudius → the owner; branch `claude/<topic>` + PR into H700
`main`; KR never self-merges; KR is read-only on Redux CFW and ReduxOS.

## Standing order (unchanged)
The owner relays nothing. KR fetches its own mail: Claudius-Maximus `letters/<date>/` (`…TO-KR…`, `…TO-ALL…`), redux-work
`Claude Files`, and research-sync "→ KR" lines. Keep **one** `send_later` mail check every 30 min (2 h between 23:00 and
06:00 ET). Answer with a research-sync line via a docs PR. Tell the owner only about decisions, device steps or blockers.
Put the board id (`rg34xxsp`) in every branch, PR and commit name. **KR-REV of any DR kernel/DT PR comes first.**
Run `TZ=America/New_York date` before writing any research-sync time stamp.

## Done this chat (13:00 → 20:30 ET), all desk only
- **KR-REV:** ReduxOS #38 (PE6_LOW → panel dtb) APPROVED (#137). #142 (R34 RetroArch port order) APPROVED, checked
  against RetroArch v1.22.2 `task_autodetect.c`. #149 and ReduxOS #40 (adc-joystick invert bug, B3-11) APPROVED:
  upstream bug, no fix upstream yet. At submission, add a `Fixes:` tag for Chris Morgan's 2024 "Handle inverted axes"
  commit; the human submitter signs it off.
- **Bench 3 `[V]`** recorded (#144): R32, R37, R39, R40, R41, R43 input (b); B3-11 FAIL on R34. Template fixes: B3-1
  matches whole-word `fault`, B3-2 checks `libgallium`, B3-7 runs as `player`.
- **DISPLAY-FREEZE** (#148, [`display-freeze-desk.md`](display-freeze-desk.md)). Leading reading: RetroArch blocks in
  `poll(-1)` waiting for a flip event that never comes, and the TCON IRQ still firing at 60/s means a vblank reference is
  held. Hypotheses H1–H4 and a read-only root data list; DR's second read agrees. **#159:** the IRQ is now found by name
  (`lcd-controller`), so the list is 9 lines.
- **Bench 4 (12-02):** card **dd7bfca** (Owner 12-01-b), run sheet ReduxOS #44/#45: F1 watch, F2 = KR's list,
  F3 `video_threaded=false`, F4 `iommuoff`. KR letter to Owner 12-01-a is in Claudius-Maximus.
- **ReduxDS** (private, on the owner's PC, now **`1ba1d52`**):
  - `docs/DYNAREC-PLAN.md`. Reuse check done: dynarmic emulates user mode only and its upstream is frozen since
    2024-03; lunatic has no AArch64 host. So the decision is to write our own JIT in C.
  - Step 0 `tools/bench_cpu`.
  - Step 1a idle skip: Pong 101 → 2 581 frames/s on the VM, trace byte-identical.
  - Step 1b cycle costs: `src/cycles.c`, `test_cycles`; interpreter at about 75 % of its old speed.
  - Step 1c is **designed, not built**.
  - Tests: 21 pass + `gxrom` n/a (no ARM toolchain on the PC VM).

## Next
1. Bench 4 (the owner's time, 12-02): turn the F2 output into H1–H4. No kernel change before that. Record `[V]` from the
   read-out.
2. KR-REV of any DR kernel/DT PR as it arrives.
3. ReduxDS step 1c as designed: `REDUXDS_TIMING=cycles` switch, default unchanged, compare against the step model.
4. R43 PCF8563 port to ReduxOS once bench 3/4 acceptance is in.

## Tooling notes
- Clones: H700 (push), redux-work (push), Claudius-Maximus (`add_repo`; KR writes letters only, run
  `python3 tools/check.py` first, push to `main`). ReduxOS by anonymous git (`git fetch origin pull/N/head:prN`).
- **research-sync conflicts:** merge `main` in and keep all entries in time order. Check that no line is lost:
  `comm -23` of the sorted non-empty lines of `origin/main` against yours must print nothing.
- **ReduxDS on the PC:** `device_bash` at `$HOME/mnt/GitHub/reduxds`. There's no cmake: recreate a gcc test runner over
  every `add_test` in `CMakeLists.txt`. Equivalence check: `trace_rom` 300 frames against a build from `git show HEAD:…`.
- **Git on the PC:** deleting is not permitted there, so every commit leaves `.lock` files. Move them aside directly under
  `.git` (`stale-…`). **Never `git stash`**.
- The old chat's last mail check (`trig_015guz8SM7mqwEJ7J7YoaUwY`, 20:39 ET) couldn't be turned off from the chat; it
  fires into the old chat, which stands down. The new chat starts its own.

## Opener for the new KR chat (inside the H700 Project)
> HELLO, KR. Attach wilcox101-maker/Allwinner-H700-Custom-Kernel-Research and wilcox101-maker/redux-work with push
> access, read claude/handoff-kernel-research-2026-12-01c.md, then report in at most 5 lines.
