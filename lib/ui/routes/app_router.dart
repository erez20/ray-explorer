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
      page: MapRoute.page,
      path: '/',
      initial: true,
      meta: {requiresLocationKey: true},
    ),
  ];
}
