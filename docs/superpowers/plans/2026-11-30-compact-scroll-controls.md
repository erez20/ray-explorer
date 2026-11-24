# Compact scroll controls implementation plan

**Approved design:** Chat plan: approximately40% control panel, keep readable
instruments, delete Reset, compact minus/NM/plus beneath compass, lock alongside,
beam below, solid dark background behind and beneath scroll. User corrected
spacing choice to option1: arrow tip20logicalpixels above scroll.

**Architecture:** Retain existing state/lock streams. Shared UI layout geometry
positions scroll, arrow and beam. MapLibre viewport padding moves the geographic
camera target to that same arrow location; projection/zoom math accounts for it.
No new dependencies; no commits. Reuse existing checkout.

- [x] Add regressions for compact panel, Reset absence, NM group width, dark
  background,20px arrow gap and native padded center alignment. Preserve lock,
  gesture restrictions, full-screen NM span and responsive hit targets.
- [x] Add map layout constants: portrait40%; shortlandscape allowed up to50%
  to preserve legibility. Place compact zoom and lock row beneath dials, beam
  slider below. Dark opaque panel backing fills bottom safe area.
- [x] Share arrow/beam focal point and apply native content insets. Extend map
  projection with optional focalPoint; test asymmetric origin independently.
- [x] Keep existing valid linked ©OpenStreetMap attribution; no replacement
  logo needed per official OSMF Attribution Guidelines (verified in chat).
- [x] Full tests, analyzer, architecture checks, Android/iOS builds, inspect
  both orientations and obtain independent final review.

## Review focus

- Native location, beam origin and arrow tip agree after rotation/resize.
- Padding updates do not introduce camera loops or break frozen map fallback.
- No map visible through scroll alpha or beneath bottom safe area.
- Compact NM value remains readable with44dp button/slider hit areas.
- Small landscape preserves usable dials despite reduced panel height.

## Verification

- Full Flutter suite:145tests passed, including520×320 landscape at2×text,
  44dp interactive targets and dial sizes, compact NM width and20px tip gap.
- Native content insets match the arrow focal point; asymmetric projection test
  verifies a hand-calculated latitude rather than reusing layout formulas.
- Standalone architecture checks:11passed. Analyzer:noissues.
- Android debug APK and iOS simulator Runner.app built successfully.
- App inspected in portrait and landscape; map remains aligned at shifted tip.
- Independent review approved the landscape breakpoint correction and removal
  of the unused beam layout branch. `git diff --check` clean.
- Existing linked ©OpenStreetMap credit retained per OSMF guidelines:
  https://osmfoundation.org/wiki/Licence/Attribution_Guidelines
- No commits, merges or publication performed.
