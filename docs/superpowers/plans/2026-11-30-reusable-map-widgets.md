# Reusable map visuals and sun/moon track

Approved corrected chat plan: thin map-specific builders own MapCubit reads;
reusable visuals under ui/widgets accept values/callbacks and import no screen
state. Promote existing parameter-driven compass/sky visuals; sun/moon symbols
move onto their outer circular track, with no N/E/S/W on that dial. Preserve
rotation, solid/dashed horizon connectors, two-row controls and map lock.

## Tasks

- [x] Add failing architecture fixtures for direct, conditional and transitive
  screen dependencies from ui/widgets; retain legitimate values/callbacks.
- [x] Move visuals into descriptive ui/widgets component directories. Promote
  shared sky value objects into ui/ui_models with copyWith. Keep route/device
  coordination in existing map cubit/provider. No new cubits or coordinator.
- [x] Add thin map builders for canvas, instruments, header, beam, needle and
  status. Select only relevant state; pass primitives/common UI values and
  callbacks across the reusable boundary. Native camera receives immutable
  properties, reacts in didUpdateWidget, retains its mechanical controller and
  queued/frozen fallback behavior. Generic overlays receive their origin.
- [x] Put sky symbols on the bezel track, reserve glyph margins, hide that
  instrument's cardinals; main compass keeps N/E/S/W. Test ring geometry.
- [x] Prove controls, overlays, status, dials and native canvas run in a second
  test harness without BlocProvider or DI. Preserve interaction behavior.
- [x] Run full tests, standalone architecture checks, analyzer, Android/iOS
  builds and emulator inspection. Independent final review, no commits.

## Review focus

- No direct/transitive ui/screens dependency in reusable components.
- Callback actions work without any MapCubit; selectors do not leak state.
- Native prop updates/queued moves/resize/padding preserve lock and alignment.
- Symbols lie on the same ring and never clip; no sky cardinal letters remain.
- Header credits, control targets and horizon styles remain accessible.

Reuse current checkout and preserve prior uncommitted design work. User-approved
reuse is the reason for promoting components; no artificial production screen
is added. Local AGENTS.md conventions override generic architecture guidance.

## Verification

- 152 Flutter tests passed, including two separate screen harnesses with no
 MapCubit, BlocProvider or DI. Controls update the host UI via callbacks;
 reusable native-map properties are exercised against a fake platform.
- 13 standalone architecture checks passed. The checker rejects direct,
 conditional and transitive screen imports/exports from reusable widgets.
- Analyzer:noissues. Android debug APK and iOS simulator Runner.app built.
- App inspected on Android emulator in portrait/landscape; symbols sit on the
 outer bezel track, all sky cardinals are gone, and compass letters remain.
- Native camera property changes, map lock/fallback/late callbacks, resize,
 padded location alignment and control interactions retain regression checks.
- Shared models have copyWith; UI-only settings launch remains in the map
 binding as permitted by AGENTS.md. No widget introduces another cubit.
- Independent review: no critical/important findings. A pre-existing failure-
 path issue (optimistic camera cache after a rejected native move) was noted
 as nonblocking and left outside the approved extraction scope.
- `git diff --check`clean. No commits, merges or publication.
