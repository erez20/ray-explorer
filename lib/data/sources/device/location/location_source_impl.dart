import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/position_entity.dart';
import 'package:rxdart/rxdart.dart';

import 'location_source.dart';

@Injectable(as: LocationSource)
class LocationSourceImpl implements LocationSource {
  Future<void>? _accessRequest;
  @override
  Stream<PositionEntity> watchPosition() =>
      Rx.defer(
        () => Stream.fromFuture(_ensureAccess()).switchMap(
          (_) => Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 2,
            ),
          ).asyncMap((position) => _toEntity(position: position)),
        ),
      ).handleError((Object error) {
        if (error is PermissionDeniedException) {
          throw const LocationPermissionException(permanently: false);
        }
        if (error is LocationServiceDisabledException) {
          throw const LocationDisabledException();
        }
        throw error;
      });

  Future<PositionEntity> _toEntity({required Position position}) async {
    var northCorrectionRadians = 0.0;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final degrees = await _Const.geomagneticChannel
          .invokeMethod<double>('declination', {
            'latitude': position.latitude,
            'longitude': position.longitude,
            'altitude': position.altitude,
          });
      if (degrees == null || !degrees.isFinite) {
        throw PlatformException(code: 'invalid_declination');
      }
      northCorrectionRadians = degrees * math.pi / 180;
    }
    return PositionEntity(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      northCorrectionRadians: northCorrectionRadians,
    );
  }

  Future<void> _ensureAccess() => _accessRequest ??= _checkAccess()
      .whenComplete(() => _accessRequest = null);

  Future<void> _checkAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationDisabledException();
    }
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw LocationPermissionException(
        permanently: permission == LocationPermission.deniedForever,
      );
    }
  }
}

abstract final class _Const {
  static const geomagneticChannel = MethodChannel('ray_explorer/geomagnetic');
}
