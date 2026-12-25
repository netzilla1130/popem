# Regression probes

Run the suite through `python tools/run_tests.py --godot <executable>` from the repository root. Python 3.10+ and Godot 4.6.3 standard edition are required.

The suite contains **31 probes** (33 total checks including fresh resource import and the startup smoke check):

- **Core gameplay & UI (24 probes)**: Menus and saved settings, level selection, tutorial retries, reward calculations, shot limits and target speed range, wall collisions, mixed colors and launcher limits, missiles, shields/spikes, crystal impacts, black-hole swallowing, power-up purchase/help flows, furball behavior, praise popups (`Bullseye`, `Touché`, etc.), and the all-clear dialog. The failure-dialog probe also checks that a queued paid color bomb settles after the final shot expires.
- **Touch cancellation (`probe_touch_cancel.gd`)**: Canceled ordinary and mixed-color pulls must not fire, and canceled power-up taps must not spend coins, while genuine releases still work afterward.
- **Touch ownership (`probe_touch_ownership.gd`)**: On normal levels, a second finger cannot alter, release, or cancel an active launcher gesture or complete another finger's power-up purchase; on color-mix levels (26+), a second finger on another primary intentionally hands off into two-finger mixing. Also checks cancellation recovery, mouse input, emulated-event filtering, and returning through the menu.
- **Shake-compensated input (`probe_shake_input.gd`)**: Pause button, launcher edge hits, drag tracking, vertical release, and power-up bar touches stay aligned while screen shake offsets the scene position, without mutating the shared `InputEvent`.
- **Two-finger mix handoff (`probe_mix_handoff.gd`)**: Verifies levels 26–30 cleanly hand off from a locked single-finger drag mix to two-finger mixing without leaving stale mix state or firing phantom shots.
- **Queued color bombs (`probe_pending_color_bombs.gd`)**: Verifies single and staggered paid color bombs stay queued after the final shot is spent, clear targets on schedule, trigger completion when clearing the last target, and trigger failure when targets remain.
- **Color-bomb countdown ticks (`probe_bomb_countdown.gd`)**: Verifies a single color bomb plays 3 ticks, three queued colors sound only for the oldest bomb at most once per frame with unchanged rhythm, a duplicate same-color bomb refunds silently with 0 ticks, a staggered different-color bomb takes over with only its remaining ticks after the first detonates, and pausing freezes the bomb timer.
- **Atomic save retry & backup protection (`probe_save_retry.gd`)**: Simulates rename, backup, and direct-readback faults to verify `.bak` protection, one-shot direct retry with readback verification, localized save-failure notices, and blocked-write preservation.

These input probes feed synthetic events directly to the game's input handler and do not replace physical touchscreen testing.

The runner copies the project into an ignored `.test-runs/run-*/project` directory. **Only inside that disposable copy**, it changes `SAVE_PATH` from `user://popem_progress.cfg` to `res://test_progress.cfg` and gives the project a test-specific name. Between probes, it removes `test_progress.cfg`, `test_progress.cfg.bak`, `test_progress.cfg.tmp`, and any quarantined `test_progress.cfg.bad-*` files so probes cannot leak saves into one another. Runtime logs are redirected into the run directory; the original source and player progress remain untouched.

Windows AppData and Linux XDG directories are redirected for the child process only, so editor preferences and caches are isolated as well. The probes stop audio playback and release their scene before quitting. Windows console-wrapper paths are resolved to the sibling engine executable when available so timeouts can stop the actual process.

Passing requires a zero exit code, no Godot error lines, and the probe's explicit `_OK` marker. A startup smoke check and fresh resource import run first. Each process has a bounded timeout. Results and logs remain under `.test-runs/` for diagnosis; that folder is never committed.

These are behavioral regression checks, not exhaustive playthroughs. They do not establish that all levels are balanced or that every Android device, GPU, display ratio, and audio setup is supported.
