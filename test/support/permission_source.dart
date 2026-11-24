import 'dart:async';

import 'package:ray_explorer/data/sources/device/location/permission_source.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';

const grantedAccess = LocationAccessEntity(
  authorization: LocationAuthorization.granted,
  servicesEnabled: true,
  precise: true,
);
const deniedAccess = LocationAccessEntity(
  authorization: LocationAuthorization.denied,
  servicesEnabled: true,
  precise: false,
);

class TestPermissionSource implements PermissionSource {
  LocationAccessEntity access = grantedAccess;
  Object? error;
  int checks = 0;
  int requests = 0;
  Completer<LocationAccessEntity>? pendingCheck;
  Completer<LocationAccessEntity>? pendingRequest;

  @override
  Future<LocationAccessEntity> checkAccess() async {
    checks++;
    if (error case final error?) throw error;
    return pendingCheck?.future ?? access;
  }

  @override
  Future<LocationAccessEntity> requestAccess() async {
    requests++;
    if (error case final error?) throw error;
    return pendingRequest?.future ?? access;
  }
}
