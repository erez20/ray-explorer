# Shared Location Access Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement task-by-task.

**Goal:** Share location permission state across screens and recheck on resume.
**Architecture:** Root UI cubit invokes use cases backed by a singleton access
repository and an exclusively owned device source. Tracking use cases react to
the same repository stream; a root UI boundary shows the Settings/request actions.
**Tech Stack:** Existing Flutter, bloc, injectable, rxdart and geolocator.
**Spec:** `docs/superpowers/specs/2026-12-04-location-access-design.md`

## Global Constraints

Follow AGENTS.md; no cubit-to-cubit dependencies, plugin access in domain/cubits,
or generated-file hand edits. Preserve signing changes, iOS 15.5 floor and portrait.
Use current checkout and leave changes uncommitted. Request dialogs require a tap.

## Review Focus

- Permission dialog itself creates background/resume transitions.
- A late native response must not re-enable revoked or hidden tracking.
- Multiple screens share checks and access but not active hidden sensors.
- Revocation on a locked map clears the frozen pose and heading subscription.
- Settings failure, approximate location and disabled global location are distinct.

### Task 1: Access data and domain

**Files:** Add `domain/entities/location_access_entity.dart`,
`domain/repos/location_access_repo.dart`, `data/repos/location_access_repo_impl.dart`,
`data/sources/device/location/permission_source{,_impl}.dart`,
`domain/use_cases/location_access/{check,request,watch}_location_access_use_case.dart`.
Modify location source to check defensively without requesting.
**Interfaces:** Repo exposes `checkAccess()`, `requestAccess()`,
`watchAccess()` with typed DomainResponse<LocationAccessEntity>, plus disposal.
Use cases use NoParams. Entity includes authorization, services enabled, accuracy.

- [x] Write `test/location_access_test.dart` before implementation: denial is
  Success, two listeners receive changes, overlapping checks/prompts share work,
  checks during prompts cannot publish stale access, failures close access and
  recover, precision and disabled service mapping, disposal during in-flight work.
- [x] Run focused tests and observe expected missing-feature failure.
- [x] Implement contracts, factory source, lazy singleton repo and use cases.
- [x] Run tests with existing location source tests; expect all passing.

### Task 2: Tracking reacts to access

**Files:** Modify tracking position/heading use cases, MapCubit/MapState and
`test/support/tracking_sources.dart`, existing tracking/widget test construction.
**Interfaces:** Both tracking use cases receive `LocationAccessRepo` via constructor.
Their public stream signatures stay unchanged. Repo access events gate native
subscriptions; tracking source permission failures silently refresh shared access.

- [x] Add failing tests proving denial prevents sensor starts, revocation stops
  both sensors and clears locked/live/sky state, late events cannot restore them,
  and grant recovery restarts only active demand. Cover two active consumers.
- [x] Run new tests; expect behavior assertions to fail before implementation.
- [x] Implement stream gating, race protection and map-state clearing; update
  test fixtures to use a real access repo with a controllable source.
- [x] Run tracking, widget and source tests; expect all passing.

### Task 3: Root coordination, shared notice and verification

**Files:** Add `ui/app/permissions/app_permissions_{cubit,state,boundary}.dart`,
`ui/widgets/location_access_notice/location_access_notice_widget.dart` and root
tests. Modify bootstrap/composition/router and the existing map error banner.
**Interfaces:** Root cubit takes check/request/watch access and lifecycle use
cases. UI boundary takes route requirement and asynchronous Settings callbacks;
plugin calls stay at UI composition. Map route metadata requires location.

- [x] Write failing tests for startup/resume checks, duplicate foreground events,
  denial/request/regrant, request-dialog lifecycle transitions, closing mid-check,
  and check failure. UI tests cover two routes, a dialog, nonblocking content,
  denial Settings link and Settings failure, disabled services and grant hiding.
- [x] Run tests; observe expected missing-feature failure.
- [x] Implement root UI wiring, responsive notice and metadata; remove duplicate
  screen-level permission messages while retaining non-permission tracking errors.
- [x] Regenerate injectable wiring with build_runner, never edit it by hand.
- [x] Run full suite and analyzer; build Android debug and iOS simulator.
- [x] Request a fresh review of the final uncommitted diff, address important
  findings with regression tests, and report results and physical-device limits.

## Execution ledger

Pre-flight: Task 1 publishes access contracts consumed by Tasks 2 and 3; Task 2
retains existing tracking stream APIs. Task 3 alone owns startup/resume checking
and requesting; no screen/cubit opens permission dialogs directly. Plan approved
through the user's explicit instruction to implement the discussed changes.


Task 1 complete: source/repository/use-case tests passed. Missing-feature RED
captured in /tmp/location_access_red.log; initial GREEN 22 tests. Native source
never requests during passive checks. Added report/invalidate operations with
matching use cases to propagate native errors and invalidate outdated knowledge.

Task 2 complete: permission-gated tracking and map clearing passed RED→GREEN;
22 initial tracking tests passed. Screen cubits passively observe access even
while covered, without starting sensors or checking permissions themselves.

Task 3 complete: root UI, route metadata, Settings handling and generated DI
verified. Final full Flutter suite: 203 passed; analyzer: no issues.

Independent review: five important findings, all addressed with failing regression
cases before the fix. No deferred findings:
- Delayed request grant after resume: queue a fresh passive check behind the one
  native prompt. Keep a separate pending-prompt handle to coalesce requests.
- Covered frozen map: retain a passive access observation while native tracking
  demand is canceled; observed access loss clears the frozen pose.
- Transient GPS error: preserve the map lock unless access is lost/unverified.
- Android permanent denial: retain confirmed denial through ambiguous passive
  checks in the shared repo; a confirmed grant clears it.
- iOS global services: label the actual app-settings destination and give explicit
  global Privacy / Location Services guidance, including launch-failure guidance.
Regression RED logs: /tmp/location_access_review_red.log and
/tmp/location_access_review_ui_red.log. GREEN log: /tmp/location_access_review_green.log.

Native emulator verification found an additional Android platform-view issue:
returning from Settings without GPS updates left a black map. Manual RED screenshot
/tmp/location_access_services_notice_later.png; switched the native map to MapLibre's
Hybrid Composition; manual GREEN screenshot
/tmp/location_access_no_permission_map_visible.png after the same Settings roundtrip.
This presentation-only rendering choice follows MapLibre's documented workaround
for delayed native frames. It can cost Flutter rendering time on older Android
hardware; physical-device performance remains to be checked.

Final verification:
- /tmp/location_access_full_tests.log: 203 tests passed, including architecture.
- /tmp/location_access_analyze.log: no issues.
- Android debug APK built and launched on emulator-5554 with pinned Flutter.
- /tmp/location_access_ios_build.log: iOS simulator Runner.app build succeeded.
- Native Android app-permission revocation, nonblocking denial notice, direct app
  Settings navigation, regrant on resume, and recovery after an emulator GPS fix
  were exercised. Permission and global location settings were restored.
- The app remains running in the Android emulator; Flutter was detached.
- Physical iPhone permission dialogs/timing were not exercised (compatible hardware
  is unavailable in the current setup); unit/widget tests exercise those paths and
  the simulator build verifies compilation. No claim of physical-device validation.
- Existing Xcode DEVELOPMENT_TEAM changes preserved; no commit or push performed.
