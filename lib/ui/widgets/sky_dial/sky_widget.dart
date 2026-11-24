import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/theme/app_fonts.dart';
import 'package:ray_explorer/ui/widgets/instrument_dial/instrument_dial_widget.dart';
import 'package:ray_explorer/ui/widgets/instrument_dial/instrument_bearing.dart';
import 'package:ray_explorer/ui/widgets/instrument_frame/instrument_frame_widget.dart';
import 'sky_connector_painter.dart';

class SkyWidget extends StatelessWidget {
  final double? sunAzimuthRadians;
  final double? sunAltitudeRadians;
  final double? moonAzimuthRadians;
  final double? moonAltitudeRadians;
  final double? headingRadians;
  final bool inlineCaption;
  const SkyWidget({
    super.key,
    required this.sunAzimuthRadians,
    required this.sunAltitudeRadians,
    required this.moonAzimuthRadians,
    required this.moonAltitudeRadians,
    required this.headingRadians,
    this.inlineCaption = false,
  });

  @override
  Widget build(BuildContext context) {
    final sunAzimuth = sunAzimuthRadians;
    final sunAltitude = sunAltitudeRadians;
    final moonAzimuth = moonAzimuthRadians;
    final moonAltitude = moonAltitudeRadians;
    final hasSky =
        sunAzimuth != null &&
        sunAltitude != null &&
        moonAzimuth != null &&
        moonAltitude != null;
    final heading = headingRadians;
    return InstrumentFrameWidget(
      inlineCaption: inlineCaption,
      caption: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('SUN & MOON', style: AppFonts.instrumentLabel),
          if (!hasSky || heading == null) ...[
            const SizedBox(height: 3),
            Text(
              !hasSky ? 'Waiting for location' : 'Direction unavailable',
              style: AppFonts.instrumentCaption,
            ),
          ],
        ],
      ),
      dial: LayoutBuilder(
        key: const ValueKey('sky-dial'),
        builder: (context, constraints) {
          final size = constraints.biggest;
          final center = size.center(Offset.zero);
          final symbolSize = (size.shortestSide * .26).clamp(16.0, 44.0);
          final orbit = (size.shortestSide / 2 - symbolSize / 2 - 2).clamp(
            0.0,
            double.infinity,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              InstrumentDialWidget(
                headingRadians: heading,
                showCardinals: false,
                showTicks: false,
              ),
              if (!hasSky || heading == null)
                const Center(child: Icon(Icons.nights_stay_outlined, size: 24)),
              if (hasSky && heading != null)
                Transform.rotate(
                  angle: -heading,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _connector(
                        azimuthRadians: sunAzimuth,
                        altitudeRadians: sunAltitude,
                        center: center,
                        radius: orbit,
                        symbolSize: symbolSize,
                        isSun: true,
                      ),
                      _connector(
                        azimuthRadians: moonAzimuth,
                        altitudeRadians: moonAltitude,
                        center: center,
                        radius: orbit,
                        symbolSize: symbolSize,
                        isSun: false,
                      ),
                      _body(
                        azimuthRadians: sunAzimuth,
                        altitudeRadians: sunAltitude,
                        heading: heading,
                        center: center,
                        radius: orbit,
                        symbolSize: symbolSize,
                        isSun: true,
                      ),
                      _body(
                        azimuthRadians: moonAzimuth,
                        altitudeRadians: moonAltitude,
                        heading: heading,
                        center: center,
                        radius: orbit,
                        symbolSize: symbolSize,
                        isSun: false,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _connector({
    required double azimuthRadians,
    required double altitudeRadians,
    required Offset center,
    required double radius,
    required double symbolSize,
    required bool isSun,
  }) {
    final end = InstrumentBearing.point(
      center: center,
      radius: (radius - symbolSize / 2).clamp(0.0, double.infinity),
      bearingRadians: azimuthRadians,
      headingRadians: 0,
    );
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          key: ValueKey(isSun ? 'sun-connector' : 'moon-connector'),
          painter: SkyConnectorPainter(
            start: center,
            end: end,
            aboveHorizon: (altitudeRadians >= 0),
            color: isSun ? AppColors.instrumentSun : AppColors.instrumentMoon,
          ),
        ),
      ),
    );
  }

  Widget _body({
    required double azimuthRadians,
    required double altitudeRadians,
    required double heading,
    required Offset center,
    required double radius,
    required double symbolSize,
    required bool isSun,
  }) {
    final point = InstrumentBearing.point(
      center: center,
      radius: radius,
      bearingRadians: azimuthRadians,
      headingRadians: 0,
    );
    final name = isSun ? 'Sun' : 'Moon';
    final altitude = altitudeRadians * 180 / math.pi;
    final label =
        '$name: ${(azimuthRadians * 180 / math.pi).round() % 360}° bearing, ${altitude.toStringAsFixed(0)}° altitude, ${(altitudeRadians >= 0) ? 'above' : 'below'} horizon';
    return Positioned(
      left: point.dx - symbolSize / 2,
      top: point.dy - symbolSize / 2,
      child: Tooltip(
        message: label,
        child: Semantics(
          label: label,
          child: Transform.rotate(
            angle: heading,
            child: Icon(
              isSun ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              size: symbolSize,
              color: isSun ? AppColors.instrumentSun : AppColors.instrumentMoon,
            ),
          ),
        ),
      ),
    );
  }
}
