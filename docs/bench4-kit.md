# Bench 4 kit: run sheet + `[V]` template for the first ReduxOS-built card (BENCH4-KIT)

KR, 2026-12-01, for the Manager's KR queue (research-sync 12:30, item 2). Desk only: nothing here has run on a device.
Same shape as [`bench3-vrec-template.md`](bench3-vrec-template.md). Rows are in run order.

## The card
- **Image:** ReduxOS `device-image` workflow artifact `reduxos-device-lpddr4-<run>` (S1-CI, ReduxOS #30), built from a
  `main` that has PANEL-A (#25) and S1-PERMS (#29). Write the run id and the `.img.zst` sha256 at the top of the
  read-out. Check `sha256sum -c` against the artifact's `SHA256SUMS` before writing the card.
- **Gate: do not run K18 until ReduxOS `uboot/config/rg34xxsp.config` sets `PE6_LOW` to the panel tree.** Today both PE6
  states load the panel-less `-redux.dtb`, so `panel-mipi` cannot bind and a v1 unit stays dark (KR-REV #30, H700 #129).
  Without that fix, run only rows B4-4…B4-9 over UART/SSH and mark B4-1…B4-3 "not run (gate)".
- **The panel file (owner-made, PANEL-PATH Option A):** on the PC, `tools/reduxos-panel-setup <stock.img> <folder>`
  (Python 3 + `capstone`) using the owner's own stock image. Copy `<folder>/reduxos` onto the card's BOOT partition. The
  file stays on the owner's machines: never committed, shared or pasted into a log.
- **Writing the card is the owner's manual step** (`zstdcat … | sudo dd of=/dev/sdX bs=4M conv=fsync`; check the device node
  twice). No tool here writes a card.
- Log as before: PuTTY to `bench-&Y&M&D-&T.log`, `echo == B4-n ==` before each row, UART at 115200 for B4-1, and the
  **`debug`** boot entry where a row says so.

## Template
Copy into `docs/bench4-readout-<date>.md`. Fill **Got** from the log only, quoting lines. New rows fill **Source
basis** first (rule in [`bench3-vrec-template.md`](bench3-vrec-template.md)); rows above predate the field.

| # | Command(s) on the device | Lines that prove it (what **Pass** looks like) | Got | Verdict | `[V]` goes to | Source basis |
|---|---|---|---|---|---|---|
| B4-1 | UART, **`debug`** entry. Copy the u-boot line `RG34XX-SP: panel ID PE6=<n>, fdtfile=<dtb>`. After boot: `tr '\0' '\n' </proc/device-tree/compatible`; `grep -rl panel-mipi-dpi-spi /proc/device-tree --include=compatible` | v1 unit: `PE6=0, fdtfile=allwinner/sun50i-h700-anbernic-rg34xx-sp-redux-panel.dtb`, and the `grep` finds **one** panel node with `anbernic,rg34xx-sp-panel`. A PE6-high unit loads the plain tree and the `grep` finds nothing (v2 is opt-in). | | | K18 (DT selection), u-boot DT-selection patch |
| B4-2 | `journalctl -b -u reduxos-panel-install`; `ls -l /lib/firmware/panels/`; `dmesg \| grep -iE 'panel-mipi\|sun4i-drm\|sun8i\|tcon'` | The service copied **one** `anbernic,rg34xx-sp-panel.panel` and re-probed it. `panel-mipi` bound, with no `-EPROBE_DEFER` loop and no `failed`. | | | K18 |
| B4-3 | Look at the screen: console text, then RetroArch's menu. Hold a still frame for 30 s. | Upright, correct colours (no red/blue swap), no horizontal shift, no tearing line or flicker at 60 Hz. Write down anything odd. This also covers K10 (reg `0x23 = 0x00`). | | | K18, K10 |
| B4-4 | `ls /sys/class/backlight/`; `B=/sys/class/backlight/*/`; `cat $B/max_brightness $B/brightness`; `stat -c '%U:%G %a' $B/brightness`; **as `player`** (no sudo): `for v in 255 128 50 20 10 5 2 1 0; do echo $v >$B/brightness; sleep 3; done` | `max_brightness` 255, default 50, file `root:video 664` and the `player` writes succeed (S1-PERMS). Visually: brighter at 255, off at 0 (polarity right). Record the **lowest visible level**, and any **whine** (ear near the speaker grille) or flicker at low levels, at 25 kHz. | | | K19, S1-PERMS |
| B4-5 | `cat /proc/bus/input/devices \| grep -E 'N: Name\|H: Handlers'`; `for z in /sys/class/thermal/thermal_zone*; do echo $z $(cat $z/type); done`; `aplay -l`; `amixer -c Codec scontrols`; `cat /sys/class/power_supply/axp20x-battery/current_now` on USB power and on battery (USB meter beside it); `evtest` on the power key and the **lid** | The input names include `gpio-keys-gamepad`, `gpio-keys-volume`, `adc-joystick` and `axp20x-pek` (the lid device, if any, by name). `zone0` is `gpu-thermal`. `aplay -l` shows card id `Codec`. Current signs match the meter (note the offset). Lid: which device and code on close/open. | | | K23 |
| B4-6 | `bluetoothctl` → `power on`, `scan on`; pair **one controller and one headset**; play audio for 5 min with `btmon >/tmp/btmon.log` running; `dmesg \| grep -iE 'btrtl\|hci\|out-of-order'` | Both pair and stay connected. Audio has no dropouts at 2 m. Count `Out-of-order packet` lines (feeds R42-DESK) and paste the btrtl firmware/config lines. | | | K16, R42 |
| B4-7 | Quit RetroArch to the console session: `redux-shell` should open on its own. Use the right stick to move the pointer, click wvkbd keys, and type `uname -a` + Enter. Then `redux-files`. | cage + the wvkbd flyout render on the panel (Panfrost); the pointer covers the whole screen, rests still at centre, and isn't too fast or slow. `uname` runs. Note the stick-feel changes wanted (range, centre, dead zone). | | | R35 |
| B4-8 | **Only if the owner has the private ReduxDS build on the card** (not in the public image): `reduxds-handheld <a homebrew .nds> --layout side`. Move the right stick right and down, press R2, then Menu+Select twice, then Menu+Start. | Both screens are drawn side by side. The pointer moves the way the stick does; if not, note which `--invert-rx/ry` fixes it, and the same for the left stick on the d-pad. Layouts change. Menu+Start exits, the console comes back, and `<rom>.sav` is written if the game saves. | | | REDUXDS (handheld frontend) |
| B4-9 | `systemctl suspend`, wait 30 s, then press the power key; `journalctl -b -k \| grep -iE 'PM: suspend\|resume\|panel' \| tail` | Resumes, and the picture comes back with the same colours and no shift. The backlight returns to the level it had. | | | K18 (panel.md row 3), K6 input |
| B4-10 | **Only on a PE6-high unit with a known v2 panel:** boot the opt-in v2 tree, with the v2 file on BOOT. | As B4-2 and B4-3, for `anbernic,rg34xx-sp-v2-panel`. | | | K9, K18 |

## After the run
- KR adds one `[V]` line per passed row on the task in the last column, quoting the log file and the key line.
- A fail gets a short note in the read-out (log lines plus a suspected layer: u-boot DT selection, panel file, driver,
  DT timing, userspace), and a new row or a reopened one.
- B4-6 `Out-of-order packet` counts go to R42-DESK. B4-8 stick signs go into ReduxDS (`--invert-*` defaults).
