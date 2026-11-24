import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/core/di/di.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_heading_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_position_use_case.dart';
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart';

import 'map_cubit.dart';
import 'map_screen.dart';

@RoutePage(name: 'MapRoute')
class MapProvider extends StatefulWidget {
  const MapProvider({super.key});

  @override
  State<MapProvider> createState() => _MapProviderState();
}

class _MapProviderState extends State<MapProvider> {
  late final MapCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = MapCubit(
      watchPosition: getIt<WatchPositionUseCase>(),
      watchHeading: getIt<WatchHeadingUseCase>(),
      watchAppActivity: getIt<WatchAppActivityUseCase>(),
      watchLocationAccess: getIt<WatchLocationAccessUseCase>(),
      calculateSky: getIt<CalculateSkyUseCase>(),
    );
    unawaited(_cubit.init(routeVisible: false));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(
      _cubit.setRouteVisible(visible: ModalRoute.isCurrentOf(context) ?? true),
    );
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cubit,
    child: MapScreen(
      styleAsset: getIt<String>(instanceName: 'mapStyleAsset'),
      userAgent: getIt<String>(instanceName: 'mapUserAgent'),
    ),
  );
}
