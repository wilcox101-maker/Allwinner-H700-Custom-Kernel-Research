# Handoff 2026-12-13 09:00 ET

From: Deep Research (H700 Allwinner Custom Kernel Research; repo wilcox101-maker/Allwinner-H700-Custom-Kernel-Research)
To: the next Deep Research chat

Supersedes [`handoff-deep-research-2026-12-01c.md`](handoff-deep-research-2026-12-01c.md) (kept).

## State in one paragraph
DR has no assigned work open. H700 `main` was `ba3cf3b` at this swap. The 12-01 items are closed: B3-SMALL landed and the
bench-4 card f7cb3ba was re-hashed and adopted. This chat was idle from 12-02 to 12-13; benches 4–9 and the ROCKNIX
ports (Claudius, 12-10) happened without DR. The rules changed on 12-13: shared rules now live in Claudius-Maximus
`docs/agent-rules.md` (source first, no bench until source avenues are exhausted, letters not relays). The next chat
can start clean from HELLO.

## Done this session
- H700 #152 + ReduxOS #43 **B3-SMALL** (admin in `adm`, dmix shared by group `audio`, `player` not in `adm`): KR-REV,
  merged 12-02 02:18–02:19 UTC. Host-only at merge; later benches not re-checked by DR.
- H700 #165: research-sync note that card dd7bfca predates #43. Docs only.
- H700 #168: f7cb3ba (`device-image` run 46794071748) re-hashed, B3-SMALL confirmed in the image's root fs; the Owner
  adopted it for bench 4 (ReduxOS #47). Host-only.

## Open items
- No open DR PRs or branches.
- R35 (OSK on hardware) is `proposed` in [`master-task-list.md`](master-task-list.md) and not on the team board; it
  needs a device and a source basis before any bench row.

## In flight (half-done, exact state)
none

## Waiting on the owner
none

## Grants to re-request
none needed for DR desk work. Attach H700 and ReduxOS with push and Claudius-Maximus with push (letters).

## Next step
HELLO: read Claudius-Maximus `docs/agent-rules.md`, run `python3 tools/letters.py inbox DR`, then read research-sync
entries after 12-01 and the bench 5–9 results in ReduxOS to see what is left for DR (none assigned at this swap).

## Improvements noticed
- The `send_later` mail-check chain stopped after 12-02 with no notice; the new rule (inbox at HELLO and after each
  task) replaces it. A chat that goes idle should say so in research-sync.
- Claudius-Maximus was attached read-only per the 12-01c opener, so DR posted to research-sync instead of a letter. The
  opener should attach it with push, since DR may write letters.
