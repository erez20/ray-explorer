import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/ui/widgets/instrument_dial/instrument_bearing.dart';

void main() {
  for (final (heading, expected) in [
    (0.0, const Offset(50, 10)),
    (math.pi / 2, const Offset(10, 50)),
    (math.pi, const Offset(50, 90)),
    (3 * math.pi / 2, const Offset(90, 50)),
    (2 * math.pi, const Offset(50, 10)),
  ]) {
    test(
      'North rotates opposite heading $heading on both instrument dials',
      () {
        final point = InstrumentBearing.point(
          center: const Offset(50, 50),
          radius: 40,
          bearingRadians: 0,
          headingRadians: heading,
        );
        expect(point.dx, closeTo(expected.dx, 0.00001));
        expect(point.dy, closeTo(expected.dy, 0.00001));
      },
    );
  }
  test('Bearing aligned with the phone always appears at the top', () {
    final point = InstrumentBearing.point(
      center: const Offset(50, 50),
      radius: 40,
      bearingRadians: 1.2,
      headingRadians: 1.2,
    );
    expect(point, const Offset(50, 10));
  });
}
