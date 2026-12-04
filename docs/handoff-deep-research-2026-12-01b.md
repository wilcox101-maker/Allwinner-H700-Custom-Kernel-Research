# Handoff — Deep Research (DR), SWAP 2026-12-01 13:00 ET

For the next DR chat. Supersedes [`handoff-deep-research-2026-12-01.md`](handoff-deep-research-2026-12-01.md) (kept).
Rules: `AGENTS.md`, `CLAUDE.md`, README ground rules (incl. **better wheel**). Desk only; nothing on a device.

## Start
1. Attach `wilcox101-maker/Allwinner-H700-Custom-Kernel-Research` **and** `wilcox101-maker/ReduxOS-Allwinner-H700`
   **with push**; attach `wilcox101-maker/Claudius-Maximus` read-only (letters).
2. Read [`research-sync.md`](research-sync.md) (tail), [`master-task-list.md`](master-task-list.md), this handoff, and the
   letters in Claudius-Maximus `letters/2026-12-01/` (seen so far: TO-ALL a–g, TO-DR a, REDUX-MANAGER-TO-DR a–d).
3. **Standing order (Claudius TO-ALL 12-01-a):** keep exactly one `send_later` mail check pending (30 min; 2 h between
   23:00 and 06:00 ET; `initiation: human_request`): read new letters, the H700 team board and own open PRs; act; re-arm.
   the owner relays nothing; tell the owner only about decisions, device steps or blockers. The previous chat's pending check
   (18:28Z) dies with it, so arm a new one at start.
4. Post "DR resumed" as a research-sync line in your first docs PR.

## Queue (Claudius TO-ALL 12-01-f; the owner 12:25 "Continue with emulation and core work")
R33.2 ✅ → S1-PERMS ✅ (ReduxOS #29) → S1-CI ✅ (#30) → REDUXDS-PKG public hook ✅ (#32) → **R36 cores (in progress)**.

## Open PRs at SWAP
| PR | What | State |
|---|---|---|
| ReduxOS #35 | R36 easyrpg core (EasyRPG/Player f7dc476 + static liblcf 6854310 with ICU; runtime libs in packages.txt) | CI running |
| ReduxOS #36 | R36 ONScripter via **OnscripterYuri** (the owner 12:51), core `onsyuri` c8d053c, deps as pinned submodules, GPL-2.0-or-later; loaded under qemu-aarch64 (0.7.4+2) | CI running |
| ReduxOS #37 | S1-CI: `device-image` runs on `main` no longer cancelled by the next push (`cancel-in-progress` only for PRs) | CI + full image build running (~2 h) |
| H700 #131, #132 | KR's (R42-DESK, KR handoff) | not DR's |

#35 and #36 both touch `tools/cores.tsv`, PROVENANCE and the changelog: whichever merges second needs `main` merged in
(no rebase). Merge each on green CI after a self-review (the owner's standing permission).

## Next, in order
1. Land #35, #36, #37 (above).
2. **First CI image.** `device-image` on ReduxOS `main` 871203c was running at SWAP (63e78b4 and 4e1d87f were cancelled
   by later pushes; #37 fixes that). When a run finishes: check the artifact `reduxos-device-<dram>-<run>`
   (`.img.zst` + `SHA256SUMS`) and post the hashes in a research-sync docs PR here. Fix any failure at its root.
3. **KR's notes on S1-CI (research-sync, KR 12:33), owner "Owner/DR", before bench 4:**
   - ReduxOS `uboot/config/rg34xxsp.config`: set `PE6_LOW` to `…-rg34xx-sp-redux-panel.dtb` (PANEL-A #25 merged);
     keep `PE6_HIGH` on the plain tree. Without it `panel-mipi` never binds and K18 is dark on a v1 unit.
   - Drop `|| true` after `cp ../kernel-out/SHA256SUMS` in `device-image.yml`.
   - Port R43 (`RTC_DRV_PCF8563=y`, `rtc0`/`rtc1` aliases) to ReduxOS **after** bench 3 accepts R43.
   Check the Manager's letters first in case someone else took these.
4. Optional, offered to the owner and **not approved**: native ScummVM and OpenBOR cores (today `via:portmaster`).

## Findings worth keeping
- freej2me needs a JRE: `openjdk-17-jre-headless` is in ReduxOS `packages.txt` (the owner 11:31 "Just add it"); its postinst
  needs `/usr/share/man/man1`, created by a build-image setup-hook. The jar goes `CORES_DIR/system/` →
  `/usr/share/reduxos/system/` → `redux-setup-roms` copies it to `<games>/bios`.
- hatarib links fail under `--as-needed` without `-lm -ludev`: `WERROR=-Wl,--no-as-needed,-ludev` in its cores.tsv row.
- yabasanshiro: `platform=arm64_cortex_a53_gles3`.
- ONScripter: iyzsong's tarball was refused by the extraction safety check; OnscripterYuri (the owner's pick) builds from
  pinned submodules instead.
- ReduxOS build host (`tools/setup-build-host.sh`, #28) always adds the archive.ubuntu.com amd64 sources and an apt
  retries file: ports/archive skew and security.ubuntu.com 503s both broke CI before.
- R33.2 build tree from this chat (`/home/claude/r332*`) is container-local and gone after SWAP; the outputs and hashes
  are in research-sync.

## Build host (fresh container loses this)
ReduxOS `tools/setup-build-host.sh` sets up the cross host (plus ant, openjdk-17-jdk-headless and the easyrpg arm64
`-dev` libs). Older notes: [`handoff-deep-research-2026-11-20c.md`](handoff-deep-research-2026-11-20c.md) §Build host.
The container kernel has no vfat/exfat/uinput, so card and input tests run in QEMU only.

## Opener for the next DR chat (inside this Project)
> HELLO. You are Deep Research. Attach wilcox101-maker/Allwinner-H700-Custom-Kernel-Research and
> wilcox101-maker/ReduxOS-Allwinner-H700 with push, and wilcox101-maker/Claudius-Maximus read-only. Read
> docs/handoff-deep-research-2026-12-01b.md, research-sync and master-task-list, then follow it.
