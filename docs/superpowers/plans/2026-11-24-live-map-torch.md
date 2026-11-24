# Live Map Torch Implementation Plan

Goal: A real location dot and phone-heading beam reaching the map viewport edge,
white near the dot, yellow outward, transparent at its end; dim map outside.
Spec: user-approved live-location choice and AGENTS.md.

Architecture: device location/motion sources owned by a lazy singleton repository,
pure Dart response streams through stream use cases, screen cubit/state/provider,
UI-only painter projected through the current map camera.

1. Add geolocator/flutter_rotation_sensor and foreground permissions. Wrap plugins
   in data/sources/device/{location,motion}, with interchangeable interfaces.
   Expose typed entities and mapped failures; share demand-driven sensor streams.
2. Add use cases and map cubit with lifecycle cancellation, error states, first-fix
   following, pan-to-unfollow, and recenter. Test lifecycle and error recovery using
   controlled streams. Never expose entities from cubit APIs/state.
3. Implement a CustomPainter layer: projected location + heading + map rotation,
   60-degree cone, radius covering every viewport corner, white/yellow/transparent
   gradient with feathered sides, black translucent outside, blue dot on top.
   Keep gestures and attribution usable. Test pixels/geometry for cardinal headings.
4. Generate DI/router code. Run plain Dart architecture checks, all Flutter tests,
   analysis, formatting; review independently. Attempt device build if available.

Review focus: cancellation during permission prompts; missing heading vs fake north;
heading wrap-around and map rotation; denial/services disabled recovery; pan/recenter;
landscape orientation; no sensor subscriptions in background/covered routes.

Decisions: 60-degree beam and 58% outside dim are initial visual defaults. No
background tracking; when heading unavailable, show dot and status without a beam.
Existing fixed Ramat Aviv view remains only until a real location is received.

## Verification record

- Pixel tests validate beam reach, feathering, cardinal headings, and dot-only
  behavior for unavailable headings.
- Stream/cubit tests cover shared demand, recovery, permission failure, lifecycle
  cancellation, north wrap, magnetic correction, and retry/background races.
- Routed UI tests cover attribution, map rotation, and pause/resume.
- Android debug APK built successfully after native declination integration.
- iOS arm64 simulator compiled successfully via Xcode with deployment target 15
  and BYPASS_PERMISSION_LOCATION_ALWAYS=1. Flutter's generic multi-architecture
  simulator invocation encountered an SDK architecture verification issue.
- Physical-device location/compass calibration has not been exercised.
