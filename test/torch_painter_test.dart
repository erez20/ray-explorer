import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/ui/widgets/direction_beam/torch_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (heading, x, y, oppositeX, oppositeY) in [
    (0.0, 100, 5, 100, 195),
    (math.pi / 2, 195, 100, 5, 100),
    (math.pi, 100, 195, 100, 5),
    (3 * math.pi / 2, 5, 100, 195, 100),
  ]) {
    test(
      'Beam illuminates heading $heading through the viewport edge',
      () async {
        final pixels = await render(heading: heading);
        expect(channel(pixels: pixels, x: x, y: y), greaterThanOrEqualTo(128));
        expect(
          channel(pixels: pixels, x: oppositeX, y: oppositeY),
          closeTo(54, 2),
        );
      },
    );
  }

  for (final heading in <double?>[null, double.nan, double.infinity]) {
    test('Invalid heading $heading leaves the map undimmed', () async {
      final pixels = await render(heading: heading);
      expect(channel(pixels: pixels, x: 100, y: 5), 128);
      expect(channel(pixels: pixels, x: 100, y: 195), 128);
      expect(channel(pixels: pixels, x: 100, y: 100), 128);
    });
  }

  test(
    'Offscreen origin still illuminates the distant viewport edge',
    () async {
      final pixels = await render(
        heading: math.pi / 2,
        origin: const Offset(-150, 100),
      );
      expect(
        channel(pixels: pixels, x: 199, y: 100),
        greaterThanOrEqualTo(128),
      );
    },
  );

  test('Narrow beam leaves a point 20 degrees from its axis dimmed', () async {
    final pixels = await render(heading: 0);
    expect(channel(pixels: pixels, x: 129, y: 20), closeTo(54, 2));
  });

  test('Beam supports the 5 degree and 90 degree angle limits', () async {
    final narrow = await render(heading: 0, beamAngleDegrees: 5);
    expect(channel(pixels: narrow, x: 100, y: 5), greaterThanOrEqualTo(128));
    expect(channel(pixels: narrow, x: 106, y: 5), closeTo(54, 2));
    final wide = await render(heading: 0, beamAngleDegrees: 90);
    expect(channel(pixels: wide, x: 150, y: 20), greaterThanOrEqualTo(128));
    expect(channel(pixels: wide, x: 190, y: 20), closeTo(54, 2));
  });

  test('Angular boundary fades smoothly into the dim map', () async {
    final pixels = await render(heading: 0);
    final inner = channel(pixels: pixels, x: 112, y: 20);
    final feather = channel(pixels: pixels, x: 119, y: 20);
    final outer = channel(pixels: pixels, x: 125, y: 20);
    expect(inner, greaterThan(feather));
    expect(feather, greaterThan(outer));
    expect(outer, closeTo(54, 2));
  });

  test('Painter repaints for changed origin or heading only', () {
    final painter = TorchPainter(
      origin: const Offset(100, 100),
      headingRadians: 0,
    );
    expect(
      painter.shouldRepaint(
        TorchPainter(origin: const Offset(100, 100), headingRadians: 0),
      ),
      isFalse,
    );
    expect(
      painter.shouldRepaint(
        TorchPainter(origin: const Offset(101, 100), headingRadians: 0),
      ),
      isTrue,
    );
    expect(
      painter.shouldRepaint(
        TorchPainter(origin: const Offset(100, 100), headingRadians: 1),
      ),
      isTrue,
    );
  });
}

Future<ByteData> render({
  required double? heading,
  double beamAngleDegrees = 30,
  Offset origin = const Offset(100, 100),
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawColor(const Color(0xFF808080), BlendMode.src);
  TorchPainter(
    beamAngleDegrees: beamAngleDegrees,
    origin: origin,
    headingRadians: heading,
  ).paint(canvas, const Size(200, 200));
  final picture = recorder.endRecording();
  final image = await picture.toImage(200, 200);
  final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  image.dispose();
  picture.dispose();
  return pixels;
}

int channel({
  required ByteData pixels,
  required int x,
  required int y,
  int component = 0,
}) => pixels.getUint8((y * 200 + x) * 4 + component);
