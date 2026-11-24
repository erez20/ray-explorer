import 'package:injectable/injectable.dart';

@module
abstract class MapModule {
  @Named('mapStyleAsset')
  String get mapStyleAsset => 'assets/maps/osm_vector.json';

  @Named('mapUserAgent')
  String get mapUserAgent => 'com.rayexplorer.app';
}
