import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/constants/map_layout.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';
import 'package:ray_explorer/ui/widgets/needle_overlay/needle_overlay_widget.dart';

class MapNeedleBuilder extends StatelessWidget {
  const MapNeedleBuilder({super.key});
  @override
  Widget build(BuildContext context) => BlocSelector<MapCubit, MapState, bool>(
    selector: (state) => state.mapPosition != null,
    builder: (context, visible) {
      if (!visible) return const SizedBox.shrink();
      return LayoutBuilder(
        builder: (context, constraints) => NeedleOverlayWidget(
          origin: MapLayout.focalPoint(size: constraints.biggest),
        ),
      );
    },
  );
}
