import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/ui/app/calibration/app_calibration_cubit.dart';
import 'package:ray_explorer/ui/app/calibration/app_calibration_state.dart';
import 'package:ray_explorer/ui/routes/app_router.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ray_explorer/ui/app/permissions/app_permissions_boundary.dart';

class RayExplorerApp extends StatefulWidget {
  final WatchAppActivityUseCase watchAppActivity;
  final DateTime Function() now;

  const RayExplorerApp({
    super.key,
    required this.watchAppActivity,
    this.now = DateTime.now,
  });

  @override
  State<RayExplorerApp> createState() => _RayExplorerAppState();
}

class _RayExplorerAppState extends State<RayExplorerApp> {
  final _router = AppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AppCalibrationCubit(
        watchAppActivity: widget.watchAppActivity,
        now: widget.now,
      )..init(),
      child: BlocListener<AppCalibrationCubit, AppCalibrationState>(
        listener: (_, state) =>
            _router.updateCalibration(required: state.required),
        child: _buildApp(),
      ),
    );
  }

  Widget _buildApp() => MaterialApp.router(
    title: 'RayExplorer',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      scaffoldBackgroundColor: AppColors.background,
    ),
    routerConfig: _router.config(),
    builder: (context, child) => ListenableBuilder(
      listenable: _router,
      builder: (context, _) => AppPermissionsBoundary(
        navigatorKey: _router.navigatorKey,
        requiresLocation:
            _router.hasEntries &&
            _router.topRoute.meta[AppRouter.requiresLocationKey] == true,
        onOpenAppSettings: Geolocator.openAppSettings,
        onOpenLocationSettings: Geolocator.openLocationSettings,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}
