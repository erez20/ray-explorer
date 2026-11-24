import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/widgets/compass/compass_widget.dart';
import 'package:ray_explorer/ui/widgets/sky_dial/sky_widget.dart';
import 'package:ray_explorer/ui/widgets/scroll_surface/scroll_surface_widget.dart';
import 'package:ray_explorer/ui/widgets/brass_controls/brass_widgets.dart';
import 'package:ray_explorer/ui/widgets/angle_control/angle_control_widget.dart';
import 'package:ray_explorer/ui/widgets/zoom_control/zoom_control_widget.dart';

class NavigationInstrumentsWidget extends StatelessWidget {
  final double? headingRadians;
  final double? sunAzimuthRadians;
  final double? sunAltitudeRadians;
  final double? moonAzimuthRadians;
  final double? moonAltitudeRadians;
  final double angleDegrees;
  final double nauticalMiles;
  final ValueChanged<double> onAngleChanged;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  const NavigationInstrumentsWidget({
    super.key,
    required this.headingRadians,
    required this.sunAzimuthRadians,
    required this.sunAltitudeRadians,
    required this.moonAzimuthRadians,
    required this.moonAltitudeRadians,
    required this.angleDegrees,
    required this.nauticalMiles,
    required this.onAngleChanged,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  @override
  Widget build(BuildContext context) {
    final inlineCaption =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return ScrollSurfaceWidget(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          inlineCaption ? 12 : 24,
          16,
          inlineCaption ? 0 : 9,
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppColors.instrumentInk),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: CompassWidget(
                        headingRadians: headingRadians,
                        inlineCaption: inlineCaption,
                      ),
                    ),
                    const SizedBox(width: 40),
                    Expanded(
                      child: SkyWidget(
                        sunAzimuthRadians: sunAzimuthRadians,
                        sunAltitudeRadians: sunAltitudeRadians,
                        moonAzimuthRadians: moonAzimuthRadians,
                        moonAltitudeRadians: moonAltitudeRadians,
                        headingRadians: headingRadians,
                        inlineCaption: inlineCaption,
                      ),
                    ),
                  ],
                ),
              ),
              const NauticalDivider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: AngleControlWidget(
                        degrees: angleDegrees,
                        onChanged: onAngleChanged,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ZoomControlWidget(
                      nauticalMiles: nauticalMiles,
                      onZoomIn: onZoomIn,
                      onZoomOut: onZoomOut,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
