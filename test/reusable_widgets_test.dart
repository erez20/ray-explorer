import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:ray_explorer/ui/widgets/navigation_instruments/navigation_instruments_widget.dart';
import 'package:ray_explorer/ui/widgets/lock_control/lock_control_widget.dart';
import 'package:ray_explorer/ui/widgets/status_banner/status_banner_widget.dart';
import 'package:ray_explorer/ui/widgets/map_canvas/map_canvas_widget.dart';
import 'package:ray_explorer/ui/widgets/needle_overlay/needle_overlay_widget.dart';
import 'package:ray_explorer/ui/widgets/direction_beam/direction_beam_widget.dart';
import 'support/vector_map_platform.dart';

void main() {
  testWidgets(
    'Reusable controls work in a separate screen without a map cubit',
    (tester) async {
      var span = 10.0;
      var angle = 30.0;
      var locked = false;
      var status = 'Ready';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) => Column(
                children: [
                  LockControlWidget(
                    locked: locked,
                    onPressed: () => update(() {
                      locked = !locked;
                    }),
                  ),
                  StatusBannerWidget(
                    message: status,
                    onRetry: () => update(() {
                      status = 'Retried';
                    }),
                  ),
                  Expanded(
                    child: NavigationInstrumentsWidget(
                      headingRadians: 0,
                      sunAzimuthRadians: 0,
                      sunAltitudeRadians: .3,
                      moonAzimuthRadians: 1.5,
                      moonAltitudeRadians: -.3,
                      angleDegrees: angle,
                      nauticalMiles: span,
                      onAngleChanged: (value) => update(() {
                        angle = value;
                      }),
                      onZoomIn: () => update(() {
                        span -= 1;
                      }),
                      onZoomOut: () => update(() {
                        span += 1;
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('10 NM'), findsOneWidget);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pumpAndSettle();
      expect(find.text('9 NM'), findsOneWidget);
      await tester.tap(find.byTooltip('Lock'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Unlock'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Retried'), findsOneWidget);
      await tester.drag(find.byType(Slider), const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(find.byType(Slider)).value, greaterThan(30));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reusable native map accepts camera properties without a map cubit',
    (tester) async {
      final previous = MapLibrePlatform.createInstance;
      final platform = TestVectorMapPlatform();
      MapLibrePlatform.createInstance = () => platform;
      addTearDown(() {
        MapLibrePlatform.createInstance = previous;
      });
      Widget view({required LatLng target, required double heading}) =>
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    child: MapCanvasWidget(
                      styleAsset: '{}',
                      userAgent: 'ReusableWidgetTest',
                      initialCameraPosition: const CameraPosition(
                        target: LatLng(0, 0),
                        zoom: 11,
                      ),
                      target: target,
                      headingRadians: heading,
                      visibleNauticalMiles: 10,
                      locked: false,
                      focalPoint: const Offset(200, 200),
                    ),
                  ),
                  const Positioned.fill(
                    child: DirectionBeamWidget(
                      origin: Offset(200, 200),
                      beamAngleDegrees: 30,
                      headingRadians: 0,
                    ),
                  ),
                  const Positioned.fill(
                    child: NeedleOverlayWidget(origin: Offset(200, 200)),
                  ),
                ],
              ),
            ),
          );
      await tester.pumpWidget(view(target: const LatLng(51, -.1), heading: 0));
      await tester.pumpAndSettle();
      expect(platform.camera.target, const LatLng(51, -.1));
      expect(platform.camera.bearing, 0);
      await tester.pumpWidget(
        view(target: const LatLng(52, .2), heading: math.pi / 2),
      );
      await tester.pumpAndSettle();
      expect(platform.camera.target, const LatLng(52, .2));
      expect(platform.camera.bearing, closeTo(90, .01));
      expect(find.bySemanticsLabel('Map location needle'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
