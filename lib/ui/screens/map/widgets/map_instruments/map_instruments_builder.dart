import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/sky_ui.dart';
import 'package:ray_explorer/ui/widgets/navigation_instruments/navigation_instruments_widget.dart';

class MapInstrumentsBuilder extends StatelessWidget {
  const MapInstrumentsBuilder({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocSelector<
        MapCubit,
        MapState,
        ({
          double? heading,
          SkyUI? sky,
          double angle,
          double span,
          bool canZoomIn,
          bool canZoomOut,
        })
      >(
        selector: (state) => (
          heading: state.heading,
          sky: state.sky,
          angle: state.beamAngleDegrees,
          span: state.visibleNauticalMiles,
          canZoomIn: state.canZoomIn,
          canZoomOut: state.canZoomOut,
        ),
        builder: (context, values) {
          final cubit = context.read<MapCubit>();
          return NavigationInstrumentsWidget(
            headingRadians: values.heading,
            sunAzimuthRadians: values.sky?.sun.azimuthRadians,
            sunAltitudeRadians: values.sky?.sun.altitudeRadians,
            moonAzimuthRadians: values.sky?.moon.azimuthRadians,
            moonAltitudeRadians: values.sky?.moon.altitudeRadians,
            angleDegrees: values.angle,
            nauticalMiles: values.span,
            onAngleChanged: (value) => cubit.setBeamAngle(degrees: value),
            onZoomIn: values.canZoomIn ? cubit.zoomIn : null,
            onZoomOut: values.canZoomOut ? cubit.zoomOut : null,
          );
        },
      );
}
