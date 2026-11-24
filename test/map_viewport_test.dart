import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' as geo;
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:ray_explorer/ui/widgets/map_canvas/map_viewport.dart';

void main() {
  test(
    'Projection uses the padded camera focal point rather than the frame center',
    () {
      const camera = CameraPosition(target: LatLng(0, 0), zoom: 0);
      final north = MapViewport.coordinateAtOffset(
        camera: camera,
        size: const Size(512, 512),
        focalPoint: const Offset(256, 384),
        offset: const Offset(256, 256),
      );
      expect(north.latitude, closeTo(66.51326044, .000001));
      expect(north.longitude, closeTo(0, .000001));
      final origin = MapViewport.coordinateAtOffset(
        camera: camera,
        size: const Size(512, 512),
        focalPoint: const Offset(256, 384),
        offset: const Offset(256, 384),
      );
      expect(origin.latitude, closeTo(0, .000001));
      expect(origin.longitude, closeTo(0, .000001));
    },
  );
  for (final size in [
    const Size(390, 844),
    const Size(844, 390),
    const Size(1200, 1600),
  ]) {
    for (final latitude in [0.0, 32.112, 65.0, -70.0]) {
      for (final bearing in [0.0, 90.0, 157.0, 270.0]) {
        test('Viewport spans 10 NM at $latitude°, $bearing°, $size', () {
          final camera = CameraPosition(
            target: LatLng(latitude, 179.99),
            zoom: 12,
            bearing: bearing,
          );
          final zoom = MapViewport.zoomForTenMiles(camera: camera, size: size);
          // Independent inverse projection: verify the geodesic span at the
          // solved scale without calling coordinateAtOffset.
          final world = 512 * math.pow(2, zoom);
          final radians = latitude * math.pi / 180;
          final centerY = math.log(math.tan(math.pi / 4 + radians / 2));
          final dy =
              size.height /
              2 *
              math.cos(bearing * math.pi / 180) /
              world *
              2 *
              math.pi;
          final dx =
              size.height / 2 * math.sin(bearing * math.pi / 180) / world * 360;
          final top = geo.LatLng(
            (2 * math.atan(math.exp(centerY + dy)) - math.pi / 2) *
                180 /
                math.pi,
            (179.99 + dx + 180) % 360 - 180,
          );
          final bottom = geo.LatLng(
            (2 * math.atan(math.exp(centerY - dy)) - math.pi / 2) *
                180 /
                math.pi,
            (179.99 - dx + 180) % 360 - 180,
          );
          expect(
            const geo.Distance(roundResult: false).distance(top, bottom),
            closeTo(18520, 0.1),
          );
        });
      }
    }
  }

  test('MapLibre world scale is 512 pixels at zoom zero', () {
    final point = MapViewport.coordinateAtOffset(
      camera: const CameraPosition(target: LatLng(0, 0), zoom: 0),
      size: const Size(512, 512),
      offset: const Offset(384, 256),
    );
    expect(point.latitude, closeTo(0, 0.00001));
    expect(point.longitude, closeTo(90, 0.00001));
  });

  test('Clockwise bearing puts geographic east at the top', () {
    final point = MapViewport.coordinateAtOffset(
      camera: const CameraPosition(target: LatLng(0, 0), zoom: 0, bearing: 90),
      size: const Size(512, 512),
      offset: const Offset(256, 128),
    );
    expect(point.latitude, closeTo(0, 0.00001));
    expect(point.longitude, closeTo(90, 0.00001));
  });

  for (final size in [
    Size.zero,
    const Size(0, 500),
    const Size(500, 0),
    const Size(double.infinity, 500),
    const Size(500, double.nan),
  ]) {
    test('Invalid viewport $size preserves camera zoom', () {
      expect(
        MapViewport.zoomForTenMiles(
          camera: const CameraPosition(target: LatLng(32, 34), zoom: 12),
          size: size,
        ),
        12,
      );
    });
  }
}
