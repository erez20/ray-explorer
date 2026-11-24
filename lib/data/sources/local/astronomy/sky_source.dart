import 'dart:math' as math;

import 'package:dart_suncalc/suncalc.dart';
import 'package:dart_suncalc/types.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/sky_entity.dart';

@Injectable()
class SkySource {
  SkyEntity calculate({
    required double latitude,
    required double longitude,
    required DateTime time,
  }) {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw ArgumentError('Invalid sky coordinates');
    }
    final utc = time.toUtc();
    return SkyEntity(
      sun: _map(
        position: SunCalc.getSunPosition(utc, lat: latitude, lng: longitude),
      ),
      moon: _map(
        position: SunCalc.getMoonPosition(utc, lat: latitude, lng: longitude),
      ),
    );
  }

  CelestialPositionEntity _map({
    required Position position,
  }) => CelestialPositionEntity(
    // SunCalc measures from south toward west; the map measures clockwise from north.
    azimuthRadians: (position.azimuth + math.pi) % (2 * math.pi),
    altitudeRadians: position.altitude,
  );
}
