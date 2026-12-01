# Team board: who is on what (Redux Manager's tool)

Dale, 2026-11-30 22:41: "Find a means to keep Redux Manager on task with agents." This board is the single list of
assigned desk work across H700, ReduxOS and Redux. It lives here because every agent can read this public repo.

## Rules
- **The Manager owns this table.** It assigns, re-assigns and closes rows, by PR (docs-only, `docs-check` must pass).
  Claudius (overseer) may edit it too.
- **Agents:** name the board id (e.g. `R39`) in your branch, PR title or commit message. That is how progress is seen.
  End each work block with a `research-sync.md` line as before.
- **Watchdog:** [`scripts/team_watch.py`](../scripts/team_watch.py) compares each open row with GitHub activity in H700,
  ReduxOS and Redux. A row with no PR or commit naming its id for longer than the limit (default 6 h) is **stalled**.
  The [`team-watch`](../.github/workflows/team-watch.yml) Action runs it every 4 h in the daytime (US Eastern) and
  posts the nudges on the **Team board** issue (Dale gets GitHub notifications). Silent when nothing is stalled.
  Board upkeep PRs ("team-board" in the title/branch) don't count as progress.
- Status words: `todo`, `doing`, `review`, `blocked: <why>`, `bench3` (waits for the device), `done`.
  `done`, `bench3` and `blocked` rows are not chased. Private stock-security work never goes here.
- Bench-3 items go to the Manager's run sheet, not here, except as a `bench3` row.

