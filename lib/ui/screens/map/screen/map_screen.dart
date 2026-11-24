import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/constants/map_layout.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/screens/map/widgets/map_instruments/map_instruments_builder.dart';
import 'package:ray_explorer/ui/screens/map/widgets/map_canvas/map_canvas_builder.dart';
import 'package:ray_explorer/ui/screens/map/widgets/torch_overlay/direction_beam_builder.dart';
import 'package:ray_explorer/ui/screens/map/widgets/tracking_status/tracking_status_builder.dart';
import 'package:ray_explorer/ui/screens/map/widgets/torch_overlay/map_needle_builder.dart';
import 'package:ray_explorer/ui/screens/map/widgets/map_header/map_header_builder.dart';
import 'package:ray_explorer/ui/widgets/map_attribution/map_attribution_widget.dart';

class MapScreen extends StatelessWidget {
  final String styleAsset;
  final String userAgent;
  const MapScreen({
    super.key,
    required this.styleAsset,
    required this.userAgent,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        final panelHeight = MapLayout.panelHeight(size: constraints.biggest);
        return Stack(
          children: [
            Positioned.fill(
              child: MapCanvasBuilder(
                styleAsset: styleAsset,
                userAgent: userAgent,
              ),
            ),
            const Positioned.fill(child: DirectionBeamBuilder()),
            const Positioned(
              top: 0,
              left: 8,
              right: 8,
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MapHeaderBuilder(),
                    SizedBox(height: 4),
                    TrackingStatusBuilder(),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: panelHeight,
              child: const ColoredBox(
                key: ValueKey('control-background'),
                color: AppColors.controlBackground,
                child: SafeArea(
                  top: false,
                  minimum: EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: MapInstrumentsBuilder(),
                ),
              ),
            ),
            Positioned(
              left: 8,
              bottom: panelHeight + 8,
              child: const SafeArea(
                top: false,
                bottom: false,
                right: false,
                child: MapAttributionWidget(),
              ),
            ),
            const Positioned.fill(child: MapNeedleBuilder()),
          ],
        );
      },
    ),
  );
}
