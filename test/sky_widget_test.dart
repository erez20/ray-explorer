import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/ui/widgets/sky_dial/sky_widget.dart';
import 'package:ray_explorer/ui/widgets/sky_dial/sky_connector_painter.dart';
import 'package:ray_explorer/ui/widgets/instrument_dial/instrument_dial_widget.dart';

void main() {
  testWidgets('Incomplete sky readings show a placeholder until complete', (
    tester,
  ) async {
    for (final missing in [0, 1, 2, 3, 4]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 180,
              height: 180,
              child: SkyWidget(
                headingRadians: 0,
                sunAzimuthRadians: missing == 0 ? null : 0,
                sunAltitudeRadians: missing == 1 ? null : .3,
                moonAzimuthRadians: missing == 2 ? null : 1,
                moonAltitudeRadians: missing == 3 ? null : -.2,
              ),
            ),
          ),
        ),
      );
      if (missing < 4) {
        expect(find.text('Waiting for location'), findsOneWidget);
        expect(find.byIcon(Icons.wb_sunny_rounded), findsNothing);
        expect(find.byIcon(Icons.nightlight_round), findsNothing);
      } else {
        expect(find.text('Waiting for location'), findsNothing);
        expect(find.byIcon(Icons.wb_sunny_rounded), findsOneWidget);
        expect(find.byIcon(Icons.nightlight_round), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Each body independently selects a solid or dashed connector', (
    tester,
  ) async {
    for (final (sunAbove, moonAbove) in [
      (true, false),
      (false, true),
      (true, true),
      (false, false),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 180,
              height: 180,
              child: SkyWidget(
                headingRadians: 0,
                sunAzimuthRadians: 0,
                sunAltitudeRadians: sunAbove ? .3 : -.3,
                moonAzimuthRadians: 1,
                moonAltitudeRadians: moonAbove ? .3 : -.3,
              ),
            ),
          ),
        ),
      );
      for (final (key, above) in [
        ('sun-connector', sunAbove),
        ('moon-connector', moonAbove),
      ]) {
        final painter =
            tester.widget<CustomPaint>(find.byKey(ValueKey(key))).painter!
                as SkyConnectorPainter;
        expect(painter.aboveHorizon, above);
        expect(painter.end.distanceSquared, greaterThan(0));
      }
    }
  });

  testWidgets(
    'Sky symbols share a circular track without clipping or cardinal letters',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: SizedBox(
              width: 110,
              height: 110,
              child: SkyWidget(
                sunAzimuthRadians: 0,
                sunAltitudeRadians: .3,
                moonAzimuthRadians: math.pi / 2,
                moonAltitudeRadians: -.2,
                headingRadians: 0,
              ),
            ),
          ),
        ),
      );
      for (final letter in ['N', 'E', 'S', 'W']) {
        expect(find.text(letter), findsNothing);
      }
      final ring = tester.getRect(find.byType(InstrumentDialWidget));
      final sunRadius =
          (tester.getCenter(find.byIcon(Icons.wb_sunny_rounded)) - ring.center)
              .distance;
      for (final icon in [Icons.wb_sunny_rounded, Icons.nightlight_round]) {
        final marker = tester.getRect(find.byIcon(icon));
        expect((marker.center - ring.center).distance, closeTo(sunRadius, .01));
        expect(
          tester
              .getRect(find.byKey(const ValueKey('sky-dial')))
              .contains(marker.topLeft),
          isTrue,
        );
        expect(
          tester
              .getRect(find.byKey(const ValueKey('sky-dial')))
              .contains(marker.bottomRight),
          isTrue,
        );
      }
    },
  );

  testWidgets(
    'Sky markers turn opposite the phone heading and distinguish below horizon',
    (tester) async {
      Widget view({required double? heading}) => MaterialApp(
        home: Center(
          child: SizedBox(
            width: 180,
            height: 180,
            child: SkyWidget(
              sunAzimuthRadians: 0,
              sunAltitudeRadians: .3,
              moonAzimuthRadians: math.pi / 2,
              moonAltitudeRadians: -.2,
              headingRadians: heading,
            ),
          ),
        ),
      );
      await tester.pumpWidget(view(heading: 0));
      final dialCenter = tester.getCenter(
        find.byKey(const ValueKey('sky-dial')),
      );
      final sun = find.byIcon(Icons.wb_sunny_rounded);
      final moon = find.byIcon(Icons.nightlight_round);
      expect(tester.getCenter(sun).dy, lessThan(dialCenter.dy));
      expect(tester.getCenter(sun).dx, closeTo(dialCenter.dx, 0.01));
      expect(tester.getCenter(moon).dx, greaterThan(dialCenter.dx));
      expect(find.text('Sun: above horizon'), findsNothing);
      expect(find.text('Moon: below horizon'), findsNothing);
      expect(find.byKey(const ValueKey('sun-connector')), findsOneWidget);
      expect(find.byKey(const ValueKey('moon-connector')), findsOneWidget);
      final fontSize = tester
          .widget<Text>(find.text('SUN & MOON'))
          .style!
          .fontSize!;
      expect(tester.widget<Icon>(sun).size, greaterThan(fontSize));
      expect(tester.widget<Icon>(moon).size, greaterThan(fontSize));
      await tester.pumpWidget(view(heading: math.pi / 2));
      expect(tester.getCenter(sun).dx, lessThan(dialCenter.dx));
      expect(tester.getCenter(sun).dy, closeTo(dialCenter.dy, 0.01));
      await tester.pumpWidget(view(heading: null));
      expect(sun, findsNothing);
      expect(moon, findsNothing);
      expect(find.text('Direction unavailable'), findsOneWidget);
      expect(find.text('Sun: above horizon'), findsNothing);
      expect(find.text('Moon: below horizon'), findsNothing);
    },
  );
  testWidgets('Sky bearings stay aligned at all four headings', (tester) async {
    for (final heading in [0.0, math.pi / 2, math.pi, 3 * math.pi / 2]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 180,
              height: 180,
              child: SkyWidget(
                sunAzimuthRadians: 0,
                sunAltitudeRadians: .3,
                moonAzimuthRadians: math.pi / 2,
                moonAltitudeRadians: -.2,
                headingRadians: heading,
              ),
            ),
          ),
        ),
      );
      final center = tester.getCenter(find.byKey(const ValueKey('sky-dial')));
      for (final (icon, azimuth) in [
        (Icons.wb_sunny_rounded, 0.0),
        (Icons.nightlight_round, math.pi / 2),
      ]) {
        final relative = tester.getCenter(find.byIcon(icon)) - center;
        expect(
          relative.dx,
          closeTo(math.sin(azimuth - heading) * relative.distance, .01),
        );
        expect(
          relative.dy,
          closeTo(-math.cos(azimuth - heading) * relative.distance, .01),
        );
      }
    }
  });

  testWidgets(
    'Both bodies below the horizon keep accessible status without visible labels',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: SizedBox(
              width: 180,
              height: 180,
              child: SkyWidget(
                headingRadians: 0,
                sunAzimuthRadians: 0,
                sunAltitudeRadians: -.3,
                moonAzimuthRadians: 1,
                moonAltitudeRadians: -.2,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Sun: below horizon'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Sun:.*below horizon')),
        findsOneWidget,
      );
      expect(find.text('Moon: below horizon'), findsNothing);
    },
  );
}
