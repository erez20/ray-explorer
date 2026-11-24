import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/ui/widgets/instrument_dial/instrument_dial_widget.dart';

void main() {
  testWidgets(
    'Widget rotation moves north to the correct quadrant at each heading',
    (tester) async {
      for (final (heading, direction) in [
        (0.0, const Offset(0, -1)),
        (math.pi / 2, const Offset(-1, 0)),
        (math.pi, const Offset(0, 1)),
        (3 * math.pi / 2, const Offset(1, 0)),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 160,
                height: 160,
                child: InstrumentDialWidget(
                  headingRadians: heading,
                  showNeedle: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final center = tester.getCenter(find.byType(InstrumentDialWidget));
        final north = tester.getCenter(find.text('N')) - center;
        expect(north.dx, closeTo(direction.dx * north.distance, .1));
        expect(north.dy, closeTo(direction.dy * north.distance, .1));
      }
    },
  );
}
