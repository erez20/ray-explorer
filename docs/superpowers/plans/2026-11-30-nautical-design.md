# Nautical instruments implementation plan

**Approved:** User confirmed the five-step plan in chat with “go for it”.

**Goal:** Match the approved parchment-and-brass preview over real OpenStreetMap.
Keep the location marker's tip at the exact screen center, the viewing sector
screen-up, and the five instruments in the opposite lower third.

**Architecture:** Retain the existing data/repository/use-case/cubit flow.
Changes are presentation components and theme assets, plus approved build
configuration. Compass and sky rendering consume the existing smoothed heading;
sun/moon positions remain offline astronomical calculations.

## Constraints

- Real OSM geography and labels, visible attribution; parchment only on controls.
- Needle tip centered; 5–90 degree viewing sector, zoom buttons only, 10 NM default.
- Compass cardinal ring rotates opposite device heading; pointer is screen-up.
- Sky ring and celestial markers rotate with the same heading while captions
  remain upright. Each body has an explicit above/below-horizon status.
- Orientation lock continues tracking and allows controls to remain usable.
- Stateless MapScreen; design tokens in ui/theme; preserve architecture rules.
- Reuse the existing checkout. No commit, merge, or publication is requested.

## Tasks

- [x] 1. Parchment scroll surface, brass button/plaque treatments, type and color
  tokens, bundled SVG needle with its tip as the center anchor. Check centering
  and existing control interactions; inspect assets and the rendered app.
- [x] 2. Brass compass/sky dials with heading-driven ticks and cardinal labels,
  clear above/below-horizon indicators. Add regression checks for 0/90/180/270
  degrees, north wrapping, missing heading, and both bodies below the horizon.
- [x] 3. Pin Flutter 3.44.4 for this project using FVM; scope the verified Xcode 27
  workaround to simulator architectures. Run full Flutter tests, standalone
  architecture checks, analyzer, Android and iOS builds. Inspect the app.
- [x] 4. Independent final review and fixes; leave a concise verification record.

## Review focus

- Small portrait, short landscape, and large text remain usable in the lower third.
- Below-horizon sun/moon states do not depend solely on color or opacity.
- Rotation keeps marker positions and compass cardinal points mutually aligned.
- Missing heading does not fabricate a north direction or celestial bearing.
- Native simulator architecture setting does not change physical-device builds.

## Progress

Implemented and independently reviewed. Raster parchment is decorative only;
all text, needles, rings, indicators, and controls remain live widgets/vectors.
The moving dial rings and celestial markers use widget transforms; the static
brass faces are painted locally. Captions and marker icons stay upright.

Review corrections preserve full 44dp interactive targets in compact layouts,
keep horizon labels when heading is missing, and retain readable OSM attribution.
The user's follow-up removes the locating banner; the panel keeps its position
status, while actionable permission/service errors remain available.

Verification on 2026-11-30:

- `fvm flutter test --no-pub`: 137 tests passed, including cardinal rotation,
  both-below-horizon states, needle centering, controls and responsive layouts.
- `fvm dart test/architecture_test.dart`: 11 checks passed.
- `fvm flutter analyze --no-pub`: no issues.
- Android debug APK built; app inspected on Android emulator in portrait and
  landscape, with actual location, heading, needle and sky indicators.
- `fvm flutter build ios --simulator --no-pub`: built Runner.app. The SDK-scoped
  configuration maps an arm64e host to Flutter's arm64 simulator slice; device
  architectures remain unchanged.
- `git diff --check`: clean.

Physical-device compass behavior still needs validation with real hardware;
simulator interaction and four-heading widget tests do not replace that check.
No commit, merge, or publication performed.
