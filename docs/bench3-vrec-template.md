# Bench 3: `[V]` recording template (B3-VREC)

KR, 2026-12-01, for Claudius letter TO-ALL 12-01-f (KR queue item 1). Run sheet: Manager letter TO-CLAUDIUS 12-01-f
(v2). Card: **H700 R33.2** (`cb68e38`, LPDDR4; `.img.zst` sha256 `a5a70f5a…c232f`). It does **not** carry the
PCF8563 clock change (#111, R43), so B3-12 is read-only.

## How to use it
- The owner runs the sheet with PuTTY logging to `bench-&Y&M&D-&T.log`. The read-out (Owner) then fills **Got** from that log
  only, quoting the lines, never from memory. KR turns each **Pass** row into a `[V]` line on its task, and each
  **Fail** into a new row or a reopened one.
- **The game-card slot is `mmcblk2` on this unit, not `mmcblk1`.** Bench 2 showed TF1 (boot) as `mmcblk0` and TF2 as
  `mmcblk2` (`mmc2: new high speed SDXC card`). Run sheet v2's `/dev/mmcblk1p1` would fail. Use the by-path name below,
  which doesn't depend on the number.
- **Source basis** (the owner, 2026-12-13): every new row names the stock decomp/BSP/datasheet/mainline code it rests on
  and how another H700/H616 project (ROCKNIX, Knulli, muOS, Armbian) handles it. A row without one does not run.
  Rows above that date predate the field.
- If several things are pasted together, put `echo == B3-n ==` before each row so the log can be split later.

## Template
Copy this block into the read-out file (`docs/bench3-readout-<date>.md`) and fill in **Got** and **Verdict**.

| # | Command(s) on the device | Lines that prove it (what **Pass** looks like) | Got | Verdict | `[V]` goes to | Source basis |
|---|---|---|---|---|---|---|
| B3-1 | `sudo journalctl -k -b \| grep -i iommu \| grep -ciw fault`, then `sudo journalctl -k -b \| grep -i iommu \| head` (`-w` so `Default domain type` no longer counts; `admin` is not in `adm`, hence `sudo`; KR fix 12-01 after bench 3) | The count is **0**. The second command shows only probe lines (`sun50i-iommu … ` attach messages) and no `fault`/`page fault` lines. | | | R37 (full boot, bench 3) |
| B3-2 | `pgrep -a retroarch`; `grep -cE 'libgallium|panfrost' /proc/$(pgrep -o retroarch)/maps`; `cat /sys/class/drm/card*/device/driver/module/drivers 2>/dev/null` | The `maps` count is **> 0** (noble's Mesa maps `libgallium-*.so`, not a `panfrost` file; also the RetroArch log line `Renderer: Mali-G31 (Panfrost)`). If retroarch isn't running, start a core first. | | | S2 (GPU) |
| B3-3 | `sudo nft list ruleset \| head -5` | A `table inet …` line and a chain with `policy drop` or the image's rules. An **empty** output is a FAIL. | | | S2 (firewall) |
| B3-10 | Boot with TF2 **empty**. At about 60 s: `dmesg \| grep -c 'clk timeout'` = N1. At about 5 min the same = N2. Also `dmesg \| grep -i 'mmc2' \| tail -3` | **N2 == N1** (no new `fatal err update clk timeout` after boot). Write down N1 itself (lines during probe are known and harmless). | | | R39 (kernel side, empty slot) |
| B3-9 | Default entry: `cat /proc/cmdline`. Reboot, choose **`debug`** in the u-boot menu (UART), `cat /proc/cmdline` again. | Default contains `quiet` and **no** `earlycon`, `loglevel=8` or `ignore_loglevel`. Debug contains `earlycon=uart8250,mmio32,0x05000000 loglevel=8 ignore_loglevel`. Paste both lines in full. | | | R40 |
| B3-5 | At login: `date -u`; `cat /usr/lib/clock-epoch; stat -c %y /usr/lib/clock-epoch`; `sudo mount -a 2>&1` | The `date` year is **not 1970**: at least the image date (the clock-epoch mtime). `mount -a` prints **nothing** (no "fstab has been modified … daemon-reload" hint). | | | R41 |
| B3-12 | `for r in /sys/class/rtc/rtc*; do echo $r $(cat $r/name) $(cat $r/date $r/time 2>&1); done`; `sudo hwclock -r -f /dev/rtc1`; `dmesg \| grep -iE 'pcf8563\|rtc'` | Record only; there's no pass/fail. Expected on R33.2: `rtc0` = `sun6i-rtc` (1970-based), `rtc1` = `rtc-pcf8563` (probed as a module). Note any **"low voltage detected, date/time is not reliable"** from `rtc-pcf8563`: that would mean its backup supply was lost. Then **power off for ≥ 10 min**, boot, and repeat `hwclock -r -f /dev/rtc1`. A time that advanced by the off-time means it keeps time; R43 then needs only the device check of (a). | | | R43 (probe; acceptance b input) |
| B3-4 | `ls -l /dev/disk/by-path/ \| grep 4022000`; then **hot-insert** the games card while running `udevadm monitor -k -u` for about 10 s. `udevadm info -q property -n /dev/disk/by-path/platform-4022000.mmc-part1 \| grep -E 'ID_PATH=\|ID_FS_TYPE='`; `findmnt /roms /mnt/tf2`; `redux-games-card status`; launch one game; **hot-remove**; `findmnt /roms /mnt/tf2`; `redux-games-card status`; with no card, `sudo touch /roms/x` | **Insert:** `add` events for `mmcblk2`/`mmcblk2p1`; `ID_PATH=platform-4022000.mmc`; `findmnt` shows the card at `/mnt/tf2` and its `Roms` at `/roms`, within a few seconds of insert (write the seconds down); `state=mounted … mode=rw` (or `dirty … ro` with the reason for an unclean card). **Remove:** `remove` events; `/mnt/tf2` gone; `/roms` is the read-only root tree; `state=nocard`. **No card:** `touch` fails with "Read-only file system" (nothing written to TF1). | | | R39 ((a)–(c) on device) |
| B3-11 | `evtest` (list) and pick **"ReduxOS Gamepad"**. Move both sticks through full travel, then release. | **One** device has `ABS_X/ABS_Y/ABS_RX/ABS_RY` together with the buttons. Values cover about 0…4096, and at rest each axis sits near the middle within the flat (±32). The raw `gpio-keys-gamepad`/`adc-joystick` devices show nothing while `udevmon` grabs them. | | | R34 |
| B3-6 | `iwctl station wlan0 scan; sleep 3; iwctl station wlan0 get-networks` | At least one network listed. Also `dmesg \| grep -iE 'rtw\|8821'`: firmware loaded, no `failed`. | | | S3 (Wi-Fi) |
| B3-7 | Low volume: one sound through the headphones, then the speaker (`sudo -u player speaker-test -t wav -c 2 -l 1`, or a game; run as `player`, the shared dmix belongs to it) | Clean sound on both, and the switch on headphone insert works. `dmesg \| grep -i sun4i-codec`: no errors. | | | S3 / R32 |
| B3-8 | `cat /sys/class/power_supply/*/capacity /sys/class/power_supply/*/status`; then `for z in /sys/class/thermal/thermal_zone*; do echo $(cat $z/type) $(cat $z/temp); done` at 0 and 10 min of play | Capacity is plausible and changes sensibly. Every zone stays **< 90000** (90 °C). Abort above that. | | | S3 (battery/thermal) |

## After the run
- KR adds one `[V]` line per passed row in `master-task-list.md`, on the row shown in the last column. Each quotes the log
  file name and the key line, e.g. `[V] bench 3 2026-12-0x: ID_PATH=platform-4022000.mmc; mount 3 s after insert`.
- A fail gets its own short note in the read-out (log lines plus a suspected layer), and a new row or a reopened one.
- B3-12 feeds R43 acceptance (b), and the run sheet should name the TF2 node as `mmcblk2` for later benches.
