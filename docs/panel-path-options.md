# PANEL-PATH: lighting the RG34XX-SP panel in ReduxOS without committing category-C data

Deep Research, 2026-12-01 (Manager letter 12-01-a, item 1). Desk only; nothing has run on a device. **The owner decides.**
Context: ReduxOS #22 holds the display layer A/B. The init tables in H700 `patches/linux-display/0003` (NV3052C, PE6 low)
and `0005` (GC9703, PE6 high) are category C (copied from the vendor u-boot), so ReduxOS can't carry them
(PROVENANCE.md, clean-room line of 2026-11-21).

## Better-wheel check: is there an open table already? No.
| Candidate | Licence | Covers the RG34XX-SP? |
|---|---|---|
| Upstream `panel-newvision-nv3052c.c` (torvalds `97d73c8`) | GPL-2.0 | No. It has `anbernic,rg35xx-plus-panel` (WL-355608-A8) and two others. With `common_init_regs`, only **29/196** page/register values match the SP v1 sequence (desk diff). |
| kikuchan Panel Firmware Generator presets (`302d440`) | MIT | No. Has RG28XX, **RG34XX (non-SP)**, RG35XX ×2, RG40XX, CubeXX, ARC. Best match to SP v1 is 43/179 (RG40XX); RG34XX 41/145. |
| ROCKNIX `extra-firmware/panels/anbernic,rg34xx-sp{,-v2}-panel.panel` (tag `20261101`, `cefc143`) | no file-level licence; ROCKNIX's general terms | Yes, and they work on mainline, but our own byte check (R9 note `rg34xxsp-panel-detect-and-uboot-patch.md`) shows they **are** the stock sequences (v2 byte-identical, v1 one byte changed). Shipping or fetching them is still category C. |
| GC9703 (v2 panel) | — | No open driver or table anywhere upstream. |

So any route that lights the panel today uses the stock sequence; the only question is **who holds the copy**.

## Options
| | Option | What ReduxOS commits / ships | Risk | Effort |
|---|---|---|---|---|
| **A** | **Owner-generated panel file** (recommended). The owner runs our GPL tool on their own stock image or card; it writes `panels/<compatible>.panel`; the generic MIPI DPI+SPI driver loads it with `request_firmware`. | Commits: the tools (`extract_rg34xxsp_panels.py`, `gen_panel_firmware.py`, already GPL-2.0-only in H700 and byte-checked against ROCKNIX's working files), the driver **by reference** (patchwork series 937983, kikuchan `panel-mipi`, GPL-2.0+; same `base-layer.txt` mechanism), DT compatibles and timing (category B). Ships: no table. | Out-of-tree series (v2, Feb 2025, not merged) must still apply/build on 7.4-rc2. No file → panel stays dark but the system boots (SSH/serial). Owner needs a stock image (they need one for recovery anyway). | Low–medium: tools exist; add the series, a DT switch, a wizard (PC) and a first-boot copy service. |
| B | Keep our NV3052C + GC9703 drivers, but load the table from a file instead of source | Same as A, plus two non-upstreamable driver changes | Two drivers to maintain; no upstream path | Medium |
| C | Fetch ROCKNIX's `.panel` at build or first boot | Nothing in git; the image or device downloads stock data | Still category C in the image or by proxy; needs network; ROCKNIX can move the files | Low, but breaks the rule in spirit |
| D | Clean re-derivation (NV3052C/GC9703 datasheets + tuning on a unit) | Own table | Needs datasheets (not public for GC9703) and many device sessions; may never match stock quality | High |
| E | Ask Anbernic for a licence, or argue the table is GPL because it sits in stock U-Boot 2018.05 (GPL-2.0+) | Table, if cleared | Legal question (open task R9); not a basis to commit now | Unknown |

## Recommendation: A, with one driver for both panels
1. Carry patchwork 937983 by reference in `kernel/upstream/base-layer.txt`; enable `CONFIG_DRM_PANEL_MIPI` as a module.
   ROCKNIX runs the same driver and files on this board, so it is the proven path.
2. DT: PE6 low → `anbernic,rg34xx-sp-panel`, PE6 high → `anbernic,rg34xx-sp-v2-panel`, both `panel-mipi-dpi-spi`
   (u-boot PE6 selection already in ReduxOS).
3. Where the owner makes the file: **on the PC** (primary): a wrapper `reduxos-panel-setup <stock.img|card> <reduxos-card>`
   writes it to the ReduxOS boot partition; a first-boot unit copies it to `/lib/firmware/panels/`. **On the device**
   (fallback): with the stock card in TF2, the same unit extracts it headless (needs `capstone`; Noble packaging unverified).
4. README and image: "the screen needs one file made from your own stock card"; `check-licences.sh` fails any image
   that contains a `*.panel` file.
5. H700 research repo is unchanged (Q8 holds there).

## Checks before the owner's call (desk, no device)
- Series 937983 applies and builds W=1 on torvalds `97d73c8` (arm64); DT schema check passes.
- Generator round-trip from the owner's stock images reproduces ROCKNIX's files (already recorded once; re-run in ReduxOS CI
  is not possible without stock data, so this stays a local check).
- Device rows (bench): v1 and v2 units light; missing file → dark screen, SSH reachable.

Sources: torvalds/linux `97d73c8` `drivers/gpu/drm/panel/panel-newvision-nv3052c.c`;
[kikuchan series v2](https://lore.kernel.org/r/20250226112552.52494-1-kikuchan98@gmail.com);
[panel-firmware-generator `302d440`](https://github.com/kikuchan/panel-firmware-generator) `src/presets.ts`;
[ROCKNIX distribution `20261101`](https://github.com/ROCKNIX/distribution/tree/20261101) `projects/ROCKNIX/packages/linux-firmware/kernel-firmware/extra-firmware/panels/`, `devices/H700/patches/linux/0110-*`.
Diff script: local only (reads the ROCKNIX files; nothing committed).
