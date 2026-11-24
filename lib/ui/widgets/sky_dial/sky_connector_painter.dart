import 'dart:math' as math;
import 'package:flutter/material.dart';

class SkyConnectorPainter extends CustomPainter {
  final Offset start;
  final Offset end;
  final bool aboveHorizon;
  final Color color;
  const SkyConnectorPainter({
    required this.start,
    required this.end,
    required this.aboveHorizon,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.butt;
    final delta = end - start;
    final length = delta.distance;
    if (length == 0) return;
    if (aboveHorizon) {
      canvas.drawLine(start, end, paint);
      return;
    }
    final direction = delta / length;
    final dash = (length / 4).clamp(.75, 5.0);
    for (var distance = 0.0; distance < length; distance += dash * 1.8) {
      canvas.drawLine(
        start + direction * distance,
        start + direction * math.min(distance + dash, length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SkyConnectorPainter oldDelegate) =>
      start != oldDelegate.start ||
      end != oldDelegate.end ||
      aboveHorizon != oldDelegate.aboveHorizon ||
      color != oldDelegate.color;
}
