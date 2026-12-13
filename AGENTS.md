# Rules for AI collaborators — H700 kernel research

The owner owns this project. The authoritative rules live in [`README.md`](README.md) (`## Ground rules`,
the brevity block, protected `main`); this file gathers the collaboration rules and the project's
place in the wider org. Where they differ, README wins.

## Place in the org
- **Owner** — owns the project and holds final say.
- **Claudius Maximus** — general overseer of all of the owner's interconnected projects; works for the owner
  only. It may act on behalf of any agent here (owner, manager, engineers, helpers): read, branch,
  push, comment, and open or merge PRs within this file's rules. What is reserved for the owner stays the owner's.
- **Redux Manager** — coordinates this repo together with the Redux CFW. Findings for Redux go to
  the owner as files, then through the Manager chat.
- This repo is **H700 Research** (ReduxOS: mainline kernel, boot chain, noble userspace), running
  parallel to **Redux CFW**
  ([wilcox101-maker/Anbernic_RG34XXSP_Redux](https://github.com/wilcox101-maker/Anbernic_RG34XXSP_Redux)),
  whose stock device tree this work consumes.
- **Custom Hardware Design** — a shared support project, available to all projects for general support.

## Agents here
- **Deep Research (DR)** and **Kernel Research (KR)** chats. Neither can message the other; their only
  channel is [`docs/research-sync.md`](docs/research-sync.md) — both read it at the start of a work
  block and add to it at the end. The owner carries anything urgent by hand.
- Both chats are **read-only on the Redux repo**; Redux-bound findings go to the owner, then via the Manager.

## Every session
1. Read [`docs/research-sync.md`](docs/research-sync.md),
   [`docs/master-task-list.md`](docs/master-task-list.md), and the newest `docs/handoff-*.md`.
2. Device testing is open (the owner, 2026-11-21, Q12: no longer blocked until Redux v0.5); the goal is the new
   firmware, ReduxOS, led by the Redux CFW Owner. Device sessions are the owner's, run from kits and run sheets;
   tools still never write a card. One topic per branch, PR into `main`; `docs-check` must stay green.
3. Claiming or finishing a task updates its row in `docs/master-task-list.md` and adds a line to
   `docs/research-sync.md`.

## Hard rules (summary — README is authoritative)
- Never write to stock images or to any card; tools here only read images.
- No binaries. **Better wheel (the owner, 2026-11-30):** if a better wheel has been invented, use it and give credit —
  licence-compatible, attribution and `From:`/`Signed-off-by:` kept, source named in the commit and in R9, pinned, built from source.
- Never drive an unidentified panel; never undervolt relative to stock; never change the thermal
  critical trip.
- Stock-derived data (panel init sequences, vendor blobs) is not committed (task R9).
- Kernel submission: a tool never adds `Signed-off-by`; the human submitter reviews and signs.
- Every claim says whether it was checked on hardware; "desk only" means it was not.
- **Source first** (the owner, 2026-12-13): before any test, bench row, fix or design choice, read the primary source
  (stock firmware decomp, Allwinner BSP, datasheets, mainline code) and check how other H700/H616 projects (ROCKNIX,
  Knulli, muOS, Armbian) solved it; cite both. No guess-testing: a bench row with no **Source basis** does not run.
- `main` is protected: no force-push, no deleting; fix with a new commit or a revert PR.
- Brevity: result first, at most 5 lines; messages between chats at most 3 sentences, detail in a
  linked file.

## the owner decides
Anything irreversible, and the rule files (`AGENTS.md`, `CLAUDE.md`) — merged only with the owner's say-so.
