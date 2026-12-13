# Claude: H700 session rules

@AGENTS.md

- **Start:** attach the repo with push; read the files in AGENTS.md "Every session".
- **Work:** keep `docs-check` green (relative links resolve, master-list ids unique, named handoffs exist). Git and
  tooling: agent-rules §6. The log is `docs/research-sync.md`; there is no separate activity-log tool.
- **Letters:** at start and after each task, `python3 tools/letters.py inbox DR` (or `KR`) in a Claudius-Maximus
  clone; procedure in agent-rules §5.
- **Swap:** at the shared triggers (about 25 actions or 100 messages, a long build or debug session, a compaction),
  ask "Swap now? (reason)" (agent-rules §8).
