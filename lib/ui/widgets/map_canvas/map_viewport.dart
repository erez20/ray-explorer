import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart' as geo;
import 'package:maplibre_gl/maplibre_gl.dart';

abstract final class MapViewport {
  static const heightMeters = 10 * 1852.0;

  static double zoomForTenMiles({
    required CameraPosition camera,
    required Size size,
  }) => zoomForSpan(camera: camera, size: size, nauticalMiles: 10);

  static double zoomForSpan({
    required CameraPosition camera,
    required Size size,
    required double nauticalMiles,
    Offset? focalPoint,
  }) {
    if (!_isValidSize(size: size) ||
        !nauticalMiles.isFinite ||
        nauticalMiles <= 0 ||
        !camera.target.latitude.isFinite ||
        !camera.target.longitude.isFinite ||
        !camera.bearing.isFinite) {
      return camera.zoom;
    }
    var lower = 2.0;
    var upper = 19.0;
    for (var iteration = 0; iteration < 40; iteration++) {
      final zoom = (lower + upper) / 2;
      final candidate = CameraPosition(
        target: camera.target,
        zoom: zoom,
        bearing: camera.bearing,
      );
      final top = coordinateAtOffset(
        camera: candidate,
        size: size,
        offset: Offset(size.width / 2, 0),
        focalPoint: focalPoint,
      );
      final bottom = coordinateAtOffset(
        camera: candidate,
        size: size,
        offset: Offset(size.width / 2, size.height),
        focalPoint: focalPoint,
      );
      final distance = const geo.Distance(
        roundResult: false,
      ).distance(top, bottom);
      if (distance > nauticalMiles * 1852) {
        lower = zoom;
      } else {
        upper = zoom;
      }
    }
    return (lower + upper) / 2;
  }

  // The map uses an untilted camera. MapLibre's native world is 512 logical
  // pixels at zoom zero; bearing points screen up clockwise from north.
  static geo.LatLng coordinateAtOffset({
    required CameraPosition camera,
    required Size size,
    required Offset offset,
    Offset? focalPoint,
  }) {
    if (!_isValidSize(size: size)) {
      return geo.LatLng(camera.target.latitude, camera.target.longitude);
    }
    final worldSize = 512 * math.pow(2, camera.zoom);
    final bearing = camera.bearing * math.pi / 180;
    final center = focalPoint ?? size.center(Offset.zero);
    final dx = offset.dx - center.dx;
    final dy = offset.dy - center.dy;
    final worldDx = dx * math.cos(bearing) - dy * math.sin(bearing);
    final worldDy = dx * math.sin(bearing) + dy * math.cos(bearing);
    final latitude = camera.target.latitude.clamp(-85.05112878, 85.05112878);
    final sinLatitude = math.sin(latitude * math.pi / 180);
    final centerY =
        0.5 - math.log((1 + sinLatitude) / (1 - sinLatitude)) / (4 * math.pi);
    final y = centerY + worldDy / worldSize;
    final longitude = camera.target.longitude + worldDx / worldSize * 360;
    final mercatorY = math.pi * (1 - 2 * y);
    final resultLatitude =
        (2 * math.atan(math.exp(mercatorY)) - math.pi / 2) * 180 / math.pi;
    return geo.LatLng(resultLatitude, (longitude + 180) % 360 - 180);
  }

  static bool _isValidSize({required Size size}) =>
      size.width.isFinite &&
      size.height.isFinite &&
      size.width > 0 &&
      size.height > 0;
}
