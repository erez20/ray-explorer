import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';

/// Paints a screen-space beam; the caller accounts for map rotation.
class TorchPainter extends CustomPainter {
  TorchPainter({
    required this.origin,
    required this.headingRadians,
    this.beamAngleDegrees = 30,
  });

  final Offset origin;
  final double beamAngleDegrees;

  /// Clockwise from screen up. An unavailable heading leaves the map undimmed.
  final double? headingRadians;

  @override
  void paint(Canvas canvas, Size size) {
    if (!origin.dx.isFinite || !origin.dy.isFinite || size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final heading = headingRadians;
    if (heading != null && heading.isFinite) {
      _paintBeam(canvas: canvas, size: size, heading: heading);
    }
    canvas.restore();
  }

  void _paintBeam({
    required Canvas canvas,
    required Size size,
    required double heading,
  }) {
    final bounds = Offset.zero & size;
    final angle = beamAngleDegrees.isFinite
        ? beamAngleDegrees.clamp(5, 90)
        : 30.0;
    final halfCone = angle * math.pi / 360;
    final coneFraction = angle / 360;
    final featherFraction = coneFraction / 10;
    final radius =
        <Offset>[
          bounds.topLeft,
          bounds.topRight,
          bounds.bottomLeft,
          bounds.bottomRight,
        ].map((corner) => (corner - origin).distance).reduce(math.max) +
        1;
    final beamBounds = Rect.fromCircle(center: Offset.zero, radius: radius);
    final angularShader = ui.Gradient.sweep(
      Offset.zero,
      const [
        AppColors.torchTransparent,
        AppColors.torchWhite,
        AppColors.torchWhite,
        AppColors.torchTransparent,
        AppColors.torchTransparent,
      ],
      [0, featherFraction, coneFraction - featherFraction, coneFraction, 1],
    );

    // Isolate destination-out so the cutout never erases map tiles below us.
    canvas.saveLayer(bounds, Paint());
    canvas.drawRect(bounds, Paint()..color = AppColors.torchDim);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(heading - math.pi / 2 - halfCone);
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = angularShader
        ..blendMode = BlendMode.dstOut,
    );
    canvas.restore();
    canvas.restore();

    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(heading - math.pi / 2 - halfCone);
    canvas.saveLayer(beamBounds, Paint());
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          radius,
          const [
            AppColors.torchNear,
            AppColors.torchWarm,
            AppColors.torchTransparent,
          ],
          const [0, 0.28, 1],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = angularShader
        ..blendMode = BlendMode.dstIn,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TorchPainter oldDelegate) =>
      origin != oldDelegate.origin ||
      beamAngleDegrees != oldDelegate.beamAngleDegrees ||
      headingRadians != oldDelegate.headingRadians;
}
