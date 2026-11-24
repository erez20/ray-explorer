import 'package:injectable/injectable.dart';

@module
abstract class MapModule {
  @Named('mapTileUrl')
  String get mapTileUrl => 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  @Named('mapUserAgent')
  String get mapUserAgent => 'com.maptorch.map_torch';
}
