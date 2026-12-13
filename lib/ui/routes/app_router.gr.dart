// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:auto_route/auto_route.dart' as _i3;
import 'package:ray_explorer/ui/screens/calibrate/screen/calibrate_provider.dart'
    as _i1;
import 'package:ray_explorer/ui/screens/map/screen/map_provider.dart' as _i2;

/// generated route for
/// [_i1.CalibrateProvider]
class CalibrateRoute extends _i3.PageRouteInfo<void> {
  const CalibrateRoute({List<_i3.PageRouteInfo>? children})
    : super(CalibrateRoute.name, initialChildren: children);

  static const String name = 'CalibrateRoute';

  static _i3.PageInfo page = _i3.PageInfo(
    name,
    builder: (data) {
      return const _i1.CalibrateProvider();
    },
  );
}

/// generated route for
/// [_i2.MapProvider]
class MapRoute extends _i3.PageRouteInfo<void> {
  const MapRoute({List<_i3.PageRouteInfo>? children})
    : super(MapRoute.name, initialChildren: children);

  static const String name = 'MapRoute';

  static _i3.PageInfo page = _i3.PageInfo(
    name,
    builder: (data) {
      return const _i2.MapProvider();
    },
  );
}
