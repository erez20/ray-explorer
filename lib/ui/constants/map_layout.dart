import 'dart:math' as math;

import 'package:flutter/widgets.dart';

abstract final class MapLayout {
  static double panelHeight({required Size size}) => size.width > size.height
      ? math.max(size.height * .45, math.min(160, size.height * .5))
      : size.height * .4;

  static Offset focalPoint({required Size size}) =>
      Offset(size.width / 2, size.height - panelHeight(size: size) - 20);

  static EdgeInsets cameraInsets({required Size size}) {
    final shift = focalPoint(size: size).dy * 2 - size.height;
    return EdgeInsets.only(
      top: math.max(0, shift),
      bottom: math.max(0, -shift),
    );
  }
}
