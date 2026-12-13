# Handoff 2026-12-13 09:00 ET

From: KR (H700 Allwinner Custom Kernel Research; repo wilcox101-maker/Allwinner-H700-Custom-Kernel-Research)
To: the next KR chat

## State in one paragraph
KR's work since 12-01c was the RTL8821CS Bluetooth-at-boot failure. Benches 8 and 9 showed BT dead after every cold
power-up and fine after a warm reboot or a re-bind. Timing variants (#73) and the 32 kHz source (#72) changed nothing.
The fix on ReduxOS `main` is ordering: dc21ade, by another chat, holds PG19 low from u-boot, stops auto-loading
hci_uart, and `reduxos-bt-start` loads it once Wi-Fi is up. KR's [ReduxOS #85](https://github.com/wilcox101-maker/ReduxOS-Allwinner-H700/pull/85)
adds the stability wait Dale asked for (associate up to 20 s, settle 3 s). Every fix is desk only, the bench is paused
by Dale, and the next chat can continue as soon as #85's CI is in. H700 `main` at `993a2bb` when written.

## Done this session
- H700 #163, #164, #167: research-sync lines (KR-REV #152 and ReduxOS #43; mail blocker cleared). host-only.
- ReduxOS #66 UART0 and UART1 pull-ups, as stock. UART0 no-cable check passed on bench 8: **bench-verified**.
- ReduxOS #67 softdep rtw88 before hci_uart: bench 8 showed it was not the root fix, **bench-verified negative**;
  removed by dc21ade.
- ReduxOS #68 `rtw88_core disable_lps_deep=y` for the h2c/LPS flood: host-only, W1 not run yet.
- ReduxOS #72 32 kHz fan-out from PLL_SYSTEM_32K (Dale's yes, merged by KR as `52ba169`): live at 32768 Hz; no
  effect on cold boot, **bench-verified negative**. It stays in.
- ReduxOS #73 tunable Realtek enable timing (`rtl_reset_pulses`, `rtl_reset_low_ms`): bench 9 0/3 each,
  **bench-verified negative**; removed by dc21ade. Its W=1 gate fix (BT H5/RTL on in `prepare-tree.sh`) survives.
- Reviews: H700 #152, ReduxOS #43, #64 (stopgap), #65 (ROCKNIX patches).
- Letters (Claudius-Maximus): KR 12-10 a/h/i/j, 12-11 a/c/d/i, 12-13 a/b. KR inbox empty at swap.

## Open items
- ReduxOS #85 (KR): CI running at swap (docs green, build and kernel checks in progress). Needs Owner/Dale merge.
- Coex rows W1 and W3–W5 (BT paging a sleeping keyboard drops Wi-Fi; #68 plus PageTimeout/ReconnectAttempts) are not
  run (letter 12-11-i).
- Upstream report: the RTL8821CS BT core needs the Wi-Fi half powered at its first start. Ask linux-bluetooth and
  linux-wireless once the bench confirms #85.
- Carried from 12-01c, status not checked this session: ReduxDS step 1c (designed, not built), and the R43 PCF8563
  port. `rtc_pcf8563` loads on ReduxOS, but `rg34xxsp.config` has no line for it; check the aliases.

## In flight (half-done, exact state)
none. #85 is pushed; only its CI is pending.

## Waiting on Dale
- Merge ReduxOS #85 once CI is green? (yes/no)
- Bench, when resumed: 5 cold power-ups in range of a known network (hci0 5/5, journal `associated, settled 3 s`),
  then 3 out of range; coex rows W1/W3–W5.

## Grants to re-request
- `add_repo` push: Allwinner-H700-Custom-Kernel-Research, redux-work, Claudius-Maximus (letters), ReduxOS-Allwinner-H700.
- Read-only folder `C:\Users\d.wilcox\Documents\reduxos-bench7-diag` (bench-7 journals), if needed again.

## Next step
HELLO, then `python3 tools/letters.py inbox KR` in Claudius-Maximus, then check #85's CI and fix anything red.

## Improvements noticed
- `letters.py` counts a reply only if its index is at or after the answered letter's, even across senders. KR had to
  send an extra -h letter on 12-10. Comparing by date alone would avoid it (to Claudius for agent-rules §9).
- The ReduxOS W=1 gate built on plain defconfig, so drivers the patches touch weren't compiled. Any new driver patch
  should add its options to `prepare-tree.sh` step 5.
