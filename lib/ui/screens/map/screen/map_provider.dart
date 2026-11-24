import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:map_torch/core/di/di.dart';

import 'map_screen.dart';

@RoutePage(name: 'MapRoute')
class MapProvider extends StatelessWidget {
  const MapProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return MapScreen(
      tileUrl: getIt<String>(instanceName: 'mapTileUrl'),
      userAgent: getIt<String>(instanceName: 'mapUserAgent'),
    );
  }
}
