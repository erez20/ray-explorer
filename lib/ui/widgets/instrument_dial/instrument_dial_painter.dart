import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';

class InstrumentDialPainter extends CustomPainter {
  final bool showNeedle;
  const InstrumentDialPainter({this.showNeedle = false});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 2;
    if (radius < 4) return;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawShadow(Path()..addOval(bounds), AppColors.brassShadow, 2, true);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.brassLight,
            AppColors.brassDark,
            AppColors.brassMid,
            AppColors.brassLight,
            AppColors.brassDark,
          ],
          stops: [0, .22, .42, .65, 1],
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      radius - 1.2,
      Paint()
        ..color = AppColors.brassLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
    final face = radius - 5;
    if (face <= 1) return;
    canvas.drawCircle(
      center,
      face,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.25, -.25),
          colors: [AppColors.dialPaper, AppColors.dialPaperShade],
        ).createShader(bounds),
    );
    canvas.drawCircle(
      center,
      face,
      Paint()
        ..color = AppColors.brassDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9,
    );
    if (showNeedle) {
      final needle = Path()
        ..moveTo(center.dx, center.dy - face * .56)
        ..lineTo(center.dx + face * .095, center.dy + face * .32)
        ..lineTo(center.dx, center.dy + face * .23)
        ..lineTo(center.dx - face * .095, center.dy + face * .32)
        ..close();
      canvas.drawShadow(needle, AppColors.brassShadow, 1.5, true);
      canvas.drawPath(
        needle,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              AppColors.brassDark,
              AppColors.brassLight,
              AppColors.brassMid,
            ],
            stops: [0, .5, 1],
          ).createShader(bounds),
      );
      canvas.drawPath(
        needle,
        Paint()
          ..color = AppColors.brassDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = .6,
      );
    }
    canvas.drawCircle(
      center,
      (face * .09).clamp(2, 5),
      Paint()
        ..shader =
            const RadialGradient(
              colors: [
                AppColors.brassLight,
                AppColors.brassMid,
                AppColors.brassDark,
              ],
              stops: [0, .6, 1],
            ).createShader(
              Rect.fromCircle(center: center, radius: (face * .09).clamp(2, 5)),
            ),
    );
  }

  @override
  bool shouldRepaint(covariant InstrumentDialPainter oldDelegate) =>
      showNeedle != oldDelegate.showNeedle;
}
