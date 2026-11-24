import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/ui/widgets/sky_dial/sky_connector_painter.dart';

void main() {
  for (final above in [true, false]) {
    test(
      'Sky connector renders ${above ? 'solid' : 'dashed'} for ${above ? 'above' : 'below'} horizon',
      () async {
        final recorder = ui.PictureRecorder();
        SkyConnectorPainter(
          start: const Offset(2, 10),
          end: const Offset(42, 10),
          aboveHorizon: above,
          color: Colors.black,
        ).paint(Canvas(recorder), const Size(48, 20));
        final picture = recorder.endRecording();
        final image = await picture.toImage(48, 20);
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int alpha({required int x}) => pixels.getUint8((10 * 48 + x) * 4 + 3);
        expect(alpha(x: 4), greaterThan(200));
        expect(alpha(x: 13), greaterThan(200));
        expect(alpha(x: 9), above ? greaterThan(200) : 0);
        image.dispose();
        picture.dispose();
      },
    );
  }
}
