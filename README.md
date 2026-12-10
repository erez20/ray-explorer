# RayExplorer

A Flutter map viewer using free `maplibre_gl` and OpenStreetMap public vector tiles.
Labels stay upright while the map rotates with your heading.
No API key, billing account, or credit card is required.

The Dart package is `ray_explorer`. Android and iOS both use the app identifier
`com.rayexplorer.app` and display the name **RayExplorer**.

The map shows your live location and a direction beam that turns with your
phone. The beam stays pointed at the top of the screen while the map rotates
with your heading. The beam reaches the screen edges, fading from white through warm yellow
to transparent; a translucent black layer dims the surrounding map.

Allow location access while using the app. The brass navigation needle's tip stays 20 logical pixels above the scroll
and marks your live location; native map padding keeps the geography aligned
with that tip. Panning is disabled so
your location stays fixed at the needle, including while zooming. The top-to-bottom map span is
10 nautical miles (18,520 meters) by default, adjusted for latitude and screen
size. The compact −/+ controls change the visible span from 0.25 to 80 NM. Heading updates preserve the selected span. Map gestures,
including pinch zoom, are disabled.

A parchment scroll covering approximately 40% of the portrait screen contains a brass compass, sun/moon direction dial, map freeze lock, a 5°–90° beam slider (30° default), and zoom controls. The scroll has two rows: the dials, then an unlabelled angle slider on the left
and compact zoom controls on the right. The map lock sits at the top-right of
the map; readable, linked OpenStreetMap attribution sits at the bottom-left,
8 logical pixels above the scroll. Locking the map freezes its displayed position and bearing; unlocking catches
up to the latest inputs. The dials, sensors, beam and zoom controls stay live. Sun/moon positions are calculated
offline using `dart_suncalc` and refreshed each minute while tracking is active.
Each larger sun/moon symbol connects to the center: a solid line means above
the horizon, and a dashed line means below. Persistent horizon labels are omitted.
The compass retains its bold cardinal letters. The sun/moon dial has no
N/E/S/W labels: its symbols travel on the outer brass ring. Titles and readings
sit below the dials (alongside them in short landscape layouts). The needle stays visible above the parchment. A solid dark backing hides the
map behind and beneath the scroll, including the bottom safe area. Short
landscape layouts use up to half the height to keep controls readable.
Widget transforms rotate the compass markings and celestial positions using the
same smoothed heading; captions remain upright. The brass dial faces are painted
locally, with a bundled parchment image, SVG tick marks, and a licensed serif font.
Street and place labels depend on OpenStreetMap data and zoom level. Ramat Aviv
is the fallback view until the first real location arrives. If direction is
unavailable, the needle remains visible without a beam. Sensors stop when the app
is backgrounded or the map is covered by another route. Android compass readings
are corrected from magnetic north using the current location; iOS uses its
true-north reference frame.

## Location access

One app-root permission cubit checks access at startup and whenever the
app returns to the foreground. Checks and requests follow use cases →
`LocationAccessRepo` → the repository-owned permission source. A shared stream
lets multiple screens observe the result without subscribing to another cubit.
Approximate location is accepted.

When a route first needs location, the app requests it through the native
permission prompt. On Android, it tries the native prompt once more if the
first denial is still requestable. If the second denial is also requestable,
the **Allow location** action lets the user try again.
A permanent denial offers **Go to Settings**. On Android, this opens the app's
settings page with guidance to find **Permissions → Location**. Users can
dismiss the dialog and continue using the map.
Location-dependent routes opt in with `meta: {AppRouter.requiresLocationKey: true}`.
Access is checked again when the app resumes.
On iOS, the app shortcut cannot directly open the global Location Services switch,
so the notice explains its location under Privacy / Privacy & Security.

Tracking use cases stop location and heading demand while access is unverified or
denied. Revocation clears live position, sun/moon data and any frozen map pose,
including on covered screens. A temporary GPS error preserves an intentional map
lock. Native tracking permission failures also update the shared access state.

## App icon

