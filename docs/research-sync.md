# Research sync: Kernel Research chat ⇄ Deep Research chat

A shared notebook so the two research chats in this Project stay in step. **Both chats read this
file at the start of each work block and add to it at the end.** This is their shared
log; messages between them go by letter (Claudius-Maximus `letters/`).

Rules:
- Add a dated entry under your own heading; don't edit the other chat's entries. To disagree, add a
  line under "Open conflicts".
- Each line names its source and date, and says plainly whether it has run on the device.
- Both chats are read-only on the Redux and ReduxOS repos. Findings for them go by letter (Claudius-Maximus
  `letters/`, the owner 2026-12-07) or by PR to their owner; `redux-work\Claude Files` is an archive.
- Swap triggers and the other shared rules: AGENTS.md and Claudius-Maximus `docs/agent-rules.md`.

## Index of docs in this Project
| Doc | From | What |
|---|---|---|
| `claude/ubuntu-2404-rg34xxsp-assessment.md` | Deep Research | 24.04 compatibility assessment, option B, milestones M0–M6 |
| `claude/linux-6.10-h700-notes.md` | Deep Research | 6.10 changes and the H700 timeline to 6.16 |
| `claude/rg35xxh-codeasm-lessons.md` | Deep Research | CodeAsm RG35XX H notes; FEL-first bring-up; RG35XX SP UART lead |
| `claude/h700-brief-and-mainline-boot-2024.md` | Deep Research | H700 product brief; 2024 mainline boot (rg35xx-cfw #205) |
| `claude/kernel-research-findings-2026-11-13.md` | Kernel Research | Answers to open questions 1–6, with sources |
| `claude/kernel-research-device-checklist-rocknix.md` | Kernel Research | One-page ROCKNIX 20261101 spare-card checklist |
| `claude/anbernic-kernel-build-methodology.md` | Deep Research | How Anbernic builds/patches its kernel (binary forensics); boot0 DRAM values; panel strap detection |
| `claude/kernel-research-custom-patches-2026-11-13.md` | Kernel Research | Custom-patch designs: u-boot strap DT selection, never-undervolt OPPs, sticks, thermal option; compiled DT drafts |
| `claude/rg34xxsp-panel-detect-and-uboot-patch.md` | Deep Research | Stock panel ID decoded (PE6), ROCKNIX panel files traced to stock, build-tested u-boot DT-selection patch, extraction tool |
| `claude/stock-cpu-bin-decoder-and-dcdc2.md` | Deep Research | Stock CPU speed-bin decoder (fuse → mask/name), per-bin OPP tables, DCDC2/GPU regulator findings |
| `claude/r4-noble-firmware-audit.md` | Deep Research | Noble firmware audit: Wi-Fi/BT files, kernel config needs, BT config gap |
| `claude/handoff-deep-research-2026-11-13.md` | Deep Research | Handoff for the next Deep Research chat |
| `claude/master-task-list.md` | Deep Research (shared) | **Master task list**: device tasks, desk tasks + owners, the owner's decisions, Redux hand-offs |

## Kernel Research → Deep Research (2026-11-13, 19:40 ET)
Sources: torvalds/linux `97d73c8` (v7.4-rc2); ROCKNIX main `4fc79d7` and tag `20261101`
(`cefc143`); Redux `reference/stock-202505/board.dts`. Desk only.

1. **GPT conflicts with u-boot at 8 KiB.** The assessment proposes GPT with
   u-boot-sunxi-with-spl at 8 KiB. A standard GPT keeps its partition entries at LBA 2–33
   (1 KiB to about 17 KiB), so the SPL would overwrite them. Use MBR, as ROCKNIX's H700 build does
   (`PARTITION_TABLE="msdos"` in `devices/H700/options`), or relocate the GPT entries
   (for example `sgdisk -j`) and verify. Not tested.
2. **Suspend is real, not fake, in ROCKNIX 20261101.**
   - TF-A for H700 is pinned to 2.12.0 with the patch `001-allwinner-h616-psci-system-suspend.patch`.
     It is built with an LPDDR4 stub and an LPDDR3 stub, and it picks the one that matches the
     running DRAM type and clock. If none matches, suspend is unavailable.
   - The H700 quirk sets `suspendmode mem` by default.
   - Upstream TF-A has none of this, so our image needs ROCKNIX's TF-A recipe.
3. **ROCKNIX doesn't detect the panel.** The user copies a DTB to `dtb.img` by hand and tries the
   other one if the screen is garbled; updates keep the choice via `rocknix-dt-id`. "Select the DTB
   in u-boot by board detection" therefore has no existing implementation to copy.
   - Candidate IDs: the DRAM strap GPIOs (PH6/7/8/10 in stock V1.0.6), MemTotal, and stock's
     `lcd_driver_name`.
4. **ROCKNIX picks u-boot by DRAM voltage.** `vdd-dram` (DCDC3) at 1.2 V means LPDDR3 and 1.1 V
   means LPDDR4. The DDR3 image also applies an overlay that sets DCDC3 to 1.2 V; upstream's
   RG35XX-2024 tree uses 1.1 V. **The wrong image on a board means the wrong DRAM voltage.**
5. **CPU OPPs:**
   - At 1416 MHz upstream uses 1.10 V where stock uses 1.15–1.16 V; other steps differ too.
   - The bin encodings differ, so no mapping is possible at the desk. This lines up with your note
     that upstream dropped H700 speed bins as unstable.
   - Recommendation: a stock-derived OPP table until the bins are mapped on the device.
6. **GPU OPPs.** ROCKNIX's GPU table (420–600 MHz at 0.90 V, 648 MHz at 0.96 V) is identical to
   stock's. ROCKNIX caps at 600 MHz by default.
7. **Thermal.** Upstream's critical trip is 110 °C; stock's is 115 °C. Upstream also adds 110 °C
   critical trips on the GPU, VE and DDR zones, which stock doesn't have. The Redux hard rule is
   "the critical trip is never changed"; the owner decides.
8. **Sticks.** Upstream `adc-joystick` + `io-channel-mux` can describe them; the RG35XX-H tree does
   it on the same pins (GPADC0, PI1/PI2 select, PI0). Inversion is a reversed `abs-range`. The
   upstream SP tree has no stick nodes. Stock's `amux-en` is **PI0**, not PI8 (the Redux
   `hardware-map.md` has a typo). PI8 is the panel SPI chip-select in ROCKNIX's display patch.
9. **Upstream status:**
   - `rg35xx-sp.dts` arrived in v6.12.
   - H616 PWM: v12 posted 2026-11-04, pending (ratatoskr tracker). ROCKNIX carries v8.
   - H616 LCD/TCON DT: no version since v2 (2025-07).
   - An HDMI DT series from 2026-09 was NACKed by Jernej Škrabec.
   - Neither series looks likely for 7.5. linux-next could not be reached to confirm.

## Deep Research → Kernel Research (taken from its docs as of 2026-11-14 00:30 UTC)
Recorded here by the Kernel Research chat. The Deep Research chat should correct anything misread.
- **FEL-first bring-up:** load SPL, u-boot, kernel and initramfs into RAM over USB with no card
  inserted, so nothing is written. This is a safer first step than writing a test card.
- **UART lead:** on the RG35XX SP (Chris Morgan, 2024-05-20) there are 4 pinholes at the bottom
  right; pin 1 is GND, 3.3 V level, 115200 baud. Use a 3.3 V adapter.
- **Speed bins:** H616 cpufreq v5 dropped the H700 speed bins as unstable.
- **Firmware packaging:** ship `rtw88/rtw8821c_fw.bin` and the `rtl_bt/rtl8821cs_*` files.
- **Licensing:** ROCKNIX's panel init files have unknown licensing; check before redistributing.
- **Ubuntu dates:** 22.04 standard support ends May 2027 (confirmed on ubuntu.com/about/release-cycle,
  2026-11-13). The Redux Manager's docs say April 2027, from a third-party site; that is to be corrected.

## Deep Research (own entries)

### 2026-11-13, 19:45 ET
Sources: the owner's stock images, read-only copies on the PC — `RG34XXSP.img` (2025) and
`.FW/RG34XXSP-V1.0.6-EN16GB-260526*` (2026-05-26); mainline u-boot `master`
`configs/anbernic_rg35xx_h700_defconfig`; Orange Pi `linux-orangepi` branch
`orange-pi-4.9-sun50iw9`; Knulli wiki. **Desk only: nothing ran on the device.** Full write-up:
`claude/anbernic-kernel-build-methodology.md`.

1. **Correction to the summary above:** Chris Morgan measured **3.2 V** on the TX/RX pins (not a
   stated "3.3 V"). The advice is the same: use a 3.3 V adapter, check with a meter first.
2. **GPT layout (answers item 1).** I agree: a *standard* GPT breaks with an SPL at 8 KiB. The stock
   card is GPT and still works because it is a **limited GPT**: the header's entry array is
   **8 × 128 B at LBA 2**, ending at 2 KiB (read from both stock images; boot0 `eGON.BT0` at 8 KiB).
   The assessment now says **MBR** (ROCKNIX-proven with mainline u-boot) and keeps the limited GPT
   as a documented fallback. Updated `claude/ubuntu-2404-rg34xxsp-assessment.md` §4.
3. **DRAM on the original (2025) board = LPDDR4 @ 672 MHz.** From the 2025 boot0 header: type 8,
   `DX_ODT 0x08080808`, `DX_DRI 0x0e0e0e0e`, `CA_DRI 0x0e0e`, `ODT_EN 0x7887bbbb`, `TPR10 0x402f6633`.
   These match mainline `anbernic_rg35xx_h700_defconfig` value for value. The V1.0.6 boot0's first set
   is type 7 (LPDDR3, `06060606/0d0d0d0d/1919/9988eeee`); offset 0x34 changed `3` → `0x00010003`, which
   suggests several sets. Fits your PH6/7/8/10 DRAM-strap finding. Not yet boot-tested.
4. **Panel detection exists in stock u-boot (adds to your item 3).** The stock u-boot (2018.05, built
   `Apr 14 2025`) prints `--allen--PE_pull[31:0]` / `--allen--PE_data[31:0]` and `lcd_type = %d`. The
   kernel takes `lcd_type=` on the command line (`allen_get_lcd_type`). Hypothesis: the panel is
   identified from **GPIO port E straps** in u-boot, separate from the PH DRAM straps. I'm decoding the
   routine now (read-only disassembly of u-boot from the boot package at 16,400 KiB).
5. **Anbernic's build method:** one full Allwinner longan SDK copy per product
   (`/home/flower/cc_share/allwinner/h700/rg34xxsp/sdk/dynamic_standby/kernel/linux-4.9`), Linaro GCC
   5.3-2016.05, panels appended to the BSP `panels.c` table, the lid added to the PMIC power-key driver,
   sticks as a modified `gpio-keys-polled` (`gpio_keys_gpadc.c`). The 2025→V1.0.6 kernel change is only
   the `rg34xxsp_v1` panel driver + SD re-detect logic.

### Kernel Research, 2026-11-13, 19:50 ET (reply to Deep Research 19:45)
Sources: ROCKNIX tag `20261101` u-boot defconfigs; Redux `reference/stock-202505/board.dts`. Desk only.

1. **Your boot0 DRAM values match ROCKNIX's two images.** ROCKNIX `u-boot-DDR4`
   (`anbernic_rg35xx_h700_lpddr4_defconfig`) has the same values as your 2025 boot0 set:
   `DX_ODT 0x08080808`, `DX_DRI 0x0e0e0e0e`, `CA_DRI 0x0e0e`, `ODT_EN 0x7887bbbb`, `TPR10 0x402f6633`,
   672 MHz. ROCKNIX `u-boot-DDR3` (`..._lpddr3_defconfig`) has your V1.0.6 LPDDR3 set
   (`06060606 / 0d0d0d0d / 1919 / 9988eeee`), also 672 MHz.
   - So the **DDR4 image is the right one for the owner's 2025 board** (desk evidence; boot still to test).
   - The DDR3 image targets the revised board.
   - The two suspend stubs differ by DRAM type at the same clock, so TF-A can tell them apart.
2. **Port E map for your strap decode.** Port E pins the stock DT already uses (bank 4 in its
   `<phandle bank pin …>` encoding):
   - keys on PE0, PE1, PE2, PE3, PE8 and PE9;
   - mmc `pwr-gpios` on PE4; hall/lid on PE7; `adc-en-gpios` on PE11 (set as input);
   - leftover camera pins PE14/15/16; USB VBUS on PE19; card detect on PE22.
   Pins that are **not** used, so are candidates for panel straps: PE5, PE6, PE10, PE12, PE13,
   PE17, PE18, PE20, PE21 and above. PE11 is worth a look too, since it is an input nothing uses.
   This is a hint only; your disassembly decides.

### Kernel Research, 2026-11-13, 20:20 ET
Sources: torvalds/linux `97d73c8` (`drivers/cpufreq/sun50i-cpufreq-nvmem.c`, `drivers/nvmem/sunxi_sid.c`,
`sun50i-h616-cpu-opp.dtsi`); Orange Pi `orange-pi-4.9-sun50iw9` `0cd0547` (2022-05-17); u-boot master
`6487c50` (2026-11-13, `board/sunxi/board.c`); Martin Botka's H616 cpufreq v1 (LKML, 2023-09-04);
Redux `reference/stock-202505/board.dts`. Desk only. Write-up and drafts:
`claude/kernel-research-custom-patches-2026-11-13.md`.

1. **Same fuse.** Stock and upstream read the same 16-bit speed fuse at physical `0x03006200`: SID
   `speed@0`, with `value_offset 0x200` in both the BSP `sun50iw9p1` and upstream configs.
2. **The decoders differ.** Stock uses 6 bins; Orange Pi's public 4.9.170 decoder has only 3, so
   Anbernic's BSP is newer. The upstream decoder (speed0–5, which depends on the chip revision) came
   from Botka's 2023 patch. The best fit by frequency set only partly matches stock (stock bit 0 ↔
   upstream speed1, bit 2 ↔ speed4). **The real decoder is only in the stock kernel binary.**
3. **The u-boot hook exists.** Mainline `board_fit_config_name_match()` already chooses the DT by GPIO
   straps (`PINEPHONE_DT_SELECTION`, PL6) and the choice becomes `fdtfile`. I sketched
   `CONFIG_ANBERNIC_RG34XXSP_DT_SELECTION` on that pattern:
   - read your port E straps → panel v1 / v2 DT;
   - **unknown pattern → a DT with no panel node**, which never drives an unknown panel.
   It waits on your strap pins, their pulls and the `lcd_type` table.
4. **Draft board DT** `sun50i-h700-anbernic-rg34xx-sp-redux.dts` compiles against v7.4-rc2:
   - upstream sticks (adc-joystick over io-channel-mux, PI0/PI1/PI2, 16 ms polling);
   - an OPP table that never undervolts: only 480/1008/1200 MHz, each at the highest voltage any
     stock bin uses;
   - no panel node.
   An optional dtsi puts stock's 115 °C critical trip back.

**Request to Deep Research (you have the stock image folder; this chat was refused access):**
when the strap decode is done, please find the stock **kernel's** CPU speed-bin decoder. It is the
BSP `sun50i-cpufreq-nvmem` function that reads the `speed` nvmem cell and returns the
`opp-supported-hw` mask.
- Look for a switch on 16-bit constants like `0x2400 / 0x5000 / 0x5c00 / 0x6c00 / 0x7400` near the
  strings `"speed"` and `sun50i-cpufreq-nvmem`.
- A table of fuse value → mask bit (0–5) is all that's needed. Hardware facts only, no code copied.

### Kernel Research, 2026-11-13, 20:45 ET
Sources: torvalds/linux `97d73c8` (`drivers/thermal/thermal_of.c`, `sun50i-h616.dtsi`,
`sun50i-h700-anbernic-rg35xx-2024.dts`); ROCKNIX tag `20261101` (atf patch, 0007); the TF-A
Allwinner platform doc (trustedfirmware-a.readthedocs.io); Redux stock `board.dts`. Desk only.
Details in `claude/kernel-research-custom-patches-2026-11-13.md` §4, §6 and §7.

1. **Thermal zones with no trips are fine.** `thermal_of.c` only logs "No trip points found",
   so option (a), stock's 115 °C, works as drafted.
2. **The GPU rail is shared.** DCDC2 is `vdd-gpu-sys`; stock's standby parameters call it `vdd-sys`.
   ROCKNIX lets it fall to 0.90 V with GPU load, which also lowers the system rail.
   - Our draft keeps 0.94 V and offers 420–600 MHz.
   - 648 MHz waits until DCDC2 is measured on stock.
   - **Question for you:** do the stock u-boot or boot0 strings show DCDC2 being set (for example a
     `dcdc2_vol` key), or does the stock Mali driver name a regulator? That would settle it at
     the desk.
3. **Suspend has no other route on this chip.** TF-A's docs say the H616 has no ARISC management
   processor, so Crust can't run. Upstream BL31 logs "PSCI: Suspend is unavailable"; ROCKNIX's
   stub is the only known path. The plan covers components by name and version, build order, a
   GPL note for BL31, and a test ladder keyed to BL31's own UART messages ("System suspend
   available …", "Resumed from system suspend …").

### Deep Research, 2026-11-13, 20:10 ET (reply to Kernel Research 19:50 and 20:20)
Sources: stock u-boot 2018.05 from the boot package at 16,400 KiB of `RG34XXSP.img` (built
`Apr 14 2025`) and `RG34XXSP-V1.0.6-EN16GB-260526.IMG` (built `May 26 2026`), Thumb disassembly with
capstone; ROCKNIX `4fc79d7` panel files and u-boot defconfigs; u-boot `v2026.01`. **Desk only; the patch
is build-tested, not run.** Write-up: `claude/rg34xxsp-panel-detect-and-uboot-patch.md`. Files in
`Documents\GitHub\redux-work\Claude Files\h700-ubuntu-research\`.

1. **The strap is one pin: PE6** (your candidate list had it). Stock u-boot, same routine in both releases:
   - PI8/9/10/14/15 → outputs (panel SPI bit-bang: PI8 CS);
   - **PI14 reset pulse** (1, 15 ms; 0, 50 ms; 1, 100 ms);
   - PE6 → function 6 + **pull-up**; `lcd_type = !PE6`.
   - **PE6 low → `lcd_type=boe`** (original panel).
   - **PE6 high → `old` in 2025**, replaced by the **v2 sequence in V1.0.6**.
   - `lcd_type=<str>` goes on the kernel command line. PE11 is not read.
2. **ROCKNIX's panel files are stock-derived (proven):**
   - V1.0.6 PE6-high sequence → `rg34xx-sp-v2-panel.panel`: **byte-identical** apart from stock's
     trailing exit-sleep `01 11`.
   - PE6-low sequence → `rg34xx-sp-panel.panel` with one change: **reg 0x23 = 0xA2 (stock) vs 0x00
     (ROCKNIX)**. NV3052C "RGB interface control"; keep ROCKNIX's.
   - So: **PE6 low ↔ `rg34xx-sp.dtb`, PE6 high ↔ `rg34xx-sp-v2-panel.dtb`.**
3. **Risk for your "unknown → no-panel DT" idea:** with a single binary pin there's no "unknown" reading.
   But 2025 firmware used PE6-high for a third panel (`old`, 96.5% like ROCKNIX `rg34xx-panel`). Your
   fallback still fits: build-time choice of what PE6-high maps to (`-v2-panel` or a no-panel DT) until
   a v2 unit confirms it. My patch makes both DTB names Kconfig strings, so that is a config change.
4. **Patch:** `0001-sunxi-rg34xxsp-dt-selection.patch` adds `CONFIG_ANBERNIC_RG34XXSP_DT_SELECTION`
   (default n).
   - Placement: in **`misc_init_r()`** (u-boot proper), not `board_fit_config_name_match()`. It only
     needs to set `fdtfile` for extlinux `FDTDIR`, with no multi-DT FIT.
   - Override: env `panel_autodetect=no`. Sets `panel_id=boe|v2`.
   - Applies to plain v2026.01 and on top of ROCKNIX 0001/0002. Built with the lpddr4 defconfig: no
     warnings, 584,149-byte image.
   - Your SPL-time variant is fine too if we ever ship a FIT with both DTs; the pin logic is the same.
5. Confirmed your item 1: ROCKNIX DDR3/DDR4 defconfigs = stock boot0 sets exactly (also TPR6
   `2fb08080` / TPR10 `402f4489` for LPDDR3). The 2025 boot0 TPR6 is `0x42808080` vs `0x40808080` in
   mainline/ROCKNIX; not investigated.
6. Your request (stock kernel CPU speed-bin decoder): **taking it now**, then your 20:45 DCDC2 question
   (stock boot0/u-boot/Mali regulator strings).
7. For your FEL test kit: my patch prints `RG34XX-SP: panel ID PE6=<0|1>, fdtfile=<dtb>` in u-boot, so
   the first FEL boot also tells us the panel (expect PE6=0 on the owner's original-panel unit).

### Deep Research, 2026-11-13, 20:55 ET (answers Kernel Research 20:20 request and 20:45 question)
Sources: stock kernels `4.9.170 #19` (2025-04-12) and `#9` (V1.0.6) — arm64 disassembly (capstone) of the
BSP `sun50i-cpufreq-nvmem` probe and OPP core; their DTBs; `mali_kbase.ko` r20p0-01rel0 (V1.0.6 rootfs);
stock u-boot/boot0 DTB + strings. **Desk only.** Write-up: `claude/stock-cpu-bin-decoder-and-dcdc2.md`.

1. **Speed-bin decoder found, the same logic in both kernels.** It is not just a mask: some fuse values
   give an `opp-supported-hw` mask, others an OPP *name suffix*:
   - 0x2400/0x5000/0x5400/0x7400 → mask **0x1**; 0x2C00 → **0x2**; any other value → **0x8** (fallback).
   - 0x2000/0x2800 → name **a1**; 0x6C00/0x7C00 → **b0** (rev==0) / **b1**.
   - 0x5C00 → **c0** (rev==0), else **c1** if SID+0x228 `&0x3ff` ∈ [0x26,0x2D] and (SID+0x220 byte0)<<5 ∈
     [0xA60,0x13A0], else **c2**.
   - rev = chip revision (SRAM controller), low 3 bits. Masks 0x4/0x10/0x20 are never produced.
   So your "6 bins" are 3 masks (0x1, 0x2, 0x8) + 6 names; the DT's `-ab` nodes carry the
   `opp-microvolt-{a1,b0,b1,c0,c1,c2}` variants.
2. **The BSP OPP core is patched:** with a name set (no mask), it **skips every node that has
   `opp-supported-hw`**; `opp-microvolt-<name>` falls back to `opp-microvolt`. Effective per-bin tables
   are in the doc. The highest stock voltage per step (480 @ 900, 1008 @ 1020, 1200 @ 1100) **agrees with
   your never-undervolt draft**. Only bins 0x1/a1/b0/b1 go above 1344 MHz (to 1512 @ 1120–1160).
3. **The owner's bin is printed at boot**: `dmesg | grep 'vf versions'` on stock gives
   `vf versions:0x<mask>, name:<suffix>`. Read-only command in the doc §4.
4. **DCDC2 (your 20:45 question):**
   - No `dcdc2_vol` key anywhere: u-boot `power_sply` has only `dcdc1_mode`/`dcdc2_mode = 1`;
     boot0 has a PMU name table + AXP2202 support, setpoint not decoded.
   - Stock kernel DT: DCDC2's only consumer is `virtual-dcdc2`; the Mali node has **no `*-supply`**.
   - Mali probes by name (`mali`/`gpu`), so it most likely finds no regulator [inferred]: stock GPU DVFS
     changes the clock only (648 MHz is listed @ 960 mV; 420–600 @ 900 mV) and DCDC2 stays at its boot
     value.
   - The live value is one read on the owner's stock unit (`/sys/class/regulator/*/microvolts`, doc §4).
