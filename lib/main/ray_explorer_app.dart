import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/routes/app_router.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ray_explorer/ui/app/permissions/app_permissions_boundary.dart';

class RayExplorerApp extends StatefulWidget {
  const RayExplorerApp({super.key});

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
    return MaterialApp.router(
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
}
