# Ghidra plan: stock firmware reverse engineering

Landed by the Kernel Research chat from the Redux Manager's `FROM-REDUX-MANAGER-2026-11-15-e.md`
(the owner, 2026-11-15 01:54: "Roll out Ghidra testing plan and document."). Plan text unchanged below.
Status: **Wave 0 and Wave 1 done 2026-11-15** (desk; results sent to Redux as KR package m, see "Results" at the end).
**Amended 02:31** (below): Wave 2 no longer waits for Beta, new Wave 3, items split between KR and DR.
**KR items all done 2026-11-15 03:55** (G0–G2, G4–G6, W3.1–W3.3; KR packages m and n); DR has G3, W3.4–W3.6.
Stock binaries and the Ghidra project stay on DLN-DALEW2 (`REA\BootImage`); never in this repo.

## New findings
Findings with no public source we know of, tagged **[N]** in the result docs (the owner, 2026-11-15 02:46). Repo only;
not published elsewhere. KR adds its own entries here.
A row tagged **[V]** has been device-verified (the owner hw-result note named in the row); the Manager drafts outside
contributions only with the owner's yes per item.

| Item | Finding | Tag | Where |
|---|---|---|---|
| G3 | Stock u-boot hands the panel choice to the kernel **only** as cmdline `lcd_type=boe\|old` (env_set → builder 0x4A005734); no kernel-DT edit, not stored in env | [G][N] | `stock-re-boot-and-userspace.md` G3 |
| W3.4 | Stock BL31 `v1.0(debug):5a77824` offers PSCI 1.0 incl. `SYSTEM_SUSPEND`; no SCP firmware; standby runs in BL31 and `arisc_set_wakeup_source` is emulated as a local GIC-IRQ bitmap | [G][N] | W3.4 |
| W3.5 | `dmenu.bin` runs a challenge–response with a vendor `deeplayer` kernel driver every 500 ms and loops `reboot` on failure: the stock launcher can't run on a kernel without it | [G][N] | W3.5 |
| W3.5 | "Fast Shutdown" = `echo 0x1801 > /sys/class/axp/axp_reg` (meaning of AXP reg 0x18 bit 0 unknown) | [D][N] | W3.5 |
| W3.6 | `loadapp.sh` runs `mkfs.ext4` on p7 / `mkfs.vfat` on p1 or p8 at boot when blkid finds no type **or** the mount fails | [D][N] | W3.6 |
| W3.6 | Security findings | held privately (the owner) | — |
| W3.5 gaps | All 11 stock emulators and both muOS-skin launchers carry the `deeplayer` check (emulators: AES-based, once at launch, `reboot` every 2 s on failure); `cexpert` is the TF2 hot-plug mounter (netlink uevents → `mmc_new.sh add/remove`), not Expert Mode | [G][N] | gaps section |
| G0.3 | Stick recentre file `adc_cal` (+ `amux_debug`) on the stock `gpio-keys-polled` device, which carries the joypad code; **path verified**: `/sys/devices/platform/soc/soc@03000000:gpio_keys/adc_cal` | [G][D][N][V] (Redux #185) | Redux `stock-kernel-ghidra.md` |
| G0 | Stock `rg34xxsp_v1` panel entry is the `fog_fj035fhd05_v1` driver (last of 17 built-in panels) | [G][N] | Redux `stock-kernel-ghidra.md` |
| G0 | `axp2202-battery/brightness` is a 0–100 storage slot only; the lid sends `KEY_DELETE`/`KEY_INSERT`, not `SW_LID`; **lid verified**: event0 `axp2202-pek`, close = `KEY_INSERT` down (auto-repeat), open = `KEY_INSERT` up + short `KEY_DELETE` | [G][N]; lid [V] (Redux #185) | Redux `stock-kernel-ghidra.md` |
| G1 | `axp2202-battery/os_sleep` turns power-key and lid wake off; lid wake is armed only when the power-key device may wake | [G][N] | Redux `stock-kernel-ghidra.md` |
| G2 | For fuse 0x2C00, 0x5D00, 0x6000 and unknown values, mainline allows a higher CPU step than stock | [G][D][N] | [`ghidra-g2-cpu-grades.md`](ghidra-g2-cpu-grades.md) |
| G4 | Stock loads a 128-byte gauge model (DT `battery-model`) via 0xA1/0xA2; charges at 1472 mA (64 mA steps); warning register 0x1B; gauge sanity reset (> 60 % but < 3.5 V); DT OCV table unused by the kernel | [G][D][N] | [`ghidra-g4-battery-gauge.md`](ghidra-g4-battery-gauge.md) |
| G5 | Headphones turn the speaker amp off inside the kernel; state in `axp2202-battery/spk_state` | [G][N] | [`ghidra-g5-g6-audio-rumble.md`](ghidra-g5-g6-audio-rumble.md) |
| G6 | Rumble = PWM2/PH2 at 2 kHz, driven by the battery driver (`moto` file, `FF_RUMBLE` on the joypad, < 37 % → 0); **motor and `moto` verified** (K13) | [G][D][N]; `moto` [V] (Redux 2026-11-17) | [`ghidra-g5-g6-audio-rumble.md`](ghidra-g5-g6-audio-rumble.md) |
| W3.1 | Vendor battery-device files `moto`, `hallkey`, `spk_state`, `otg_id`, `display_id`, `boot_mode`, LED controls, `openbor_volume`, `nds_*`; **verified:** all present on the device, LED/rumble files write-only, `work_led` 0 = power LED off, `lowpwr_led` 1 = red | [G][N]; files and LED/rumble behaviour [V] (Redux 2026-11-16/17) | [`ghidra-w3-1-kernel-inventory.md`](ghidra-w3-1-kernel-inventory.md) |
| W3.1 | Stock DT X/Y labels (PA3 "x" = 306, PA2 "y" = 307) are the reverse of Redux's remap table | [G][N] | [`ghidra-w3-1-kernel-inventory.md`](ghidra-w3-1-kernel-inventory.md) |
| W3.3 | ALDO3 always-on in stock; stick ADC enable PE11 driven low in stock | [D][N] | [`ghidra-w3-3-dt-diff.md`](ghidra-w3-3-dt-diff.md) |
| W3.1 | `boot_mode` = 1 after `bootreason=charger`; `display_id` set by the `/dev/disp` output switch; `openbor_volume` is the shared volume slot read by nearly every stock emulator | [G][N] | [`ghidra-w3-1-kernel-inventory.md`](ghidra-w3-1-kernel-inventory.md) |

Owner: Redux Manager (plan) · Executor: Kernel Research chat · Results: Redux
`docs/kernel-research/stock-kernel-ghidra.md` (stock behaviour Redux depends on) and this repo (mainline work).

## Ground rules
- Desk only. Stock images and binaries are read, never written. No device work by agents.
- Record names, addresses, constants and behaviour only. **Never reproduce decompiled Anbernic/Allwinner code.**
- Addresses are for the V1.0.6 build (`4.9.170 #9 … May 26 2026`) unless stated.
- Tag every claim: **[G]** Ghidra, **[D]** DT/strings/config, **[V]** device-verified (only from a the owner
  hw-result note). Nothing is called "verified" without [V].
- Each item ends with its device checks, written as *optional* lines for the Redux Device test queue.
- Reports: result first, at most 5 lines; detail goes in the doc.

## Inputs
- Ghidra 12.2 project on DLN-DALEW2: `REA\BootImage\ghidra-project\RG34XXSP-V106-kernel` (kernel `Image`,
  raw AArch64 at `0xffffff8008080000`).
- For G3: the u-boot boot package from the V1.0.6 image (TOC at 16,400 KiB), imported as a new program.
- Stock DTB from the same `boot.img` (`dtb.dts`).

## Wave 0: housekeeping (now; small)
| Id | Task | Done when |
|---|---|---|
| G0.1 | Rename `…815a2b0` to `printk` (mislabelled as `axp2202_battery_probe`); re-export. | Export shows `printk`; map's correction note closed. |
| G0.2 | **Name all functions** from kallsyms (open question 14): second attempt with a stdlib reader for the 4.9 base-relative tables (`kallsyms_offsets`, `relative_base`, `num_syms`, `names`, `token_table`, `token_index`). | ≥ 30,000 of 36,849 functions named; 20 known names spot-checked against `__func__` names. If the reader fails again, stop and ask the owner (DECIDE) about installing `vmlinux-to-elf`. |
| G0.3 | Trace the sysfs file behind `joypad_store_adc_cal` (stick recentre). | Path and attribute name recorded [G]; optional device check: write 1 with sticks at rest. |
| G0.4 | Doc fixes: backlight row in the map still says "real max between 20 and 254" (resolved: 0–100 slot, `/dev/disp` is the control); Redux open question 13 is answered. | Lines to change sent to the Owner in the package. |

## Wave 1: sleep path (now; helps Redux F4/F5 and H700 deep suspend)
| Id | Question | Leads | Done when |
|---|---|---|---|
| G1 | What does stock do on sleep: real suspend-to-RAM (PSCI `SYSTEM_SUSPEND` via ATF/SCP), Allwinner "scene"/dynamic standby, or screen-off idle? Which `/sys/power/state` and `mem_sleep` modes exist, what are the wake sources (power key, lid, RTC, USB, charger), and what do the display/PWM standby hooks do? | `wakeup_reason_init`, `disp_register_standby_func`, `disp_suspend`/`resume`, `sunxi_pwm_suspend`, `cpufreq_suspend`, `platform_suspend_ops` users, `psci_*`, "scene"/"standby" strings; SDK path `dynamic_standby` | One section in the map: mode(s), call order, wake sources, each tagged [G]/[D]; device checks listed: `cat /sys/power/state /sys/power/mem_sleep`, `cat /sys/kernel/debug/wakeup_sources` (if present), battery % before/after 30 min asleep. |

## Wave 2: Phase 2, after Beta (do not start before the owner's Beta sign-off)
| Id | Question | Done when | Feeds |
|---|---|---|---|
| G2 | **CPU grade mapping:** how stock reads the chip bin (SID/efuse read, `dev_pm_opp_of_*_by_soc_bin`) and how that maps to mainline `speed0`–`speed5` (cpufreq-nvmem sun50i). | Table stock bin ↔ mainline speed grade, with sources; device check: read the bin/SID on the owner's unit (with Redux queue 13 `scaling_available_frequencies`). | K22 stress test, Redux CPU table decision |
| G3 | **Panel selection in stock u-boot:** which straps/pins u-boot reads (PE straps → `lcd_type`), and how it tells the kernel which panel (`rg34xxsp_v1` vs the original). | Pins, values, mapping and hand-off (DT edit / cmdline / env) recorded. | Mainline "identify the panel before driving it" (open question 3) |
| G4 | **Battery gauge:** how `axp2202` computes percent (OCV table vs coulomb counter), charge-current set points, low-battery thresholds; DT vs code. | Values and where they're set; device check: reported % vs voltage at 3 points. | Redux battery %, R13's 1024 mA figure |
| G5 | **Audio jack and speaker amp:** jack GPIO and debounce, PA enable order (`snd_sunxi_jack_*`, `snd_sunxi_pa_pin_init`). | Pins and sequence recorded. | Mainline audio DT |
| G6 | **Rumble:** is the motor driver enabled in the SP's DT, and on which PWM? | DT answer [D]; optional device check if a stock app vibrates. | Redux feature list |

## Order and checkpoints
G0.1 → G0.2 (DECIDE if it fails) → G0.3 → G0.4 → G1 → package to Redux → **HALT**.
Wave 2 starts only on the owner's GO after Beta, one item per PR, each followed by its package.
The weekly audit checks the tags: a [V] without a hw-result note is an S1 finding.

## Amendment 2026-11-15 02:31: full scope (`FROM-REDUX-MANAGER-2026-11-15-f.md`, text unchanged)
**Manager advice, not a command.** the owner, 02:31: "Skip LZO. Leverage reverse engineering to find all the data
possible." So: no LZO support; Wave 2 is no longer held for Beta (it is desk research, nothing ships in Redux
until Beta); a new Wave 3 covers the rest of the stock firmware. Split between KR and DR to run in parallel.


### Ground rules (unchanged, plus one)
Desk only; stock files read, never written, never committed; record names, addresses, constants, tables
and behaviour, **never decompiled code**; tag [G]/[D]/[V]; each item ends with optional device checks.
**New:** for every item, also list the data that can be pulled mechanically (tables, enums, attribute
names, ioctl numbers) as a table in the doc: that is the "all the data" part.

### Who does what
| Chat | Items (in order) |
|---|---|
| **KR** (kernel and modules) | G0.1–G0.4 (G0.2 with `vmlinux-to-elf`, no LZO) → G1 sleep → G2 CPU grades → G4 battery gauge → G5 audio → G6 rumble → W3.1 → W3.2 → W3.3 |
| **DR** (boot chain and userspace) | G3 u-boot panel select → W3.4 → W3.5 → W3.6 |

### Wave 3: everything else in the stock firmware
| Id | Target | Data to extract | Feeds |
|---|---|---|---|
| W3.1 | Kernel, after kallsyms naming | **Inventory tables:** every sysfs attribute (driver, path, R/W, range check), every `/dev/disp` ioctl (number, name, arguments), module parameters, input key codes per driver | Redux features (display, input), mainline gaps |
| W3.2 | Kernel modules in the stock rootfs (`mali_kbase.ko`, `8821cs.ko`, others in `/lib/modules`) | GPU DVFS table and voltages; Wi-Fi module parameters (power save, country); any board-specific module | Mainline GPU/Wi-Fi, Redux battery life |
| W3.3 | Stock DT, full | Every node the stock kernel uses vs the mainline SP tree: pins, regulators, clocks, thermal trips, GPU OPPs (a diff table) | Mainline DT patches |
| W3.4 | Boot package (TOC at 16,400 KiB): u-boot, **ATF bl31, SCP (AR100) firmware** | ATF version and PSCI functions offered; SCP suspend/standby flow and wake sources; u-boot env, bootcmd, DT fix-ups | G1 (real suspend), mainline boot chain |
| W3.5 | Stock launcher `dmenu.bin` and the shell scripts it uses (`pwr_new.sh` etc.) | Hotkey map, sleep/lid/power-key policy, brightness and volume steps, battery % shown, files and sysfs paths it touches | Redux parity checks (F4/F5), Redux sleep behaviour |
| W3.6 | Other stock userspace daemons and `/etc` config | Services started at boot, what each one writes (to find anything Redux must keep or stop) | Redux installer and safety |

### Checkpoints
- KR still stops and asks (DECIDE) before installing anything else.
- One item per PR; each PR's doc section is the record; results that change Redux go to the Owner as a
  `FROM-REDUX-KERNEL-*` (KR) or `FROM-REDUX-DEEP-*` (DR) package. Redux code changes wait for Beta.
- Each chat HALTs when its list is done, or earlier if its chat gets long (SWAP rule: ~25 PRs or entries).

## Results (Kernel Research, 2026-11-15)
Full text: Redux `docs/kernel-research/stock-kernel-ghidra.md` via KR package m (`FROM-REDUX-KERNEL-2026-11-15-m.md`).
| Id | Result |
|---|---|
| G0.1 | `…815a2b0` = `printk` (kallsyms); renamed by `ReduxApplyKallsyms.java` (tested on a project copy, export shows `printk`). The owner's own project changes when he runs the script (optional). |
| G0.2 | `tools/kallsyms_49.py` (stdlib): 90,760 symbols; **36,849 of 36,849** functions named (36,271 exact, 578 split pieces); 17/17 spot checks reference their own `__func__`; 480 earlier guessed names corrected. Why attempt 1 failed: 256-byte padding between tables and `relative_base` = 0 in a relocatable Image. Cross-checked with `vmlinux-to-elf` 1.4.0 (the owner's decision, 2026-11-15 02:22): identical list, 0 differences; its ELF is a new file in the owner's `REA\BootImage\kallsyms`. |
| G0.3 | `adc_cal` (0644) + `amux_debug` on the stock `gpio-keys-polled` device (`/soc@03000000/gpio_keys`) [G][D]. |
| G0.4 | Backlight row and open questions 13/14 updated (in the package). |
| G1 | Real suspend-to-RAM: `mem` → PSCI `SYSTEM_SUSPEND` to BL31 (DR W3.4: no SCP firmware; BL31 runs standby and emulates the `arisc` wake-source calls), registered only if firmware supports it; no `mem_sleep` in 4.9; wake: power key, lid (when power-key wake is on), RTC, `time_to_wakeup_ms`; `os_sleep` switch turns power-key/lid wake off [G][D]. Device checks listed in the package. |

For mainline (deep suspend, K6): stock relies on firmware `SYSTEM_SUSPEND`; deep `mem` on mainline needs it too, from our
TF-A build (R1; not checked yet), and the lid wake becomes a `SW_LID` wake source in the board tree.

| Wave 2 | Result |
|---|---|
| G2 | [`ghidra-g2-cpu-grades.md`](ghidra-g2-cpu-grades.md): fuse → stock bin → mainline `speedN` table; for 4 fuse values (0x2C00, 0x5D00, 0x6000, unknown) mainline allows a higher step than stock. |
| G4 | [`ghidra-g4-battery-gauge.md`](ghidra-g4-battery-gauge.md): % comes from the PMIC gauge (reg 0xA4), stock loads a 128-byte gauge model mainline doesn't; 1472 mA charge (64 mA steps), 4.10 V, warnings at 15 %. |
| W3.2 | [`ghidra-w3-2-stock-modules.md`](ghidra-w3-2-stock-modules.md): only `8821cs` and Mali r20p0 are loaded (rc.local, no params); Wi-Fi power save on by default (`rtw_power_mgnt` 2); GPU 420–648 MHz table, no GPU supply. |
| W3.3 | [`ghidra-w3-3-dt-diff.md`](ghidra-w3-3-dt-diff.md): stock DT vs our trees, 12 tables; gaps: TF2 slot (mmc2: cd PE22, power PE4, ALDO1) missing, TF1 card detect, ALDO3 always-on, stick ADC enable PE11. |
| G5, G6 | [`ghidra-g5-g6-audio-rumble.md`](ghidra-g5-g6-audio-rumble.md): jack PI3 (200 ms debounce, mutes the speaker amp), amp PI5 with 100 ms on-delay; mixer controls; rumble = PWM2 on PH2 at 2 kHz, driven by the battery driver (`axp2202-battery/moto`, FF_RUMBLE on ANBERNIC-keys). |
| W3.1 | [`ghidra-w3-1-kernel-inventory.md`](ghidra-w3-1-kernel-inventory.md): 1,135 sysfs attributes (139 vendor, with paths and write limits), 49 `/dev/disp` commands (names mostly inferred), 286 module parameters, 19 DT keys, char/misc devices. |
| Follow-ups | W3.1: `disp_sys_store` is a stub, `display_id`/`boot_mode` sources (`bootreason=charger`), stock apps that read the vendor battery files (`openbor_volume` = shared volume); G1: `os_sleep` is 0 after boot, Wi-Fi is not a wake source (no WoWLAN in `8821cs`, no host-wake pin); W3.3/G2/G4: upstream files identical at pin and master. |
