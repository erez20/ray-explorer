import 'dart:math' as math;
import 'package:flutter/widgets.dart';

abstract final class InstrumentBearing {
  static Offset point({
    required Offset center,
    required double radius,
    required double bearingRadians,
    required double headingRadians,
  }) {
    final relative = bearingRadians - headingRadians;
    return center + Offset(math.sin(relative), -math.cos(relative)) * radius;
  }
}