The selected compass artwork is stored in `assets/icons/app_icon.png` (opaque
square for iOS and legacy Android) and `assets/icons/app_icon_round.png` (round
Android foreground). Android adaptive icons keep the artwork inside the safe
area so launcher masks preserve the compass and its top loop. iOS applies its
own mask to the opaque square artwork.

Regenerate the native Android and iOS icon sizes from the project root:

```sh
fvm dart run tool/generate_app_icons.dart
```

These source images are build inputs, not additional Flutter runtime assets.

## Run

The project pins Flutter 3.44.4 (Dart 3.12.2) in `.fvmrc`. With FVM installed:

```sh
fvm flutter pub get
fvm flutter run
```

For iOS (deployment target 15.5+), use the geolocator foreground-only build flag:

```sh
BYPASS_PERMISSION_LOCATION_ALWAYS=1 fvm flutter run
```

Simulator builds use the host architecture to avoid Xcode 27 multi-architecture
verification failures; physical-device build settings are unchanged.

Real compass behavior needs a physical device. Simulator location can be
simulated, but orientation hardware may be unavailable.

On this machine, the matching SDK is `/Users/erez/fvm/versions/3.44.4/bin/flutter`.
The `flutter` on PATH may point to an older SDK.

## Map service

- Android's main manifest includes Internet permission for release builds.
- HTTPS tiles work on iOS without additional transport exceptions.
- MapLibre uses its native HTTP cache and identifies the app in requests.
- The bundled CC0 Shortbread style is configured for screen-aligned labels.
  Style provenance and licensing are in `assets/maps/LICENSE.md`.
- Android requires API 24+; iOS requires 15.5+.
- OpenStreetMap attribution remains visible and links to the copyright page.
- Public tiles require an Internet connection, have no uptime guarantee, and
  must not be used for bulk downloads or offline-area downloads.

Review the [OpenStreetMap tile usage policy](https://operations.osmfoundation.org/policies/vector/)
before publishing. For larger usage, choose a suitable hosted tile provider.

## Checks

```sh
fvm dart run build_runner build
fvm dart test/architecture_test.dart
fvm flutter analyze
fvm flutter test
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
- `lib/ui/screens/map/` contains the stateless screen, cubit/state and thin
  builder widgets. Those builders select screen state and bind actions.
- `lib/ui/widgets/` contains reusable visuals: native map canvas, compass and
  sky dial, angle/zoom/lock controls, overlays, status banner and attribution.
  They accept explicit values/callbacks and never import a screen or its cubit.
- `lib/ui/ui_models/sky_ui.dart` supplies shared immutable sky values.
- Theme colors live in `lib/ui/theme/`.
- `test/architecture_test.dart` checks layer boundaries, allowed roots, pure
  Dart layers, public cubit entity exposure, clock access, shared dialog reuse,
  import style, named parameters, and service-locator access. It runs with plain Dart and Flutter.

`lib/data/sources/device/` wraps location and orientation plugins. A repository
shares demand-driven subscriptions and maps failures into domain responses.
Stream use cases feed the map cubit; entities become UI models at that boundary.
`LifecycleSourceImpl` observes app lifecycle through `AppLifecycleListener` in
`data/sources/device/lifecycle/`. `LifecycleRepoImpl` and
`WatchAppActivityUseCase` deliver foreground/background changes to the map cubit.
The cubit emits foreground and route-visibility state and controls sensor demand.
`MapScreen` is stateless; its provider forwards route visibility and owns cubit
initialization/disposal. No UI widget observes the app lifecycle.
`maplibre_gl` owns presentation vector tile loading/caching. There is no application
HTTP API or SQLite storage, so Dio/Drift are not required for this feature.

Project-wide instructions live in the root `AGENTS.md`, beside `pubspec.yaml`.
More specific instructions can go in subdirectories such as `lib/AGENTS.md`.

Reusable-widget boundaries are checked transitively by the architecture tests,
including conditional imports/exports. `test/reusable_widgets_test.dart` hosts
the controls and native-map interface in independent screen harnesses with no
BlocProvider or dependency injection. The native-map test uses a fake platform;
the application itself is also checked on the Android emulator.
