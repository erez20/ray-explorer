import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';

class BrassSliderThumb extends RoundSliderThumbShape {
  const BrassSliderThumb() : super(enabledThumbRadius: 10);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final bounds = Rect.fromCircle(center: center, radius: 10);
    canvas.drawShadow(Path()..addOval(bounds), AppColors.brassShadow, 3, true);
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brassLight,
            AppColors.brassMid,
            AppColors.brassDark,
          ],
          stops: [0, .55, 1],
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = AppColors.brassDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
    canvas.drawArc(
      bounds.deflate(1.5),
      3.3,
      2,
      false,
      Paint()
        ..color = AppColors.brassLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }
}
