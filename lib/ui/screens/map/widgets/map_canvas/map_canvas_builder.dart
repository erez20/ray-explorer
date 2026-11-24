import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/position_ui.dart';
import 'package:ray_explorer/ui/constants/map_layout.dart';
import 'package:ray_explorer/ui/widgets/map_canvas/map_canvas_widget.dart';

class MapCanvasBuilder extends StatelessWidget {
  final String styleAsset;
  final String userAgent;
  const MapCanvasBuilder({
    super.key,
    required this.styleAsset,
    required this.userAgent,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        BlocSelector<
          MapCubit,
          MapState,
          ({PositionUI? position, double? heading, double span, bool locked})
        >(
          selector: (state) => (
            position: state.mapPosition,
            heading: state.mapHeading,
            span: state.visibleNauticalMiles,
            locked: state.mapLocked,
          ),
          builder: (context, values) => MapCanvasWidget(
            styleAsset: styleAsset,
            userAgent: userAgent,
            initialCameraPosition: const CameraPosition(
              target: LatLng(32.112, 34.796),
              zoom: 11,
            ),
            target: values.position == null
                ? null
                : LatLng(values.position!.latitude, values.position!.longitude),
            headingRadians: values.heading,
            visibleNauticalMiles: values.span,
            locked: values.locked,
            focalPoint: MapLayout.focalPoint(size: constraints.biggest),
          ),
        ),
  );
}
