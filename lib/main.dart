import 'package:ray_explorer/main/bootstrap.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/core/di/di.dart';
import 'package:ray_explorer/main/ray_explorer_app.dart';
import 'package:ray_explorer/ui/app/permissions/app_permissions_cubit.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/check_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/invalidate_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/request_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';

Future<void> main() async {
  await bootstrap();
  runApp(
    BlocProvider(
      create: (_) => AppPermissionsCubit(
        watchAppActivity: getIt<WatchAppActivityUseCase>(),
        checkLocationAccess: getIt<CheckLocationAccessUseCase>(),
        invalidateLocationAccess: getIt<InvalidateLocationAccessUseCase>(),
        requestLocationAccess: getIt<RequestLocationAccessUseCase>(),
        watchLocationAccess: getIt<WatchLocationAccessUseCase>(),
      )..init(),
      lazy: false,
      child: RayExplorerApp(watchAppActivity: getIt<WatchAppActivityUseCase>()),
    ),
  );
}
