import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_fonts.dart';
import 'package:ray_explorer/ui/widgets/instrument_dial/instrument_dial_widget.dart';
import 'package:ray_explorer/ui/widgets/instrument_frame/instrument_frame_widget.dart';

class CompassWidget extends StatelessWidget {
  final double? headingRadians;
  final bool inlineCaption;
  const CompassWidget({
    super.key,
    required this.headingRadians,
    this.inlineCaption = false,
  });

  @override
  Widget build(BuildContext context) {
    final heading = headingRadians;
    final degrees = heading == null ? null : (heading * 180 / math.pi) % 360;
    final label = degrees == null
        ? 'Direction unavailable'
        : '${_Const.directions[((degrees + 22.5) ~/ 45) % 8]} · ${(degrees.round() % 360).toString().padLeft(3, '0')}°';
    return Semantics(
      label: 'Compass: $label',
      child: InstrumentFrameWidget(
        inlineCaption: inlineCaption,
        dial: InstrumentDialWidget(headingRadians: heading, showNeedle: true),
        caption: Text(
          heading == null ? 'Direction unavailable' : label,
          style: AppFonts.instrumentReading,
        ),
      ),
    );
  }
}

abstract final class _Const {
  static const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
}
