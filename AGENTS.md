# Rules for AI collaborators — H700 kernel research

The owner owns this project. The authoritative rules live in [`README.md`](README.md) (`## Ground rules`,
protected `main`); this file summarises them and places the repo in the org. Where they differ, README wins. Rules
shared by every project (order of work, evidence, reserved decisions, letters, git, sessions, lessons learned):
Claudius-Maximus `docs/agent-rules.md`, read at the start of a work block.

## Place in the org
- **Owner** — final say. **Claudius Maximus** — overseer; may act for any agent here within this file's rules.
- **Redux Manager** coordinates this repo with Redux CFW
  ([Anbernic_RG34XXSP_Redux](https://github.com/wilcox101-maker/Anbernic_RG34XXSP_Redux), whose stock device tree
  this work consumes) and **ReduxOS** ([ReduxOS-Allwinner-H700](https://github.com/wilcox101-maker/ReduxOS-Allwinner-H700),
  the new firmware this research feeds, led by the Redux CFW Owner). Shared support: Custom Hardware Design.

## Agents here
- **Deep Research (DR)** and **Kernel Research (KR)** chats. [`docs/research-sync.md`](docs/research-sync.md) is
  their shared log: read it at the start of a work block, add to it at the end. Messages between agents (each
  other, the Redux Owner, the Manager) go by letter, never through the owner (2026-12-07).
- Both chats are **read-only on the Redux and ReduxOS repos**; findings for them go by letter or PR to their owner.

## Every session
1. Read `docs/research-sync.md` (recent entries), [`docs/master-task-list.md`](docs/master-task-list.md), and the
   newest `docs/handoff-*.md`.
2. Device sessions are the owner's, run from kits and run sheets; tools never write a card. No bench is planned until
   the source avenues are exhausted and reported (the owner, 2026-12-13).
3. Claiming or finishing a task updates its row in `docs/master-task-list.md` and adds a line to
   `docs/research-sync.md`. One topic per branch, PR into `main`; `docs-check` stays green.

## Hard rules (summary — README is authoritative)
- Never write to stock images or to any card; tools here only read images.
- No binaries. Stock-derived data (panel init sequences, vendor blobs) is not committed (task R9; Q8 exception in
  README).
- **Source first** (the owner, 2026-12-13): before any test, bench row, fix or design choice, read the primary source
  (stock firmware decomp, Allwinner BSP, datasheets, mainline code) and check how other H700/H616 projects (ROCKNIX,
  Knulli, muOS, Armbian) solved it; cite both. A bench row with no **Source basis** does not run.
- **Better wheel** (the owner, 2026-11-30): reuse proven work with credit, under README's conditions (licence,
  `From:`/`Signed-off-by:` kept, source in the commit and R9, pinned, built from source).
- Never drive an unidentified panel; never undervolt relative to stock; never change the thermal critical trip.
- Kernel submission: a tool never adds `Signed-off-by`; the human submitter reviews and signs.
- Every claim says whether it was checked on hardware; "desk only" means it was not.
- `main` is protected: no force-push, no deleting; fix with a new commit or a revert PR.

## The owner decides
Anything irreversible, and the rule files (`AGENTS.md`, `CLAUDE.md`) — merged only with the owner's say-so.
