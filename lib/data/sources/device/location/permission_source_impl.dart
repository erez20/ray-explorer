import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';

import 'permission_source.dart';

@Injectable(as: PermissionSource)
class PermissionSourceImpl implements PermissionSource {
  @override
  Future<LocationAccessEntity> checkAccess() async =>
      _read(permission: await Geolocator.checkPermission());

  @override
  Future<LocationAccessEntity> requestAccess() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return _read(permission: permission);
  }

  Future<LocationAccessEntity> _read({
    required LocationPermission permission,
  }) async {
    final authorization = switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAuthorization.granted,
      LocationPermission.denied => LocationAuthorization.denied,
      LocationPermission.deniedForever =>
        LocationAuthorization.permanentlyDenied,
      LocationPermission.unableToDetermine => throw StateError(
        'Location authorization is unavailable',
      ),
    };
    final servicesEnabled = await Geolocator.isLocationServiceEnabled();
    final precise =
        authorization == LocationAuthorization.granted &&
        servicesEnabled &&
        await Geolocator.getLocationAccuracy() ==
            LocationAccuracyStatus.precise;
    return LocationAccessEntity(
      authorization: authorization,
      servicesEnabled: servicesEnabled,
      precise: precise,
    );
  }
}
