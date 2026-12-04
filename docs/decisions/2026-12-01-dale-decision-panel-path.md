# Decision (the owner, 2026-12-01 05:59 ET): PANEL-PATH, Option A

Relayed by the Redux Manager (`FROM-REDUX-MANAGER-TO-CLAUDIUS-2026-12-01-b.md`, Claudius-Maximus `letters/`).
Recorded by Deep Research, 2026-12-01. Board: **PANEL-PATH** (this decision), then **PANEL-A** (the work).

## Question
How ReduxOS lights the RG34XX-SP panel without committing category-C data (init tables copied from the vendor
firmware). Options and evidence: [`../panel-path-options.md`](../panel-path-options.md) (#105).

## Decision
The owner: **"Option A"**: each owner generates the panel file from their own stock image; ReduxOS ships no table.

## What this means for PANEL-A (ReduxOS)
- Commit only: the GPL generator tools (`extract_rg34xxsp_panels.py`, `gen_panel_firmware.py`), the generic
  MIPI DPI+SPI panel driver **by reference** (patchwork series 937983, kikuchan `panel-mipi`, GPL-2.0+), the DT
  compatibles and timing (category B), a PC wrapper and a first-boot copy service.
- No `*.panel` file in the repo or the image; `check-licences.sh` fails an image that holds one.
- Missing file → dark panel, system still boots (serial/SSH).
- KR-REV before merge. Desk first; the device rows go to a bench.

## Unchanged
- This H700 research repo keeps patches 0003 (NV3052C) and 0005 (GC9703) under decision Q8; R33.2 uses them.
