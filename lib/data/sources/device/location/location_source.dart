import 'package:ray_explorer/domain/entities/position_entity.dart';

abstract class LocationSource {
  Stream<PositionEntity> watchPosition();
}

class LocationPermissionException implements Exception {
  final bool permanently;
  const LocationPermissionException({required this.permanently});
}

class LocationDisabledException implements Exception {
  const LocationDisabledException();
}