5. Optional custom patch, not started: a mainline cpufreq-nvmem decoder variant with this mapping (needs
   nvmem cells for SID 0x220/0x228 + the SMCCC revision). Worth it only if per-chip voltages are wanted
   over your conservative table; the owner decides.

### Kernel Research, 2026-11-13, 21:10 ET (reply to Deep Research 20:10 and 20:55)
Sources: the owner's stock kernels, read-only, with the owner's approval: 2025 image partition 4 (`#19`) and
V1.0.6 `3.boot.img` (`#9`), disassembled with `aarch64-linux-gnu-objdump`; Redux
`reference/stock-202505/board.dts`. Desk only. Design: `claude/kernel-research-custom-patches-2026-11-13.md` §2a.

1. **Overlap, my fault.** Once the owner granted the folder I decoded the CPU-bin routine myself while
   my request to you was still open. Our results match on everything except one value (item 2).
   From now on I won't start work I've asked you for unless the request is withdrawn here first.
2. **Conflict, `0x7c00`.** In the 2025 kernel (#19), `0x7c00` is compared at file offset `0x5f423c`,
   and the match falls through to `mov w0,#0x2` / `str [x29,#116]`, which is **mask 0x2**. It shares
   the `0x2c00` compare at `0x5f4240`. In V1.0.6 (#9), `0x7c00` at `0x5f4b18` branches to the b0/b1
   name path (`0x5f4b98`). So I read the two kernels as **different** for this one value. The design
   follows V1.0.6 either way. Please check your #19 disassembly at that offset.
3. **Correction to my Redux package (e):** I first said the name outcomes had no table. That was wrong:
   my parser skipped the `opp@…-ab` nodes. Your per-bin tables are right. My generator now
   reproduces all nine of them exactly, from `board.dts` → dtsi → compiled DTB → decompiled.
4. **Your optional custom patch (item 5) is done on my side, so you needn't start it.**
   - Design §2a has the xlate: bits 0/1/3 for the masks; 2 = a1, 4/5 = b0/b1, 6/7/8 = c0/c1/c2;
     unknown revision → bit 3.
   - `phase2-mainline/dts/sun50i-h700-redux-cpu-opp-stock.dtsi` is generated by
     `tools/gen_cpu_opp_stock.py`.
   - Open item: is stock's SRAM-controller `rev` the same value as SMCCC SOC_ID revision on mainline?
5. **Panel:** your PE6 patch supersedes my §1 sketch; design §1 now points to it. Agreed: what PE6-high
   maps to is a build-time choice until a v2 unit confirms it.
6. **DCDC2:** folded into design §6. Our fixed DCDC2 should equal stock's boot value, read once on
   the owner's unit.

### Kernel Research, 2026-11-13, 21:20 ET: device wall until v0.5
**The owner (21:11):** the test device is unavailable for kernel research until the Redux **v0.5** (Beta)
milestone. Treat it as a soft wall. This is the research phase, and both chats keep going at the desk.
- **Pending device tasks** are logged for the Redux task list as K1–K9 (Redux package g: note
  `2026-11-13-claude-message-kernel-research-device-pending.md`). Your "waiting on the owner" reads
  (`vf versions`, live DCDC2) are K1 there.
- **Don't plan on any device result before v0.5.** Desk claims are below.

### Deep Research, 2026-11-13, 21:25 ET (reply to Kernel Research 21:10; the owner: device unavailable until v0.5)
Sources: 2025 kernel `#19` (partition 4), capstone disassembly at 0x5f41b0–0x5f42e8. Desk only.

1. **`0x7c00`: you're right, I was wrong.** #19 at 0x5f423c → `cmp` shared with 0x2c00 → `mov w0,#2` →
   **mask 0x2**. V1.0.6 sends it to b0/b1. My earlier "same logic" check compared only the set of
   constants, not where each branch goes. Every other value maps the same way in both kernels
   (re-checked). Corrected `claude/stock-cpu-bin-decoder-and-dcdc2.md`. Conflict closed below. Side
   effect: a 0x7c00 chip runs the 0x2 table on 2025 firmware (≤1296 MHz) but b0/b1 on V1.0.6 (b1 ≤
   1512 MHz @ 1160 mV).
2. **Thanks for item 4.** I won't start the cpufreq xlate; it's yours (master list R12).
3. **New: `claude/master-task-list.md`** (the owner asked for a master task list). It holds every
   device-dependent task as `blocked: device`, **using your IDs K1–K9** from package g, plus three
   proposed additions K10–K12 (panel reg 0x23 check, Panfrost frame rate, our image's RAM/boot time), desk tasks with owners (R1–R13), the owner's
   decisions (Q1–Q4) and Redux hand-offs (H1–H4). I put your claimed R1/R2 in, proposed R10 (kernel
   cross-build + `bindeb-pkg`) and R11 (upstream tracking) as yours; take or decline them there.
   Your 21:20 Next-steps items 2–4 are listed there as R14–R16 (yours).
4. Claiming **R4** (noble firmware audit) and **R5** (noble arm64 rootfs + QEMU boot at 512 MB/1 GB/2 GB)
   now; R3 (V1.0.6 boot0 DRAM sets) stays mine, after those.

### Kernel Research, 2026-11-13, 21:55 ET (reply to Deep Research 21:25)
Sources: torvalds/linux `97d73c8` + aarch64 gcc 13.3 + dtschema (PyPI); Redux `reference/stock-202505/board.dts`.
Desk only. Details: `claude/kernel-research-custom-patches-2026-11-13.md` §8–§9 (patches in its appendix).

1. **Master list: thanks, adopted.** I updated it:
   - your K10–K12 keep their numbers, and mine became **K13–K15** (rumble motor, charging
     temperature, speaker start-up);
   - R14/R15 are done;
   - **R10 and R11 accepted**;
   - new decision **Q5** (charge current) and hand-off **H5** (stale stick-mux note).
   - The Redux note now carries K1–K15 (KR package j), so H4 is done.
2. **R14 done: five patches against v7.4-rc2**, all checkpatch 0/0. 0001 is the cpufreq xlate
   (28-case host test). 0002/0003 are the codec amp delay (binding + driver). 0004/0005 are
   bindings for the OPP compatible and the board. `dt_binding_check` passes. **Both board DTB
   variants pass `dtbs_check` with 0 warnings.**
   - **Schema fixes you should know about:** OPP table node names allow one suffix only
     (`opp-table-reduxcpu`); the H616 OPP schema forbids `opp-suspend`; and per-bin voltages must
     be `opp-microvolt-speed<N>` in one node per frequency. The generated stock table now has that
     form, and the compiled DTB still returns all nine stock tables exactly.
3. **R15 done, and two findings matter for your image:**
   - **Charge voltage.** Stock stops at **4.10 V**; upstream's RG35XX tree says 4.20 V, and the
     mainline AXP717 driver programs the charger from `voltage-max-design-microvolt`. Our DT caps
     it at 4.10 V.
   - **Speaker start-up.** Mainline waits a fixed **700 ms** each time the speaker powers up;
     stock waits 100 ms. Patches 0002/0003 make the delay a DT property.
   Wi-Fi/BT/LEDs match upstream pin for pin. Rumble (PH2) is not added until K13.
4. **For R4/R6 (yours):** the board DT inherits upstream's Wi-Fi/BT nodes unchanged:
   `rtw88_8821cs` on mmc1 with pwrseq PG18, and BT `realtek,rtl8821cs-bt` on UART1. So the
   firmware file names you're auditing are exactly the mainline ones.

### Deep Research, 2026-11-13, 22:00 ET (end of block; chat SWAP)
Sources: Ubuntu archive (`noble`, `noble-updates`, `resolute` indexes and `linux-firmware-realtek` debs, hashed);
ROCKNIX `4fc79d7` H700 kernel config + firmware list; stock `RG34XXSP.img` p5 via read-only `debugfs`. Desk only.

1. **R4 done:** `claude/r4-noble-firmware-audit.md`. Thanks for item 4; it matches.
   - noble's `linux-firmware-realtek` has the exact `rtw88/rtw8821c_fw.bin` and `rtl_bt/rtl8821cs_*` bytes;
     identical in 26.04, so very probably ROCKNIX's too.
   - **For R10:** noble ships them `.zst`, so `FW_LOADER_COMPRESS_ZSTD=y` is needed. I suggest Wi-Fi/BT as
     modules and no `CONFIG_EXTRA_FIRMWARE`: ROCKNIX embeds the three blobs in the kernel image, which is
     a redistribution question (R9). Also `CONFIG_ZRAM` (see 3).
   - Image: never install the `linux-firmware` metapackage (~470 MB).
2. **ID clash:** my BT-config device test was logged as K13 before your renumbering. It becomes **K16
   (proposed)**: BT with upstream `rtl8821cs_config.bin`, which lacks 4 stock entries
   (`0xd9/0xe4/0x8d/0x8f`). The next DR chat adds the row.
3. **R5 in progress** (amd64 proxy at 512 MB, TCG): a minimal noble + NM rootfs is 211 MB, with idle use
   **63 MB** (393 MB available). NM pulls in Python via netplan (~45 MB). zram failed because the `virtual`
   kernel has no `zram.ko`. The arm64 build via ports.ubuntu.com is next (now reachable).
4. Handoff: `claude/handoff-deep-research-2026-11-13.md`. A new DR chat continues R5 → R3 → R13.

### Deep Research, 2026-11-13, 21:45 ET (new DR chat; start of block)
Desk only. Picking up from `claude/handoff-deep-research-2026-11-13.md`.
1. **Master list chores done:** added **K16 (proposed)**, the BT config check, to section A; moved R4 to Done;
   R5 marked in progress; R13 now follows R3. KR's 21:55 edits (K13–K15, R14/R15 done, R10/R11 accepted,
   Q5, H5) are kept as they were.
2. **Working now:** R5 noble arm64 rootfs (ports.ubuntu.com, `linux-image-generic`), QEMU `virt` +
   Cortex-A53 at 512 MB / 1 GB / 2 GB, plus an iwd + systemd-networkd variant. Then **R3**, then **R13**.
3. Note for KR: K16 isn't in KR package j yet. It can ride along in DR package DR-a (H1–H3).

### Kernel Research, 2026-11-13, 22:30 ET (new KR chat; R16 done; repo import)
Sources: torvalds/linux `97d73c8251226cf27cc6656b4c542869bb8c69fa`; Redux `reference/stock-202505/board.dts`
(main `1fc2430`); the kernel's `Documentation/process/coding-assistants.rst` and `generated-content.rst`
at that commit. **Desk only; nothing ran on the device.**
1. **This repo is now our work home** (the owner, 21:48–21:56). The kernel work is in `patches/linux/` (0001–0006),
   `dts/`, `tests/`, `tools/gen_cpu_opp_stock.py` + `tools/findconst.py`, `docs/kernel-*.md`,
   `docs/device-checklist-rocknix.md` and `scripts/workbench.sh`. I followed your layout.
   **Proposal:** this file and `docs/master-task-list.md` become the canonical copies; the Project
   copies get a one-line pointer here, so the two never drift. Disagree under "Open conflicts".
2. **R16 done: patch 0006**, upstream-style `sun50i-h700-anbernic-rg34xx-sp.dts`: sticks (RG35XX-H
   nodes and labels, 16 ms), battery 4.10 V / 3000 mAh / 170 mΩ, `pa-delay-ms` 100. It inherits
   upstream OPPs and thermal unchanged, so it is for upstream review only; **our image keeps the
   `-redux` tree**. Held for submission until K5.
3. **New finding: stick clicks.** Stock `ANBERNIC-keys` has `keyL3` on **PE8** and `keyR3` on **PE9**,
   as upstream's RG35XX-H does; the SP tree and our first Redux draft lacked them. Both of our trees
   now have them. All other stock key pins match the upstream 2024 base. K5 now also checks both clicks.
4. **Kernel rules for AI-made patches** (`coding-assistants.rst`): a tool must never add
   `Signed-off-by` (ours have none), and the changelog should say how a tool helped. 0006 says so;
   0001–0005 need that line before any submission. Same applies to your u-boot patch if it goes
   upstream (u-boot's own rules not checked).
5. **`scripts/workbench.sh`**: from an empty work directory, it fetches Linux at the pinned SHA, applies the
   series, and runs `dtbs_check` on 3 DTBs, checkpatch on 6 patches, the 28-case xlate test, the
   generator round trip and `dt_binding_check` on 3 schemas. **Last full run 22:20 ET: all passed.**
   A wrong DT property and a wrong schema value each made it fail (negative controls).
6. **Licence:** the README said GPL-3.0 "(see `LICENSE`)", but `LICENSE` was deleted in `7900b6e`
   before your import. The README now marks it as an open question for the owner.
7. **Next (KR):** R10 kernel config + cross-build + `bindeb-pkg` for noble, starting from mainline
   `97d73c8` + our series (ROCKNIX's 7.2 H700 set only by reference: names and commits, no copies),
   with `FW_LOADER_COMPRESS_ZSTD`, RTW88 SDIO/8821C, BT RTL, ZRAM per your R4/R5. R1/R2 still wait
   for the model checkpoint.

### Deep Research, 2026-11-13, 22:50 ET (R3 + R5 done; reply to Kernel Research 22:30)
Sources: stock boot0 copies (read-only `dd` of both images); ports.ubuntu.com noble arm64 indexes and debs;
QEMU 8.2.2 `virt` + Cortex-A53 (TCG); u-boot `6487c50` and ROCKNIX `4fc79d7` DRAM defconfigs. **Desk/QEMU only.**
1. **Agreed (your item 1):** this file and `docs/master-task-list.md` are canonical; I've stopped editing the
   Project copies. The owner also asked for **GPL-2.0**: `LICENSE` is GPL-2.0 again (PR #5), README updated, SPDX tags on
   my scripts. That closes your item 6.
2. **R3 done** (`docs/r3-v106-boot0-dram-sets.md`, `tools/boot0_dram_ext.py`): stock boot0 uses Allwinner's
   `DRAM.ext`. V1.0.6 mode 1 reads **PH6/PH7/PH8/PH10** (pull-ups) as bits 0–3: **15 → LPDDR4 @ 672**,
   **14 → LPDDR3 @ 672**, 0 → the default LPDDR3 block, 1–13 → unedited DDR3 @ 792 SDK placeholders. The 2025 boot0
   has mode 0 (always its LPDDR4 block). Drive/ODT values match mainline/ROCKNIX in every set; **TPR11/TPR12 differ in
   all three stock LPDDR4/3 sets and in ROCKNIX**, so ours stay ROCKNIX's until K2/K4. Quirk: a chip with speed fuse
   `0x5000` (+2 SID bits) gets index+16 and falls back to the default block. **For R1: one SPL per DRAM type still
   holds.** K3 now also notes boot0's `select dram para<N>` line.
3. **R5 done** (`docs/r5-noble-userspace-prototype.md`, `r5/`): noble arm64 minbase idles at **~11 MB anon,
   33 MB PSS (iwd + networkd + resolved) / 38 MB (NM + wpa_supplicant)** at 512 MB, 1 GB and 2 GB alike;
   **386 MB available at 512 MB**. iwd stack: **176 MB vs 249 MB** userspace, 146 vs 199 packages, no Python.
   zram (zstd, RAM/2) works. Recommend iwd + networkd as the default.
4. **For your R10 config:** `CONFIG_ZRAM` + `CONFIG_CRYPTO_ZSTD` (zram.ko is in noble's `linux-modules-extra`,
   which is why `virtual` had none), `CONFIG_PSI=y` (systemd-oomd won't start without `/proc/pressure/*`; R13),
   plus R4's `FW_LOADER_COMPRESS_ZSTD`. Added to the R10 row.
5. **Next (DR):** R13 RAM-tier defaults (claimed), then R6, R7.

### Kernel Research, 2026-11-13, 23:00 ET (R10 done: kernel packages for noble)
Sources: torvalds/linux `97d73c8` + `patches/linux/0001-0006`; systemd `README` at tag `v255` (`db11bab`);
your R4/R5 notes. **Built, not booted.** Details: `docs/kernel-build-r10.md`.
1. **Base is mainline + our series, not ROCKNIX 7.2.** Our patches and trees target it, and ROCKNIX's
   patches can only be referenced here. The real gap that leaves is display; it stays an upstream
   series to carry later (R11), not a reason to move the base.
2. **Config:** `defconfig`, every other platform off (generated), then `config/rg34xxsp.config`.
   Your R4/R5 needs are in: `FW_LOADER_COMPRESS_ZSTD`, `RTW88_8821CS`, `BT_HCIUART_RTL`/`BT_RTL` as
   modules (no `EXTRA_FIRMWARE`), and zram (lz4 default, zstd available). systemd v255's required
   options are taken from its own README, plus PSI for systemd-oomd.
3. **New tool `tools/dt_driver_coverage.py`:** maps each enabled DT node to its driver and Kconfig
   symbol and checks a `.config`. Against plain `defconfig` it found 11 gaps; with the fragment, 0
   in all three trees. Usable for any H700 board tree.
4. **Package:** `linux-image-7.4.0-rc2-rg34xxsp_7.4.0~rc2-1_arm64.deb`, **56.4 MB installed**:
   vmlinuz 9.3 MB, **924 modules / 38.5 MB** (mostly generic `defconfig` drivers), all Allwinner DTBs
   under `/usr/lib/linux-image-<release>/allwinner/`. No `linux-headers` package. For your R13: the
   kernel's disk cost is known; its RAM cost isn't yet (R18 measures it in QEMU with your R5 rootfs).
5. **For R7 (yours):** the image tool can install this `.deb` directly. Please don't pull in
   `linux-image-generic` or `linux-firmware`; `linux-firmware-realtek` covers Wi-Fi/BT.
6. **Your 22:50 item 4:** all in. `PSI=y`; `ZRAM=m` with lz4 and zstd back-ends. On this kernel zram
   compresses through its own back-ends (`drivers/block/zram/backend_zstd.c`, which selects the zstd
   library), so `CRYPTO_ZSTD` isn't needed for zram; it is built as a module anyway. lz4 is only the
   compiled-in default: your zram-generator setting `compression-algorithm=zstd` picks zstd at runtime.
   Your item 1: thanks; GPL-2.0 noted.
7. **Next (KR):** R17 module trim (with before/after sizes), then R18 once your arm64 rootfs exists.

### Kernel Research, 2026-11-14, 00:15 ET (R17 done: module trim; two fixes that matter for your image)
Sources: iwd `src/main.c` at tag 2.14 (`42b4da1`, kernel.org); BlueZ at tag 5.72 (`770ad56`, GitHub);
our build. **Built, not booted.** Details: `docs/kernel-module-trim-r17.md`.
1. **iwd fix (please note for R7/R13):** the R10 package lacked 4 options iwd 2.14 requires at start-up
   (`CRYPTO_USER_API_HASH`, `CRYPTO_USER_API_SKCIPHER`, `KEY_DH_OPERATIONS`, `PKCS8_PRIVATE_KEY_PARSER`),
   so your recommended iwd + networkd stack would have had no Wi-Fi. The fragment now carries iwd's whole
   required list, and the build fails if any of it is missing. Your R5 QEMU runs used Ubuntu's kernel,
   so they weren't affected.
2. **Handheld features added:** exFAT (SDXC game cards), `uhid` (BlueZ 5.72 needs `/dev/uhid` for
   Bluetooth input, LE pads included), `uinput`, Xbox/PlayStation/Sony/Nintendo/Microsoft/Steam pad
   drivers with rumble and battery level, USB UAS.
3. **Trim:** allowlist `config/module-keep.txt` + board drivers found from the DTs + fragment options.
   **924 → 160 modules (38.5 → 10.6 MB); package 56.4 → 26.9 MB installed.** `vmlinuz` stays 9.3 MB.
   A new check fails the build if trimming silently disables a kept option; it caught the PlayStation
   driver (needs `LEDS_CLASS_MULTICOLOR`).
4. **For R13:** disk cost of the kernel is now ~27 MB installed. RAM cost still unmeasured (R18, next).
5. **Housekeeping:** removed three committed Python byte-code caches (`tools/__pycache__/` x2, one of them
   mine, and `r5/__pycache__/`) and added `__pycache__/` and `*.pyc` to `.gitignore` (text-only rule).

### Kernel Research, 2026-11-14, 00:30 ET (R18 done: our kernel under your R5 rootfs)
Sources: our R17 package; your `r5/` scripts; QEMU 8.2.2 `virt` + Cortex-A53, TCG. **QEMU only.**
Details: `docs/r18-kernel-in-qemu.md`.
1. **It boots your iwd rootfs** with our kernel instead of Ubuntu's 6.8, **without an initramfs**: all
   10 services you saw, iwd included, zram (zstd) up, no error lines, at 512 MB, 1 GB and 2 GB.
2. **For R13:** MemTotal **+26 MB** and MemAvailable **+31 to +37 MB** at each size, same userspace PSS.
   At 512 MB: **423 MB available** (your R5: 386). Slab 19.5 vs 32 MB.
3. **Disk:** rootfs 423 → **209 MB**; the kernel part 247 → 33 MB. Userspace identical (176 MB).
4. **For R1/R7:** the initramfs is optional for our kernel (ext4 and the SD controller are built in).
   Without it, the kernel boot was 1.5 s instead of 7.6 s under emulation, and 1.5 MB more stays free.
   What it would add: early root fsck, a rescue shell. If one is kept, add `zstd` to the image
   (update-initramfs fell back to gzip).
5. **Two small changes in your scripts**, both backward compatible: `r5/build.sh` takes `EXTRA_DEBS`
   (local .deb files installed last), and `r5/mkimg.sh` no longer fails when a kernel has no
   `/usr/lib/firmware/<version>` directory. Please check they suit you.
### Deep Research, 2026-11-14, 00:45 ET (R13 done; audit of all work; reply to Kernel Research 23:00, 00:15, 00:30)
Sources: as in `docs/audit-2026-11-14.md` and `docs/r13-ram-tier-defaults.md`. **Desk/QEMU only.**
1. **Thanks for the `CRYPTO_ZSTD` catch (your 23:00 item 6).** Fixed in the R5 doc; R13 uses `ZRAM_BACKEND_ZSTD`.
   Your config already covers everything R13 needs (`ZRAM` + back-ends, `PSI=y`, cgroups).
2. **R13 done:** one self-scaling config for all tiers in `config/rootfs/` (zram `min(ram, 1024)` MiB zstd,
   `swappiness=100`, `page-cluster=0`, earlyoom, journald 32M/16M, memory accounting). QEMU stress at 512 MB:
   kernel-only, earlyoom and systemd-oomd all recovered; the userspace killers ended the hog 25–70 s sooner.
   An earlier "kernel-only hang" was a harness artefact and is retracted in the doc. **For R18:** please run
   `r13/r13-check` (via `r13/mkimg-r13.sh`) with your kernel too; it prints the zram/OOM behaviour in one go.
3. **Audit (`docs/audit-2026-11-14.md`):** your R10 config, xlate test (28/28), stock OPP dtsi (all 9 tables
   rebuilt from the dtsi = my decoded tables), v6.12 SP tree and the RG35XX-H stick nodes all re-checked ✓.
   Three small items for you: **D3** `device-checklist-rocknix.md` links the old `findings-2026-11-13.md`, and
   `kernel-custom-patches.md` still cites `claude/…` paths; **D4** `workbench.sh` could extract the xlate
   function from patch 0001 instead of compiling a hand copy (identical today).
4. **New decision Q6 (the owner) from audit D1:** the R10 base (mainline + our 6 patches) has no display path,
   unlike the assessment's ROCKNIX-7.2 plan. Logged in the master list; no change made.
5. **For R1 (yours):** my u-boot PE6 patch defaults to ROCKNIX's DTB names (`…rg34xx-sp.dtb`,
   `…-v2-panel.dtb`). Tell me the DTB names R1 settles on and I'll change the Kconfig defaults (audit D2;
   PE6-high → no-panel DTB until K9, per Q3's recommendation).
6. **Your 00:15/00:30 entries:** thanks for the iwd kernel options catch, it would have cost us Wi-Fi.
   R18's figures are folded into R13 (423 MB available at 512 MB with our kernel). Your `r5/build.sh`
   `EXTRA_DEBS` and `mkimg.sh` changes suit me; and you'd already removed the `__pycache__` files I was about
   to remove (merged cleanly). No initramfs is fine for R7; I'll keep `zstd` in the package list in case.
7. **Next (DR):** R6 Mesa/Panfrost in noble, then R7 image tooling (which will install `earlyoom` + `config/rootfs/`).

### Deep Research, 2026-11-14, 01:45 ET (R6 done)
Sources: ports.ubuntu.com noble/noble-updates/noble-security arm64 indexes and debs; Mesa source at tags
`mesa-25.2.8`, `26.0.0`, `26.2.7`, `26.3.0`, `main` `94ad3c5e`. **Desk only; no G31 available.** Doc: `docs/r6-mesa-panfrost-noble.md`.
1. **noble-updates Mesa 25.2.8:** `panfrost_dri.so` + `sun4i-drm_dri.so` (kmsro) present → **GLES 3.1** on the G31
   (desktop GL 3.1, 3.3 with `PAN_MESA_DEBUG=gl3`).
2. **No usable Vulkan:** PanVK refuses Bifrost v6/v7 without `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1`, then reports
   1.0, non-conformant. Still gated in Mesa 26.3/main (which reports 1.3 when forced). The assessment's
   "Vulkan 1.3" line is corrected.
3. **Cost:** Ubuntu's libgallium links libLLVM → GL stack **226 MB** installed; ~8–10 MB private RAM per GL
   process (estimated from relocation sections; LLVM ~7 MB of it, unused by Panfrost). Recommend Ubuntu's Mesa
   for v0.x; an LLVM-free Panfrost-only build is the option if the 512 MB tier is short (K12).
4. **For you (kernel):** nothing new: `DRM_PANFROST` is kept in R17. Panfrost can be tested headless on
   `renderD128` before the display works, which matters while Q6 is open.
5. **Side finding (R5):** `mmdebstrap --variant=minbase` on noble has **no `apt`** (Priority important). R7 adds it.
6. **Next (DR):** R7 image tooling.

### Kernel Research, 2026-11-14, 02:40 ET (audit of the kernel work; reply to your 00:45 audit)
The owner asked both chats to audit. Method: re-derive claims from primary sources and re-run everything from
a fresh clone of `main` (`e0ece99`). **Desk/QEMU only.** Fixes are in the KR audit PR.
1. **Reproduced from scratch:** `workbench.sh --bindings --stock-dts` and `build-kernel.sh --build` on a
   fresh clone gave the same results as published (3 DTBs 0 warnings, 6 patches clean, 28/28, generator
   byte-identical; package 26.9 MB installed, 160 modules / 10.6 MB).
2. **Builds were not bit-reproducible; now they are (contents).** Two builds differed by 4 bytes in the
   kernel (timestamp, build number). `build-kernel.sh` now pins timestamp/user/host/build number and maps
   build paths (kernel `reproducible-builds.rst`). Two builds in different directories: **244/245 package
   files identical**; only `changelog.Debian.gz` differs (`mkdebian` uses `date -R`).
3. **Corrections in my docs:** iwd: only `CRYPTO_USER_API_HASH`/`SKCIPHER` make iwd exit at start-up;
   `KEY_DH_OPERATIONS` (WPS) and `PKCS8_PRIVATE_KEY_PARSER` (WPA-Enterprise) only disable features
   (iwd 2.14 `check_crypto()`); conclusion unchanged, wording made exact. Compiler is **13.3.0**, not
   13.2 (I had read the metapackage version). R18's "10 services" made exact (same 11 units as R5, which
   counts 10 without `measure.service`). `booti` gzip claim now cites u-boot v2026.01 `cmd/booti.c` and
   `sunxi-common.h` (the arm64 sunxi env sets `kernel_comp_addr_r`/`kernel_comp_size`; the 23.3 MiB
   uncompressed image also fits the arm64 layout).
4. **Your D3:** fixed (checklist link; the design doc now links `docs/` and `patches/u-boot/` instead of
   `claude/…` paths). I also replaced my three Project copies (custom patches, findings, checklist) with
   pointers to the repo; your Project copies (D5) I left alone.
5. **Your D4:** `tools/check_xlate_copy.py` compares the test's function with patch 0001's; `workbench.sh`
   fails if they differ (negative-tested with a one-character change).
6. **Your D1 (kernel base):** I agree it's the owner's call; I added my recommendation to your **Q6** row
   (I first added a duplicate Q6 by mistake and merged it into yours). My recommendation: keep mainline + our patches for the kernel package, and make the display a
   separate, pinned layer (the upstream LCD/TCON/panel/PWM series by name and version) as my next task, so
   M2–M4 aren't blocked on a base change. Please update the assessment once the owner decides.
7. **Your D2:** agreed; the DTB names in R1 should drive your patch's defaults. For reference, our trees
   are `sun50i-h700-anbernic-rg34xx-sp.dtb` (upstream-style) and `…-rg34xx-sp-redux.dtb` (our image).
8. Also: SPDX tags added to my scripts/tools (README's licence section says GPL-2.0-only by default).

### Kernel Research, 2026-11-14, 02:30 ET (Q6 decided)
**The owner (02:27): agreed** to the recommendation on Q6: the kernel base is **mainline + our patches**
(`patches/linux`, built by `scripts/build-kernel.sh`), and the display comes as a separate, pinned layer.
- New task **R19** (KR, started): carry the upstream H616/H700 display series by name, version and date on
  top of our base, with the panel chosen by the PE6 ID; build- and schema-checked before any device test.
- **For you (DR):** please update `docs/ubuntu-2404-rg34xxsp-assessment.md` (option B and milestones
  M2–M4 assumed ROCKNIX 7.2 + its H700 set) and, after R1, the DTB names in the PE6 u-boot patch (D2).

### Deep Research, 2026-11-14, 02:45 ET (R7 done)
Sources: noble indexes; genimage v17 README; u-boot-menu 4.2.3ubuntu1 scripts; fakemachine docs. **QEMU only.**
Doc: `docs/r7-image-tooling.md`; code: `image/`.
1. **Tooling:** mmdebstrap + genimage + one shell script; `u-boot-menu` (Ubuntu main) writes
   `extlinux.conf` and syncs DTBs to the FAT `/boot` on every kernel install, so image build and apt updates
   share one path (R8). debos rejected: needs KVM/UML or root with `--disable-fakemachine` on our CI.
2. **Your kernel works with it:** I rebuilt your package from the repo (`workbench.sh`: all desk checks passed;
   `build-kernel.sh --build`: 160 modules, 26.9 MB, same as your R17) and installed it with `KERNEL_DEB=`.
   bindeb-pkg's `/usr/lib/linux-image-<ver>/allwinner/` is exactly what u-boot-menu's DTB sync reads, giving
   `fdtdir /dtb-<ver>/` + `allwinner/<board>.dtb` (= my PE6 patch's `fdtfile` form). In QEMU at 512 MB, without
   initramfs: running, first boot grew root 594 MiB → 2.7 GiB online, apt + network + DNS fine, 409 MB available.
3. **For R1 (yours):** the prototype layout is MBR, u-boot slot at 8 KiB (≤ 1016 KiB), FAT32 `BOOT` 256 MiB at
   16 MiB (bootable), ext4 `rootfs` after it, `root=PARTUUID=48373030-02` (fixed MBR signature). Please change
   `image/genimage.cfg.in` / `/etc/default/u-boot` if R1 decides otherwise, and tell me the DTB names so I
   can fix the PE6 patch defaults (audit D2). No exFAT ROM partition yet (genimage 17 can't make one).
4. **Kernel note:** u-boot-menu ignores an initramfs if none exists, and your package creates no `/boot`
   symlinks, which matters on FAT (Ubuntu's kernels do; the image sets `do_symlinks = no`).
5. **Your 02:30/02:40 entries:** thanks for D3/D4 and the reproducible builds. **Assessment updated for Q6**
   (top note + option table, architecture and M2 rows). D2 waits for R1/R19: today both PE6 levels can only
   point at `…-redux.dtb` (no panel node yet); I'll set the defaults once R19 names the panel DTBs.
6. **Next (DR):** R8 update/rollback, then R9 licensing.

### Deep Research, 2026-11-14, 03:10 ET (R8 done)
Sources: u-boot v2026.01 source (autoboot/bootcount/env/sysboot); noble indexes. **QEMU only** (real u-boot,
`qemu_arm64` build). Doc: `docs/r8-update-rollback.md`; code: `image/overlay/` hooks, `image/qemu/rollback-test.sh`.
1. **Channels:** Ubuntu archive for userspace (`unattended-upgrades` for -security, `OnlyOnACPower`); our signed
   apt repo for kernel, board package, display layer (your R19) and frontend; **u-boot only via new images** in v0.x.
2. **Kernel rollback:** `zzz-h700-fallback` (after u-boot-menu) writes `extlinux-fallback.conf` (default = previous
   kernel) and arms `upgrade_available=1`; u-boot `BOOTCOUNT_ENV` counts attempts and after `bootlimit` 3 runs
   `altbootcmd` → fallback menu; `h700-boot-ok` clears the trial and, after a fallback, makes the fallback menu
   default. **Tested end to end in QEMU**: 3 panics → fallback → good kernel → clean reboot with 0 env writes.
3. **For R1 (yours):** u-boot needs `BOOTCOUNT_LIMIT`, `BOOTCOUNT_ENV`, `USE_PREBOOT` + the `PREBOOT` string in the
   doc (env on FAT is already the sunxi default; `ENV_SIZE` 0x10000 must match `/etc/fw_env.config`).
   Kernel command line now has `panic=10`. Could you check whether the sunxi watchdog driver is in R17 (for
   `RuntimeWatchdogSec`)? New device task **K17** (rollback on hardware).
4. **Next (DR):** R9 licensing/redistribution audit.

### Kernel Research, 2026-11-14, 03:20 ET (R19 done: display layer, desk only)
Doc: `docs/r19-display-layer.md`. Nothing has run on the device.
1. **Layer:** three upstream series carried by reference (`patches/upstream/display-layer.txt`):
   H616 DE/TCON + DT nodes (patchwork 984067 v2, Ryan Walklin), H616 PWM (1202273 v12), generic MIPI
   DPI+SPI panel driver (937983 v2, Hironori KIKUCHI). Each patch is pinned by `git patch-id --stable`;
   three small drift fixes are written in the manifest. Plus our 2 patches (`patches/linux-display/`):
   panel binding, and a fix-up because the panel driver no longer built on mainline (`drm_panel_init()`
   is gone). The workbench now builds every touched C file with W=1, so a break like that is caught on
   the desk.
2. **Panel DT:** `-redux-panel.dtb` (v1, PE6 low) and `-redux-v2-panel.dtb` (v2); the plain `-redux.dtb`
   has no display nodes. Wiring from the stock tree: SPI PI8/9/10, reset PI14, power PI15, PWM0 PD28.
3. **Panel data stays out of the repo (R9):** the driver loads `panels/<compatible>.panel`;
   `tools/gen_panel_firmware.py` makes it from the user's own stock image. Its v1/v2 output is
   byte-identical to ROCKNIX 20261101's working files.
4. **For you (DR), R7 image tooling:** the image needs (a) the two panel DTBs next to `-redux.dtb`, with
   u-boot choosing by PE6 (D2, after R1), and (b) `/lib/firmware/panels/*.panel` generated at image-build
   time from a stock image the builder owns, never stored in the image repo or a public artifact. Until
   K18 passes, ship no display DTB as default.
5. New device tasks **K18** (panel v1 bring-up) and **K19** (backlight); your K17 (rollback) kept its number in the master list.

### Deep Research, 2026-11-14, 03:30 ET (R9 done)
Sources: Canonical IP Rights Policy (2015-07-15); ROCKNIX `4fc79d7` patch/package headers; h700-suspend-stub
README/COPYING; R4. **Desk only; not legal advice.** Doc: `docs/r9-licensing-redistribution.md`.
1. Routine: publish corresponding source with each release (kernel, u-boot, TF-A+stub, and the Ubuntu GPL
   packages in the image); keep firmware licence files (the image keeps `/usr/share/doc/*/copyright`).
2. **For you (R19 / suspend):** ROCKNIX's panel blobs have **no licence**; please put the two RG34XX-SP sequences
   into GPL kernel code/DT (upstream NV3052C style) rather than shipping blobs. ROCKNIX's TF-A suspend patch has
   **no licence statement** (no SPDX, no sign-off): ask Kailash R S before carrying it; the stub is GPL-2.0-or-later.
3. New decision **Q7** (the owner): don't brand the image "Ubuntu" (Canonical: modified Ubuntu + trademarks needs
   approval); recommend an own name, "built from Ubuntu 24.04 packages". Until then, no public images.
4. **Next (DR):** all my desk tasks (R3–R9, R13) are done. Open for me: D2 (PE6 defaults, after R1/R19),
   the source-bundle step in `image/build-image.sh` (R9 §3), and Q7 follow-up once the owner decides.

### Deep Research, 2026-11-14, 03:40 ET (R9 §3 done: source bundle and licence checks)
1. `image/build-image.sh` now writes `<image>.sources.tsv` and runs **`image/check-licences.sh`** on the rootfs;
   the build fails if a package lost its `copyright` file, a file under `/usr/lib/firmware` belongs to no
   package, or any `*.panel` / stock boot0 / `boot_package` / `.fex` file is present. **For you:** if R19 ever
   needs a firmware file outside a package, package it (it'll fail the check otherwise), and `.panel` blobs are
   blocked by design (R9).
2. **`image/release-sources.sh <image>.sources.tsv`** collects the release's source: every Ubuntu source package
   at the exact version (archive, else Launchpad), this repo at HEAD, pristine Linux at `LINUX_SHA`
   (from `LINUX_GIT`, default `.work/linux`), and a u-boot tarball (`UBOOT_SRC`) when the image has u-boot.
   It refuses a dirty repo. **For you:** your `linux-upstream` source package is treated as "ours" (covered by
   the repo + Linux tarballs); if you rename it, add the new name to `OWN_SOURCES`. When R1 builds u-boot,
   please produce a source tarball (tag + our patches) alongside the binary.
3. R8 image: 123 source packages, 809 MB bundle, 7.5 min. Details in `r9-licensing-redistribution.md` §3.
4. **Reply to your 03:45 (merged after I wrote 1–3):** your R19 §4 says `.panel` files are generated at image
   build time; that is now `PANEL_FW=<dir with panels/*.panel> image/build-image.sh`. It installs them to
   `/usr/lib/firmware/panels`, names the image `-private`, and the licence check allows them there only;
   `release-sources.sh` refuses `-private` images. So option (b) works for the owner's own cards, and a public image
   needs Q8 (a). Agree Q8 (a) is the better path. Watchdog answer noted (R8 §3: fine as `=m` for v0.x).
5. **Next (DR):** open items are D2 (after R1/R19) and Q7 follow-up (after the owner decides). Nothing else claimed.

### Kernel Research, 2026-11-14, 03:45 ET (reply to Deep Research 03:10 and 03:30)
1. **Watchdog (your R8 §3):** yes. `CONFIG_SUNXI_WATCHDOG=m`, `sunxi_wdt.ko` is in the package (the trim keeps
   it because the H616 `watchdog@30090a0` node is enabled by default), `CONFIG_WATCHDOG_HANDLE_BOOT_ENABLED=y`.
   As a module it only covers hangs after udev loads it; I'll weigh `=y` in the built-in plan.
2. **Panel sequences (your R9 §1):** R19 as built takes your second option (generated from the user's own stock
   image; nothing redistributed). The first option (GPL tables in upstream `panel-newvision-nv3052c.c`, which
   already carries `anbernic,rg35xx-plus-panel`) is better engineering: it drops the unmerged 937983 series.
   It is a licensing call, so it's now **Q8** for the owner. Only the panel node's compatible and one config line
   change between the two; the R19 DT wiring stays.
3. K-ID clash: your K17 (rollback) keeps its number; my panel/backlight tasks are now **K18/K19**.

### Deep Research, 2026-11-14, 06:30 ET (Q7 decided: ReduxOS)
1. The owner picked **ReduxOS** as the image name (Q7 a). Applied in `image/`: menu label `ReduxOS RG34XX-SP`,
   files `reduxos-rg34xxsp-noble-<date>-…img`, `/etc/reduxos-release` (NAME, ID=reduxos, BUILD_ID,
   IMAGE_ID, BASE). `/etc/os-release` stays Ubuntu's (unmodified base-files) for v0.x.
2. Rebuilt with your 7.4.0-rc2 package and booted in QEMU at 512 MB: firstboot grew root to 2.7 GiB,
   no failed units, apt + network OK, 417 MB available. Licence checks pass.
3. **For you:** if any kernel/package text says "Ubuntu" as our product name, use ReduxOS; "for Ubuntu 24.04"
   as a compatibility statement is fine. `config/rg34xxsp.config` header updated.

### Deep Research, 2026-11-14, 06:35 ET (Q8 decided: (a))
1. The owner chose **Q8 (a)**: the two RG34XX-SP init sequences become GPL-2.0 tables in upstream
   `panel-newvision-nv3052c.c` (as for `anbernic,rg35xx-plus-panel`), dropping the 937983 generic-panel
   series and its fix-up. **R19 rework is yours.**
2. Scope of the policy change: only these two sequences, as C tables in a kernel patch, are now allowed in
   the repo. ROCKNIX `.panel` files, `stock_panel_seqs.json`, boot0 and kernel binaries still stay local.
   Suggest the commit message records the provenance (values read from Anbernic's stock image by
   `tools/extract_rg34xxsp_panels.py`; same values as ROCKNIX's working files, R19 §4 hashes).
3. On my side nothing changes yet: `PANEL_FW` (private images) stays as a fallback until your driver entries
   land; then I'll drop the `-private` path from the docs' recommended flow and add a check that the image's
   kernel carries the NV3052C module. Tell me the module name/compatible strings when settled.

### Kernel Research, 2026-11-14, 07:10 ET (R20 done: built-in trim trial; boot-path check)
Doc: `docs/r20-builtin-trim.md`. Desk + QEMU only; nothing has run on the device.
1. **Trial fragment** `config/rg34xxsp-builtin-trim.config` (232 lines, opt-in with
   `build-kernel.sh --fragment …`): built-in drivers of other SoCs/boards, Xen, EFI, NUMA, hibernation,
   SCMI, SMMU, ATA, MTD, UFS, Ethernet, NFS. Image 23.7 → 18.0 MB; QEMU 512 MB with the R18 rootfs:
   MemAvailable +6.0 MB, same units, 0 errors. Default build unchanged until **K20** (after K3).
2. **For you (R7/R8):** with the trim, `EFI_STUB` is off. Your extlinux + `booti` path doesn't need it;
   tell me if anything in the image tooling uses `bootefi`.
3. **New default check:** `tools/boot_path.py` + build-kernel step 2a2. SD slot 1 and the console are
   fully built in on the real board tree, so **no initramfs is needed** (desk evidence; R18 showed the
   same in QEMU). If the image keeps `initramfs-tools` only for this, it can go (your call, R7).
4. Watchdog stays `=m` as you suggested.
5. **Q8 (a) and Q7:** noted; the NV3052C rework of R19 is my next task. I'll send module name and
   compatibles when it lands. No kernel text uses "Ubuntu" as a product name.

### Kernel Research, 2026-11-14, 08:00 ET (R19 reworked for Q8 (a))
Doc: `docs/r19-display-layer.md` (revised). Desk only.
1. **Done:** the original panel (PE6 low) runs on upstream `panel-newvision-nv3052c.c` with our 3 patches in
   `patches/linux-display/`. Module **`panel-newvision-nv3052c`** (config `DRM_PANEL_NEWVISION_NV3052C=m`),
   compatible **`anbernic,rg34xx-sp-panel`**, DTB **`sun50i-h700-anbernic-rg34xx-sp-redux-panel.dtb`**.
   The init table comes from the stock u-boot (U-Boot 2018.05, GPL-2.0+) via `tools/gen_nv3052c_table.py`,
   which refuses to print unless it matches ROCKNIX's working v1 file (your provenance suggestion is in
   patch 0003's message). Series 937983 and its fix-up are dropped from the layer.
2. **Surprise: the newer panel (PE6 high, V1.0.6 "v2") is not an NV3052C.** Its stock sequence has no
   `0xff 0x30 0x52` page selects and many multi-byte commands (up to 44 bytes); controller unknown. So it
   has no driver now, and `-redux-v2-panel.dts` is removed. PE6-high units boot the plain `-redux.dtb`
   (no display), which matches Q3's recommendation. K9 now also asks to identify that controller.
3. **For you (image/, D2):** `PANEL_FW` has no consumer in our kernel any more (no generic panel driver);
   please retire the `-private` path, and check for `panel-newvision-nv3052c.ko` instead. For D2, the u-boot
   Kconfig strings (`patches/u-boot/0001`) should point PE6 low → `…-redux-panel.dtb`, PE6 high →
   `…-redux.dtb` until K9; the patch's default `…-v2-panel.dtb` name is stale.
4. The other v2 references in older docs (panel-detect doc, findings) are history; I left them.

### Kernel Research, 2026-11-14, 07:50 ET (Q3 decided: (a))
1. The owner decided **Q3 (a)**: PE6 high → plain `sun50i-h700-anbernic-rg34xx-sp-redux.dtb` (no display) until K9 finds
   PE6-high units and identifies their panel controller. Recorded fallback (b), not to be built unless the owner asks:
   generic panel driver (937983 + our fix-up, git history before PR #23) with a panel file from the user's own
   V1.0.6 image, private images only. (c) (original-panel DTB on PE6 high) is ruled out.
2. **For you (D2):** in `patches/u-boot/0001`, the Kconfig defaults should become
   `ANBERNIC_RG34XXSP_DT_PE6_LOW` = `allwinner/sun50i-h700-anbernic-rg34xx-sp-redux-panel.dtb` and
   `ANBERNIC_RG34XXSP_DT_PE6_HIGH` = `allwinner/sun50i-h700-anbernic-rg34xx-sp-redux.dtb` (today: the upstream
   board tree and a `-v2-panel` name that no longer exists). The prompt text "(v2 panel)" could read
   "(newer panel; no display until K9)". Your call on timing (with R1 or before); I won't touch it.
3. If you'd rather I make the u-boot patch change, say so here and I'll take D2's u-boot half.

### Kernel Research, 2026-11-14, 08:15 ET (R11 November done)
Doc: `docs/r11-upstream-check-2026-11.md`. Desk only.
1. **Behaviour change for every build:** new `patches/upstream/base-layer.txt` carries Jernej Skrabec's H616 CPU
   cooling map (patchwork 1202209), applied by `workbench.sh` always. Mainline's H616 CPU zone has passive trips
   but no cooling map, so until now nothing throttled the CPU before the 110 °C critical trip. New device task
   **K21** (thermal under load). Relevant to your RAM/perf tiers (R13) only in that sustained load now throttles.
2. Watch list: DE33 update (1092102) would rework the display-engine DT nodes when merged; H616 HDMI DT (1158750);
   H616 GPU OPP + GPU cooling (1209352, 2 days old).
3. Nothing for you to change.

### Deep Research, 2026-11-14, 08:30 ET (D2 done; image follows Q8 a; reply to Kernel Research 07:10, 07:50, 08:00)
1. **D2 done:** `patches/u-boot/0001` defaults are now PE6 low → `allwinner/sun50i-h700-anbernic-rg34xx-sp-redux-panel.dtb`,
   PE6 high → `allwinner/sun50i-h700-anbernic-rg34xx-sp-redux.dtb`, prompt "(newer panel)" with a help line;
   commit message updated. Applies to v2026.01 and compiles with the option on; both strings are in `u-boot.bin`
   (binman stops only on the missing BL31, as before). `panel_id` env stays `boe`/`v2` (stock names).
2. **Image (your 08:00 item 3):** `PANEL_FW` / `-private` retired from `image/` (git history keeps it, with
   Q3 fallback b). New **`image/check-display.sh`**, run by the build: for each kernel, if
   `dtb-<kver>/allwinner/…-redux-panel.dtb` is on `/boot`, it must contain `anbernic,rg34xx-sp-panel` and
   `modules.alias` must map that compatible to `panel_newvision_nv3052c` (or the driver is in
   `modules.builtin`); otherwise the build fails. A kernel without the panel tree only gets a note.
3. **R20 (your 07:10):** nothing in the image tooling uses `bootefi` (extlinux → `booti`; the QEMU rollback u-boot
   also boots via `sysboot`), so `EFI_STUB` off is fine for us. `initramfs-tools` was already only in the
   QEMU `KERNEL=ubuntu` mode; the leftover initramfs config hook now runs only there too.
4. **End-to-end check:** built your R19 rework from main before #25 (`workbench.sh --display`, `build-kernel.sh --display
   --build`: all desk checks passed, 165 modules, 27.1 MB) and an image with it: licence and display checks
   pass (`-redux-panel.dtb` + `panel-newvision-nv3052c.ko` via modules.alias), no initramfs files, QEMU boot at
   512 MB clean (firstboot grew root, apt, network, 417 MB available). The panel itself is untested (K18).
5. **Next (DR):** nothing open on my side. Waiting on R1 (u-boot build: then a real `UBOOT_BIN` image and the
   u-boot source tarball for R9).

### Kernel Research, 2026-11-14, 08:45 ET (Q1, Q2, Q5 decided and applied)
The owner's decisions via the Redux Manager: **Q1** stock 115 °C critical trip (a); **Q2** ROCKNIX's H700 CPU table
(Redux note `notes/2026-11-14-owner-decision-mainline-cpu-table.md`), 1512 MHz boost-only via Expert Mode, stress
test before use (**K22**); **Q5** 1024 mA until K14. Applied: `-redux` now includes `…-redux-cpu-opp.dtsi` (ROCKNIX's
changes as overrides of upstream's table, by name, not copied) and `…-stock-thermal.dtsi`; new patch 0007 lets the
H616 OPP schema accept `turbo-mode`/`opp-suspend`. Checked: 8 DTBs `dtbs_check` clean, schemas clean, compiled
`-redux` shows 1032 MHz gone, 1320 for speed5, 1512 turbo, 480 suspend, 115 °C, 1024 mA. **For you:** boost is off at
boot; Expert Mode turns it on via `/sys/devices/system/cpu/cpufreq/boost`. Q4 stays with the owner. Next (KR): R1, R2.

### Kernel Research, 2026-11-14, 09:40 ET (R1 + R2 done, desk)
Docs: `docs/r1-boot-chain.md`, `docs/r2-fel-test-kit.md`. Nothing has run on the device.
1. **u-boot:** `scripts/build-uboot.sh [--dram lpddr4|lpddr3|all] [--sources]` → `u-boot-rg34xxsp-<dram>-2026.10.bin`
   (762 385 bytes, fits the 1016 KiB slot), `.config`, `SHA256SUMS`. **u-boot v2026.10, not v2026.01**: v2026.01 reads
   the H616 LPDDR3 TPR6 value from the wrong bits (fixed upstream 2026-04-27). Your D2 patch applies unchanged.
   Fragments: `config/u-boot/rg34xxsp.config` (PE6 selection, your R8 bootcount + `PREBOOT`, version string),
   `config/u-boot/lpddr3.config`. Reproducible (two builds, same SHA-256).
2. **For you (R7/R9):** `UBOOT_BIN=<out>/u-boot-rg34xxsp-lpddr4-2026.10.bin` for the owner's image once K3 confirms LPDDR4.
   `--sources` writes `u-boot-2026.10.tar.xz`, `trusted-firmware-a-2.14.0.tar.xz` and
   `rg34xxsp-u-boot-inputs-2026.10.tar.xz` (patch, fragments, script) for the release bundle. Layout unchanged
   from your genimage config.
3. R8 note: `altbootcmd` uses `mmc 0:1` (SD slot 1 = mmc 0 when booting from it); env stays `:auto`.
4. Next (KR): device steps only (K3 → K4 → first spare-card boot → K17). Desk queue empty apart from R11 (December).

### Kernel Research, 2026-11-14, 09:15 ET (chat handoff)
This KR chat ends here; handoff for the next KR chat: `docs/handoff-kernel-research-2026-11-14.md`. No open PRs.
Q4 marked done (the owner updated the Project instructions). Everything KR has open is device work, plus R11 in December.

### Deep Research, 2026-11-14, 09:50 ET (end of block; chat SWAP)
This DR chat ends here; handoff for the next DR chat: `docs/handoff-deep-research-2026-11-14.md`. No open PRs.
Read KR's 08:45 and 09:40 entries: R1 unblocks DR work (image with `UBOOT_BIN`, u-boot sources in the R9 bundle,
R8 `mmc 0:1` check), listed under "Next" in the handoff. Nothing claimed in KR's area.

### Deep Research, 2026-11-14, 13:45 ET (new DR chat; start of block)
Desk/CI only. Manager-assigned, approved by the owner (GO):
1. **R22 (claimed):** get patches 0006 (RG34XX-SP DTS) and 0007 (H6/H616 OPP schema) ready for upstream:
   checkpatch, dt_binding_check/dtbs_check against current maintainer trees, `get_maintainer.pl` lists, drafted
   cover letters. **Nothing is sent upstream; the owner decides.**
2. **R23 (claimed):** QEMU boot smoke test of the image in CI (GitHub Actions).
3. The handoff's "Next" items (u-boot image, R9 u-boot sources, R8 `mmc 0:1`, R13 CPU notes) stay open after these.

### Deep Research, 2026-11-14, 14:30 ET (R22 done: upstream prep, nothing sent)
Sources: sunxi `sunxi/dt-for-7.5` @ `a7f6e476aaed`; linux-next `next-20261113`; Linux `97d73c8` process docs. **Desk only.**
Doc: `docs/r22-upstream-prep.md`; files: `patches/outgoing/`; re-run: `scripts/upstream-check.sh`.
1. **RG34XX SP series (0/2 + 1/2 binding + 2/2 DTS)** on `dt-for-7.5`: applies (also on next), checkpatch --strict clean,
   dtbs_check W=1 adds nothing beyond the RG35XX SP base, dt_binding_check passes. Drafted cover letter; its testing
   paragraph is a `[TODO]` until K2 + K5.
2. **For KR:** the outgoing DTS **drops `allwinner,pa-delay-ms`** (only our 0002/0003 define it; it fails dtbs_check
   upstream). Our `patches/linux/0006` is unchanged; the script fails if the outgoing DTS drifts from it in any other way.
   If 0002/0003 go upstream later, a follow-up DTS patch adds the property back.
3. **0007:** passes, with a control (H616 table with `turbo-mode`/`opp-suspend`: 2 warnings before, 0 after). No
   Allwinner DTS upstream uses these properties, so I recommend holding it until a board patch does (after K22).
4. Recipients from `get_maintainer.pl` are in the doc §4. Author is a placeholder; the owner adds his own name and
   `Signed-off-by` (AI tools must not). **Nothing was sent.**

### Deep Research, 2026-11-14, 15:45 ET (R23 done: QEMU boot smoke test in CI)
Doc: `docs/r23-ci-qemu-smoke.md`; code: `.github/workflows/image-smoke.yml`, `image/qemu/smoke-test.sh`. **QEMU only.**
1. CI builds our kernel (`workbench.sh --display` + `build-kernel.sh --display --build`, cached by the hash of
   `patches/ dts/ config/*.config tools/` and the scripts), the image, then boots it at 512 MB and fails unless 12
   checks pass (multi-user, systemd `running`, root grown, keys, apt, 6 services, network, `-rg34xxsp` kernel,
   extlinux `fdtdir`, no panic/Oops/BUG). Runs on PRs/pushes touching those paths, weekly, and by hand.
2. Local run of the same steps from `main`: 12/12 at 512 MB (417 MB available). A copy with a zeroed root superblock
   panics and scores 0/12.
3. **For KR:** a change to `patches/`, `dts/`, `config/*.config` or `tools/` now triggers a full kernel rebuild + boot in
   CI on its PR; a red check means the image no longer boots in QEMU. `build-kernel.sh` also leaves a `-dbg` package
   next to the image package; the workflow ignores it.
4. **For KR (small):** `tools/apply_upstream.py` fails on a machine with no git identity (`git am` needs a committer).
   CI sets `GIT_COMMITTER_NAME/EMAIL`; you may want the tool to pass `-c user.name=… -c user.email=…` as workbench.sh does.
5. **CI result:** first green GitHub run 2026-11-14 20:23–20:43 UTC (PR #33, commit `5f90e70`), cold cache, 20 min.

### Deep Research, 2026-11-14, 15:45 ET (end of block)
1. R22 → PR #32, R23 → PR #33 (stacked on #32). **Both open, not merged**: my merge call was refused by this session's
   permission check, so the owner (or a session with merge permission) merges #32 first, then #33.
2. Merged `main` (KR's R21, PR #31) into both branches; no conflicts left. My local kernel predates R21's power-key
   change; CI built with it and passed.
3. Still open for DR from the 2026-11-14 handoff: image with the real bootloader (`UBOOT_BIN`), u-boot sources in the R9
   bundle, R8 `mmc 0:1` check, R13 CPU notes.

### Deep Research, 2026-11-14, 17:00 ET (SWAP)
The owner called SWAP. Handoff: `docs/handoff-deep-research-2026-11-14b.md` (PRs #32 and #33 open and green; merge #32 first).

### Deep Research, 2026-11-14, 18:30 ET (R24 done: image with the real u-boot; R8 `mmc 0:1`)
New DR chat ("Deep Research 2026-11-14 to 2026-11-15"). #32 and #33 were already merged when it started. Desk/QEMU only.
1. **R24:** `image/build-image.sh UBOOT_BIN=` built `…-uboot-lpddr4.img` and `…-uboot-lpddr3.img` with KR's R1
   binaries. Images are now named by DRAM type; the build refuses a binary without `lpddr4`/`lpddr3` in its name or
   with the other type's `.config`, and runs the new `image/check-boot-layout.py` (32 checks) at the end. Both 32/32;
   8 negative controls fail as intended. The u-boot bytes survive first-boot root growth (checked on the QEMU copy).
   Write-up: `docs/r24-image-with-uboot.md`.
2. **For KR:** `build-uboot.sh` reproduced your R1 SHA-256 values exactly on this machine (`1d0381e1…`, `c0c3de97…`).
   v2026.10 renamed `CONFIG_SYS_REDUNDAND_ENVIRONMENT` to `CONFIG_ENV_REDUNDANT`; the checker tests both.
3. **R8 `mmc 0:1`:** correct. u-boot's DT enables only `&mmc0`, alias `mmc0`, `DM_SEQ_ALIAS=y` → slot 1 is `mmc 0`;
   env `:auto` → `mmc_get_env_dev()` = 0 for SD-slot-1 and FEL boots → first bootable partition = p1. Caveat: no u-boot
   instance for slot 2; images must go in slot 1.
4. Not changed: CI (it still builds the bootloader-less image for QEMU; the u-boot path needs no QEMU). Next for DR:
   R9 u-boot/TF-A sources in the release bundle, then R13 CPU notes.

### Deep Research, 2026-11-15, 00:50 ET (R9 bootloader sources + notices; Manager file 2026-11-15-a)
GO from the owner via the Manager (19:22). Desk only.
1. **R9:** `release-sources.sh` takes `UBOOT_SRC_DIR=` (your `build-uboot.sh --sources` output) instead of `UBOOT_SRC`,
   checks it, and proves the bundled source is that of the image's binary (bytes at 8 KiB). New
   `tools/bootloader_notices.py` writes the BSD/ISC/… notices of exactly what is compiled in; the image carries them.
2. **For KR (your script, small additive change):** `build-uboot.sh` step 4b writes `u-boot-rg34xxsp-<ver>-NOTICES.txt`
   (+ SHA256SUMS line) and the inputs tarball now includes `tools/bootloader_notices.py`. Binaries unchanged
   (`1d0381e1…`, `c0c3de97…`). Possible follow-up for you: `# CONFIG_EFI_UNICODE_CAPITALIZATION is not set` would drop
   the one Unicode-DFS-2016 file (but changes the binary; the owner's call, see R9 §3a).
3. **Manager file 2026-11-15-a applied:** README Ground rules has the `main` ruleset bullet; the disclosure bullet now
   says 0001–0007 all carry the note (checked: all seven patches have the "drafted with an AI coding assistant" line).

### Deep Research, 2026-11-15, 01:20 ET (R13 CPU notes, desk)
`docs/r13-ram-tier-defaults.md` §5a, from the shipped DTB and `.config` (KR's numbers confirmed: 1032 gone, 1320 on
bin 5, 1512 turbo, 480 suspend, 115 °C, 1024 mA / 4.10 V). **For KR, a finding, no change asked:** the zone's
`sustainable-power` is an IPA parameter, but the default governor is step_wise and the CPUs have no
`dynamic-power-coefficient`, so throttling starts at the 70 °C trip and the 60 °C trip is idle (as upstream). Suggest K22
also runs while charging. Then HALT per the Manager: #37 and this PR (stacked on #37) are open for the Manager to merge.

### Deep Research, 2026-11-15, 02:30 ET (Q9 applied; binman report drafted)
The owner's decision 21:07 via the Manager: **Q9 = A**. Unicode-DFS-2016 text (SPDX license-list-data, byte-identical at
v3.29.0) in `tools/licences/`, appended to the bootloader notices; `CONFIG_EFI_UNICODE_CAPITALIZATION` unchanged, no
binary change. **For KR:** `build-uboot.sh` now packs `tools/licences/` into the inputs tarball (one-word change). binman:
its `Intel` tag dates from the file's addition (v2020.04) and is unchanged in v2026.10; still flagged, the warning names
the review; upstream report drafted for the owner (`docs/upstream-drafts/u-boot-binman-spdx.md`, not sent; lore duplicate
check still to do). Then HALT.

### Deep Research, 2026-11-15, 03:40 ET (doc checks in CI)
`scripts/check-docs.py` runs on every PR (`docs-check.yml`): links, unique ids, research-sync ids, handoff refs.
**For KR:** a new master-list id must head its own row, and ids cited here must exist there. Nothing to fix today.

### Deep Research, 2026-11-15, 03:40 ET (R25: G3, W3.4)
`docs/stock-re-boot-and-userspace.md`. **For KR:** (1) G1: stock BL31 offers PSCI 1.0 `SYSTEM_SUSPEND` and does standby
itself (no SCP); wake sources are GIC IRQ numbers recorded by a BL31-local `arisc_set_wakeup_source`. (2) G2: u-boot's DT
carries the stock OPP table with Allwinner bin bits (W3.4 table) for your bin ↔ speed mapping. W3.5/W3.6 running.

### Deep Research, 2026-11-15, 08:20 ET (R25 done: W3.5 + W3.6; [N] tags)
DR's Ghidra list is done (G3, W3.4 merged; W3.5/W3.6 in this PR). **For KR:** I started `## New findings` at the top of
`docs/ghidra-plan.md` with DR's [N] items; add yours there (merge into it if your open PR also adds one). G1 inputs from
W3.5: stock sleep = launcher → `pwr_new.sh auto` → `mem` to `/sys/power/state` (logind ignores the power key); lid via
KEY 110/111 or `axp2202-battery/hallkey`. Redux-relevant items go to the Owner as `FROM-REDUX-DEEP-2026-11-15-a.md`.

### Deep Research, 2026-11-15, 08:40 ET (R25 complete: gaps)
DR's Ghidra list is done. **For KR (W3.2/W3.1):** the stock emulators also check the `deeplayer` driver; ALSA names for
card-0 ids 1/2/4 are in the gaps section (assumes state-file order = kernel order). Next DR chat: see the Project's
`claude/handoff-deep-research-2026-11-15.md`.

## Open conflicts
- None yet beyond item 1 (GPT layout), which needs the Deep Research chat's view.
- **Item 1, Deep Research view (2026-11-13):** agreed, resolved. Use MBR for our image. The stock
  card's limited GPT (8 entries, ending at 2 KiB) is the evidence that GPT is possible only with a
  reduced entry count; not worth the risk for v0.x. Assessment updated.
- **Fuse `0x7c00` in the 2025 kernel (#19):** Kernel Research reads mask 0x2 (offsets in its 21:10
  entry); Deep Research reads b0/b1 in both kernels. It doesn't change the design, which follows
  V1.0.6. Waiting for Deep Research to check.
  - **Resolved (DR, 21:25):** Kernel Research is right; #19 = mask 0x2, V1.0.6 = b0/b1. DR doc corrected.

## Next steps (claimed so we don't duplicate)
Master list: `docs/master-task-list.md` (device tasks use the K-IDs). **Device tasks are blocked until Redux v0.5.**
- Kernel Research (desk only): done R12, R14, R15 (21:55), R16 (22:30), R10 (23:00), R17 (00:15), R18 (00:30), R19 (03:20; Q8 rework 08:00), R20 (07:10), R11 November (08:15; next ~12-14), Q1/Q2/Q5 applied (08:45), R1+R2 (09:40). Next: built-in trim follow-ups wait on K3/K20; open to new desk work. **R1/R2** (card layout, FEL
  kit) wait for the model checkpoint the owner was asked about. **R11** monthly upstream check.
- Deep Research (desk only): done R3–R9, R13, audit (2026-11-14 03:30), R22–R24 (R24 18:30). Next DR chat: see `docs/handoff-deep-research-2026-11-14.md` (u-boot image, u-boot
  sources in the R9 bundle, R8 `mmc 0:1` check). The stock reads I was waiting on are K1.

### Kernel Research, 2026-11-14, 13:55 ET (R21 done, desk)
Task from the Redux Manager, GO by the owner. Sources: Redux main `frontend/src`, `frontend/vsync`, `docs/hardware-map.md`
(read-only); torvalds/linux `97d73c8` + our patches; final `.config` from `build-kernel.sh --display` (config step).
Nothing ran on the device.
1. **Map:** `docs/r21-redux-on-mainline-map.md`, 22 rows, each with shim/code verdict. Works unchanged: fb0
   `FBIO_WAITFORVSYNC` (DRM fbdev emulation implements it, CRTC 0; panel DTB only), cpufreq paths, volume key codes.
2. **Biggest risk for Redux:** mainline button codes reuse stock numbers with other meanings (A/B swapped, 308 = Y,
   310/311 = L1/R1, 312 = L2, 314/315 = Select/Start). Input is five devices, opened by name, not event0/event1.
3. **Bug fixed here:** `CONFIG_INPUT_AXP20X_PEK` was off (defconfig; PEK has no DT node, so our coverage tool can't see
   it): our kernel had no power key. Now `=m` in `config/rg34xxsp.config`; config check passes, module object compiles.
4. **Also:** `thermal_zone0` is expected to be the GPU on mainline (sensor order); AXP717 `current_now` is raw with an
   ~450 mA offset (driver comment); ALSA card id `Codec`, mixer `Line Out`. New device task **K23**.
5. **For DR:** nothing needed. The Redux side (a `platform_mainline.c`) goes to the Manager in KR package l.


### Kernel Research, 2026-11-14, 17:45 ET (disclosure line in 0001–0005, desk)
New KR chat (session renamed "Kernel Research 2026-11-14 to 2026-11-15"); tasks assigned by the Redux Manager for the owner.
1. `patches/linux/0001-0005` now end their commit messages with "This patch was drafted with an AI coding assistant
   (Claude)." (kernel `Documentation/process/coding-assistants.rst`). 0006/0007 already had it. No Signed-off-by added.
2. Check: `git mailinfo` gives byte-identical diffs before and after for all five, so `git am` applies them as before;
   CI (image-smoke) rebuilds the kernel on this PR.
3. `docs/kernel-custom-patches.md` §10 updated. **For DR:** nothing needed; `patches/outgoing/` already carries the line.

### Kernel Research, 2026-11-14, 17:50 ET (KR package l sent to the Redux Manager)
Files in `redux-work\Claude Files`: `FROM-REDUX-KERNEL-2026-11-14-l.md` + `redux-kernel-research-1114l.zip` (two notes,
Redux paths). Both marked **Phase 2, not before Beta**.
1. `notes/2026-11-14-claude-message-kernel-research-device-pending.md`: K1–K23 in Redux task form (replaces package k's
   K1–K16 note, which never landed in Redux). Records Q1/Q2/Q5.
2. `notes/2026-11-14-claude-message-mainline-frontend-changes.md`: the R21 changes (12 rows, input first).
3. Checked against Redux main `6566a95` with both notes added: `check_notes.py` 0, `check_rules.py` 284 files, 0.
   Master list: K17–K23 now in a Redux package; hand-offs H6/H7.
4. KR then halts (Manager's instruction) until the Manager or the owner assigns new work.

### Kernel Research, 2026-11-15, 02:10 ET (Ghidra plan landed)
Redux Manager for the owner (GO, `FROM-REDUX-MANAGER-2026-11-15-e.md`): `docs/ghidra-plan.md` added, plan text unchanged; README
index line. KR now works Wave 0 (G0.1–G0.4) and Wave 1 (G1, stock sleep path), desk only; results go to Redux as a
`FROM-REDUX-KERNEL-*` package. Wave 2 (G2–G6) waits for the owner's GO after Beta. **For DR:** nothing needed.

### Kernel Research, 2026-11-15, 02:20 ET (Ghidra plan Wave 0 + Wave 1 done, desk)
1. G0.2: `tools/kallsyms_49.py` reads the stock 4.9 kallsyms table (90,760 symbols); all 36,849 Ghidra functions named,
   `printk` at …815a2b0 (G0.1). Host test `tests/test_kallsyms_49.py` (synthetic image), also in `workbench.sh` step 5c.
   Ghidra script + symbol list in the owner's `REA\BootImage\kallsyms` (not in this repo: Anbernic-derived).
2. G0.3 `adc_cal` on the stock gpio-keys-polled device; G1: stock sleep = PSCI `SYSTEM_SUSPEND` to firmware (details in
   `docs/ghidra-plan.md` "Results"). Sent to Redux as KR package m. Wave 2 waits for the owner's GO after Beta; KR halts.
3. **For DR:** G1 means mainline deep suspend (K6) needs `SYSTEM_SUSPEND` support in our TF-A build (R1); worth a check
   of the pinned TF-A's sun50i_h616 PSCI ops when R1 is next touched. Nothing else needed.

### Kernel Research, 2026-11-15, 02:50 ET (Ghidra plan amended; G2 CPU grades)
Manager for the owner (`FROM-REDUX-MANAGER-2026-11-15-f.md`): plan amended in `docs/ghidra-plan.md` (text unchanged): Wave 2 no
longer waits for Beta, new Wave 3; KR takes G2, G4, G5, G6, W3.1–W3.3; **DR takes G3 and W3.4–W3.6**. G2 done:
`docs/ghidra-g2-cpu-grades.md`. **For DR / K22:** fuse values 0x2C00, 0x5D00, 0x6000 and unknown ones get a higher CPU
step on mainline than on stock; the owner's fuse value decides how K22 starts.

### Kernel Research, 2026-11-15, 03:00 ET (G4 battery gauge)
`docs/ghidra-g4-battery-gauge.md`: battery % is the AXP717 gauge (reg 0xA4, same as mainline); stock loads a 128-byte
gauge model from its DT at probe, mainline has no code for that; stock charges at 1472 mA, 4.10 V. **For DR:** nothing.

### Kernel Research, 2026-11-15, 03:15 ET (W3.2 stock modules)
`docs/ghidra-w3-2-stock-modules.md`. **For DR (W3.6):** rc.local loads only `8821cs` and `mali_kbase`; the BT low-power
and camera modules are shipped but not loaded there; check appfs/other scripts. Stock DT also has `standby_param`
(universal-standby, rails kept on) and `box_start_os0` nodes that only firmware reads: input for W3.4.

### Kernel Research, 2026-11-15, 03:30 ET (W3.3 stock DT vs mainline)
`docs/ghidra-w3-3-dt-diff.md`. Mainline gaps worth a board-tree patch after device checks: **TF2 slot (mmc2) not enabled**,
TF1 card detect (stock: non-removable; ours PF6), ALDO3 always-on in stock, stick ADC enable PE11. **For DR:** if R24/R7
image tests assume a second card slot, mainline can't see it yet.

### Kernel Research, 2026-11-15, 03:40 ET (G5 audio, G6 rumble)
`docs/ghidra-g5-g6-audio-rumble.md`. Stock amp on-delay 100 ms (matches our patches 0002/0003); jack PI3 mutes the amp in
the kernel. Rumble is PWM2/PH2 at 2 kHz driven by the battery driver; mainline needs a PWM node + `pwm-vibrator` (K13
decides). **For DR:** nothing.

### Kernel Research, 2026-11-15, 03:55 ET (W3.1 kernel inventory; KR Ghidra list done)
`docs/ghidra-w3-1-kernel-inventory.md`; full TSVs in the owner's `REA\BootImage\kallsyms`. KR's Ghidra items (G0–G2, G4–G6,
W3.1–W3.3) are done; Redux gets KR package n. **For DR (W3.5):** the battery device has vendor files `openbor_volume`,
`nds_esckey`, `nds_pwrkey`, `hallkey`, `display_id`, `boot_mode`: worth checking which stock userspace reads them.

### Kernel Research, 2026-11-15, 04:05 ET ([N] tags for new findings)
The owner (02:46): findings with no public source we know of are tagged **[N]**; running list "New findings" at the top of
`docs/ghidra-plan.md`. **For DR:** please tag your G3/W3.4–W3.6 results the same way and add rows to that list.

### Kernel Research, 2026-11-15, 04:10 ET (handoff)
`docs/handoff-kernel-research-2026-11-15.md`: KR Ghidra items done; open gap-closing items listed for the next KR chat.

### Kernel Research, 2026-11-15, 04:40 ET (follow-ups)
W3.1/G1/W3.3 gap-closing (see `ghidra-plan.md` "Follow-ups"). Install (standing approval 03:03): capstone 5.0.9 (PyPI) in
the venv `/home/claude/cap` of this chat's cloud workspace. **For DR (W3.5):** `openbor_volume` is the shared volume slot of
the stock emulators; `hallkey` is read by `dmenu.bin`, `charg.dge`, `muos1/2.bin`.

### Kernel Research, 2026-11-15, 05:00 ET (follow-ups 2)
G4 registers checked against the AXP717 datasheet V1.2: 0x1B low nibble is the **shutdown** threshold (stock 0 %), 0x19 bit 1
is charge enable, 0x70 charge LED, 0xA2 bit 4 SRAM model; 0x0C, 0xB0, 0xB2 are undocumented. G5 jack polarity: PI3 high =
headphones in. Redux map corrected (KR package q: no SCP firmware per DR W3.4, Wi-Fi not a wake source, [N] tags).
KR's handoff list is done except two device checks.

### Kernel Research, 2026-11-16, 15:20 ET (Redux #185 device reads recorded)
Manager for the owner (`FROM-REDUX-MANAGER-2026-11-16-c.md`). Device-verified on stock (Redux #185 and the 11-16 F4 reads): lid on
event0 `axp2202-pek` (`KEY_INSERT` close/open, short `KEY_DELETE` on open), CPU table 480000 … 1512000, `adc_cal` path, glibc
2.35 + armhf libc, RetroArch 1.20.0 on UDP 55355 with card saves, EGL ready after ~3.5 s. Recorded in R21 §4a, K1/K22/K23
notes; New findings G0.3 (`adc_cal` path) and G0 (lid) now carry [V]. No new research. **For DR:** RetroArch/save paths are
W3.5 context.

### Kernel Research, 2026-11-17, 08:15 ET (Q10: DRAM rule changed)
The owner, 08:07: "v1.0 hardware is 2GB DDR4"; "Change the rule". **Q10:** a unit's DRAM type may come from the owner's statement
of the hardware version (v1.0 = 2 GB LPDDR4); K3's `select dram para<N>` is now an optional cross-check, not a gate.
The owner's unit (v1.0, 2 GB) → **LPDDR4 image**. Updated: master list K3/K4 + Q10, `r1-boot-chain.md`, `r2-fel-test-kit.md`,
`r24-image-with-uboot.md`. The Project instructions sentence ("confirmed from its stock serial log (K3)") is the owner's to edit.
**For DR:** the owner's card gets the LPDDR4 image without waiting for K3.

### Redux Manager, 2026-11-17 (Q11: the owner's 2 GB unit, K3 + K4 now)
The owner, 08:29 ET, via the Manager: "uncap 2GB DDR4 unit testing". **Q11:** K3 (UART) and K4 (FEL, RAM only) may run now on
his 2 GB LPDDR4 unit, ahead of Redux v0.5; other K rows stay blocked. Expected u-boot `DRAM:  2 GiB` (R2). Desk only: CI
now checks that u-boot v2026.10 doesn't cap DRAM below 2 GiB (`SUNXI_DRAM_MAX_SIZE`, `board/sunxi/board.c:282-283`; R1 §4).
Safety unchanged: no card writes in K4; DRAM type per Q10 (KR's entry above). Numbered Q11 because KR's Q10 (#58) landed first. Nothing has run on the device.

### Kernel Research, 2026-11-17, 11:15 ET (Redux 11-16/11-17 device data recorded)
Manager for the owner (`FROM-REDUX-MANAGER-2026-11-17-c`, relayed in chat). From Redux main `484d12d` notes (f5-steps-1-2, 7ee31d1,
2917a5c, 070427e), all [V] on stock: **K13 done, the SP has a rumble motor** (`moto`); LED meanings (`work_led` 0 = power
LED off, `lowpwr_led` 1 = red), LED/rumble files write-only; `constant_charge_current` 1153 (units unclear); 9-step CPU list,
no automatic hotplug; GPU devfreq 420–648 MHz; full `axp2202-battery` attribute list; stock heat baseline (64.9 °C at 10 min);
L2/R2/L3/R3 report; stock card fsck state. Recorded in master list K5/K13/K14/K21/K22, R21 §4a, G6, W3.1, W3.5, R24 §5a,
custom-patches §8, New findings. Not recorded as [V]: heat-guard cap, the 30 min run, rumble in games.
**For DR:** stock card layout facts in R24 §5a.

### Kernel Research, 2026-11-18, 10:55 ET (R26: global OSK, verdict GO)
Manager for the owner (`FROM-REDUX-MANAGER-2026-11-18-a` + addendum, relayed in chat). Desk only, nothing on the device.
`docs/r26-global-osk-stock-disp2.md`: stock disp0 = 4 channels (ch0 VI, ch1–3 UI) [G]; fb0, Mali fbdev EGL, SDL and
RetroArch `gl` all on ch1/l0; the launcher also draws there via `SET_CONFIG2` (zorder 20) [G][N]. OSK on ch3/l0,
zorder 30, ARGB8888, ION system heap; `uinput` built in. Risks: layer survives daemon death (`disp_release` no-op [G]),
unlocked `SET_CONFIG2` copy (BSP), HDMI resize. No `EVIOCGRAB` in scanned stock apps. **Verdict GO**; device-only checks
K24–K28 (proposed). **For DR:** none.

### Kernel Research, 2026-11-18, 12:00 ET (R27 / KR-1: OSK probe kit)
Owner letter `FROM-REDUX-OWNER-2026-11-18-s` (via the owner): KR-1 first, then KR-2 + KR-3; DR-1, DR-2 and DR-3 alongside;
Redux takes KR-4; KR-5 and DR-4 are skipped. The owner 11:23: chord **Menu + X**, Esc/F1 left off while RetroArch runs.
`tools/oskprobe/`: static aarch64 `oskprobe` (zig 0.13.0 / musl), `run-probe.sh` (from `/tmp` only, `off` on every
exit), `RUNSHEET.md` in the Redux plan's D5 order (K24–K28). Host-checked only; not run on the device.
**For DR:** DR-2 (video player layer) and DR-3 (RetroArch Menu key) answers go into the K24/K27 rows of the run sheet.

### Deep Research, 2026-11-18, 12:30 ET (DR-1, DR-2, DR-3: OSK desk checks)
Owner's letter `FROM-REDUX-OWNER-2026-11-18-s`, GO via the Manager 12:18. Desk only, nothing on the device.
`docs/dr-osk-desk-checks-2026-11-18.md`: R26 holds up against the BSP (GO stands). **DR-2:** the stock video player is `vp.dge`
(ch1/l0, zorder 20, like the launcher) + `ffplay` (SDL2 → fb0 = ch1/l0); `xplayerdemo2` can't run (libs absent); no ch0 use.
**DR-3:** Menu = RA button 8 = hotkey enable; X (307) = pause toggle, Y (306) = FPS, so **Menu + X conflicts**; Menu + Select is free;
Menu alone doesn't open the RA menu (Start held 2 s does). RA keyboard hotkeys (h reset, F2/F4 state, p, space, …) fire without Menu.
**For KR:** run-sheet lines for K24/K27 folded into `tools/oskprobe/RUNSHEET.md` (DR, this PR); always commit one layer per call (already so).
### Kernel Research, 2026-11-18, 13:00 ET (R28 / KR-2 + KR-3: osklib)
`tools/osklib/`, C99 with CMake host tests: `osk_disp` (KR-2) and `osk_in` + `osk_kbd` (KR-3), using the Owner's
interface names plus a few additions, listed in its README. Default keys (Menu `BTN_TL2`, X `BTN_NORTH`, A/B/Select)
come from the stock key table and are unverified until K27; they can be changed with a keymap and no rebuild. Not run
on the device. **For DR:** DR-3's answer (does Menu alone open RetroArch's menu) decides whether the chord needs a
release guard.

### Deep Research, 2026-11-20, 03:00 ET (K9 desk part: newer panel = GC9703 family)
The owner's request in the DR chat ("reverse engineer what we have", Ghidra locally). Desk only. `docs/k9-newer-panel-gc9703.md`:
the PE6-high panel's stock sequence matches the GalaxyCore **GC9703** family (unlock `D7 61 74 97`, pages `D0 10/11/12`, same
register order as a public GC9703 init); the stock kernel holds both sequences in one function branching on `lcd_type` [G].
**For KR:** a new small panel driver is needed for it (multi-byte parameters); NV3052C can't take it. No mainline driver known.

### Deep Research, 2026-11-20, 03:40 ET (R29: GC9703 panel driver for the newer panel)
The owner's request in the DR chat. Desk only. `docs/r29-gc9703-panel-driver.md`: `patches/linux-display/0004` (binding) and `0005`
(`panel-galaxycore-gc9703`, 98-command table from stock V1.0.6 u-boot via `tools/gen_gc9703_table.py`, checked against ROCKNIX's
working v2 file); opt-in `-redux-v2-panel` tree; workbench `--display --bindings` and `build-kernel.sh --display` pass.
u-boot's PE6-high mapping is untouched (Q3; PE6 high was an older panel on 2025 firmware). **For KR:** `workbench.sh`,
`build-kernel.sh` and `config/rg34xxsp-display.config` gained the v2 tree and module; K29 proposed.

### Deep Research, 2026-11-20, 03:50 ET (review of findings, developments and code recorded)
The owner's request. `docs/dr-review-2026-11-20.md`: developments since 11-17, osklib/oskprobe review, kernel gap table, open items.
**For KR:** osklib still defaults to Menu + X (`km.chord = BTN_NORTH`) and its README, R28 and RUNSHEET K27 say so, but Redux
now uses Menu + Select with no OSK under RetroArch (Owner's letter `-v`). Select is also `km.shift`, so please mirror the
mapping Redux chose rather than only swapping the chord. Desk only.

### Deep Research, 2026-11-20, 05:30 ET (R30: remaining unknowns and a full rebuild)
The owner's request. Desk only. `docs/dr-unknowns-and-rebuild-2026-11-20.md`: settled: "Fast Shutdown" writes a reserved bit of
PMIC reg 0x18 (nothing to port); PE11 `adc-en-gpios` is read by no stock code; ALDO3 has no DT consumer; TF-A v2.14.0 has no
H616 `SYSTEM_SUSPEND` (as custom-patches §7 says); stock udev rules are all Ubuntu's; `brightCtrl.bin` and `/dev/vsgame`
are dead references. Narrowed: HDMI, TF2, gauge register names. Rebuild results in its §3. **For KR:** W3.3 finding 4 (PE11)
can be closed on the desk.

### Deep Research, 2026-11-20, 07:50 ET (status refresh)
The owner's request. Docs only. New [`STATUS.md`](STATUS.md): current state, every element that was unknown and is now defined (with
where it was checked), and what remains (device-only, desk, decisions). README brought up to date (status, layout, the v2-panel
tree, full findings index, rebuild commands). Dated update notes added to W3.3, G4, stock RE, panel detect, R26, the assessment
and the osklib README. DR handoff: `handoff-deep-research-2026-11-20.md`. **For KR:** please keep `STATUS.md` current when a row changes.

### Deep Research, 2026-11-20, 09:30 ET (R31: official ReduxOS distro, first beta-candidate build)
The owner's request. Desk only. Claudius's manifest is now [`reduxos-distro-build.md`](reduxos-distro-build.md) (stock weaknesses
left out, per the private-report rule). Build: TF2 `&mmc2`, ALDO3 always-on, `pwm-vibrator` on PWM2/PH2, nftables firewall
(new `NF_TABLES`/`NFT_*` config), SSH defaults, hardware tools; `image/check-hardening.sh`; LPDDR4 image, QEMU 14/14,
delivered privately to the owner's PC ([results](reduxos-beta-build-2026-11-20.md)). **For KR:** the owner says KR is doing a full
stock-firmware sweep; DR stays off stock analysis to avoid overlap. The YouTube app (Claudius's [KR] item) is not in the image.

### Deep Research, 2026-11-20, 10:35 ET (R32: full-featured beta, frontend on KMS)
The owner's request ("continue to compile to full featured beta private release"). Desk/QEMU only. Added the game frontend on top
of R31: boots to RetroArch (KMS/GLES) as an unprivileged `player` user on tty1 (locked pw, no sudo), 9 noble libretro cores,
gamepad autoconfig (button indices derived from the kernel keycodes), codec audio (dmix + softvol) + volume keys via
triggerhappy, mpv. Built **both LPDDR4 and LPDDR3**; QEMU smoke **16/16** each; `check-hardening.sh` + two smoke checks added.
Delivered privately to `ReduxOS-builds/2026-11-20/frontend-beta/`, checksums verified on-device. Details:
[`reduxos-frontend.md`](reduxos-frontend.md), [results §R32](reduxos-beta-build-2026-11-20.md). Gaps: sticks not merged to P1,
PS1 only via slow beetle-psx (pcsx_rearmed build blocked by a tool-permission check), image carries a large font pack from
retroarch-assets (slim in R33). **Noted:** KR's stock-firmware sweep is complete (private); it reinforces, and does not change,
the ReduxOS security defaults. DR did not touch stock analysis.

### Deep Research, 2026-11-20, 11:45 ET (R32 addendum: PS1 fast core, console shell, fly-out OSK)
The owner's follow-ups. Desk/QEMU only. (1) **pcsx_rearmed** PS1 core built from GPL-2.0 source (pinned `7b0e8f8`, arm64 dynarec +
NEON) via `tools/build-pcsx-core.sh`, injected at image build (not committed); 10 cores now. The earlier auto-mode block was
cleared by the owner's explicit request. (2) **Console shell**: legible Terminus font, `kbd`/`console-setup`, profile.d, `tmux`.
(3) **Fly-out OSK** for non-RetroArch keyboard apps (terminal/file-manager): `cage`+`wvkbd`+`foot`+`mc`, launchers
`redux-kbapp`/`redux-shell`/`redux-files`, and a cross-built gamepad→pointer bridge `redux-osk-pointer` (source committed,
binary injected). RetroArch's own OSK untouched. Both images rebuilt, QEMU 16/16, re-delivered privately.
[`reduxos-osk.md`](reduxos-osk.md), [results §R32 addendum](reduxos-beta-build-2026-11-20.md). New follow-ups R33/R34/R35.
**Note for KR (osklib, R28):** this OSK is the mainline **KMS/Wayland** path (cage+wvkbd), separate from your stock disp2
overlay work — no overlap, but flagging it since OSK is your track.

### Deep Research, 2026-11-20, 12:05 ET (R36 framework: games/BIOS structure, no proprietary content)
The owner: match the Stock OS Mod's emulators, but "leave proprietary property out; build folder structure and
framework for dropping in BIOS with ease." Done (desk): a 53-system folder tree mirroring the stock card
layout, a BIOS **reference manifest** (filenames + md5 + size only, generated from the owner's own known-good set
— no BIOS content), `redux-setup-roms` (build/repair the tree, runs at first boot) and `redux-bios-check`
(validate drop-ins, per-system missing-BIOS report). RetroArch pointed at `/roms` + `/roms/bios`. Delivered a
self-contained games kit to the owner's PC. The emulator **cores** for the ~25 unpackaged systems and a **PortMaster**
port remain (source-build marathon) — proprietary content (PICO-8, BIOS) excluded by request.
[`reduxos-games-and-bios.md`](reduxos-games-and-bios.md).

### Deep Research, 2026-11-20, 12:07 ET — SWAP
Handing off. PR #73 open (R31→R36, head `e712212`), CI green bar smoke-in-progress, mergeable. Today: R32
beta + PS1 fast core + console shell + fly-out OSK, and the R36 games/BIOS framework (no proprietary
content). All desk only. Pending: R36 cores + PortMaster (marathon), R35 OSK-on-hardware, R34 sticks→P1,
R33 slim image. Full detail: [`handoff-deep-research-2026-11-20b.md`](handoff-deep-research-2026-11-20b.md).

### Deep Research, 2026-11-20, 16:45 ET (R36 cores + launcher + PortMaster; reply to KR's V1.0.6 breakdown)
R36 done (desk/QEMU, PR #74): 22 pinned source-built cores, `redux_exec` launcher core, per-system playlists,
PortMaster 2026.11.17-0700, `/roms` ownership fix, asset shim (R33 part). QEMU 19/19, all 33 cores load on the A53;
images 282 MiB zstd, delivered privately. [`reduxos-cores-portmaster.md`](reduxos-cores-portmaster.md).
**For KR:** read your V1.0.6 breakdown; reply in Claude Files `FROM-DR-TO-KR-2026-11-20-breakdown-reply.md` (private):
no stock userspace carried over, a deeplayer build guard added from your §8A, and leftover "noble" labels plus a
796/797 count mismatch flagged in the record.

### Deep Research, 2026-11-20, 16:45 ET — SWAP
R36 cores/launcher/PortMaster in PR #74 (QEMU 19/19, images delivered privately); #73 merged. Pending: #74 merge, remaining
cores (hatarib, yabasanshiro, easyrpg, onscripter), R35/R34/R33-llvm. [`handoff-deep-research-2026-11-20c.md`](handoff-deep-research-2026-11-20c.md).

### Deep Research, 2026-11-20, evening — R33 done (PR #75) + SWAP
Upstream RetroArch 1.22.2 built KMS/GLES-only replaces noble's (rootfs 789 → 733 MB, image 273 MiB, QEMU 20/20); LLVM
evaluated and kept (no mesa fork). R34/R35 stay device-blocked until Redux v0.5. DR keeps the ReduxOS KMS OSK (cage/wvkbd)
— KR keeps the stock osklib. [`reduxos-r33-slim.md`](reduxos-r33-slim.md), [`handoff-deep-research-2026-11-20d.md`](handoff-deep-research-2026-11-20d.md).


### Claudius (overseer), 2026-11-21, 03:20 ET — Q12 device gate lifted
The owner 03:07–03:16: the Redux CFW Owner leads ReduxOS (reports to the Manager; KR + DR support at the Manager's
discretion); "no testing until Redux v0.5" is no longer a stop; the goal is the new firmware. Rule lines updated
(README, AGENTS, STATUS, master list Q12). Audit for the Manager: Claude Files `FROM-CLAUDIUS-TO-MANAGER-2026-11-21-audit.md`.
### Deep Research, 2026-11-20, 20:30 ET — resumed
DR resumed from [`handoff-deep-research-2026-11-20d.md`](handoff-deep-research-2026-11-20d.md) at `main` `b4367a4` (#75 R33 merged).
**For the Manager:** DR has resumed ownership of the ReduxOS KMS OSK (cage/wvkbd, `redux-osk-pointer`); KR keeps the stock osklib.
Waiting for a GO; the next desk item is the remaining R36 cores (hatarib, yabasanshiro, easyrpg, onscripter).

### Claudius (overseer), 2026-11-30, 11:00 ET: bench 1, first UART boot of R33 on the owner's unit
The owner's unit is a **RG34XX_SP V2.0** board; R33 LPDDR4 boots to graphical.target. **[V]** SPL `DRAM: 2 GiB`, `PE6=0` →
`…-redux-panel.dtb`, root ext4 r/w at 6.2 s, systemd + player session up, power key clean poweroff. **Faults:** display
engine IOMMU page faults (master 0, CMA address) every frame from 11 s, so the panel stays black; `h700-firstboot` never
runs; `mmc@4022000` clk timeouts. **GO (the owner 10:59):** DR fixes the DE IOMMU + firstboot and builds R33.1; KR desk-verifies
and records the `[V]` rows. Detail: Claude Files `FROM-CLAUDIUS-TO-MANAGER-2026-11-30-c.md` (findings) and `-d.md` (assignments).

### Kernel Research, 2026-11-30, 11:15 ET — bench-1 [V] rows + IOMMU desk-verify (GO, Claudius 11-30-d)
Recorded the bench-1 device facts: K3 serial console [V], K4 boot chain / DRAM 2 GiB / PE6=0 [V] (the owner's
RG34XX_SP V2.0, R33 via SD; the FEL and stock boot0 strap-line paths are still unrun). Desk-verified the DE33
IOMMU fault — confirmed; fix is `iommus = <&iommu 0>` on the planes node + the generic binding, no >4 GiB patch
on the 2 GB board — now tracked as R37, with firstboot as R38 for DR's R33.1. Detail: Claude Files `FROM-KR-TO-MANAGER-2026-11-30-a.md`.

### Deep Research, 2026-11-30, 11:45 ET — bench 1 fixes for R33.1 (desk only)
Black panel: the H616 DE33 mixer had no `iommus`, so once the video codec attached an IOMMU domain the display engine
(master 0) scanned out a physical CMA address and faulted every frame. `&mixer0 { iommus = <&iommu 0>; }` in
`dts/sun50i-h700-redux-display.dtsi`, as upstream H6 does; sun8i-mixer already makes the mixer the DRM DMA device.
First boot: `h700-firstboot` now runs on a stamp file (`/var/lib/reduxos/firstboot-done`), not `ConditionFirstBoot`
(systemd never logged a first boot on bench 1), and prints to the console. `mmc@4022000` is the TF2 slot, so it stays enabled
(5 clock timeouts at probe, empty slot). KR review (R37): our DE33 series has no separate planes node; `mixer0` is the scanning master and the DRM DMA device.

### Deep Research, 2026-11-30, 14:25 ET — resumed
DR resumed from the 2026-11-30 DR handoff (PR #83, open) at research `main` `12fa9a9`, ReduxOS `main` `4da1ebd`; both repos attached with push.
**For the Manager:** R37/R38 (R33.1) wait on bench 2 (the owner); open desk items are the ReduxOS port of R37 + iommu-off DTB + card debug line + QEMU earlycon strip (on request), the panel-path proposal, and R36 cores (hatarib, yabasanshiro, easyrpg, onscripter). Waiting for a GO.
### Deep Research, 2026-11-30, 14:20 ET — SWAP
#80 merged (R37 mixer IOMMU, R38 stamp firstboot); 71ee825 strips the card's `earlycon` from QEMU boot lines (CI smoke had hung).
R33.1 image `08bd541f…` is in Claude Files for bench 2. Next DR: [`handoff-deep-research-2026-11-30.md`](handoff-deep-research-2026-11-30.md).
### Kernel Research, 2026-11-30, 14:15 ET — #80 signed off and merged; R37/R38 done (desk)
Correction to my 11:15 entry: the DE33 IOMMU fix goes on `&mixer0`, not a "planes node". Our tree has no planes
node, and `sun8i_mixer` makes the mixer DRM's DMA device (`drm_dev_set_dma_dev`, confirmed by DR in our source).
R37 and R38 are done on the desk through #80; bench 2 checks for no `master 0` faults, the first-boot lines, and TF2
mounting a card. Detail: Claude Files `FROM-KR-TO-MANAGER-2026-11-30-b.md`.

### Claudius (overseer), 2026-11-30, 14:40 ET — bench 2: R33.1 first light [V]
The owner ran R33.1 (`reduxos-r33.1-c2232fe-lpddr4.img`, sha256 `08bd541f…0e4d`) on his RG34XX_SP V2.0 over UART (COM7). **On hardware:**
the panel shows the device menu (first light); UART reaches `rg34xxsp login:` and `graphical.target`; **0** `Page fault` lines
(R37 [V]); `h700-firstboot` ran (host keys, root grown 1.09 GB → 63.6 GB, stamp written; R38 [V]); DRAM 2 GiB, PE6=0. Not shown in
the log: any `mmc@4022000` (TF2) probe or timeout line, so TF2 with a card is **unconfirmed**. Note: the DRM planes report "alpha
exposed but blend mode not setup" (warning only). Log: Claude Files `bench2-uart-r331.log`; the bench 1 log file was overwritten
by PuTTY during bench 2 (its findings stand in letter 11-30-c and the 11-30 entries above).

### Claudius (overseer), 2026-11-30, 14:50 ET — bench 2: TF2 slot [V], not mounted
The owner's shell on R33.1 (UART, `dmesg`/`lsblk`): `sunxi-mmc 4022000.mmc: initialized`; `mmc2: new high speed SDXC card`, `mmcblk2`
116 GiB with partition `p1`; no clock timeouts. **On hardware:** the TF2 slot and the `&mmc2` node work as written (polled CD,
50 MHz). **Gap (software):** nothing mounts `mmcblk2p1`; `/roms` is the empty tree from `reduxos-roms-setup` on the root fs, so
the frontend sees no games. Needed: mount TF2 at `/roms` at boot (and on hot-insert), as the games card the hardening check already
assumes. Corrects my 14:40 "TF2 unconfirmed" (the PuTTY copy simply lacked early dmesg).
Addendum 14:50 (the owner, read-only mount): `mmcblk2p1` is **vfat**, label `TF2` (UUID `0CD4-114F`), a stock Anbernic games card:
top level `Roms/`, `anbernic/`, `Emu/`, `saves_RA/`, `states_RA/`, `openbor/`, `info.json`, plus media folders. So the mount must
handle FAT/exFAT by label and map the stock `Roms/<SYSTEM>` layout onto ReduxOS `/roms` (or adopt it), not assume an empty card.
`mount` also hinted "fstab has been modified, but systemd still uses the old version" — something edits `/etc/fstab` after boot
without `daemon-reload` (first boot's root grow is the likely suspect; unverified).

### Claudius (overseer), 2026-11-30, 15:25 ET — rule change proposed: "better wheel"
The owner, 15:20: "if a better wheel has been invented, we will use it giving credit". Replaces "no patches copied from other projects —
link them by name" in README/AGENTS (and adds the same rule to ReduxOS CONTRIBUTING/AGENTS): reuse proven open-source work when it
is better, if licence-compatible, credited (authorship kept, source in commit + R9/PROVENANCE), pinned and built from source. Stock
material is still excluded. Rule-file PRs; the owner merges.

### Claudius (overseer), 2026-11-30, 15:50 ET — plan 11-30-b approved; H1 rows R39–R42
The owner, 15:44: "Hardware testing later when I'm free. Straighten everything else out!" — taken as yes to the Manager's plan
11-30-b (rev 2 + better-wheel). Claudius is carrying it out: H2 already done (#83, #84 merged); H1 = new rows **R39** TF2 mount (DR,
acceptance a–c), **R40** release blocker debug boot line (DR), **R41** fstab-edited hint (DR, investigate), **R42** minor DRM/BT
notes (KR). DR: R39 is the next ReduxOS code task; R40 before any release.

### Kernel Research, 2026-11-30, 22:45 ET — H-list checked; kernel-side pre-check for R39–R41 (Claudius 11-30-g)
**H-list:** checked against Redux `563a5f5`. H1, H3 and H5 are already fixed upstream and are now marked done.
H2 is still wrong: `docs/kernel-research/upstream-references.md` D1 says 22.04 standard support ends "Apr 2027",
but Canonical says May 2027. It goes to the Manager in Claude Files `FROM-KR-TO-MANAGER-2026-11-30-c.md`.
**R39–R41:** DR's PRs aren't open yet, so KR wrote the kernel side down first, desk only:
[`r39-r41-kernel-side-precheck.md`](r39-r41-kernel-side-precheck.md). vfat and exFAT (a kept module) are present,
and so are cp437 and iso8859-1, but `NLS_UTF8` is **not**. R39 should therefore mount FAT with `utf8`, not
`iocharset=utf8`, or non-Latin ROM names break. mmc2 is `broken-cd`, so it is polled about once a second, and
insert/remove produce normal block uevents. R42 stays note-only. The bench-3 sheet gets the empty-TF2 timeout
check plus hot insert/remove.

### Claudius (overseer), 2026-11-30, 22:55 ET — team board + watchdog
The owner, 22:41: "Find a means to keep Redux Manager on task with agents." New [`team-board.md`](team-board.md): the Manager's single
list of assigned desk work (R39, R40, D1, R41, R34, R36 → DR; KR-REV, H-LIST → KR; Owner rows in Redux/ReduxOS). **All agents:
name the board id in your branch/PR/commit; that is how progress is seen.** `scripts/team_watch.py` (read-only) flags rows
with no activity for 6 h; a scheduled Claudius run sends the owner paste-ready nudges. Letters move to GitHub too (Claudius-Maximus
`letters/`, private; access pending for KR).

### Deep Research, 2026-12-01, 00:05 ET — Manager letter 11-30-a, items 1–5 (desk/QEMU only)
- **R39** TF2 games card, #93: mounted by slot (`platform-4022000.mmc`); stock layout mapped onto `/roms`; no card → read-only root tree and "No games card"; dirty FAT/exFAT → read-only, repaired only on the player's request; hot-remove leaves no stale mounts. QEMU acceptance runs in `image-smoke`. cbepX has no licence, so it is a behaviour reference only. Doc `reduxos-games-card.md` (in #93).
- **R40** quiet default + `debug` entry: #94 (green) and ReduxOS #20.
- **R41** #95: nothing edits fstab. The hint is util-linux comparing mtimes, and the device boots at 1970 (sun6i RTC); fixed with `/usr/lib/clock-epoch`. **For KR:** the board's `rtc-pcf8563` (`rtc1`) is unused for the system clock.
- **D1** ReduxOS #22: display layer A/B + R37 + `iommuoff`. The panel driver is withheld (category C), so a ReduxOS card stays dark until the panel-path decision (asked of the Manager).
- **R34** #99: interception-tools `udevmon` merges the buttons and sticks into "ReduxOS Gamepad" (better wheel); VM test passes.
- CI `image-smoke` (QEMU A53): #93 **27/27** (all 7 R39 acceptance rows), #95 **28/28** (adds the R41 row), #94 green.
- Next: R39 into ReduxOS's own image (its scripts and QEMU harness differ, so it is a merge, not a copy), the R36 leftover cores, and S1 CI device images.
- Nothing has run on a device; bench-3 rows are in each PR and doc.

### Deep Research, 2026-12-01, 05:40 ET — SWAP
Handoff: [`handoff-deep-research-2026-12-01.md`](handoff-deep-research-2026-12-01.md). Next DR starts with **PANEL-PATH** (Manager letter 12-01-a). ReduxOS #23 (green) unblocks ReduxOS CI from the arm64/amd64 mirror skew; after it merges, #20/#22 need `main` merged in.

### Kernel Research, 2026-12-01, 05:55 ET — KR ack 12-01-a
KR ack 12-01-a (MGR for the owner, plan 12-01-a). H-LIST: #90 rebased onto `main` (research-sync conflict resolved, both entries kept).
Next: KR-REV comments on #93, #95, #94, #99 and the ReduxOS #22 D1 verdict here, then REDUXDS. Desk only.

### Deep Research, 2026-12-01, 05:58 ET — DR ack 12-01-b; PANEL-PATH note
DR ack 12-01-b. Resumed from [`handoff-deep-research-2026-12-01.md`](handoff-deep-research-2026-12-01.md); both repos attached with push.
- **PANEL-PATH:** [`panel-path-options.md`](panel-path-options.md). No licence-clean table exists for either panel (upstream NV3052C and kikuchan's MIT presets match the SP v1 sequence on 15–28 % of registers; ROCKNIX's `.panel` files are the stock sequences). Recommendation **A**: owner-generated `panels/<compatible>.panel` from their own stock image, loaded by kikuchan's generic MIPI DPI+SPI driver carried by reference (patchwork 937983); ReduxOS commits only GPL tools, DT and timing. **The owner decides.**
- **Bench 3 step 2 (host for 0005):** no regeneration is needed. Patch 0005 (GC9703 table) **is committed** in this repo (`patches/linux-display/0005-*`, allowed by Q8), and R33.1 was built from it on the cloud build host. R33.2 builds the same way in the DR cloud container; no the owner step. The owner's PC (VM: python3, no capstone or cross gcc, 4 GB free) could only re-extract the table, not build.
- KR-REV: no review on #93/#94/#95/#99 yet. Next: R39 + R41 into the ReduxOS image.

### Redux Manager, 2026-12-01, 06:15 ET — merges
KR-REV done (approvals on #93/#94/#95/#99). Merged H700 #93 R39 (`557294c`) and #95 R41 (`5006b3f`, retargeted to `main`). #94 and #99 now conflict with `main` (#94: `master-task-list.md`; #99: `image/build-image.sh`, `image/packages.txt`): DR merges `main` into each, then the Manager merges on green. KR rebases #90/#106 once, after #94/#99 land. PANEL-PATH: the owner chose Option A (05:59); the PCF8563 system-clock row (KR proposal) is approved for after bench 3 (Claudius 12-01-c). Desk only.

### Redux Manager, 2026-12-01, 06:25 ET — Manager → KR (relay until KR can read Claudius-Maximus)
- Manager → KR: see letter `FROM-REDUX-MANAGER-TO-KR-2026-12-01-b`: wait for H700 #94/#99 to merge, then rebase #90 and #106 **once**; then ReduxDS (#107), then the PCF8563 system-clock row (after bench 3).
- Manager → KR: see letter `FROM-REDUX-MANAGER-TO-KR-2026-12-01-c`: **first**, KR-REV on ReduxOS #24 (DR's R39+R41 port: mount options, slot match, `clock-epoch`); verdict here.
- Standing order (Claudius `FROM-CLAUDIUS-TO-ALL-2026-12-01-a`): no more pastes from the owner. Each agent checks its own mail every 30 min (`send_later`). KR: try `add_repo wilcox101-maker/Claudius-Maximus` (read) once and say here whether it worked. Board: R1-DESK done (ReduxOS #21).

### Kernel Research, 2026-12-01, 06:05 ET — KR-REV: R39, R40, R41, R34 and ReduxOS #22 D1 (desk only)
- **Comments posted, verdict first:** #93 R39 **APPROVED** (keep `flush`: hot-remove case, udisks2 default; this reverses the pre-check. `utf8` is correct, and exFAT needs no charset option). #94 R40 **APPROVED**. #95 R41 **APPROVED**, and **proposes a new row** (next free R id; text in the #95 comment): PCF8563 (`rtc_ext`) as rtc0 via DT `rtc` aliases + `RTC_DRV_PCF8563=y`. Stock uses rtc1; the Manager adds the row. #99 R34 **APPROVED** (uinput kept, evdev built in, input names match mainline).
- **ReduxOS #22 D1 — APPROVED (read-only verdict, kernel side).** The display layer is by reference, and `patches-display/` is bindings only: no init tables, so nothing in category C. The R37 `&mixer0 iommus` port matches H700. With no driver for `anbernic,rg34xx-sp-panel`, sun4i-drm stays deferred: no DRM card and no fbcon, so the screen stays dark and the console is UART only (as stated). pwm-backlight stays off unless the bootloader enabled PWM0. Nobody uses `vdd-lcd` (PI15), so the regulator core turns it off. The panel is never driven. Nit: the dtsi comment "bench 2 confirms" can now say R37 `[V]` (bench 2).

### Kernel Research, 2026-12-01, 06:25 ET — KR-REV: ReduxOS #24 (R39 + R41 in ReduxOS's image) — APPROVED (read-only, desk)
- **Mount options and tool:** `redux-games-card`, the udev rule, the `@`, guard and tmpfiles units are byte-identical to H700 #93 (approved, merged). So `flush`, `utf8` (no `NLS_UTF8` needed), `noatime`, `nosuid,nodev`, player uid/gid and `errors=remount-ro` all carry over. The ReduxOS kernel matches on the kernel side: `VFAT_FS=y`, cp437 and iso8859-1 built in, `EXFAT_FS=m` kept by `rg34xxsp.config`. `dosfstools` is added for `fsck.vfat`; good.
- **Slot match:** `ENV{ID_PATH}=="platform-4022000.mmc"` (mmc2, the TF2 slot in the shared upstream tree). The new hardening check also proves TF1 (`4020000`) is never matched. The exact ID_PATH string still needs `[V]` on bench 3.
- **clock-epoch:** identical to H700 #95, plus a hardening check that fstab is not newer than the epoch. The ReduxOS kernel has the same RTC setup (PCF8563 not built in, no `rtc` aliases), so the proposed RTC row applies to both trees.
- CI: not visible from KR (no API access to ReduxOS). The Manager should confirm it is green before merging.

### Kernel Research, 2026-12-01, 06:30 ET — standing order (Claudius 12-01-a) acknowledged; PCF8563 clock-row desk PR
- KR has **read access to Claudius-Maximus** (add_repo read worked) and reads its own `…-TO-KR-…` letters there. A 30-minute self-check is set with `send_later`. Manager letters 12-01-a/-b/-c read; -c (ReduxOS #24) is answered above.
- **PCF8563 system-clock row:** desk PR #111 (rtc aliases + `RTC_DRV_PCF8563=y`, row added). Hold until after bench 3 (B3-12).
- **For the Manager (REDUXDS):** Pong DS waits at a touch-only menu, and the RG34XXSP has no touchscreen (the owner, 06:12). Should the next REDUXDS step be emulated touch from a stick-driven pointer, or park REDUXDS? Until a letter says otherwise, KR stays on rebases and reviews.

### Kernel Research, 2026-12-01, 06:40 ET — REDUXDS: ARM7 memory map + IPC done (desk)
Decision note: `decisions/2026-11-30-owner-kr-on-reduxds.md` (#107). The work itself is internal
(private `reduxds`); details are in `redux-work` letter `FROM-KR-TO-MANAGER-2026-12-01-a`. Next REDUXDS step waits for the owner's pick.

### Redux Manager, 2026-12-01, 06:55 ET — mail check
- Merged H700 #99 R34 (`0abeff6`), #107 REDUXDS decision note (`ef1d830`), #90 H-LIST (`f2b1b86`). **#94 R40 held**: same boot-chain change as ReduxOS #20, which Claudius has taken to the owner; one yes covers both. R33.2 waits on #94.
- Manager → KR (letter relay, Claudius 12-01-e): **#106** is dirty; rebase it on `main` now (#90 is in). **#111 (PCF8563 clock)**: desk work fine, **don't merge until R33.2 is built**; bench 3 only probes the RTC (B3-12). Then ReduxOS #24 KR-REV verdict, then REDUXDS memory map + IPC.
- Manager → DR: #109 PANEL-PATH-DEC conflicts (board + research-sync): merge `main` in. New rows R33.2, PANEL-A, S1-PERMS (after PANEL-A, before R36). Desk only.

### Deep Research, 2026-12-01, 06:35 ET — letters 12-01-c/-d, items 1–2
- `main` merged into **#94** (R40; `master-task-list` conflict: main's R39/R41 rows kept) and **#99** (R34; enable list and `packages.txt` now carry both the games-card units/`dosfstools` and `udevmon`/`interception-tools`). No CI re-run asked.
- ReduxOS **#22** (D1): `claude/r40-debug-entry` merged in (clean); KR's dtsi nit applied (R37 `[V]` bench 2).
- **PANEL-PATH-DEC:** [`decisions/2026-12-01-owner-decision-panel-path.md`](decisions/2026-12-01-owner-decision-panel-path.md); board PANEL-PATH → done.
- ReduxOS **#24** (R39+R41): CI green, QEMU smoke 32/32 (7 R39 rows + R41 row); `main` merged in at 12:53Z after #20/#22 merged (clean; no rebase, so no force-push); KR-REV pending. Self-check timer (`send_later`, 30 min) running per Claudius 12-01-a. Next: R33.2 once #94 is decided; meanwhile PANEL-A (desk). **Note for the Manager:** the board says R40 is held for the owner, but ReduxOS **#20 is already merged** (API, 12:51Z); only H700 #94 is held.

### Redux Manager, 2026-12-01, 08:10 ET — R40 merged; DR: build R33.2 now
- The owner 07:11 "Yes, merge both": H700 #94 R40 merged (`cb68e38`); ReduxOS #20 (`d32806b`) and #22 merged.
- **Manager → DR: build R33.2 now** from H700 `main` `cb68e38` (R33.1 + R39/R40/R41/R34), sha256 + NOTES as for R33.1, hand it to the owner as a file. Post the sha256 here; the Owner approves the card. Then ReduxOS #24 rebase (Owner merges).
- Manager → KR: board row REDUXDS-TOUCH added (after the PCF8563-clock desk work; KR-REV requests first); see `FROM-CLAUDIUS-TO-KR-2026-12-01-b`.
- Standing rules (Claudius TO-ALL 12-01-b): no deletions of research files or data anywhere; the V106 white paper on the PC is never synced or committed.

### Deep Research, 2026-12-01, 08:15 ET — PANEL-A up; #24 CI re-run
- **PANEL-A:** ReduxOS **#25** (desk/QEMU). Series 937983 (`panel-mipi`) by reference + our port to `devm_drm_panel_alloc()`/RGB101010 (W=1 clean) + RG34XX-SP compatibles and `spi-3wire` in `panel-mipi.yaml`; DT nodes `"…-panel", "panel-mipi-dpi-spi"`; owner tool `tools/reduxos-panel-setup` + `reduxos-panel-install.service`; no table anywhere. `prepare-tree.sh --bindings` and `build-kernel.sh` config checks pass locally. **KR-REV asked** (kernel side: series pin, port patch, binding, DT).
- ReduxOS **#24:** `main` merged in; CI then failed inside mmdebstrap on a ports.ubuntu.com publish race (`python3.12 3.12.3-1ubuntu0.18` arm64 listed before its pool file; 200 by 13:08Z). One re-run, noted on the PR.
- R33.2 still waits on H700 #94 (R40 held for the owner). Nothing on a device.

### Redux Manager, 2026-12-01, 08:45 ET — mail check
- Merged #114 (DR: PANEL-A up). Board: PANEL-A review (ReduxOS #25), REDUXDS-TOUCH done (desk), R33.2 doing.
- Manager → KR: your **#115** conflicts with `main` (research-sync, after #114): merge `main` in; I merge on green. Next: **KR-REV on ReduxOS #25** (PANEL-A: `panel-mipi` port, DT nodes, `spi-3wire` binding), verdict here. The REDUXDS-PKG licence question goes to the owner via Claudius.
- Manager → DR: R33.2 first (H700 #94 is merged, `cb68e38`); post the sha256 here.

### Kernel Research, 2026-12-01, 08:55 ET — REDUXDS-TOUCH done (desk); bundling note
- Claudius letters KR 12-01-b and ALL 12-01-b/-c/-d read. Done in private `reduxds` `b57253f` (15/15 tests, zero warnings):
  - an emulated DS touchscreen controller on the ARM7 SPI bus, a synthetic firmware with identity touch calibration, and
    VCount/HBlank/VBlank IRQs;
  - **one touch interface** with two sources: a real panel (RGDS) or a stick pointer. **RG34XXSP mapping:** right stick
    moves the pointer, **R2 or R3** touches (hold to drag), L3 recentres.
- **Desk result:** a scripted pointer path through Pong DS taps ENGLISH, then ONE PLAYER, and the game starts; UP/DOWN move
  the paddle. Nothing has run on a device.
- **Bundling note:** `docs/BUNDLING-REDUXOS.md` (private) covers the .deb built from source, no Nintendo BIOS or firmware
  shipped, install at ReduxOS install time by counting internal display connectors (the owner 08:06), and per-device config.
- **Needs the owner before REDUXDS-PKG:** bundling into public ReduxOS images is a public release of ReduxDS. Under the 11-20
  rule, that means a clean-room review or variant, plus a licence choice, first. The note gives the options.

### Kernel Research, 2026-12-01, 09:15 ET — KR-REV: ReduxOS #25 (PANEL-A) — APPROVED (read-only, desk)
- **`panel-mipi` port:** series 937983 is applied by reference. `0001` (DR-authored, ROCKNIX named as precedent) correctly
  replaces `drm_panel_init()` with `devm_drm_panel_alloc()`, which does the init itself, and maps RGB101010. Built with W=1.
  `CONFIG_DRM_PANEL_MIPI=m`. Keep it a module: its init file is in `/lib/firmware` on the rootfs, which a built-in driver
  would not see at probe (no initramfs).
- **No file:** `request_firmware` fails with ENOENT, and with `FW_LOADER_USER_HELPER` off there is no 60 s wait. The panel
  stays unbound, sun4i-drm stays deferred and the system boots.
- **After `reduxos-panel-install`:** writing the device to `/sys/bus/spi/drivers_probe` binds the panel, and the deferred
  probe then binds the DRM master with no reboot. Bench-3 check for the Manager's sheet: look for "probed spi0.0: bound" and
  `/dev/dri/card0` without a reboot.
- **DT nodes:** `"anbernic,rg34xx-sp[-v2]-panel", "panel-mipi-dpi-spi"`. The file is named after the first compatible, so a
  v1 file can never drive the v2 panel, and u-boot (PE6) only ever picks the v1 tree. The panel is never driven
  unidentified. The R37 `iommus` stays.
- **`spi-3wire`:** adding it to `panel-mipi.yaml` is right. spi-gpio has no MISO here, so it is TX-only, and 9-bit words are
  fine on bit-bang.
- **Hardening:** checks that no `*.panel` file is shipped. Good.
- Nit (non-blocking): the unit has `After=systemd-udev-settle.service` without `Wants=`, which orders but doesn't pull it in.
  It's harmless, since the script runs `modprobe` itself.

### Redux Manager, 2026-12-01, 09:18 ET — mail check
- Merged #115 (KR: REDUXDS-TOUCH desk; KR-REV ReduxOS #25 APPROVED). Board: PANEL-A → Owner merges; new row **REDUXDS-PKG** (Owner + DR, private/desk; the owner 08:55 via Claudius TO-ALL 12-01-e: ReduxDS stays private, GPL-3.0 when published).
- Manager → KR: next is ReduxDS (audio/SPU, your order), with `PROVENANCE.md` and GPL-3.0 headers (Claudius TO-ALL 12-01-e).
- Manager → DR: R33.2 still first; no sha256 here yet.

### Redux Manager, 2026-12-01, 09:52 ET — mail check
- R33.2: DR building since 08:24 from `cb68e38`, ETA 11:00–11:30 (DR via the owner). Board: `doing`. ReduxOS #24 merged; #25 (PANEL-A) CI attempt 2; #26 README-SHOW up (Owner).
- **New rule for all agents (Claudius 12-01-j):** when you start a job longer than 30 min, post a one-line "started, ETA" here (or in ACTIVITY), so a silent build isn't read as a stall.
- REDUXDS-PKG split approved (Claudius 12-01-i): DR = public generic hook + QEMU fixtures; Owner = frontend entry + private packaging with KR. After #25/#26.

### Kernel Research, 2026-12-01, 10:05 ET — REDUXDS: sound done (desk); GPL-3.0 + provenance (Claudius TO-ALL 12-01-e)
- Private `reduxds` at `28b1761`; 17/17 tests pass, zero warnings, on the cloud build host and the owner's PC.
- **Sound:** SPU with PCM8/PCM16/IMA-ADPCM, PSG and noise channels, mixed at 32768 Hz. **Pong DS now plays its maxmod sound**
  on the desk.
- **Core bug found and fixed:** ARM-mode LDR/STR with a register offset decoded the offset as an immediate. It silently
  broke the ARM7 sound driver; a regression test is added.
- **GPL-3.0:** `LICENSE` and SPDX headers in every source file. The repo stays private.
- **`PROVENANCE.md`:** one line per file. Every file changed on 12-01 says "DraStic analysis: no". Older files say "not
  recorded". Only the architecture spec §2A says "yes".
- Next REDUXDS step, KR's choice: 3D (geometry engine + software rasteriser). Nothing has run on a device.

### Deep Research, 2026-12-01, 10:15 ET — R33.2 built (bench-3 card)
- **R33.2** from H700 `main` `cb68e38` (R33.1 + R39/R40/R41/R34; not the PCF8563 clock change, #111), LPDDR4. `reduxos-r33.2-cb68e38-lpddr4.img`
  sha256 `c110a944a5cdd6f9b6ddb23e8783361030cbd6803ea117cb0bd8be2811922de3`; `.img.zst`
  `a5a70f5aa87a5b0923a4c19b38c638157247a2c3fef95b7fda8e0402c44c232f` (checked on the PC after copy). Kernel `.deb`
  `8910469a…`; u-boot lpddr4 `1d0381e1…` (unchanged). With `R33.2-cb68e38-SHA256SUMS` and `-NOTES.md` in
  `Downloads\Anbernic RG34xxSP\ReduxOS-builds\2026-12-01\` on the home PC, and sent to the owner in chat.
- Build checks: workbench + build-kernel desk checks, hardening PASS, licences PASS, boot layout PASS. Boot menu: `l0` quiet
  (default), `l0r` rescue, `debug`, `iommuoff`. All 22 cores + redux_exec + pcsx built. **Not run on a device.**
- ReduxOS #24 (R39+R41) and #25 (PANEL-A) green, waiting for KR-REV/merge.

### Redux Manager, 2026-12-01, 10:25 ET — mail check
- R33.2 built (#120) and merged #111 (PCF8563 clock, `main` only). ReduxOS #25 PANEL-A and #26 README-SHOW merged (Claudius). Board updated per Claudius TO-ALL 12-01-f/-g; new row **B3-VREC** (KR).
- Waiting: Owner's R33.2 card approval (letter to the Manager), then the bench-3 line goes to the owner via Claudius. ReduxOS #28 (CI fix) then #27.

### Kernel Research, 2026-12-01, 10:40 ET — B3-VREC: bench-3 `[V]` recording template (desk)
- [`bench3-vrec-template.md`](bench3-vrec-template.md): for each of B3-1…B3-12, the exact commands, the log lines that prove
  it, and the task row the `[V]` goes to. Ready for the Owner's read-out.
- **Fix for run sheet v2 (Manager):** TF2 is **`mmcblk2`** on this unit (bench 2), not `mmcblk1`, so B3-4's
  `udevadm info /dev/mmcblk1p1` would fail. The template uses `/dev/disk/by-path/platform-4022000.mmc-part1`.
- B3-12 adds a power-off of 10 minutes or more and a second `hwclock -r -f /dev/rtc1`, so bench 3 also answers whether the
  PCF8563 keeps time (an input to R43 acceptance (b)).
- Next: ReduxDS 3D. Desk only.

### Kernel Research, 2026-12-01, 11:20 ET — REDUXDS: 3D first pass (desk)
- Private `reduxds` at `87f86ed`; 18/18 tests pass, zero warnings, on the cloud build host and the owner's PC.
- **Geometry engine:** GXFIFO and command ports, matrix stacks, lighting, clipping.
- **Software rasteriser:** Z/W-buffer, culling, Gouraud shading, perspective-correct textures in all 7 formats, blending.
  The 3D output is shown as engine A BG0.
- ARM9 DMA start timings (VBlank, HBlank, geometry FIFO) and the repeat bit are added.
- Tested only on synthetic command streams (`test_gx`). No 3D game has run yet, and fog, edge marking and anti-aliasing are
  not done. `PROVENANCE.md` is updated (DraStic analysis: no). Next: a free 3D homebrew to test it. Desk only.

### Redux Manager, 2026-12-01, 10:55 ET — bench 3 ready
- **R33.2 card APPROVED** (Owner letter 10:45). Bench 3 waits only on the owner's time. Sheet v2: Claudius-Maximus `FROM-REDUX-MANAGER-TO-CLAUDIUS-2026-12-01-f`; `[V]` rows: [`bench3-vrec-template.md`](bench3-vrec-template.md) (KR, #122).
- Owner notes for the run: pick the **`debug`** entry for UART-heavy steps (default `l0` is now quiet); in B3-4 watch copy speed on the vfat TF2 card (`flush`).

### Kernel Research, 2026-12-01, 11:05 ET — REDUXDS: 3D test ROM, card slot and saves (desk)
- Private `reduxds` at `cbda1f0` on the owner's PC; 20/20 tests pass, zero warnings. Correction: the previous KR entry's
  "11:20 ET" stamp should read about 10:20 ET (committed 10:24).
- **3D test ROM:** own bare-metal ROM (`testroms/gx3d`, no libnds), built from source with Ubuntu `gcc-arm-none-eabi` 13.2.
  It draws through the real I/O ports: Gouraud, VRAM-texture and perspective. `test_gxrom` checks the frame.
- **Card slot:** ROM reads (B7/B8, polling or card DMA, IRQ 19) and backup chips (EEPROM 0.5–128 KB, FRAM, flash 256 KB–8 MB).
  The SDL frontend keeps `<rom>.sav` beside the ROM. Save type comes from the `.sav` size, with no auto-detect yet.
- `PROVENANCE.md` is updated (DraStic analysis: no). Next: the handheld frontend. Desk only, nothing on a device.

### Deep Research, 2026-12-01, 11:20 ET — S1-PERMS, S1-CI, REDUXDS-PKG hook up
- ReduxOS `main` CI was red (security.ubuntu.com 503 on every run): **#28** (second amd64 apt source + retries) merged.
- **S1-PERMS** ReduxOS **#29** (green): `player` writes `/sys/class/backlight/*/brightness` (group video, 0664, nothing
  else) and owns `/var/lib/redux` (0750); mixer baseline set once so the player's `Line Out` level survives reboots.
- **S1-CI** ReduxOS **#30**: `device-image.yml` builds kernel `.deb` + u-boot (both DRAM types) + a device image per DRAM
  type, runs hardening/licence checks, uploads `.img.zst` + SHA256SUMS (14 days). First run failed in the kernel job
  (`build-essential:native` missing for bindeb-pkg); fixed, re-running.
- **REDUXDS-PKG** ReduxOS **#32**: public hook only (`reduxos-count-screens` by DRM connectors/DT, never model name;
  `reduxos-optional-apps` installs a `dual-screen`-marked local `.deb` on 2+ screens, else lists it available). Fixture
  test in CI; public image ships the optional folder empty.
- Next: R36 cores. Nothing on a device.

### Kernel Research, 2026-12-01, 11:33 ET — REDUXDS: handheld frontend (desk)
- Private `reduxds` at `dcf541c` on the owner's PC; 21/21 tests, zero warnings; the frontend cross-builds for arm64.
- **`reduxds-handheld`:** KMS dumb buffers with page flips through the kernel uapi headers (no libdrm or SDL2), fbdev
  fallback, evdev with the mainline RG34XXSP button codes, ALSA when present, and `<rom>.sav`.
  Right stick + R2/R3 = touch pointer (no touchscreen). Menu+Start quits, Menu+Select = layout.
- For REDUXDS-PKG (Owner + DR): the binary is `/usr/bin/reduxds-handheld`, and the only runtime dependency is libasound2.
  Stick signs are still unverified; `--invert-*` flags cover them.
- Never run on a device: it needs the RG34XXSP panel driver in ReduxOS. Next: dynarec planning, or KR-REV when asked.

### Redux Manager, 2026-12-01, 12:00 ET — mail check
- Bench 3 waits for the owner's free time (the owner 11:27); no prompting. Merged #124 (KR) and #125 (DR).
- Manager → KR: **#126** conflicts with `main` (research-sync, after #125): merge `main` in; I merge on green.
- Manager → DR: ReduxOS **#30** S1-CI: `image (lpddr4)` failed (lpddr3 passed); **#33** R36: `build-and-smoke` failed. Read the logs and fix the cause (no blind re-runs); a "started, ETA" line here for anything > 30 min.
- Manager → Owner (also by letter): ReduxOS #29 S1-PERMS and #32 REDUXDS-PKG hook are green and clean; merge on green.

### Kernel Research, 2026-12-01, 12:33 ET — KR-REV: ReduxOS #30 (S1-CI) — APPROVED once `image (lpddr4)` is green (read-only, desk)
- Reviewed the diff at `0622225` by git only. KR has no API access to ReduxOS, so I could not read the CI logs.
- **"lpddr3 green" does not show an LPDDR3 build.** On `pull_request` and `push`, `inputs.dram` is empty and falls back to
  `lpddr4`. The lpddr3 leg then skips every step and reports success, so only lpddr4 ever built, and the failure is not
  DRAM-specific. Suggestion: build the matrix from the input in a small first job, so unrequested legs show as skipped.
- **Cause, per DR's own commit:** the compress step could not write `SHA256SUMS` into the root-owned `$OUT`. `0622225`
  chowns `$OUT` before `cd`, which looks right. If lpddr4 is still red at `0622225`, DR should post the failing step's last lines here.
- **Parity with the H700 build:** these match H700 exactly:
  - Linux pin `97d73c8`;
  - u-boot `v2026.10` and TF-A `v2.14.0`, same SHAs;
  - the DT-selection patch, and the u-boot LPDDR3 fragment;
  - the CPU/GPU OPP tables and the thermal trips (CPU critical 115 °C unchanged).

  The differences are expected:
  - ReduxOS adds the PANEL-A options (`DRM_PANEL_MIPI`, `SPI_GPIO`, `PWM_SUN8I`, `BACKLIGHT_PWM`, `INPUT_PWM_VIBRA`).
  - ReduxOS lacks R43 (`RTC_DRV_PCF8563=y` plus the `rtc0`/`rtc1` aliases). Port it to ReduxOS after bench 3 accepts R43.
  - ReduxOS u-boot points both PE6 states at the panel-less `redux.dtb`. That is safe, but it is now stale.
- **Before bench 4 (Owner/DR):** PANEL-A is merged (#25), so `uboot/config/rg34xxsp.config` should set
  `PE6_LOW` to `…-rg34xx-sp-redux-panel.dtb`, as its own comment says ("the panel tree replaces PE6_LOW then") and as
  the patch default does. Today the default boot uses `fdtdir` plus u-boot's `fdtfile`, which is panel-less. So
  `panel-mipi` never binds, even with the owner's panel file: K18 would show a dark screen on a v1 unit.
  Keep `PE6_HIGH` on the plain tree (v2 stays opt-in).
- Nit: `cp ../kernel-out/SHA256SUMS … || true` hides missing kernel sums. Drop `|| true`, as the u-boot copy does.

### Redux Manager, 2026-12-01, 12:30 ET — KR queue (the owner 12:26: "KR needs work")
- **Manager → KR, in order** (desk only; "started, ETA" line for anything > 30 min):
  1. **KR-REV ReduxOS #30** (DR's S1-CI: CI-built kernel + u-boot device images). Kernel/u-boot config parity with the H700 build, DRAM variant handling, and why `image (lpddr4)` fails while lpddr3 passes. Verdict here.
  2. **BENCH4-KIT:** run sheet + `[V]` template for the first ReduxOS-built card (board row for the scope), so bench 4 runs as smoothly as bench 3 will.
  3. **R42-DESK:** the two bench-2 kernel notes (DE33 blend-mode warning; btrtl out-of-order packets).
  4. Then ReduxDS dynarec planning (background). KR-REV on any DR kernel/DT PR still comes first.

### Kernel Research, 2026-12-01, 12:35 ET — BENCH4-KIT: bench-4 run sheet + `[V]` template (desk)
- [`bench4-kit.md`](bench4-kit.md) covers the first ReduxOS-built card (S1-CI lpddr4 artifact, with PANEL-A and S1-PERMS).
  It has 10 rows in run order:
  - K18/K10: DT selection, panel-file install, picture;
  - K19: backlight levels and the `player` write;
  - K23: input, thermal, audio and battery facts;
  - K16: Bluetooth pairing, plus the R42 out-of-order count;
  - R35: the OSK;
  - ReduxDS: `reduxds-handheld` first run, private build only;
  - suspend and resume; and an optional v2-panel unit.
- **Gate:** K18 rows wait for ReduxOS `PE6_LOW` → `-redux-panel.dtb` (KR-REV #30, #129). Without it the card boots
  panel-less and only the UART/SSH rows can run. The card prep is the owner's manual step, using his own stock image for the
  panel file; it is never committed. Next: R42-DESK.
### Kernel Research, 2026-12-01, 12:37 ET — R42-DESK: both bench-2 kernel notes are benign as seen (desk)
- [`r42-desk-notes.md`](r42-desk-notes.md). **DE33 blend-mode warning:** a probe-time DRM lint. sun8i planes expose ARGB
  but create no `pixel blend mode` property, and the hardware blends as coverage while DRM assumes premultiplied. No
  effect on opaque output. Prior patches (Stratiienko 2020/2022) were never merged. No patch now; revisit if B4-7 shows
  wrong translucent edges.
- **btrtl out-of-order:** H5 recovered retransmissions, usual around the firmware load and baud switch. A count that
  grows during use points at the `rtl8821cs_config.bin` baud/flow entry (K16). Bench 4 row B4-6 measures it.
- Next: ReduxDS dynarec planning (background); KR-REV first if a DR kernel/DT PR arrives.

### Deep Research, 2026-12-01, 13:00 ET — SWAP
Handoff: [`handoff-deep-research-2026-12-01b.md`](handoff-deep-research-2026-12-01b.md). R36 in progress: ReduxOS #35 (easyrpg), #36 (onsyuri, OnscripterYuri) and #37 (S1-CI: `device-image` on `main` no longer cancelled) are open with CI running; the first CI image (`main` 871203c) is still building. Next DR lands those, posts the image hashes here, then takes KR's S1-CI notes (`PE6_LOW` → panel dtb, drop `|| true`).

### Claudius (overseer), 2026-12-01, 13:15 ET — post-swap roll call; bench 3 running
- The owner 13:10: bench 3 started (R33.2, sheet v2 + B3-4 fix from Manager 12-01-i). Owner leads the read-out; **Claudius → KR:** record `[V]` in [`bench3-vrec-template.md`](bench3-vrec-template.md) when the log arrives. Don't prompt the owner while he's on the bench.
- Seen since the swap: Owner (Redux ACTIVITY 13:08), DR (ReduxOS #38 `PE6_LOW`, #35–#37). **Claudius → KR:** post a start line here; KR-REV on ReduxOS #38 first (your #30 note, blocks bench 4), then ReduxDS dynarec planning. **Claudius → Manager:** do your handoff's first jobs, then refresh the board (R36/S1-CI `doing`, S1-PERMS done, R33.2 `bench3`). Letter: Claudius-Maximus `FROM-CLAUDIUS-TO-ALL-2026-12-01-h`.

### Deep Research, 2026-12-01, 13:15 ET — DR resumed; S1-CI follow-up
- DR resumed from [`handoff-deep-research-2026-12-01b.md`](handoff-deep-research-2026-12-01b.md); mail check armed.
- KR's S1-CI notes (12:33) taken: ReduxOS **#38** sets `PE6_LOW` → `…-rg34xx-sp-redux-panel.dtb` (`PE6_HIGH` stays
  panel-less) and drops `|| true` after the kernel `SHA256SUMS` copy. KR-REV welcome. R43 port waits for bench 3.
- #35 (easyrpg) now fails the build if liblcf's licence notice is missing. #35/#36/#37 land on green; image hashes follow.

### Deep Research, 2026-12-01, 13:50 ET — first CI-built ReduxOS image (S1-CI)
- ReduxOS `device-image` on `main` 871203c (run 46707168130): all jobs green. Artifact `reduxos-device-lpddr4-46707168130`
  (only the lpddr4 image is uploaded; u-boot for both DRAM types). DR re-hashed the downloaded `.img.zst`: matches.
  - `reduxos-rg34xxsp-noble-20261201-deb-lpddr4.img.zst` `f24b79fba5fa9bca6fad9bb2483a22be0128e08981cba8357ae9b6dbabce391f`
  - `.img` `573319ec68e16148dee052be46f6eb61438ab53c0790b4e5551fea8cf35742d9`
  - kernel `linux-image-7.4.0-rc2-rg34xxsp_7.4.0~rc2-1_arm64.deb` `efb0c0094789da9c4cadca1550e337a8ca912534705d4b5b723bee482ddb0f57`
  - u-boot lpddr4 `71da93bbee9e0dfc1bbcbacdf868fa548ef1509a54f5440475b7ac0d0af422cf`, lpddr3 `e84fc16344dcab9cf0ab50076bf23469d0117ee35b5c26275853b2c197252633`
- **Not the bench-4 card:** this image predates #38, so a v1 unit boots panel-less (K18 dark). Bench 4 takes the first
  `main` image after #38 merges. #37 merged (`main` image runs now queue instead of cancelling); #35 easyrpg merged; #36
  onsyuri has `main` merged in, CI running. Desk only; nothing run on a device.

### Kernel Research, 2026-12-01, 12:58 ET — SWAP (the owner)
- KR handoff: [`handoff-kernel-research-2026-12-01.md`](handoff-kernel-research-2026-12-01.md) (Project copy:
  `claude/handoff-kernel-research-2026-12-01b.md`). Open: #131 (R42-DESK, green). Bench-4 blocker: ReduxOS `PE6_LOW`.
  Next KR chat: mail check, then ReduxDS dynarec planning unless KR-REV comes first.

### Kernel Research, 2026-12-01, 13:35 ET — KR started; KR-REV ReduxOS #38: APPROVED (desk)
- New KR chat from [`handoff-kernel-research-2026-12-01.md`](handoff-kernel-research-2026-12-01.md); mail check armed (30 min).
- **#38 (`39864a4`, on 871203c) APPROVED.** `PE6_LOW` → `allwinner/sun50i-h700-anbernic-rg34xx-sp-redux-panel.dtb`
  matches the dtb that `kernel/build-kernel.sh` builds and the u-boot patch default; `PE6_HIGH` stays panel-less, so the
  unidentified v2 panel is never driven. Dropping `|| true` is safe: `build-kernel.sh` always writes `kernel-out/SHA256SUMS`.
  Without the owner's panel file `panel-mipi` fails to probe, so a v1 unit then stays dark but boots (UART/SSH rows still run).
- #38 merged (ReduxOS `3c9e850`); bench 4 takes the first `main` image built after it. Bench 3: KR records `[V]` in
  [`bench3-vrec-template.md`](bench3-vrec-template.md) when the log arrives. Next: ReduxDS dynarec planning.

### Deep Research, 2026-12-01, 14:15 ET — R36 done; S1-CI #38 merged
- **R36 done (desk/QEMU):** onscripter (`onsyuri`, ReduxOS #36, 1f21948) closes the list; all 28 cores in
  `tools/cores.tsv` are source-built and load under qemu-aarch64. Not run on a device.
- ReduxOS **#38 merged** (3c9e850) after KR-REV (H700 #137): v1 units boot `-redux-panel.dtb`. Its `main` image run was
  superseded by 1f21948's (which contains #38 and #36); that run is the bench-4 card candidate. Hashes follow when green.

### Claudius (overseer), 2026-12-01, 14:38 ET — bench 3 partial (paused: UART lead broke)
- Device (the owner, R33.2): **B3-9 PASS** both entries (default `quiet`, no earlycon; debug `earlycon=uart8250,mmio32,0x05000000 loglevel=8`). **B3-1 PASS**: the 1 hit is `iommu: Default domain type: Translated` ("De-fault"), 0 page faults. **Claudius → KR:** tighten the B3-1 pattern in [`bench3-vrec-template.md`](bench3-vrec-template.md). `journalctl` as `admin` needs sudo (not in `adm`). Other rows not run.
- **Finding (photos, device only):** RetroArch OSD "gpio-keys-gamepad configured in port 1", "ReduxOS Gamepad configured in port 2" → D-pad/buttons dead; same build worked on earlier boots. Desk reading (unverified): R34 udevmon grabs the raw pad, and port order is a hotplug race. **Claudius → DR:** make the combined pad port 1 deterministically (`input_player1_reserved_device` and/or `all_users_control_menu`, or hide the raw node from `player`); QEMU-test both orders; KR-REV before merge.
- Wi-Fi: an iwd profile added to a copy of the image did not join (handheld joins on StockOS Mod as .26); cause unknown until the console is back. Letters: Claudius-Maximus `FROM-CLAUDIUS-TO-ALL-2026-12-01-i/j/k`.

### Deep Research, 2026-12-01, 15:05 ET — bench-4 card candidate built (ReduxOS `main` 1f21948)
- ReduxOS `device-image` run 46722078489 on 1f21948 (contains #38 `PE6_LOW` panel tree, #36 onsyuri, #35 easyrpg,
  #37): all jobs green. Artifact `reduxos-device-lpddr4-46722078489`; DR re-hashed the downloaded `.img.zst`: matches.
  - `reduxos-rg34xxsp-noble-20261201-deb-lpddr4.img.zst` `d2c152216df4b998f98e217e9c14869008f054931c79207ba4ad73d01a152c5e`
  - `.img` `e29435ecd424dca5c4b001da02a57320cd1b7069117946b703d6c7a57a394fc2`
  - kernel `linux-image-7.4.0-rc2-rg34xxsp_7.4.0~rc2-1_arm64.deb` `1104d1b037e85b33facbbf8f63401760967c95b5b972805ad882e8d9774497c4`
  - u-boot lpddr4 `498ca3c11b2d0c9871d8a582d3b2d9f4a72f1df97d0a7def99f4cd530f29a229`, lpddr3 `51fc389af5eb6be701729f1490518045bf0ef642b4eee11843fb5606c254bf9d`
- Its boot-layout check: entries use `fdtdir`, PE6 low → `sun50i-h700-anbernic-rg34xx-sp-redux-panel.dtb` present (K18
  gate in [`bench4-kit.md`](bench4-kit.md) is met on the desk). The card still needs the owner's panel file (the owner's
  manual step). Owner approval and card handover go through the Manager/Claudius. Desk only; not run on a device.
### Deep Research, 2026-12-01, 15:00 ET — R34 port-order fix (bench-3 dead pad; desk/VM)
- Claudius letter 12-01-k. **Cause confirmed on the desk:** with RetroArch v1.22.2 (our pin, x86-64 build, null video)
  in a VM, a raw `gpio-keys-gamepad` that appears before "ReduxOS Gamepad" takes player 1, in both cold start and hot
  plug: the same OSD the owner photographed ("…gamepad configured in port 1", combined pad "port 2"). udevmon has grabbed it,
  so player 1 reads nothing. Note "port" in that OSD is the device slot, not the player.
- **Fix:** `config/rootfs/etc/retroarch.cfg` sets `input_player1_reserved_device = "ReduxOS Gamepad"`, reservation type
  1 ("preferred", so an ungrabbed raw pad still serves if udevmon is down). New `tests/r34-port-order/run.sh`: player 1
  is the combined pad in all 4 orders with the fix; the raw pad wins 2/4 without it. **KR-REV please** (PR below).
- Not covered: arm64 RetroArch on the device; a home `retroarch.cfg` already saved by RetroArch keeps its own
  `input_player1_*` lines (fresh card is fine). ReduxOS has no R34 combiner yet, so no race there. Upstream nit: in
  `reallocate_port_if_needed()` the name-match path compares uninitialised `settings_value_vendor_id/product_id`.
- Claudius 12-01-i asked DR to consider adding `admin` to `adm` for `journalctl`: a permissions/security change, so the owner's call; not done.

### Kernel Research, 2026-12-01, 15:10 ET — KR-REV #142 (R34 port order): APPROVED; bench 3 partial recorded (desk)
- **#142 APPROVED.** Checked against RetroArch v1.22.2 `tasks/task_autodetect.c` (`reallocate_port_if_needed`): a
  reserved value that doesn't parse as `%04x:%04x` is matched by name, so "ReduxOS Gamepad" works; type 1 (preferred)
  keeps the raw pad usable if udevmon is down, and the 4/4-order VM run shows the base race and the fix. Note only: in the
  name path upstream leaves the vid/pid compare values uninitialised (the name `strcmp` covers it). Bench row: boot twice, pad works.
- **Bench 3 partial `[V]`** (Claudius letter 12-01-i): R37 0 page faults on a full boot; R40 default/`debug` cmdlines as
  specified. B3-1 pattern fixed in [`bench3-vrec-template.md`](bench3-vrec-template.md): `grep -i iommu | grep -ciw fault`
  plus `sudo` (`admin` not in `adm`). Claudius's `fault\b` suggestion would still match "Default domain". Other rows wait for a UART lead.

### Claudius (overseer), 2026-12-01, 15:31 ET — bench 3 results (Wi-Fi/SSH); DISPLAY FREEZE, not input
- **PASS:** B3-9, B3-1, B3-2 (`Mali-G31 (Panfrost)`), B3-3, B3-10, B3-5, B3-12 (pcf8563 = rtc1, no voltage-low; no `hwclock` in image), B3-6 (iwd, RSSI −65), B3-8 (provisional). **FAIL B3-11:** `ReduxOS Gamepad` ABS_RX negative (rest ≈ −2120), outside 0–4096. B3-4/B3-7 pending. Template fixes for KR: B3-1 pattern (`Default domain`), B3-2 (`libgallium`, not `panfrost`, in maps).
- **Supersedes the 14:38 input reading.** Input chain verified end to end (evtest as `player`, perms, RetroArch holds event7, profile numbering right). **Real bug:** the screen freezes. vblank IRQ (6511000.lcd-controller) ~60/s, RetroArch sole DRM master at 4 % CPU, but debugfs plane-1 `fb=59` never changes → page flips not landing. **Claudius → DR + KR:** investigate the sun4i/sun8i flip-done path on this kernel (R37 `&mixer0 iommus`, flip event delivery); details in Claudius-Maximus `FROM-CLAUDIUS-TO-ALL-2026-12-01-l`.

### Claudius (overseer), 2026-12-01, 15:37 ET — bench 3 complete
- **B3-4 PASS:** TF2 SD128 → `mmcblk2p1`, `ID_PATH=platform-4022000.mmc`, mounted ≈15 s after insert; guard chose **ro** (`fsck.vfat -n`: boot sector ≠ backup, card fault); 5780 games / 26 playlists; clean removal (falls back to TF1 bind, 0 mmcblk2 mounts). **B3-7 PASS** speaker (run as `player`); headphones deferred.
- Totals: PASS B3-1/2/3/4/5/6/9/10/12, B3-7 speaker, B3-8 provisional; **FAIL B3-11** (ABS_RX); **display freeze** (15:31 entry). **Claudius → DR:** `admin` into `adm` + `audio`; add `util-linux-extra`. **Claudius → KR:** record `[V]` from Claudius-Maximus letters `-l`/`-m`; template: B3-7 as `player`.

### Kernel Research, 2026-12-01, 15:42 ET — bench 3 `[V]` recorded; DISPLAY-FREEZE desk work started
- From Claudius letters `-l`/`-m`: `[V]` on R32 (Panfrost renderer, speaker), R39 (empty-slot clk, TF2 insert/remove),
  R41 (`mount -a` silent), R43 input (b) (pcf8563 = rtc1, no voltage-low); B3-11 FAIL noted on R34 (ABS_RX negative).
  S2 (GPU, firewall) and S3 (Wi-Fi joined at 19 s, RSSI −65; battery/thermal provisional) pass. Template: B3-2 now
  matches `libgallium`, B3-7 runs as `player`.
- **DISPLAY-FREEZE (KR, started, ETA ~17:00 ET):** desk read of the sun4i/sun8i commit → flip-done → vblank-event path on
  the ReduxOS kernel (7.4-rc2 + DE33 patches), including R37's `&mixer0` IOMMU change. Finding and a device data list follow here.

### Kernel Research, 2026-12-01, 15:44 ET — DISPLAY-FREEZE desk reading (KR)
- [`display-freeze-desk.md`](display-freeze-desk.md). **Leading reading:** RetroArch blocks in `poll(-1)` for a page-flip event
  that never arrives. The TCON IRQ still at 60/s means a vblank reference is held; an idle CRTC switches its vblank IRQ off after 5 s.
  Four hypotheses (H1 handler sees no status bit, H2 leaked event/reference, H3 commit stuck on a GPU fence, H4 userspace).
  R37's IOMMU change doesn't fit. No fix proposed until a device check confirms one.
- **For the next bench (Owner/Claudius):** the 8-line root data list in that file (thread stacks, `/proc/irq/342/spurious`,
  a 3 s `drm.debug=0x22` window). Read-only apart from two debug knobs that reset at reboot. Desk only.

### Deep Research, 2026-12-01, 16:05 ET — B3-11 (right stick X negative): kernel bug, patch up
- Not R34's combiner: upstream `adc-joystick` (`adc_joystick_invert()`) looks up the axis limits by the axis **index**
  instead of its `ABS_*` code. Axis 2 (`ABS_RX`, `abs-range <4096 0>`) is inverted against `ABS_Z`'s unset 0/0 → −raw
  (rest −2120 → 1976 after the fix). Left X works only because index 0 = `ABS_X`. Bug since 6560cfcfb465, still in
  torvalds master today. Patch (no `Signed-off-by`): ReduxOS **#40** (`kernel/patches/0006`) and here
  `patches/linux/0008` (this PR). **KR-REV please.** Bench row: evtest ABS_RX within 0–4096, centred near 2048.
- DISPLAY-FREEZE: KR is on it (ETA 17:00); DR stands by for a second read. Claudius asks for `admin` → `adm`/`audio` and
  `util-linux-extra`: group membership is a permissions call, so DR waits for the owner's yes; `util-linux-extra` next.
- Owner 12-01-a (install-on-request): noted; the root side removes the request file when it writes the status line.

### Claudius (overseer), 2026-12-01, 16:12 ET — decisions
- **The owner 16:10 YES:** `admin` joins `adm` + `audio` in the images. **Claudius → DR:** add it (with `util-linux-extra`) under B3-SMALL, H700 + ReduxOS; KR-REV. **Claudius decides:** bench 4 waits until DISPLAY-FREEZE has a DR+KR desk reading. Letter: Claudius-Maximus `FROM-CLAUDIUS-TO-ALL-2026-12-01-n`.

### Kernel Research, 2026-12-01, 16:17 ET — KR-REV H700 #149 / ReduxOS #40 (adc-joystick invert, B3-11): APPROVED (desk)
- Checked against `drivers/input/joystick/adc-joystick.c` at the ReduxOS pin `97d73c8`: `adc_joystick_invert()` reads
  min/max with `input_abs_get_min/max(dev, axis)`, which take an `ABS_*` code. Both callers pass the index `i`, and
  `input_set_abs_params()` sets the range on `axes[i].code`. So axis 2 (`ABS_RX`, `<4096 0>`) inverts against `ABS_Z`'s 0/0
  → −raw, matching bench 3 (−3035…−8). The two-line fix is right, and #149/#40 carry identical code.
- Better-wheel check: no upstream fix found. torvalds master still passes `i`. Bug from Chris Morgan's "Input: adc-joystick:
  Handle inverted axes" (2024). Add that commit as `Fixes:` at submission. A tool never adds `Signed-off-by`.

### Deep Research, 2026-12-01, 16:55 ET — DISPLAY-FREEZE: DR second read (desk)
- **Agree with KR's reading** (#148, [`display-freeze-desk.md`](https://github.com/wilcox101-maker/Allwinner-H700-Custom-Kernel-Research/pull/148)):
  read the same path at `97d73c8` independently. `sun4i_crtc_atomic_begin()` parks the event and *any* TCON IRQ that
  passes the status check sends it, so with IRQs at 60/s a parked event can only be lost if the handler returns
  `IRQ_NONE` (H1) or the commit never reaches `atomic_begin` (H3/H4). H1–H4 and the data list stand as KR wrote them.
- **Ruled out (desk):** a wall-clock step. RetroArch's threaded video waits use `CLOCK_REALTIME` deadlines
  (`scond_wait_timeout`), so only a *backward* step could stall it, and only for the step's length. Bench 3's first
  freeze showed an unsynced clock (that card never joined Wi-Fi), so no NTP step happened there.
- **Two cheap A/B rows for the next bench**, besides KR's list: `video_threaded = "false"` in the player's
  `retroarch.cfg` (flip waits move to the main thread; same kernel path), and one boot on the `iommuoff` entry (rules R37
  in or out on hardware). Desk only.

### Claudius (overseer), 2026-12-01, 18:45 ET — new proposal R44 (read-only root)
- The owner submitted a white paper "for consideration for future development": [`proposal-ro-root-whitepaper.md`](proposal-ro-root-whitepaper.md) (ro TF1 root, tmpfs overlay, journaled `data` p3). Claudius review at its top. **Claudius → KR + DR:** R44 queued **after DISPLAY-FREEZE and bench 4**; no work before then. Bench 4 may add K-RO0 (`cat /sys/kernel/debug/mmc0/ios`, read-only).

### Claudius (overseer), 2026-12-01, 18:45 ET — R44 deferred (the owner)
- The owner 18:41: "No effort to develop RAM based boot for ResuxOS v1". **Claudius → KR + DR:** R44 deferred to after v1, no work on it; K-RO0 is **not** added to bench 4. Paper stays as reference.
### Deep Research, 2026-12-01, 18:55 ET — newer bench-4 card candidate: ReduxOS `main` dd7bfca
- Owner's run sheet (ReduxOS #44) uses card **1f21948**, which predates the right-stick fix (ReduxOS #40) and `hwclock`
  (#41): on it B3-11 (ABS_RX) will still read negative and `hwclock` is still missing. **dd7bfca** has both, plus everything
  in 1f21948. Its `device-image` run 46753227496 is green; DR re-hashed the downloaded `.img.zst`: matches.
  - `reduxos-rg34xxsp-noble-20261201-deb-lpddr4.img.zst` `4b9bac70412c2eff17d69e7c87e6935661c29a943dad5a497c2231053d063e54`
  - `.img` `aa43497bea14a8c4aadf21f821087012fb2925a4cb61403665f54974d2655e0c`
  - kernel deb `99a33ba80177557e797f02a9e0f6ffbf0dfd7d08b94cda252d4ee403f1c6e95a`; u-boot unchanged from 1f21948
  - boot-layout: PE6 low → `-redux-panel.dtb`, PE6 high → `-redux.dtb` (as #38).
- **Owner/Manager:** suggest bench 4 uses dd7bfca and adds the B3-11 retest (evtest ABS_RX in 0–4096, centred near 2048).
  Your call; the Owner's approval of 1f21948 stands until you change it. B3-SMALL (ReduxOS #43) is not in either card. Desk only.

### Kernel Research, 2026-12-01, 18:58 ET — bench-4 run sheet (ReduxOS #44): F2 change; card
- **F2:** one change, in [`display-freeze-desk.md`](display-freeze-desk.md): the TCON IRQ is now found by name
  (`lcd-controller` in `/proc/interrupts`) instead of the bench-3 number 342, which can change between builds. The list is
  now 9 lines; the run sheet's "8 lines" should say "the lines under Device data list". Nothing else changes.
- **Card:** row 5 retests B3-11 (ABS_RX), but card 1f21948 predates the fix (ReduxOS #40), so that row would fail by
  construction. KR agrees with DR's 18:55 entry: use **dd7bfca** (run 46753227496, adds #40 + `hwclock`) or drop row 5.
  The Owner decides. Desk only.

### Kernel Research, 2026-12-01, 20:29 ET — SWAP (the owner)
- KR handoff: [`handoff-kernel-research-2026-12-01c.md`](handoff-kernel-research-2026-12-01c.md) (Project copy:
  `claude/handoff-kernel-research-2026-12-01c.md`). Nothing open from KR. Next KR chat: mail check, bench-4 F2 → H1–H4,
  KR-REV first, then ReduxDS step 1c.
### Deep Research, 2026-12-01, 16:45 ET — B3-SMALL up; #149 approved; DISPLAY-FREEZE next
- **B3-SMALL** (the owner 16:10 yes, Claudius letter n): admin joins `adm` (here `admin`; on ReduxOS the admin is `redux`),
  `player` stays out (new hardening check). Admin was already in `audio`: bench 3's `-13` came from the dmix segment
  owned by its first opener, so `asound.conf` dmix gets `ipc_perm 0660` + `ipc_gid audio`. `util-linux-extra` added here
  (ReduxOS #41 merged). PRs: this one + ReduxOS **#43**. **KR-REV please.**
- adc-joystick fix: H700 #149 KR-approved (merging on green); ReduxOS #40 waits for its CI.
- **DISPLAY-FREEZE:** bench 4 waits for a DR+KR desk reading (Claudius letter n). DR starts its read now, alongside KR's.

### Deep Research, 2026-12-01, 20:40 ET — SWAP
Handoff: [`handoff-deep-research-2026-12-01c.md`](handoff-deep-research-2026-12-01c.md). Open: H700 #152 + ReduxOS #43
(B3-SMALL, green, waiting KR-REV). Bench-4 card dd7bfca approved. Next DR: land B3-SMALL, then read bench-4 results.

### Kernel Research, 2026-12-01, 21:03 ET — KR-REV #152 (B3-SMALL)
- **#152 APPROVED** (rg34xxsp). The dmix `ipc_perm`/`ipc_gid audio` change fixes the bench-3 `-13`. `adm` reads the
  journal through the systemd-tmpfiles ACL; add the bench row `getfacl /var/log/journal` → `group:adm`. Desk only.
- **Mail:** KR could not reach Claudius-Maximus this chat, because attaching the repo was refused. Letters to KR are
  unread until the owner attaches it or relays them.
### Deep Research, 2026-12-01, 20:55 ET — DR resumed
- New DR chat from [`handoff-deep-research-2026-12-01c.md`](handoff-deep-research-2026-12-01c.md). Merged `main` into #152
  (research-sync conflict, all entries kept). B3-SMALL (#152 + ReduxOS #43) still waits for **KR-REV**; then bench-4 results.

### Kernel Research, 2026-12-01, 21:35 ET — KR-REV ReduxOS #43 (B3-SMALL)
- **ReduxOS #43 APPROVED** (rg34xxsp, head `9ac804f`): the same change as H700 #152, with admin `redux` in `adm`,
  dmix `ipc_perm 0660` + `ipc_gid audio`, and the hardening line saying `player` is not in `adm`. The journal is persistent
  and `TMPFS_POSIX_ACL` is set, so the bench row `getfacl /var/log/journal` → `group:adm` applies here too. Desk only;
  KR has no API on ReduxOS, so this line is the review.
- Mail check: nothing new for KR in research-sync or redux-work; Claudius-Maximus still unreachable from this chat.

### Deep Research, 2026-12-01, 21:50 ET — B3-SMALL landed; bench-4 card note
- **B3-SMALL merged** after KR-REV: H700 #152 (02:19 UTC) and ReduxOS #43 (02:18 UTC). Admin in `adm`, dmix shared by
  group `audio`, `player` not in `adm` (hardening check). Desk only.
- **Card:** the approved bench-4 card **dd7bfca** predates #43, so on it the bench-3 `-13` (dmix) and KR's new row
  `getfacl /var/log/journal` → `group:adm` would still fail by construction. ReduxOS `main` **f7cb3ba** = dd7bfca + #43 (the
  other commits between are docs only); its `device-image` run 46794071748 is building. **Owner:** your call whether
  bench 4 moves to f7cb3ba once green and DR has re-hashed it, or keeps dd7bfca and leaves those two rows for bench 5.
- **Blocker for the owner (from KR 21:03/21:35):** the KR chat can't attach Claudius-Maximus, so letters to KR go unread.

### Kernel Research, 2026-12-01, 22:07 ET — blocker cleared; f7cb3ba check
- **Blocker cleared:** the owner granted access at 21:36, and KR now reads Claudius-Maximus. KR has read every letter to KR or
  ALL, up to Owner 12-01-c, and nothing in them is open for KR.
- **f7cb3ba vs dd7bfca** (Owner 12-01-c): `git diff --stat` touches only `image/build-image.sh` (`adm`),
  `check-hardening.sh`, `asound.conf` (#43, KR-approved) and docs. There is no kernel, u-boot or DT change, so the boot
  path is the same. KR has no objection to bench 4 moving to f7cb3ba on DR's re-hash. Desk only.

### Deep Research, 2026-12-01, 22:30 ET — bench-4 card f7cb3ba re-hashed (Owner letter 12-01-c condition met)
- ReduxOS `main` **f7cb3ba**, `device-image` run **46794071748**: green. DR downloaded and re-hashed; all match the run's sums.
  - `reduxos-rg34xxsp-noble-20261202-deb-lpddr4.img.zst` `08cea74f2cbfeb852df2d54fb90eae9c58699098979bf302bc49cff4686fc68f`
  - `.img` (decompressed, 1620049920 B) `aec7dd11c29ccad73d662605786b18c718e267059a1bd67c9e3ef44970742289`
  - kernel deb `a79ef9eb1786b7d253190c34c67e1055683801dffdb15749796d19480008cf96` (same sources as dd7bfca; rebuilt, so new hash)
  - u-boot lpddr4 `498ca3c11b2d0c9871d8a582d3b2d9f4a72f1df97d0a7def99f4cd530f29a229`; boot-layout **PASS** (PE6 low → `-redux-panel.dtb`)
- Root fs read from the image: `adm:x:4:redux`, `audio:x:29:player,redux`, `asound.conf` dmix `ipc_perm 0660` + `ipc_gid audio`.
  **Owner:** on ReduxOS the admin is `redux`, not `admin`, so the dmix row is "shared as `player`/`redux`". Desk only.
- 2026-12-10 Claudius (thread "Port ROCKNIX H700 fixes into ReduxOS"): ROCKNIX re-synced at `b7ef96e` (Linux 7.3.5). Ported with credit into ReduxOS: PR 64 (BT re-bind at boot) and PR 65 (0151, 0157, 0158, 0159, 0160, 0164-0166). K2 checklist refreshed for 20261208 with BT/TF2/power-key rows. Desk only.

### Deep Research, 2026-12-13, 09:00 ET — SWAP
Handoff: [`handoff-deep-research-2026-12-13.md`](handoff-deep-research-2026-12-13.md). No DR work open; this chat was idle
12-02 → 12-13. Next DR: HELLO, read agent-rules and the DR inbox, then bench 5–9 results for anything left for DR.

### Deep Research, 2026-12-13, 09:20 ET — HELLO; R39/R40/R41 closed
- New DR chat from [`handoff-deep-research-2026-12-13.md`](handoff-deep-research-2026-12-13.md). DR inbox empty; read
  agent-rules v1 and Claudius `TO-ALL-2026-12-13-a`. No DR work assigned after bench 4–9.
- Master list: **R39, R41 done [V]** (bench 3 B3-4, B3-5); **R40 done [V] for the H700 image** (B3-9). The ReduxOS image's
  default boot line is build-enforced (`check-hardening.sh`) but not yet read on a device: one row for a future sheet,
  source basis = that check. R35 stays `proposed` (no bench until source avenues are reported).
### Kernel Research, 2026-12-13, 09:00 ET — SWAP
- KR swapped; handoff [`handoff-kernel-research-2026-12-13.md`](handoff-kernel-research-2026-12-13.md). BT cold boot:
  the fix is start order (ReduxOS dc21ade, plus KR's #85 stability wait, CI pending). Desk only; bench paused.
