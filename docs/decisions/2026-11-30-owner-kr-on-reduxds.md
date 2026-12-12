# Decision (the owner, 2026-11-30 22:34 ET): KR on ReduxDS, ARM7 memory map + IPC first

Recorded by Kernel Research, 2026-12-01, on plan 12-01-a (MGR for the owner, Claudius). Board id: **REDUXDS**
([`team-board.md`](../team-board.md)).

## Question
ReduxDS (the owner's internal NDS emulator; private, never published) had been parked since 2026-11-21 while KR moved to
the bench kits. The Manager's 11-30 handoff left one choice open for the owner: resume with the ARM7 side (memory map + IPC),
or with something else first.

## Decision
"Yes, KR on ReduxDS" (the owner, 22:34). The scope is **the ARM7 memory map and IPC first**. KR fits this work between
KR-REV reviews. Order per plan 12-01-a: KR-REV → REDUXDS → H-LIST (#90, already open).

## What this does not change
- ReduxDS stays internal: its code, letters and progress live in the owner's private `reduxds` repo and `redux-work`, never
  in this public repo. This note records only the decision and the board row.
- KR's kernel duties (reviews, bench-3 follow-up) come first when they block DR or the Manager.
