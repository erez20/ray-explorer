import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/theme/app_fonts.dart';
import 'instrument_bearing.dart';
import 'instrument_dial_painter.dart';

class InstrumentDialWidget extends StatelessWidget {
  final double? headingRadians;
  final bool showNeedle;
  final double? cardinalFontSize;
  final double cardinalRadiusFactor;
  final bool showTicks;
  final bool showCardinals;
  const InstrumentDialWidget({
    super.key,
    required this.headingRadians,
    this.showNeedle = false,
    this.cardinalFontSize,
    this.cardinalRadiusFactor = .68,
    this.showTicks = true,
    this.showCardinals = true,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final center = size.center(Offset.zero);
      final heading = headingRadians;
      final faceRadius = (size.shortestSide / 2 - 7).clamp(
        0.0,
        double.infinity,
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: InstrumentDialPainter(
                showNeedle: showNeedle && heading != null,
              ),
            ),
          ),
          if (heading != null)
            ExcludeSemantics(
              child: Transform.rotate(
                angle: -heading,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (showTicks)
                      SvgPicture.asset(
                        'assets/images/dial_ticks.svg',
                        excludeFromSemantics: true,
                      ),
                    if (showCardinals)
                      for (final (index, letter) in [
                        (0, 'N'),
                        (1, 'E'),
                        (2, 'S'),
                        (3, 'W'),
                      ])
                        _cardinal(
                          center: center,
                          faceRadius: faceRadius,
                          heading: heading,
                          index: index,
                          letter: letter,
                        ),
                  ],
                ),
              ),
            ),
          if (heading == null && showNeedle)
            const Center(
              child: Icon(
                Icons.explore_off_outlined,
                size: 16,
                color: AppColors.instrumentInk,
              ),
            ),
        ],
      );
    },
  );

  Widget _cardinal({
    required Offset center,
    required double faceRadius,
    required double heading,
    required int index,
    required String letter,
  }) {
    final point = InstrumentBearing.point(
      center: center,
      radius: faceRadius * cardinalRadiusFactor,
      bearingRadians: index * math.pi / 2,
      headingRadians: 0,
    );
    final fontSize = cardinalFontSize ?? (faceRadius * .4).clamp(12.0, 28.0);
    return Positioned(
      left: point.dx - fontSize,
      top: point.dy - fontSize,
      width: fontSize * 2,
      height: fontSize * 2,
      child: Transform.rotate(
        angle: heading,
        child: Center(
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: AppFonts.instrumentCardinal.copyWith(
              fontSize: fontSize,
              color: AppColors.instrumentInk,
              letterSpacing: 0,
            ),
          ),
        ),
      ),
    );
  }
}
