# Sky connectors and two-row controls

Approved in chat: larger-than-letter sun/moon glyphs, center connectors solid
above horizon/dashed below, no visible horizon text, top-left linked OSM credit,
top-right map lock, two scroll rows (dials; slider left/zoom right), no Beam label,
angle text, third row or footer. Keep rotating bearings and upright symbols.

## Implementation

- [x] Test header corners, two-row alignment, absence of visible horizon/angle
  text, relative symbol sizing, connector solid/dashed rendering, rotation and
  missing-heading behavior. Retain live map-lock and responsive checks.
- [x] Add map header and readable backed OSM credit (link unchanged; official
  OSMF guidelines permit any map corner). Place tracking errors below header.
- [x] Replace scroll's controls/footer with one44dp slider/compactzoom row.
  Responsive dial captions use side-by-side text on short landscape screens.
- [x] Render larger sky symbols with room inside cardinal labels and connector
  lines driven independently by each body's aboveHorizon. Keep accessible
  bearing/altitude/horizon descriptions without persistent horizon text.
- [x] Full tests, analyzer, architecture checks, Android/iOS builds and emulator
  inspection. Obtain independent final review. No commits or new dependencies.

Review focus: each body's horizon changes independently; 0/90/180/270 headings;
missing heading hides bearings; large symbols avoid cardinal letters; 320portrait
and520landscape at2xtext retain44dp controls; OSMcredit legible near notches and
lock does not overlap credits or error notices. Existing dark backing and20px
arrow-tip gap remain.

## Verification

- Full Flutter suite:148passed, including actual pixel checks of solid/dashed
  rendering, all four sun/moon horizon combinations, four headings, header
  corner placement, two-row controls, map-lock regressions and responsive UI.
- Short520×320landscape includes21dp bottom safe area at2×text and verifies
  both connectors retain at least6dp of visible length. Landscape vertical
  padding was reclaimed; symbol sizing remains larger than cardinal text.
- Analyzer:noissues. Standalone architecture checks:11passed.
- Android debug APK and iOS simulator builds passed; app inspected in both
  orientations, with visible connectors and safe-area-aware map header.
- Independent read-only review approved the final geometry correction.
- Existing OSMcopyright link retained, with readable opaque backing. Official
  guidelines permit any corner: https://osmfoundation.org/wiki/Licence/Attribution_Guidelines
- No commits, merges or publishing. `git diff --check`clean.
