import 'package:flutter/widgets.dart';
import 'torch_painter.dart';

class DirectionBeamWidget extends StatelessWidget {
  final Offset origin;
  final double beamAngleDegrees;
  final double? headingRadians;
  const DirectionBeamWidget({
    super.key,
    required this.origin,
    required this.beamAngleDegrees,
    required this.headingRadians,
  });
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: TorchPainter(
          origin: origin,
          beamAngleDegrees: beamAngleDegrees,
          headingRadians: headingRadians,
        ),
        size: Size.infinite,
      ),
    ),
  );
}
