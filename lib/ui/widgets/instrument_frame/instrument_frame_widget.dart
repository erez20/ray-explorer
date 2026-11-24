import 'dart:math' as math;
import 'package:flutter/widgets.dart';

class InstrumentFrameWidget extends StatelessWidget {
  final Widget dial;
  final Widget caption;
  final bool inlineCaption;
  const InstrumentFrameWidget({
    super.key,
    required this.dial,
    required this.caption,
    this.inlineCaption = false,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final diameter = math.max(
        0.0,
        math.min(
          constraints.maxWidth - (inlineCaption ? 100 : 0),
          constraints.maxHeight - (inlineCaption ? 0 : 38),
        ),
      );
      final face = SizedBox.square(dimension: diameter, child: dial);
      return inlineCaption
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                face,
                const SizedBox(width: 6),
                SizedBox(
                  width: 94,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: caption,
                  ),
                ),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                face,
                const SizedBox(height: 6),
                SizedBox(
                  width: diameter,
                  height: 32,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: FittedBox(fit: BoxFit.scaleDown, child: caption),
                  ),
                ),
              ],
            );
    },
  );
}
