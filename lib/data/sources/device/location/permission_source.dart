import 'package:ray_explorer/domain/entities/location_access_entity.dart';

abstract class PermissionSource {
  Future<LocationAccessEntity> checkAccess();
  Future<LocationAccessEntity> requestAccess();
}
