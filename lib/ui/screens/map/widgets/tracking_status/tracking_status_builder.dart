import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';
import 'package:ray_explorer/ui/widgets/status_banner/status_banner_widget.dart';

class TrackingStatusBuilder extends StatelessWidget {
  const TrackingStatusBuilder({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocSelector<MapCubit, MapState, ({String? message, bool retry})>(
        selector: (state) => (message: state.message, retry: state.canRetry),
        builder: (context, value) {
          if (value.message == null) return const SizedBox.shrink();
          return StatusBannerWidget(
            message: value.message!,
            onRetry: value.retry ? context.read<MapCubit>().retry : null,
          );
        },
      );
}
