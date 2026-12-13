import 'dart:async';

import 'package:auto_route/auto_route.dart';

import 'app_router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  static const requiresLocationKey = 'requiresLocation';
  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: CalibrateRoute.page,
      path: '/',
      initial: true,
      meta: {requiresLocationKey: true},
    ),
    AutoRoute(
      page: MapRoute.page,
      path: '/map',
      meta: {requiresLocationKey: true},
    ),
  ];

  void updateCalibration({required bool required}) {
    if (!hasEntries) return;
    final showingCalibration = topRoute.name == CalibrateRoute.name;
    if (required && !showingCalibration) {
      unawaited(push<void>(const CalibrateRoute()));
    } else if (!required && showingCalibration) {
      if (stack.length > 1) {
        removeLast();
      } else {
        unawaited(replace<void>(const MapRoute()));
      }
    }
  }
}
