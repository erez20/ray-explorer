# Align Map Torch with AGENTS.md

Spec: AGENTS.md. Preserve the existing OpenStreetMap viewer and no-card setup.

1. Add the mandatory architecture packages and compatible generators. Add
   `test` and `analyzer` explicitly for the pure-Dart architecture suite.
2. Write architecture checks before restructuring: allowed roots, import
   boundaries, pure core/domain, cubit entity exposure, clock access, shared
   dialog consumers, composition root, route registration, and import style.
   Verify the existing monolithic app fails the composition requirements.
3. Move bootstrap and the root app into main/, getIt and logger into core/,
   router into ui/routes/, the map screen and its private widgets into
   ui/screens/map/, and theme tokens into ui/theme/. Generate router and DI.
4. Keep map rendering and copyright-link opening presentation-only. There is
   no application API model, persistence, or business action; do not invent
   sources, repositories, cubits, or empty domain/data folders. The map SDK
   retains its own tile networking and caching.
5. Test the routed map screen and credits-link failure behavior. Run format,
   analyzer, `dart test/architecture_test.dart`, and the complete Flutter suite.
   Review against AGENTS.md and update README with the architecture and commands.

Review focus: preserve initial map and attribution; dispose the router; retain
OSM caching and app identification; handle false/throwing URL launches; keep
architecture tests independent of Flutter and validate rejection using fixtures.

Execution: directly implement the user's requested compliance fixes in the
current project. No Git repository is initialized here.

## Completion record

- Installed required packages; generated routing and DI using build_runner.
- Architecture check initially rejected main.dart widgets, then passed after
  the composition/UI split.
- Independent review confirmed the production layout and found incomplete
  getIt lookup detection. Added failing regression cases, then fixed the guard.
- Added named-parameter enforcement and positive exception cases.
- All 15 Flutter tests pass, including 11 pure-Dart architecture tests.
- No Git commit created: the workspace is not a Git repository.
- No iOS/Android device build or live tile-rendering verification performed.
