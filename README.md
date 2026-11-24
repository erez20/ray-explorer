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
flutter analyze
flutter test
```

## Agent instructions

Put project-wide instructions in `AGENTS.md` in this directory, alongside
`pubspec.yaml`. More specific instructions can go in subdirectories such as
`lib/AGENTS.md`.
