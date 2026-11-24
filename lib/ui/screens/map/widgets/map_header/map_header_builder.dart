import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';
import 'package:ray_explorer/ui/widgets/lock_control/lock_control_widget.dart';

class MapHeaderBuilder extends StatelessWidget {
  const MapHeaderBuilder({super.key});
  @override
  Widget build(BuildContext context) => BlocSelector<MapCubit, MapState, bool>(
    selector: (state) => state.mapLocked,
    builder: (context, locked) => Align(
      alignment: Alignment.topRight,
      child: LockControlWidget(
        locked: locked,
        onPressed: context.read<MapCubit>().toggleMapLock,
        lockLabel: 'Lock map',
        unlockLabel: 'Unlock map',
      ),
    ),
  );
}
