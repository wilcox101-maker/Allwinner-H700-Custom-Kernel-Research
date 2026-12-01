# R42-DESK: the two bench-2 kernel notes, read at the desk

KR, 2026-12-01, for the Manager's KR queue (research-sync 12:30, item 3). Desk only: read from mainline source
(torvalds `19cc08c`, 2026-11-30, one day after our pin `97d73c8`). The functions quoted are the same in both. Nothing was run on a device.

## 1. DE33: "pixel format with alpha exposed but blend mode not setup" (4 planes)
- **Where it comes from:** `drm_mode_config_validate()` → `validate_blend_mode_for_alpha_formats()`
  (`drivers/gpu/drm/drm_mode_config.c`). It warns once per plane, at probe, when a plane lists a format with alpha
  (ARGB/ABGR/…) and the driver never created the `pixel blend mode` property. It is a probe-time lint, not a runtime error.
- **Why sun8i trips it:** `sun8i_ui_layer.c` / `sun8i_vi_layer.c` create `alpha` and `zpos` but no blend-mode property,
  and the mixer never writes `SUN8I_MIXER_BLEND_PREMULTIPLY` (0x84). That register's reset state takes **non-premultiplied
  (coverage)** input, while DRM assumes **pre-multiplied** for a plane without the property.
- **What it can change on screen:** only planes showing pixels with partial alpha. RetroArch's fullscreen output and the
  console are opaque, so there is no effect. cage + wvkbd (R35, the OSK) composites in software onto one plane, so
  probably no effect there either. A translucent hardware overlay plane would get slightly wrong edges (premultiplied
  pixels blended as coverage).
- **Prior work (the "better wheel"):** Roman Stratiienko's "drm/sun4i: Add support for premulti/coverage blending mode
  handling" (v4, 2020-03) and "drm/sun4i: sun8i: Add support for pixel blend mode property" (2022-06), discussed with
  Jernej Škrabec and Maxime Ripard. **Neither is merged.** Taking one now would be an out-of-tree display patch for a
  warning.
- **Verdict: leave it.** No kernel patch now: it is cosmetic for our use and has no upstream fix to carry. Act only if
  bench 4 row B4-7 (OSK) or a later overlay shows wrong translucent edges. Then start from Stratiienko's 2022 patch, with
  credit, and send it upstream with Jernej in Cc.

## 2. rtl8821cs: btrtl "Out-of-order packet arrived" (×5)
- **Where it comes from:** `h5_rx_3wire_hdr()` in `drivers/bluetooth/hci_h5.c`. The RTL8821CS talks Three-Wire UART (H5).
  A reliable packet whose sequence number is not the one expected is dropped, an ACK is requested, and the controller
  **retransmits**. Nothing is lost; the message logs one recovered retransmission.
- **Why a few at bring-up are expected:** `h5_btrtl_open()` starts at 115200 baud with flow control off. After the
  firmware loads, `h5_btrtl_setup()` switches to the baud rate and flow-control bit from the config file's `0x000c`
  entry (`btrtl_get_uart_settings()`). Retransmissions around that switch, and during the firmware download, are the usual
  source. The board DT has `uart-has-rtscts` on `uart1`.
- **Link to K16:** the flow-control bit comes from `rtl_bt/rtl8821cs_config.bin`. Upstream's file lacks stock's four extra
  entries. If the count keeps growing **during use** (not just at probe), the first suspect is that config (baud rate / flow
  control) against stock's. That is K16's question and needs the device.
- **Verdict: benign as seen (5 lines, service up).** Bench 4 row B4-6 counts them after 5 minutes of headset audio. A
  count that stays at the probe-time value closes R42's BT half; a growing count or audio dropouts move it to K16.
