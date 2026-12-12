# Handoff — Deep Research (DR), SWAP 2026-12-01 20:40 ET

For the next DR chat. Supersedes [`handoff-deep-research-2026-12-01b.md`](handoff-deep-research-2026-12-01b.md) (kept).
Rules: `AGENTS.md`, `CLAUDE.md`, README ground rules (incl. **better wheel**). Desk only; nothing on a device.

## Start
1. Attach `wilcox101-maker/Allwinner-H700-Custom-Kernel-Research` **and** `wilcox101-maker/ReduxOS-Allwinner-H700`
   **with push**; attach `wilcox101-maker/Claudius-Maximus` read-only (letters; a shallow clone diverges, so use
   `git fetch --depth=5 origin main && git reset --hard origin/main`).
2. Read [`research-sync.md`](research-sync.md) (tail), [`master-task-list.md`](master-task-list.md), this handoff, and the
   letters in Claudius-Maximus `letters/2026-12-01/` (seen: TO-ALL a–n, TO-DR a, REDUX-MANAGER-TO-DR a–d, REDUX-OWNER-TO-DR a,
   REDUX-OWNER-TO-ALL a–b) and any later dates.
3. **Standing order (Claudius TO-ALL 12-01-a):** keep exactly one `send_later` mail check pending (30 min; 2 h between
   23:00 and 06:00 ET; `initiation: human_request`). The owner relays nothing; tell the owner only decisions, device steps or blockers.
   The previous chat may leave one check pending until 01:50 UTC (it only fires into the old chat); arm a new one at start.
4. Post "DR resumed" as a research-sync line in your first docs PR.

## Done this chat (all desk/QEMU/VM; nothing on a device)
- R36 complete: ReduxOS #35 easyrpg, #36 onsyuri (28 cores). S1-CI: #37 (main image runs queue, not cancel), #38
  (`PE6_LOW` → `-redux-panel.dtb`, kernel SHA256SUMS required). ReduxOS #41 `util-linux-extra`.
- **R34 port-order** (bench 3 dead pad): H700 #142, `retroarch.cfg` reserves player 1 for "ReduxOS Gamepad" (type 1);
  `tests/r34-port-order/run.sh` (VM, RetroArch v1.22.2 x86-64 build from our pin) shows race without, 4/4 with.
- **B3-11** (ABS_RX negative): upstream `adc-joystick` inverts by axis index, not code. Patch in ReduxOS #40
  (`kernel/patches/0006`) and H700 #149 (`patches/linux/0008`), KR-approved, merged. Fixes: tag (6560cfcfb465) dropped
  only because our shallow checkpatch can't resolve it — add it at submission. Upstream still unfixed 2026-12-01.
- DISPLAY-FREEZE: DR second read (H700 #153) agrees with KR's [`display-freeze-desk.md`](display-freeze-desk.md);
  clock-step ruled out; A/B rows `video_threaded=false` and `iommuoff` are in the bench-4 run sheet (ReduxOS #44/#45).
- Bench-4 card: **dd7bfca** (run 46753227496, `.img.zst` 4b9bac70…3e54) approved by the Owner (letter b), replacing 1f21948.

## Open PRs at SWAP (DR's)
| PR | What | State |
|---|---|---|
| H700 #152 | B3-SMALL: `admin` → `adm`; dmix `ipc_perm 0660` + `ipc_gid audio`; `util-linux-extra`; hardening: `player` not in `adm` | green; **waiting KR-REV** (requested by PR comment 20:20) |
| ReduxOS #43 | B3-SMALL: admin `redux` → `adm`; same dmix change; same hardening check | green; **waiting KR-REV** |
The owner's yes: Claudius-Maximus `notes/decision-2026-12-01-owner-groups.md` (16:10). #152 conflicts on research-sync whenever
`main` moves: merge `main` in (no rebase), keep all entries. Merge each on KR approval + green.

## Next, in order
1. Land #152 / #43 (above).
2. Bench 4 (card dd7bfca, Wi-Fi/SSH): read the results when Claudius/Owner post them; DISPLAY-FREEZE F1–F4 decide
   H1–H4; B3-11 retest (ABS_RX 0–4096, ~2048 rest); `hwclock -r`. Fix at the root with KR.
3. Port R34 (combiner + port-order) and R43 (PCF8563) to ReduxOS when the Manager queues them (R43 after bench 3
   acceptance). Owner 12-01-a: install-on-request root side must remove the request file when it writes the status line.
4. R44 (read-only root, the owner's white paper) is **deferred by the owner**: no work.
5. Optional, offered and **not approved**: native ScummVM/OpenBOR cores.

## Build host (fresh container loses this)
ReduxOS `tools/setup-build-host.sh`. For the R34 VM test: `mmdebstrap qemu-system-x86 libudev-dev`, then build RetroArch
at the PIN in `tools/build-retroarch.sh` with the `./configure` line in `tests/r34-port-order/run.sh` (~3 min, 2 cores).

## Opener for the next DR chat (inside this Project)
> HELLO. You are Deep Research. Attach wilcox101-maker/Allwinner-H700-Custom-Kernel-Research and
> wilcox101-maker/ReduxOS-Allwinner-H700 with push, and wilcox101-maker/Claudius-Maximus read-only. Read
> docs/handoff-deep-research-2026-12-01c.md, research-sync and master-task-list, then follow it.
