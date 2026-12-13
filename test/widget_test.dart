import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:maplibre_gl/maplibre_gl.dart' hide LocationSource;
import 'package:ray_explorer/ui/widgets/map_canvas/map_viewport.dart';
import 'package:latlong2/latlong.dart' as geo;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/core/di/di.dart';
import 'package:ray_explorer/data/sources/device/location/location_source.dart';
import 'package:ray_explorer/data/sources/device/motion/motion_source.dart';
import 'package:ray_explorer/domain/entities/position_entity.dart';
import 'package:ray_explorer/main/injection/injection.dart';
import 'package:ray_explorer/main/ray_explorer_app.dart';
import 'package:ray_explorer/ui/widgets/direction_beam/torch_painter.dart';

import 'support/tracking_sources.dart';
import 'support/permission_source.dart';
import 'package:ray_explorer/data/sources/device/location/permission_source.dart';
import 'package:ray_explorer/ui/app/permissions/app_permissions_cubit.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/check_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/invalidate_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/request_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';
import 'support/vector_map_platform.dart';
import 'support/app_lifecycle.dart';
import 'package:ray_explorer/ui/screens/map/widgets/map_instruments/map_instruments_builder.dart';
import 'package:ray_explorer/ui/widgets/instrument_dial/instrument_dial_widget.dart';
import 'package:ray_explorer/ui/widgets/map_attribution/map_attribution_widget.dart';
import 'package:ray_explorer/ui/widgets/scroll_surface/scroll_surface_widget.dart';
import 'package:ray_explorer/ui/widgets/sky_dial/sky_connector_painter.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late TestVectorMapPlatform platform;
  late MapLibrePlatform Function() previousMapFactory;
  late TestLocationSource location;
  late TestMotionSource motion;
  setUp(() async {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    previousMapFactory = MapLibrePlatform.createInstance;
    platform = TestVectorMapPlatform();
    MapLibrePlatform.createInstance = () => platform;
    location = TestLocationSource();
    motion = TestMotionSource();
    configureDependencies();
    await getIt.unregister<LocationSource>();
    await getIt.unregister<MotionSource>();
    await getIt.unregister<PermissionSource>();
    getIt.registerFactory<PermissionSource>(() => TestPermissionSource());
    getIt.registerFactory<LocationSource>(() => location);
    getIt.registerFactory<MotionSource>(() => motion);
  });
  tearDown(() async {
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
    MapLibrePlatform.createInstance = previousMapFactory;
    await getIt.reset();
    await location.events.close();
    await motion.events.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('Calibration opens first and confirmation opens the map', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.text('Calibrate compass'), findsOneWidget);
    expect(find.text('SUN & MOON'), findsOneWidget);
    final animation = tester.widget<RawLottie>(find.byType(RawLottie));
    expect(animation.composition?.duration.inMilliseconds, closeTo(4000, 1));
    expect(find.byType(MapLibreMap), findsNothing);

    location.events.add(
      const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
    );
    await tester.pumpAndSettle();
    motion.events.add(math.pi / 2);
    await tester.pumpAndSettle();
    expect(find.text('E · 090°'), findsOneWidget);
    expect(find.byKey(const ValueKey('sun-connector')), findsOneWidget);
    expect(find.byKey(const ValueKey('moon-connector')), findsOneWidget);

    await tester.tap(find.text('Calibration done'));
    await tester.pumpAndSettle();
    expect(find.byType(MapLibreMap), findsOneWidget);
    expect(find.text('Calibrate compass'), findsNothing);
    expect(platform.camera.bearing, closeTo(90, .001));
    expect(find.text('E · 090°'), findsOneWidget);
    expect(motion.starts, 1);
    expect(motion.stops, 0);

    motion.events.add(math.pi);
    await tester.pumpAndSettle();
    expect(platform.camera.bearing, closeTo(121.5, .001));
    await disposeMap(tester: tester);
  });

  testWidgets(
    'Calibration returns on resume once confirmation is 30 seconds old',
    (tester) async {
      var now = DateTime.now();
      await tester.pumpWidget(testApp(now: () => now));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Calibration done'));
      await tester.pumpAndSettle();
      final mapCubit = tester
          .element(find.byType(MapLibreMap))
          .read<MapCubit>();

      now = now.add(const Duration(seconds: 29));
      setAppLifecycle(state: AppLifecycleState.paused);
      await tester.pumpAndSettle();
      setAppLifecycle(state: AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Calibrate compass'), findsNothing);

      now = now.add(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Calibrate compass'), findsNothing);
      setAppLifecycle(state: AppLifecycleState.paused);
      await tester.pumpAndSettle();
      setAppLifecycle(state: AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Calibrate compass'), findsOneWidget);

      await tester.runAsync(() => pumpEventQueue());
      await tester.pumpAndSettle();
      location.events.add(
        const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => pumpEventQueue());
      await tester.pumpAndSettle();
      motion.events.add(math.pi);
      await tester.pumpAndSettle();
      expect(find.text('S · 180°'), findsOneWidget);

      await tester.tap(find.text('Calibration done'));
      await tester.pumpAndSettle();
      expect(
        tester.element(find.byType(MapLibreMap)).read<MapCubit>(),
        same(mapCubit),
      );
      expect(platform.camera.bearing, closeTo(180, .001));
      expect(find.text('S · 180°'), findsOneWidget);
      await disposeMap(tester: tester);
    },
  );

  testWidgets('Map keeps attribution visible before location arrives', (
    tester,
  ) async {
    await pumpMap(tester: tester);
    expect(find.text('© OpenStreetMap'), findsOneWidget);
    expect(find.text('Finding your location…'), findsNothing);
    expect(find.text('Finding position'), findsNothing);
    await disposeMap(tester: tester);
  });

  testWidgets('App and instrument backgrounds match the shaded map land', (
    tester,
  ) async {
    await pumpMap(tester: tester);

    final scaffold = tester.element(find.byType(Scaffold));
    final backing = tester.widget<ColoredBox>(
      find.byKey(const ValueKey('control-background')),
    );
    expect(Theme.of(scaffold).scaffoldBackgroundColor, const Color(0xFF686664));
    expect(backing.color, const Color(0xFF686664));

    await disposeMap(tester: tester);
  });

  for (final (size, scale) in [
    (const Size(320, 640), 2.0),
    (const Size(390, 844), 2.0),
    (const Size(844, 390), 2.0),
    (const Size(568, 320), 2.0),
    (const Size(520, 320), 2.0),
    (const Size(844, 390), 3.0),
  ]) {
    testWidgets(
      'Instrument panel stays opposite the beam at $size with $scale× text',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        if (size == const Size(520, 320)) {
          tester.view.padding = const FakeViewPadding(bottom: 21);
          addTearDown(tester.view.resetPadding);
        }
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpMap(tester: tester);
        location.events.add(
          const PositionEntity(
            latitude: 32.112,
            longitude: 34.796,
            accuracy: 5,
          ),
        );
        await tester.pumpAndSettle();
        motion.events.add(math.pi / 2);
        await tester.pumpAndSettle();
        final panel = tester.getRect(find.byType(MapInstrumentsBuilder));
        expect(panel.top, greaterThanOrEqualTo(size.height / 2));
        expect(panel.height, lessThanOrEqualTo(size.height * .5));
        if (size.width < size.height) {
          expect(panel.height, lessThan(size.height * .45));
        }
        expect(find.byTooltip('Reset to 10 nautical miles'), findsNothing);
        expect(
          tester.getRect(find.byKey(const ValueKey('zoom-controls'))).width,
          lessThanOrEqualTo(170),
        );
        expect(find.byType(ScrollSurfaceWidget), findsOneWidget);
        if (size.width > size.height) {
          for (final dial in find.byType(InstrumentDialWidget).evaluate()) {
            expect(
              tester.getSize(find.byWidget(dial.widget)).shortestSide,
              greaterThanOrEqualTo(44),
            );
          }
        }
        expect(find.byType(Slider), findsOneWidget);
        expect(
          tester.getRect(find.byType(Slider)).height,
          greaterThanOrEqualTo(44),
        );
        expect(find.byTooltip('Lock map'), findsOneWidget);
        if (size == const Size(520, 320)) {
          for (final key in ['sun-connector', 'moon-connector']) {
            final painter =
                tester.widget<CustomPaint>(find.byKey(ValueKey(key))).painter!
                    as SkyConnectorPainter;
            expect(
              (painter.end - painter.start).distance,
              greaterThanOrEqualTo(6),
            );
          }
        }
        final lockRect = tester.getRect(find.byTooltip('Lock map'));
        final creditsRect = tester.getRect(find.text('© OpenStreetMap'));
        expect(lockRect.center.dx, greaterThan(size.width * .75));
        expect(lockRect.top, lessThan(size.height * .25));
        expect(creditsRect.left, lessThan(size.width * .25));
        expect(
          tester.getRect(find.byType(MapAttributionWidget)).bottom,
          closeTo(panel.top - 8, .01),
        );
        final sliderRect = tester.getRect(find.byType(Slider));
        final zoomRect = tester.getRect(
          find.byKey(const ValueKey('zoom-controls')),
        );
        expect(sliderRect.center.dx, lessThan(zoomRect.center.dx));
        expect(sliderRect.center.dy, closeTo(zoomRect.center.dy, .01));
        expect(find.textContaining('Beam '), findsNothing);
        expect(find.text('5°'), findsNothing);
        expect(find.text('90°'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(MapInstrumentsBuilder),
            matching: find.text('© OpenStreetMap'),
          ),
          findsNothing,
        );

        expect(
          tester.getRect(find.text('10 NM')).height,
          greaterThanOrEqualTo(12),
        );
        expect(tester.takeException(), isNull);
        for (final tooltip in ['Zoom in', 'Zoom out', 'Lock map']) {
          final button = find.byTooltip(tooltip);
          final ink = find.descendant(
            of: button,
            matching: find.byType(InkWell),
          );
          final target = tester.getRect(
            ink.evaluate().isEmpty ? button : ink.first,
          );
          expect(target.width, greaterThanOrEqualTo(43.99), reason: tooltip);
          expect(target.height, greaterThanOrEqualTo(43.99), reason: tooltip);
        }
        final insets = platform.contentInsets;
        expect(
          insets.top + (size.height - insets.top - insets.bottom) / 2,
          closeTo(panel.top - 20, .01),
        );
        final backing = tester.widget<ColoredBox>(
          find.byKey(const ValueKey('control-background')),
        );
        expect(backing.color.a, 1);
        final backingRect = tester.getRect(
          find.byKey(const ValueKey('control-background')),
        );
        expect(backingRect.top, closeTo(panel.top, .01));
        expect(backingRect.bottom, size.height);
        final torch = find.bySemanticsLabel('Map location needle');
        expect(
          tester.getTopLeft(torch) + const Offset(18, 2),
          Offset(size.width / 2, panel.top - 20),
        );
        await disposeMap(tester: tester);
      },
    );
  }

  testWidgets(
    'Panel zoom controls replace map gestures and preserve zoom with heading',
    (tester) async {
      await pumpMap(tester: tester);
      location.events.add(
        const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
      );
      await tester.pumpAndSettle();
      motion.events.add(0);
      await tester.pumpAndSettle();
      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.zoomGesturesEnabled, isFalse);
      expect(map.scrollGesturesEnabled, isFalse);
      expect(map.dragEnabled, isFalse);
      expect(
        map.cameraTargetBounds.bounds?.southwest,
        const LatLng(32.112, 34.796),
      );
      expect(
        map.cameraTargetBounds.bounds?.northeast,
        const LatLng(32.112, 34.796),
      );
      final initialZoom = platform.camera.zoom;
      expect(find.byTooltip('Follow my location'), findsNothing);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pumpAndSettle();
      final zoomed = platform.camera.zoom;
      expect(zoomed, greaterThan(initialZoom));
      motion.events.add(math.pi / 2);
      await tester.pumpAndSettle();
      final rotated = platform.camera;
      final viewport = tester.getSize(find.byType(MapLibreMap));
      expect(
        const geo.Distance().distance(
          MapViewport.coordinateAtOffset(
            camera: rotated,
            size: viewport,
            offset: Offset(viewport.width / 2, 0),
          ),
          MapViewport.coordinateAtOffset(
            camera: rotated,
            size: viewport,
            offset: Offset(viewport.width / 2, viewport.height),
          ),
        ),
        closeTo(16668, 2),
      );
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pumpAndSettle();
      final camera = platform.camera;
      final size = tester.getSize(find.byType(MapLibreMap));
      expect(
        const geo.Distance().distance(
          MapViewport.coordinateAtOffset(
            camera: camera,
            size: size,
            offset: Offset(size.width / 2, 0),
          ),
          MapViewport.coordinateAtOffset(
            camera: camera,
            size: size,
            offset: Offset(size.width / 2, size.height),
          ),
        ),
        closeTo(18520, 2),
      );
      await disposeMap(tester: tester);
    },
  );

  testWidgets('Map lock leaves beam and zoom controls usable', (tester) async {
    await pumpMap(tester: tester);
    final cubit = tester.element(find.byType(Slider)).read<MapCubit>();
    await tester.tap(find.byTooltip('Lock map'));
    await tester.pumpAndSettle();
    expect(cubit.state.mapLocked, isTrue);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(cubit.state.visibleNauticalMiles, 9);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(find.text('8 NM'), findsOneWidget);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(find.text('7 NM'), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(cubit.state.beamAngleDegrees, greaterThan(30));
    await tester.tap(find.byTooltip('Unlock map'));
    await tester.pumpAndSettle();
    expect(cubit.state.mapLocked, isFalse);
    await disposeMap(tester: tester);
  });

  testWidgets(
    'Locked map holds its pose and unlock catches up to live inputs',
    (tester) async {
      await pumpMap(tester: tester);
      location.events.add(
        const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
      );
      await tester.pumpAndSettle();
      motion.events.add(0);
      await tester.pumpAndSettle();
      final held = platform.camera;
      await tester.tap(find.byIcon(Icons.lock_open_rounded));
      await tester.pumpAndSettle();
      location.events.add(
        const PositionEntity(latitude: 32.2, longitude: 34.9, accuracy: 5),
      );
      motion.events.add(math.pi / 2);
      await tester.pumpAndSettle();
      expect(platform.camera.target, held.target);
      expect(platform.camera.bearing, held.bearing);
      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.cameraTargetBounds.bounds?.southwest, held.target);
      await tester.tap(find.byIcon(Icons.lock_outline));
      await tester.pumpAndSettle();
      expect(platform.camera.target, const LatLng(32.2, 34.9));
      expect(platform.camera.bearing, greaterThan(0));
      await disposeMap(tester: tester);
    },
  );

  testWidgets('Lock before first fix keeps the fallback pose until unlocked', (
    tester,
  ) async {
    await pumpMap(tester: tester);
    final held = platform.camera;
    await tester.tap(find.byIcon(Icons.lock_open_rounded));
    await tester.pumpAndSettle();
    location.events.add(
      const PositionEntity(latitude: 31.7, longitude: 35.2, accuracy: 5),
    );
    await tester.pumpAndSettle();
    motion.events.add(math.pi);
    await tester.pumpAndSettle();
    expect(platform.camera.target, held.target);
    expect(platform.camera.bearing, held.bearing);
    await tester.tap(find.byIcon(Icons.lock_outline));
    await tester.pumpAndSettle();
    expect(platform.camera.target, const LatLng(31.7, 35.2));
    await disposeMap(tester: tester);
  });

  testWidgets(
    'Location service loss clears a frozen map and resumes on restoration',
    (tester) async {
      await pumpMap(tester: tester);
      location.events.add(
        const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
      );
      await tester.pumpAndSettle();
      motion.events.add(0);
      await tester.pumpAndSettle();
      final held = platform.camera;
      await tester.tap(find.byTooltip('Lock map'));
      await tester.pumpAndSettle();
      location.events.addError(const LocationDisabledException());
      await tester.pumpAndSettle();
      expect(platform.camera.target, held.target);
      expect(find.bySemanticsLabel('Map location needle'), findsNothing);
      expect(find.byTooltip('Lock map'), findsOneWidget);
      expect(find.text('Location Settings'), findsOneWidget);
      setAppLifecycle(state: AppLifecycleState.paused);
      await tester.pumpAndSettle();
      setAppLifecycle(state: AppLifecycleState.resumed);
      await tester.runAsync(() => pumpEventQueue());
      await tester.pumpAndSettle();
      location.events.add(
        const PositionEntity(latitude: 31.7, longitude: 35.2, accuracy: 5),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() => pumpEventQueue());
      motion.events.add(math.pi / 2);
      await tester.pumpAndSettle();
      expect(platform.camera.target, const LatLng(31.7, 35.2));
      expect(platform.camera.bearing, closeTo(90, .01));
      await disposeMap(tester: tester);
    },
  );

  testWidgets('A late camera callback cannot move a lock without sensor data', (
    tester,
  ) async {
    await pumpMap(tester: tester);
    final held = platform.camera;
    await tester.tap(find.byTooltip('Lock map'));
    await tester.pumpAndSettle();
    final stale = CameraPosition(
      target: const LatLng(31, 35),
      bearing: 90,
      zoom: held.zoom,
    );
    platform.camera = stale;
    platform.onCameraMovePlatform(stale);
    platform.onCameraIdlePlatform(stale);
    await tester.pumpAndSettle();
    expect(platform.camera.target, held.target);
    expect(platform.camera.bearing, held.bearing);
    platform.camera = stale;
    platform.onCameraMovePlatform(stale);
    tester.view.physicalSize = const Size(900, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
    final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
    expect(map.cameraTargetBounds.bounds?.southwest, held.target);
    await disposeMap(tester: tester);
  });

  testWidgets('Portrait dials are large with readable cardinal lettering', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpMap(tester: tester);
    location.events.add(
      const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
    );
    await tester.pumpAndSettle();
    motion.events.add(0);
    await tester.pumpAndSettle();
    for (final dial in find.byType(InstrumentDialWidget).evaluate()) {
      final size = tester.getSize(find.byWidget(dial.widget));
      expect(size.shortestSide, greaterThanOrEqualTo(110));
    }
    for (final text in tester.widgetList<Text>(find.text('N'))) {
      expect(text.style?.fontSize, greaterThanOrEqualTo(20));
      expect(text.style?.fontWeight, FontWeight.w800);
    }
    await disposeMap(tester: tester);
  });

  testWidgets('Crossing north settles the camera without repeated updates', (
    tester,
  ) async {
    await pumpMap(tester: tester);
    location.events.add(
      const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
    );
    await tester.pumpAndSettle();
    motion.events.add(359 * math.pi / 180);
    await tester.pumpAndSettle();
    motion.events.add(3 * math.pi / 180);
    await tester.pumpAndSettle();
    expect(platform.camera.bearing, closeTo(0.4, 0.001));
    final moves = platform.moves.length;
    await tester.pumpAndSettle();
    expect(platform.moves.length, moves);
    await disposeMap(tester: tester);
  });

  testWidgets('Covered map pauses sensors and resumes when uncovered', (
    tester,
  ) async {
    await pumpMap(tester: tester);
    location.events.add(
      const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
    );
    await tester.pumpAndSettle();
    expect(location.starts, 1);
    expect(motion.starts, 1);
    final navigator = Navigator.of(tester.element(find.byType(MapLibreMap)));
    final pushed = navigator.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Covered'))),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => pumpEventQueue());
    expect(location.stops, 1);
    expect(motion.stops, 1);

    setAppLifecycle(state: AppLifecycleState.paused);
    navigator.pop();
    await pushed;
    await tester.pumpAndSettle();
    await tester.runAsync(() => pumpEventQueue());
    expect(location.starts, 1);

    setAppLifecycle(state: AppLifecycleState.resumed);
    await tester.runAsync(() => pumpEventQueue());
    await tester.pumpAndSettle();
    await tester.runAsync(() => pumpEventQueue());
    await tester.pumpAndSettle();
    expect(location.starts, 2);
    location.events.add(
      const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => pumpEventQueue());
    await tester.pumpAndSettle();
    expect(motion.starts, 2);
    await disposeMap(tester: tester);
  });

  testWidgets(
    'Live beam follows map rotation and releases sensors in background',
    (tester) async {
      await pumpMap(tester: tester);
      location.events.add(
        const PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5),
      );
      await tester.pumpAndSettle();
      motion.events.add(math.pi / 2);
      await tester.pumpAndSettle();

      TorchPainter painter() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter)
          .whereType<TorchPainter>()
          .single;
      expect(painter().headingRadians, 0);
      final torch = find.bySemanticsLabel('Map location needle');
      expect(torch, findsOneWidget);
      expect(
        tester.getTopLeft(torch) + const Offset(18, 2),
        Offset(
          tester.getSize(find.byType(MapLibreMap)).width / 2,
          tester.getTopLeft(find.byType(MapInstrumentsBuilder)).dy - 20,
        ),
      );
      expect(platform.camera.bearing, closeTo(90, 0.001));
      final camera = platform.camera;
      final size = tester.getSize(find.byType(MapLibreMap));
      final top = MapViewport.coordinateAtOffset(
        camera: camera,
        size: size,
        offset: Offset(size.width / 2, 0),
      );
      final bottom = MapViewport.coordinateAtOffset(
        camera: camera,
        size: size,
        offset: Offset(size.width / 2, size.height),
      );
      expect(const geo.Distance().distance(top, bottom), closeTo(18520, 2));
      motion.events.add(math.pi);
      await tester.pumpAndSettle();
      expect(painter().headingRadians, 0);
      expect(platform.camera.bearing, closeTo(121.5, 0.01));
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(900, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpAndSettle();
      final resized = platform.camera;
      final resizedSize = tester.getSize(find.byType(MapLibreMap));
      expect(resizedSize, const Size(900, 400));
      expect(painter().origin, tester.getTopLeft(torch) + const Offset(18, 2));
      expect(
        tester.getTopLeft(torch) + const Offset(18, 2),
        Offset(
          tester.getSize(find.byType(MapLibreMap)).width / 2,
          tester.getTopLeft(find.byType(MapInstrumentsBuilder)).dy - 20,
        ),
      );
      expect(
        const geo.Distance().distance(
          MapViewport.coordinateAtOffset(
            camera: resized,
            size: resizedSize,
            offset: Offset(resizedSize.width / 2, 0),
          ),
          MapViewport.coordinateAtOffset(
            camera: resized,
            size: resizedSize,
            offset: Offset(resizedSize.width / 2, resizedSize.height),
          ),
        ),
        closeTo(18520, 2),
      );

      setAppLifecycle(state: AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(location.stops, 1);
      expect(motion.stops, 1);
      expect(
        tester.element(find.byType(MapLibreMap)).read<MapCubit>().state.heading,
        isNull,
      );

      setAppLifecycle(state: AppLifecycleState.resumed);
      await tester.runAsync(() => pumpEventQueue());
      await tester.pumpAndSettle();
      expect(location.starts, 2);
      await disposeMap(tester: tester);
    },
  );
}

Future<void> disposeMap({required WidgetTester tester}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  // Sensor cancellation crosses the real event queue as well as Flutter frames.
  await tester.runAsync(() => pumpEventQueue());
  await tester.pumpAndSettle();
}

Future<void> pumpMap({required WidgetTester tester}) async {
  await tester.pumpWidget(testApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Calibration done'));
  await tester.pumpAndSettle();
}

Widget testApp({DateTime Function() now = DateTime.now}) => BlocProvider(
  create: (_) => AppPermissionsCubit(
    watchAppActivity: getIt<WatchAppActivityUseCase>(),
    checkLocationAccess: getIt<CheckLocationAccessUseCase>(),
    invalidateLocationAccess: getIt<InvalidateLocationAccessUseCase>(),
    requestLocationAccess: getIt<RequestLocationAccessUseCase>(),
    watchLocationAccess: getIt<WatchLocationAccessUseCase>(),
  )..init(),
  lazy: false,
  child: RayExplorerApp(
    watchAppActivity: getIt<WatchAppActivityUseCase>(),
    now: now,
  ),
);
