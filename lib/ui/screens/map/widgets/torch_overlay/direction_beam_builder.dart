import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/constants/map_layout.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';
import 'package:ray_explorer/ui/widgets/direction_beam/direction_beam_widget.dart';

class DirectionBeamBuilder extends StatelessWidget {
  const DirectionBeamBuilder({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocSelector<
        MapCubit,
        MapState,
        ({bool visible, bool headingAvailable, double angle})
      >(
        selector: (state) => (
          visible: state.mapPosition != null,
          headingAvailable: state.mapHeading != null,
          angle: state.beamAngleDegrees,
        ),
        builder: (context, value) {
          if (!value.visible) return const SizedBox.shrink();
          return LayoutBuilder(
            builder: (context, constraints) => DirectionBeamWidget(
              origin: MapLayout.focalPoint(size: constraints.biggest),
              beamAngleDegrees: value.angle,
              headingRadians: value.headingAvailable ? 0 : null,
            ),
          );
        },
      );
}
