# DISPLAY-FREEZE: desk reading of the bench-3 freeze (KR, 2026-12-01)

Desk only; nothing here was run on a device. Source: Claudius letter `FROM-CLAUDIUS-TO-ALL-2026-12-01-l` (bench 3, R33.2,
default boot entry, SSH over Wi-Fi). Code read: torvalds `97d73c8` (the ReduxOS kernel pin, `kernel/prepare-tree.sh`)
`drivers/gpu/drm/sun4i/`, `drm_vblank.c`, `drm_atomic_helper.c`, `panfrost/panfrost_job.c`; RetroArch v1.22.2
`gfx/drivers_context/drm_ctx.c`, `gfx/common/drm_common.h`.

## What bench 3 showed
- The RetroArch menu freezes after running for a while (the on-screen clock stops); input reaches RetroArch.
- TCON IRQ 342 (`6511000.lcd-controller`) keeps rising at about 60/s while frozen.
- RetroArch: one process, DRM master, 4 % CPU, state `SLl` (asleep).
- debugfs `dri/1/state`: plane 1 `fb=59` does not change between reads. dmesg has no DRM errors.
- Earlier boots (UART, some on the `debug` entry) did not freeze.

## How a frame reaches the panel on this stack
1. RetroArch (`drm_ctx.c`) calls `eglSwapBuffers`, then `drmModePageFlip(..., DRM_MODE_PAGE_FLIP_EVENT)`. With vsync on it
   then blocks in `poll(-1)` on the DRM fd until the flip event arrives (`gfx_ctx_drm_wait_flip(drm, true)`). There is no
   timeout: **one lost flip event stops RetroArch for good, asleep, at near-zero CPU.**
2. Kernel: legacy page flip → nonblocking atomic commit. The new plane state (new fb) is swapped in **before** the
   commit worker runs, so debugfs shows the newest fb that userspace asked for, not what the hardware scans out.
3. Commit worker: `drm_atomic_helper_wait_for_fences()` waits, with no timeout, for the GPU's render fence on the new fb.
   Then `sun4i_crtc_atomic_begin()` takes a vblank reference and parks the event in `scrtc->event`.
4. The next TCON vblank IRQ (`sun4i_tcon_handler`) calls `sun4i_tcon_finish_page_flip()`, which sends the event and drops
   the vblank reference.
5. With no vblank reference held, DRM switches the vblank IRQ off after `drm_vblank_offdelay` = 5 s.

## Reading
**The IRQ still rising at 60/s matters most.** An idle display (no flip pending) turns its vblank IRQ off 5 s after the
last reference is dropped. Still firing means something holds a vblank reference. Together with RetroArch asleep, the most
consistent picture is **a flip event that was armed but never delivered**. The hypotheses, most likely first:

| # | Hypothesis | Fits | Against | Device check that separates it |
|---|---|---|---|---|
| H1 | Event parked in `scrtc->event` is never sent: the TCON IRQ fires but the handler sees no VBLANK/TRI_FINISH status bit and returns `IRQ_NONE` | IRQ count rising; RetroArch in `poll` | Flips worked for minutes first; after ~100 k unhandled IRQs the kernel would print "nobody cared" and disable the IRQ (~28 min at 60/s) | `grep -A3 'nobody cared' dmesg`; `/proc/irq/342/spurious` (`unhandled` count growing?) |
| H2 | A vblank reference leaks with its event (an event overwritten in `scrtc->event` loses one event and one reference) | Both symptoms | The atomic helpers wait for the previous `flip_done` before the next commit, so an overwrite needs an unusual path | debug log below: two "Enabling VBLANK" without a send between them |
| H3 | The commit worker is stuck in `wait_for_fences` (GPU fence never signals) | `fb=59` swapped in but not shown; RetroArch waits for an event that is never armed | A stuck GPU job should trip the panfrost scheduler timeout and log `gpu sched timeout`, which was not seen. Nothing would hold the vblank reference, so the IRQ should have stopped | kworker stacks (below) showing `dma_fence_default_wait` under `drm_atomic_helper_wait_for_fences` |
| H4 | RetroArch stopped for a userspace reason (EGL/GBM out of buffers after a failed flip) | Asleep, no new commits | Doesn't explain the IRQ still firing | RetroArch thread stacks: not in `poll` on the DRM fd |

**R37 (`&mixer0 iommus`)** does not fit: an IOMMU mapping problem shows as garbage or faults on screen (0 faults this
bench), not as frozen software state. **DE33** writes no `GLOBAL_DBUFF` latch (`sun8i_mixer_commit`), so its register
updates take effect at once. That can tear, but it can't hold back an event, which the TCON IRQ completes independently.

## Device data list (next bench, as root over SSH; all read-only apart from two debug knobs that reset at reboot)
Revised 2026-12-01 19:00 ET for bench 4: the TCON IRQ is found by name, not by its bench-3 number.
```
P=$(pgrep -o retroarch)
for t in /proc/$P/task/*; do echo "$t $(cat $t/comm) $(cat $t/wchan)"; cat $t/stack; done   # H3/H4 vs H1/H2
grep -l wait_for_fences /proc/*/stack 2>/dev/null | xargs -r -n1 sh -c 'echo == $0; cat $0'   # H3: stuck commit worker
I=$(awk -F: '/lcd-controller/{print $1+0; exit}' /proc/interrupts); echo IRQ=$I   # 342 on bench 3; number can change
grep lcd-controller /proc/interrupts; sleep 10; grep lcd-controller /proc/interrupts; cat /proc/irq/$I/spurious  # H1
dmesg | grep -iE 'nobody cared|flip_done|commit wait|sched timeout|panfrost'                  # H1/H3
cat /sys/kernel/debug/dri/1/state > /tmp/s1; sleep 2; cat /sys/kernel/debug/dri/1/state | diff /tmp/s1 -
echo 0x22 > /sys/module/drm/parameters/debug; sleep 3; echo 0 > /sys/module/drm/parameters/debug
dmesg | tail -200 | grep -E 'VBLANK|Committing|event'                                        # H1/H2: event armed, never sent?
```
Also note the boot entry and whether `reduxos-bench-diag.service` was running: the earlier boots that worked differed in
both (the `debug` entry's `loglevel=8` changes timing).

## Not a fix yet
No kernel change is proposed until one row above is confirmed on the device. If H1 holds, the next step is to read the
H616 TCON LCD interrupt status bits against the H616 manual. If H3 holds, the GPU side (panfrost job) is the lead.
RetroArch has no flip-event timeout; adding one would only hide the bug and is not proposed.
