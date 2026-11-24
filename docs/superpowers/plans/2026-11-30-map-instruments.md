# Map instruments implementation plan

**Goal:** Keep the torch head centered while five controls occupy the third of
the screen opposite its upward beam. Remove locate-me and all map gestures.

**Architecture:** Keep MapScreen stateless. MapCubit owns beam width, visible
distance, orientation lock, and sky refresh; use cases isolate offline astronomy behind
a repository and its source. MapCanvas owns only native camera mechanics.

**Design:** Compass and sun/moon direction dials above beam/zoom controls, with a
lock in the panel header. Show below-horizon sky positions distinctly. The panel
overlays the map so neither the centered head nor the camera center shifts.
The current beam remains screen-up; controls are therefore screen-bottom in both
portrait and landscape. Orientation lock keeps the current portrait/landscape axis; controls and tracking remain active.

## Tasks

- [x] 1. Offline sky calculation: equatable domain values, repo, source, executable
  use case, DI generation. Verify known sun/moon bearings and failure mapping.
- [x] 2. Cubit controls: 5–90 degree beam (30 default), finite bounded zoom in
  nautical miles (10 default), orientation lock, minute sky refresh while active only.
  Verify clamping, locks, heading updates, refresh and lifecycle cancellation.
- [x] 3. Presentation: compass, sky dial, orientation lock, angle slider, distance zoom.
  Disable map gestures, preserve centered torch, derive cone width from state,
  and fit the selected nautical-mile span. Verify touch interactions, responsive
  layout, unavailable states, portrait/landscape centering and cone endpoints.
- [x] 4. Run full Flutter tests, standalone architecture checks, analyzer and a
  simulator build. Independently review changed code before completion.

## Review focus

- Longitude wrap and negative solar azimuth: normalize north-clockwise bearings.
- Location denied and direction absent: no fabricated celestial arrows.
- Late astronomy results after background/close: discard stale results.
- Narrow landscape and large text: panel fits without covering the torch head.
- Lock: the current portrait/landscape axis is retained, controls and tracking
  continue, unlock restores system orientation preferences.

The existing checkout is reused. No commit or publication is part of this task.

## Verification completed

- Flutter suite: 128 passed.
- Standalone architecture runner: 11 passed.
- Flutter analyzer: no issues.
- Android debug build and emulator launch succeeded; final code hot-restarted.
- Independent repair review reported no important runtime findings.
- The parchment/pirate design was not implemented.
