import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_fonts.dart';
import 'package:ray_explorer/ui/widgets/brass_controls/brass_widgets.dart';

class ZoomControlWidget extends StatelessWidget {
  final double nauticalMiles;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  const ZoomControlWidget({
    super.key,
    required this.nauticalMiles,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  @override
  Widget build(BuildContext context) {
    final distance = nauticalMiles;
    final label = distance
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');
    return SizedBox(
      key: const ValueKey('zoom-controls'),
      width: 164,
      height: 44,
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: BrassButton(
              tooltip: 'Zoom out',
              icon: Icons.add,
              onPressed: onZoomOut,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Tooltip(
              message: 'Top-to-bottom map distance',
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$label NM', style: AppFonts.instrumentLabel),
              ),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 44,
            height: 44,
            child: BrassButton(
              tooltip: 'Zoom in',
              icon: Icons.remove,
              onPressed: onZoomIn,
            ),
          ),
        ],
      ),
    );
  }
}
