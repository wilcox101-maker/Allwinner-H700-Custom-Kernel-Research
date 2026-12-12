# Device checklist: ROCKNIX 20261202 on a spare card (one session, K2)

For the owner. **Spare card only. The stock card comes out and stays out.** Nothing is written to the stock
card or to the device's own storage. Purpose: learn what a mainline kernel already does on this exact
unit before Phase 2. Background: [kernel-findings-2026-11-13.md](kernel-findings-2026-11-13.md). Prepared
2026-11-13, refreshed 2026-12-10 for ROCKNIX release 20261202, the newest with H700 images (its kernel predates ROCKNIX's 7.3.5 move on 12-05; tag 20261208 has no images) and the questions ReduxOS benches 5-7
left open (Bluetooth at boot, TF2 across suspend, power-key wake). Nothing below has been run yet.

**Known already, so step 0 is optional:** the owner's unit is LPDDR4, 2 GiB (`[V]` bench 1 SPL `DRAM: 2 GiB`, LPDDR4
U-Boot boots it), and its PE6 panel strap reads low, so it has the **original** panel (`[V]` ReduxOS bench cards boot
`-redux-panel.dtb`). Step 0 is still useful for the CPU speed fuse (K22).

## 0. Before: identify the board (on the current stock/Redux system, terminal or SSH)
Write down the output of each:
1. RAM: `grep MemTotal /proc/meminfo`
2. DRAM voltage (DCDC3):
   `for r in /sys/class/regulator/regulator.*; do echo "$(cat $r/name) $(cat $r/microvolts 2>/dev/null)"; done`.
   ROCKNIX's rule: 1100000 = LPDDR4, 1200000 = LPDDR3. The regulator name on stock 4.9 may not be
   `vdd-dram`; look for `dcdc3`.
3. Panel: `dmesg | grep -i -E 'lcd|panel|fog|rg34'`, and the stock firmware version on the card.
4. CPU steps: `cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_frequencies`
5. Trips: `cat /sys/class/thermal/thermal_zone*/trip_point_*_temp`
6. CPU speed fuse (read-only, root). It is the 16-bit value at physical `0x03006200`, the same cell
   the stock and mainline kernels use. First try
   `for n in /sys/bus/nvmem/devices/*; do echo $n; xxd -l 4 $n/nvmem; done`; if that finds nothing:
   `python3 -c "import mmap,os,struct;f=os.open('/dev/mem',os.O_RDONLY|os.O_SYNC);m=mmap.mmap(f,4096,mmap.MAP_SHARED,mmap.PROT_READ,offset=0x03006000);print(hex(struct.unpack('<I',m[0x200:0x204])[0]))"`
7. CPU voltage at the top step: `cat /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_cur_freq` and the
   `dcdc1` (or `vdd-cpu`) line from step 2's loop, read together while a game runs

If step 2 is unclear, stop and send the output first: the image choice depends on it.

## 1. Flash and set the device tree (PC side)
1. Image: `ROCKNIX-H700.aarch64-20261201-DDR4.img.gz` (1.19 GB, SHA-256
   `c6b340df5ccfaf9ca3f9c822ed73c984a743d8f37b4266694ccebd43e8a89f91`) from
   https://github.com/ROCKNIX/distribution/releases/tag/20261202 (the owner's unit is LPDDR4).
   Flash it to the **spare** card with balenaEtcher. Never the stock card or the ReduxOS bench card.
2. On the card's ROCKNIX partition, copy `device_trees/sun50i-h700-anbernic-rg34xx-sp.dtb` to the
   partition root and rename it `dtb.img`. This is the original-panel tree, which matches the owner's PE6 strap. Use the
   `-v2-panel` tree only if the screen is wrong (step 4).
3. Power off the device, swap in the spare card (TF1), power on.
4. **Screen garbled or blank with sound:** hold power 10 s at once (keep a wrong panel driver's run
   time short). Then put `sun50i-h700-anbernic-rg34xx-sp-v2-panel.dtb` in as `dtb.img` instead.
   Record which one worked.

## 2. Checks (PASS / FAIL + what you saw)
| # | Check | Look for |
|---|---|---|
| 1 | Boot | Reaches EmulationStation; note seconds from power on |
| 2 | Screen | Correct picture, no flicker; brightness setting changes the backlight |
| 3 | Buttons | Every button registers in ROCKNIX's controller setup |
| 4 | Sticks | Both sticks, all four directions each, correct way round (note any inverted axis) |
| 5 | Lid | Close: screen off / sleep. Open: back where you were |
| 6 | Suspend | Power press sleeps; power press wakes into the same game. Battery % before and after 30 min asleep |
| 7 | Wi-Fi | Joins your network |
| 8 | Audio | Speaker, headphones, volume keys |
| 9 | Battery | % shown; charging shows on USB-C |
| 10 | TF2 | A card in the second slot shows up (optional) |
| 11 | Bluetooth at boot | 5 reboots: each time, ROCKNIX's Bluetooth menu lists the controller (or `bluetoothctl list` over SSH shows one). Count how many of 5. ReduxOS gets 4 of 8 (bench 7), so this tells us whether ROCKNIX's kernel and order avoid the race |
| 12 | BT keyboard | Pair the bench keyboard once, reboot, and see whether it reconnects by itself |
| 13 | TF2 across suspend | With a card in TF2: sleep 2 min, wake, and check the card is still listed (ROCKNIX 0158 + 0159) |
| 14 | Power-key wake | Wake with the power key: the device stays awake and doesn't sleep again at once (0157) |

## 3. Logs (ROCKNIX SSH or Samba share; enable in its network settings)
```
cat /proc/device-tree/rocknix-dt-id
cat /sys/power/mem_sleep
cat /storage/.config/sleep.conf.d/sleep.conf
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_available_frequencies
cat /sys/class/thermal/thermal_zone*/trip_point_*_temp
for r in /sys/class/regulator/regulator.*; do echo "$(cat $r/name) $(cat $r/microvolts 2>/dev/null)"; done
ls /sys/class/bluetooth; dmesg | grep -i -E 'hci|bluetooth|h5|rtl' > /storage/bt-rocknix.txt
dmesg | grep -i -E 'mmc|4022000' > /storage/mmc-rocknix.txt
dmesg > /storage/dmesg-rocknix.txt
```
Copy the three `.txt` files and the outputs off the card. Claude can run this section over SSH itself (the owner's standing OK, with a live output window). Afterwards: power off, put the stock card back.

Results go to the owner chat as one hw-result note (the owner's words plus the logs).
