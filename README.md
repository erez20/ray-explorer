# Map Torch

A Flutter map viewer using `flutter_map` and OpenStreetMap public map tiles.
No API key, billing account, or credit card is required.

The map starts near Ramat Aviv, Tel Aviv. Drag to pan and pinch or double-tap
to zoom. Street and place labels come from OpenStreetMap and depend on the
available data and zoom level. The starting position is fixed, not GPS-derived.

## Run

Use Flutter with Dart 3.12.2 or newer (this project uses Flutter 3.44.4):

```sh
flutter pub get
flutter run
```

On this machine, the matching SDK is `/Users/erez/fvm/versions/3.44.4/bin/flutter`.
The `flutter` on PATH may point to an older SDK.

## Map service

- Android's main manifest includes Internet permission for release builds.
- HTTPS tiles work on iOS without additional transport exceptions.
- `flutter_map` uses its default tile caching and the app identifies itself as
  `com.maptorch.map_torch`.
- OpenStreetMap attribution remains visible and links to the copyright page.
- Public tiles require an Internet connection, have no uptime guarantee, and
  must not be used for bulk downloads or offline-area downloads.

Review the [OpenStreetMap tile usage policy](https://operations.osmfoundation.org/policies/tiles/)
before publishing. For larger usage, choose a suitable hosted tile provider.

## Checks

```sh
dart run build_runner build
dart test/architecture_test.dart
flutter analyze
flutter test
```

## Architecture

`AGENTS.md` defines the project conventions.

- `lib/main.dart` delegates to bootstrap.
- `lib/main/` owns logging/DI initialization and the app shell, which owns and
  disposes the long-lived `auto_route` router.
- `lib/core/` holds the shared getIt handle and logger initialization.
- `lib/main/injection/module/` provides named map configuration values.
- `lib/ui/routes/` declares navigation; generated routing and DI files are
  produced with `build_runner`, never edited manually.
- `lib/ui/screens/map/` contains the stateless map screen and its private
  canvas/attribution widgets. Theme colors live in `lib/ui/theme/`.
- `test/architecture_test.dart` checks layer boundaries, allowed roots, pure
  Dart layers, public cubit entity exposure, clock access, shared dialog reuse,
  import style, named parameters, and service-locator access. It runs with plain Dart and Flutter.

The required architectural packages are installed. The current feature has no
application business state or application API models, so no cubit, repository,
or empty domain/data layer is introduced. `flutter_map` owns presentation tile
loading/caching, and opening the copyright page stays in the UI. Add Dio/JSON
models when implementing application API access, and Drift when implementing
application SQLite persistence, as specified by `AGENTS.md`.

Project-wide instructions live in the root `AGENTS.md`, beside `pubspec.yaml`.
More specific instructions can go in subdirectories such as `lib/AGENTS.md`.