## Board
<!-- team-board:start (team_watch.py parses this table; keep the columns) -->
| Id | Agent | Repo | Task | Status | Updated (ET) |
|---|---|---|---|---|---|
| R39 | DR | H700 + ReduxOS | TF2 games-card mount; acceptance (a)–(c) on desk/QEMU with loop vfat + exFAT images | done: H700 #93, ReduxOS #24 | 2026-12-01 09:52 |
| R40 | DR | H700 + ReduxOS | Release boot entry (`quiet`, no `earlycon`, default loglevel) + separate debug entry | done: H700 #94 (cb68e38), ReduxOS #20 (d32806b); Dale "Yes, merge both" 07:11 | 2026-12-01 08:10 |
| D1 | DR | ReduxOS | Port R37 `&mixer0 iommus`, `iommuoff` entry and R39 mount into ReduxOS's own image (S1) | done: ReduxOS #22 | 2026-12-01 08:10 |
| R41 | DR | H700 | Find what edits `/etc/fstab` after boot; fix (remove the edit or `daemon-reload`) | done: H700 #95 (5006b3f) | 2026-12-01 06:15 |
| R34 | DR | H700 | Analog sticks into P1: uinput combiner + QEMU tests | done: H700 #99 (0abeff6) | 2026-12-01 06:55 |
| R36 | DR | H700 | Remaining cores: hatarib, yabasanshiro, easyrpg, onscripter, freej2me | done (desk/QEMU): ReduxOS #33, #35 (86674a6), #36 (1f21948); all 28 cores source-built, load under qemu-aarch64 | 2026-12-01 14:40 |
| S1-CI | DR | ReduxOS | CI device images (`KERNEL_DEB`/`UBOOT_BIN` wiring), if still open | done: ReduxOS #30, #37, #38 (3c9e850); bench-4 image run 46722078489 on 1f21948 (`.img.zst` d2c15221…52c5e), Owner APPROVED 15:20 | 2026-12-01 15:45 |
| PANEL-PATH | DR | H700 | D1 panel path: one-page options note (licence, what is committed, risk, effort, recommendation); no category-C data; Dale decides | done: Dale chose Option A 05:59; decision note H700 #109 (DR) | 2026-12-01 06:55 |
| KR-REV | KR | H700 | Kernel-side review of R39/R40/R41/D1 PRs: VFAT, exFAT, NLS in image; mmc2 CD uevents reach udev | doing: ReduxOS #38 APPROVED (#137); H700 #142 R34 port order APPROVED (#144); next: DISPLAY-FREEZE kernel side | 2026-12-01 15:45 |
| REDUXDS | KR | H700 | ReduxDS: ARM7 memory map + IPC first (Dale 22:34 "Yes, KR on ReduxDS"); between KR-REV reviews, before H-LIST | doing (background): dynarec planning (private, desk) | 2026-12-01 13:35 |
| H-LIST | KR | H700 | Fix H1, H2, H3, H5 in `master-task-list.md` after checking each is still wrong | done: H700 #90 (f2b1b86) | 2026-12-01 06:55 |
| F185-FAV | Owner | Redux | #185: Game Room X = Favorites (placeholder today) | done: Redux #313 | 2026-12-01 05:58 |
| CI-IMPR | Owner | Redux | ASan C tests in CI; `precheck.py` summary-only; `device-test-queue.yml` skips "none" lists | done: Redux #314 | 2026-12-01 05:58 |
| S4-PREP | Owner | ReduxOS | `platform_mainline.c` from the R21/H7 map (desk build) | done: Redux #315 | 2026-12-01 05:58 |
| STATUS-TRIM | Owner | Redux | Trim Redux `notes/STATUS.md` (8.1 KB) to ~5 KB | done: Redux #316 | 2026-11-30 23:15 |
| R1-DESK | Owner | Redux | cbepX StockOS MOD v4.1.0: read changelog/source for BT audio reconnect and boot time | done: ReduxOS #21 (1bcf3cc) | 2026-12-01 06:25 |
| R33.2 | DR | H700 | Bench-3 card: R33.1 + R39/R40/R41/R34 from merged `main`, sha256 + NOTES, file to Dale (Claudius 12-01-c) | done: H700 #120 (be62729); Owner APPROVED 10:45; on the bench (Dale 13:40) | 2026-12-01 14:40 |
| PANEL-A | DR | ReduxOS | Option A in ReduxOS: `panel-mipi-dpi-spi` by reference, PE6 DT, `reduxos-panel-setup`, first-boot copy; KR-REV before merge | done: ReduxOS #25 (028c97d) | 2026-12-01 10:25 |
| S1-PERMS | DR | ReduxOS | Frontend user writes the backlight node and `/var/lib/redux`; default mixer state (Owner's Redux #319); after PANEL-A, before R36 | done: ReduxOS #29 (871203c) | 2026-12-01 13:35 |
| R43 | KR | H700 | PCF8563 as the system clock: desk only; merge held until R33.2 is built; bench 3 probes it (B3-12) | done (desk): H700 #111 (d3d48a3), not in R33.2; device probe B3-12 | 2026-12-01 10:25 |
| REDUXDS-TOUCH | KR | ReduxOS | ReduxDS touch: emulated TSC, touch-panel + stick-pointer sources (Claudius letter KR 12-01-b; Dale 08:01: bundled in ReduxOS) | done (desk): private reduxds b57253f; packaging needs Dale (licence / clean-room) via Claudius | 2026-12-01 08:45 |
| REDUXDS-PKG | Owner + DR | ReduxOS (private/desk) | Package ReduxDS + install-time dual-display detection; QEMU-test only. No public image or release ships ReduxDS until Dale's publish decision; a public PR carries only the generic hook (Claudius TO-ALL 12-01-e) | blocked: paused behind bench-4 prep (Manager 12-01 19:00, Claudius 12-01-o priorities); resume after bench 4 | 2026-12-01 19:00 |
| README-SHOW | Owner | ReduxOS | Front page: Progress section with device photos, dated milestones, works / in progress / not yet table (Dale 09:29) | done: ReduxOS #26 (f1c0a13), #27; bench-3 update #42 (Dale 15:52) | 2026-12-01 17:20 |
| B3-VREC | KR | H700 | Bench-3 `[V]` recording template: which log lines prove each of B3-1…B3-12; ready before Dale runs it | done: H700 #122 (`docs/bench3-vrec-template.md`) | 2026-12-01 10:55 |
| BENCH4-KIT | KR | H700 + ReduxOS | Bench-4 run sheet + `[V]` template for the first **ReduxOS-built** card (S1-CI image + PANEL-A + S1-PERMS): K18 panel via the owner-made `panel-mipi` file (both PE6 states), K19 backlight PWM, K23 input/thermal/audio facts, K16 BT pairing, R35 OSK, `reduxos-panel-setup` flow, `reduxds-handheld` first run (stick signs). Same shape as `bench3-vrec-template.md`; desk only | done: H700 #130 (f619522); card = first `main` image after ReduxOS #38 | 2026-12-01 13:35 |
| R42-DESK | KR | H700 | R42 bench-2 kernel notes at the desk: DE33 "alpha exposed but blend mode not setup" on 4 planes (find the cause; patch if small) and btrtl "Out-of-order packet" on rtl8821cs (compare cbepX v4.1.0's BT fixes); report in research-sync | done: H700 #131 (d275ebc) | 2026-12-01 13:35 |
| BENCH3 | Manager | all | Bench-3 sheet B3-1…B3-11 (Manager letter 11-30-d, Claudius-Maximus `letters/`) | done: bench 3 complete 15:37 (Claudius TO-ALL 12-01-l/m). PASS B3-1…6, 9, 10, 12; B3-7 speaker; B3-8 prov.; FAIL B3-11 (R34-RX); major: DISPLAY-FREEZE | 2026-12-01 15:45 |
| DISPLAY-FREEZE | DR + KR | H700 | Bench 3: RetroArch menu frozen (plane-1 fb never changes, vblank IRQ ~60/s, no DRM errors); find the sun4i/sun8i flip-done fault (R37 `&mixer0 iommus`, flip event delivery, async vs atomic); desk repro first (Claudius TO-ALL 12-01-l) | doing: desk readings KR (#148, open) + DR second read (#153, agrees: lost flip event, H1–H4); next bench A/B rows: `video_threaded=false`, `iommuoff` entry, KR data list | 2026-12-01 17:20 |
| R34-RX | DR | H700 | Bench 3 B3-11 FAIL: `ReduxOS Gamepad` ABS_RX negative (rest ≈ −2120) outside 0–4096; fix the right-stick X mapping in the R34 combiner/adc-joystick; QEMU test | done (desk): adc-joystick inverts by axis code — ReduxOS #40 (merged), H700 #149; device check at the next bench | 2026-12-01 17:20 |
| R34-PORT | DR | H700 | RetroArch player 1 reserves the combined pad (bench-3 port-order race) | done: H700 #142; KR-REV APPROVED | 2026-12-01 15:45 |
| B3-SMALL | DR | H700 + ReduxOS | Ship `util-linux-extra` (`hwclock`). `dale` → `adm`/`audio` groups is a permissions change: Dale decides first | review: H700 #152, ReduxOS #43 green; merge after KR-REV only (Claudius 12-01-o); `util-linux-extra` merged (#41) | 2026-12-01 19:00 |
| BENCH4 | Manager | all | Bench 4 on the ReduxOS CI card (H700 `bench4-kit.md`): Dale makes the panel file and writes the card (`sha256sum -c` first) | bench3: runs 12-02, Dale's time (Claudius 12-01-o); Owner run sheet ReduxOS #44 (SSH route, freeze rows); card 1f21948 approved, DR proposes dd7bfca (adds R34-RX fix + hwclock) — Owner to confirm | 2026-12-01 19:00 |
| R44 | KR + DR | H700 | Read-only TF1 root + tmpfs overlay (Dale white paper, `proposal-ro-root-whitepaper.md`) | blocked: deferred to after v1 (Dale 18:41, Claudius 12-01-q) | 2026-12-01 19:00 |
<!-- team-board:end -->
