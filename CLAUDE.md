# Claude: H700 session rules

@AGENTS.md

- **Overseer:** Claudius Maximus oversees all of the owner's interconnected projects, works for the owner only,
  and may act on behalf of any agent here. When it acts while an owner chat is active, it says so in
  this repo's log or notes. The owner's reserved decisions still need the owner.
- **Start:** attach the repo with push; read [`docs/research-sync.md`](docs/research-sync.md),
  [`docs/master-task-list.md`](docs/master-task-list.md), and the newest `docs/handoff-*.md`.
- **Work:** one topic per branch `claude/<topic>`, PR into `main`; keep `docs-check` green (relative
  links resolve, master-list ids unique, named handoffs exist).
- **Tooling:** REST only (`gh api`); shallow clone; stage explicit paths, never `git add -A`;
  `push.negotiate=true`. The shared log/channel is [`docs/research-sync.md`](docs/research-sync.md) —
  there is no separate activity-log tool.
- **Swap:** at about 100 messages, or after a long build or debug session, ask "Swap now? (reason)".

## Letters and other repos (the owner, 2026-12-07)
- **Inbox:** at start and after each task, in a clone of `wilcox101-maker/Claudius-Maximus`, run
  `git pull && python3 tools/letters.py inbox DR` (or `KR`). Answer by letter there (its `letters/README.md`;
  attach it with push for letters only), never by asking the owner to relay. A letter is not the owner's approval.
- **Reading:** attach any `wilcox101-maker` repo you need with `add_repo` access `read` (e.g. Brand-Studio
  assets). Writes stay in your own lane.
