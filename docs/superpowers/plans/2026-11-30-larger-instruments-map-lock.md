# Larger instruments and map freeze implementation plan

> **For agentic workers:** Use executing-plans to implement this plan inline,
> then obtain one independent final review. Track steps below.

**Goal:** Make the parchment controls occupy roughly half the screen, with
approximately twice-size, readable dials, and make the lock freeze the map.

**Architecture:** Keep live streams and cubit state. An immutable screen UI
snapshot captures position and heading while map lock is active; map rendering
consumes that snapshot until unlocked. Dials continue to report live direction.
No platform orientation call is needed for map lock.

**Tech stack:** Existing Flutter/Bloc/MapLibre/SVG components, Flutter 3.44.4.

**Spec:** User-approved four-point plan in this chat (2026-11-30).

## Global constraints

- Half-screen controls, larger bold high-contrast cardinal letters, captions
  outside circles, rotating dials with upright letters.
- Lock freezes displayed position and bearing; unlock immediately catches up.
- Live sensors continue while locked; existing background/route gating remains.
- Keep zoom and beam controls usable while locked; retain no-gesture map.
- Keep centered marker tip, real OSM, attribution, and no locating banner.
- Retain current checkout, existing edits and current zoom stepping. No commits.

## Review focus

- Lock before first fix must not start following when a fix arrives.
- Heading/location events, location failures and background/resume cannot move
  a locked map; unlocking uses the newest valid inputs.
- Camera queues/style/layout callbacks must consume frozen values too.
- Small portrait, short landscape and 2–3x text must preserve controls and
  actual 44dp button hit areas.
- Standard portrait dials should reach at least 110dp, with readable cardinal
  lettering; symbols must not obscure those letters.

## Task 1: Freeze map pose

Files: map_state.dart, map_cubit.dart, map_provider.dart,
ui_models/map_pose_ui.dart, map_canvas_widget.dart, torch_overlay_widget.dart,
map_instruments_widget.dart, test/widget_test.dart, test/tracking_test.dart.

- [x] Add failing widget regressions: lock after fix, receive a different fix
  and heading, camera remains unchanged; unlock catches up immediately.
  Lock before first fix keeps fallback camera until unlocked. Retain control
  interactions and marker centering; no orientation request from map lock.
- [x] Add MapPoseUI(position: PositionUI?, heading: double?), frozenMap state
  with clear flag, derived mapLocked/mapPosition/mapHeading. Implement
  toggleMapLock() synchronously. Remove orientation use-case injection from
  map cubit/provider; leave standalone orientation infrastructure untouched.
- [x] All camera listeners, bounds and overlay consume mapPosition/mapHeading.
  Label action Lock map / Unlock map, show Map locked status.
- [x] Run widget/tracking tests and compare camera coordinates and bearings.

## Task 2: Enlarge and clarify instruments

Files: map_screen.dart, map_instruments_widget.dart, compass_widget.dart,
sky_widget.dart, instrument_dial_widget.dart, app_fonts.dart, relevant tests,
README.md.

- [x] Add failing layout checks: panel occupies half screen; standard portrait
  dials >=110dp; readable bold cardinals; no overflow at existing 5 responsive
  fixtures and real 44dp interactive targets.
- [x] Set panel height factor .5. Give dials the main space; landscape places
  beam/zoom/lock beside the two dials. Titles and readings remain outside dial
  circles. Use sans-serif bold cardinal lettering sized to the enlarged face,
  with sky markers inside the cardinal ring.
- [x] Verify full Flutter tests, analyzer, standalone architecture checks,
  Android debug and iOS simulator builds. Run app and inspect both orientations.
- [x] Independent review, address findings, update README and verification log.

## Verification and rulings

- Approved four-point plan implemented inline in the existing checkout.
- Map-only lock leaves direction instruments and sensor streams live. Frozen
  UI pose plus a view-owned camera fallback cover missing sensor inputs,
  late platform callbacks and viewport changes.
- The taller panel required moving the SVG needle above the parchment. Its tip
  stays at `(screen.width / 2, screen.height / 2)` and ignores all touches.
- Removed the redundant Zoom title to keep its readout legible at small widths;
  buttons, distance value and reset remain visible in every layout.
- Sky symbols scale into a reserved inner disk, leaving cardinal letters clear.
- Preserved the workspace's existing +/-1 NM zoom stepping (and fractional
  zoom-in below 1 NM). Four baseline tests still expected older halving steps;
  their expectations now match the existing behavior.
- Regression tests were observed failing before the lock, dial sizing,
  slider target, symbol overlap, late camera callback and camera bounds fixes.
- Full `fvm flutter test --no-pub`: **143 passed**.
- Standalone `fvm dart test/architecture_test.dart`: **11 passed**.
- `fvm flutter analyze --no-pub`: **no issues**.
- Android debug APK and iOS simulator Runner.app built successfully.
- App inspected on Android emulator in portrait and landscape.
- Independent read-only review approved the corrected implementation.
- `git diff --check`: clean. No commits, merges, or publication.
