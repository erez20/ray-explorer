import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/core/di/di.dart';
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_heading_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_position_use_case.dart';
import 'package:ray_explorer/ui/app/calibration/app_calibration_cubit.dart';

import 'calibrate_cubit.dart';
import 'calibrate_screen.dart';

@RoutePage(name: 'CalibrateRoute')
class CalibrateProvider extends StatelessWidget {
  const CalibrateProvider({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CalibrateCubit(
      watchPosition: getIt<WatchPositionUseCase>(),
      watchHeading: getIt<WatchHeadingUseCase>(),
      calculateSky: getIt<CalculateSkyUseCase>(),
    )..init(),
    child: CalibrateScreen(
      onConfirmed: context.read<AppCalibrationCubit>().confirm,
    ),
  );
}
