# Shared location access

Approved scope: the permission architecture and Settings shortcut discussed in
chat, authorized for implementation on 2026-12-04.

- An app-root cubit consumes the existing lifecycle use case and silently checks
  location access at startup and on each transition to foreground. Screens stay
  stateless and never subscribe to another cubit.
- LocationAccessRepo owns a factory PermissionSource and the shared access stream.
  Its check/request operations return DomainResponse; denied access is a successful
  check. Source/plugin types do not cross the domain boundary.
- Checking and native permission requests are separate. Only an explicit user
  action opens a native permission dialog. Overlapping work is coalesced; a passive
  check must never override a request result. Checks include Location Services and
  precise/approximate access. Approximate access remains usable.
- Tracking use cases gate demand-driven location/heading streams from shared
  access state. Revocation stops both native streams, clears live and frozen map
  state and sky data, and prevents stale callbacks from restoring them. Source
  permission checks remain defensive but never open permission dialogs.
- A stateless app-wide boundary is composed above routed content and dialogs.
  It is invisible when access is granted, and shows a nonblocking notice only for
  routes requiring location. Route metadata lives in UI. Other routes remain usable.
- The notice offers Allow location when requestable and Open App Settings for any
  denial; disabled global Location Services offers Location Settings. Opening
  settings stays in UI, reports failure visibly, and return/resume rechecks access.
- Reusable notice widgets use values/callbacks only. No new package, background
  permission, route, platform floor, orientation, or map-design changes.
- Keep the user's pre-existing Xcode project/signing edits. Reuse the checkout;
  do not commit, publish, or push as part of this work.

Validation: real repositories with fake device sources; permission source platform
mapping; check/request concurrency; two access consumers; lifecycle pause/resume;
tracking cancellation and recovery (including a locked map and late events);
app-wide notice on two screen harnesses and over a dialog; Settings failures;
full Flutter suite, architecture rules, analyzer, and Android/iOS simulator builds.
