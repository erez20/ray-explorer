# AGENTS.md alignment implementation plan

> Execute in the existing checkout. The user's request authorizes this refactor; AGENTS.md is the specification.

**Goal:** Align the existing app with AGENTS.md while preserving its appearance and behavior.
**Architecture:** Keep Cubit → use case → repository → source. Keep reusable visuals parameter-driven, but scope entity-backed sky presentation models to the map screen. Extend the pure-Dart architecture checker to prevent regressions.
**Tech stack:** Existing Flutter 3.44.4 / Dart 3.12.2, flutter_bloc, injectable, auto_route, rxdart and Equatable.
**Spec:** `AGENTS.md`.

## Constraints and rulings

- Reuse this checkout; leave changes uncommitted for review.
- Existing reusable-widget tests and the previous approved extraction establish that the instrument visuals are intentionally reusable. Preserve that public behavior; replace their screen-specific sky-model dependency with named scalar inputs.
- MapLibre's renderer owns tile networking; there is no app-owned JSON API or SQLite persistence requiring new dio/drift layers.
- Repository disposal is infrastructure cleanup, not a domain action. Injectable 3.1.3 generates disposal against the registered interface, so preserve its existing disposal contract and annotations.
- Retain native camera state as view-mechanical state, and settings launch as a UI operation.

## Task 1: Enforce architecture contracts

- [x] Add failing checker fixtures for invalid state/UI-model structure, cubit repository dependencies, nested entity conversions, singleton sources and registered cubits.
- [x] Extend `test/support/architecture_rules.dart` using analyzer AST, with positive fixtures for permitted cases.
- [x] Keep existing layer, import, route and pure-Dart checks working.

## Task 2: Align presentation boundaries

- [x] Move `SkyUI` and `CelestialPositionUI` to `ui/screens/map/ui_models/`, split by model.
- [x] Give reusable sky/navigation widgets named primitive inputs and update their callers and tests.
- [x] Convert entities to UI models in named locals immediately at the cubit's domain boundary.
- [x] Derive zoom availability in `MapState`, consumed by the builder.

## Task 3: Verify and review

- [x] Run standalone architecture tests with the pinned Dart SDK.
- [x] Run the full Flutter suite, including reuse, lifecycle and rendering regressions.
- [x] Run formatter, analyzer, and diff whitespace checks.
- [x] Obtain a fresh code review and resolve material findings.

## Review focus

- Reusable controls still work without MapCubit or DI.
- Partial sky inputs preserve waiting/direction-unavailable rendering.
- UI models stay within screen scope; entities never enter widget fields or renderable state.
- Source streams still recover after errors and cancel with consumer lifecycle.
- Checker fixtures cover valid as well as invalid patterns without inspecting generated code manually.

## Baseline

152 tests passed with `.fvm/flutter_sdk/bin/flutter test --no-pub`.

## Final verification

- 162 Flutter tests passed using the pinned SDK.
- 22 standalone pure-Dart architecture tests passed.
- Dart analysis reported no issues.
- Formatting and `git diff --check` passed.
- Independent review found one checker false positive around signal-only state
  hierarchies; explicit reviewed exemptions and positive/negative fixtures resolve it.
- Added coverage for partial sky inputs and cross-screen UI-model reuse.
- No DI annotations changed, so no generated files needed regeneration.
