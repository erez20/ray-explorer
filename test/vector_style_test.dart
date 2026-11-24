import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Vector style uses public OSM tiles and keeps every text label screen-aligned',
    () async {
      final style =
          jsonDecode(await rootBundle.loadString('assets/maps/osm_vector.json'))
              as Map;
      final sources = style['sources'] as Map;
      expect(sources, isNotEmpty);
      for (final source in sources.values.cast<Map>()) {
        expect(source['type'], 'vector');
        for (final tile in (source['tiles'] as List).cast<String>()) {
          expect(Uri.parse(tile).host, 'vector.openstreetmap.org');
          expect(tile.contains('?'), isFalse);
        }
      }
      final textLayers = (style['layers'] as List)
          .cast<Map>()
          .where(
            (layer) =>
                layer['type'] == 'symbol' &&
                (layer['layout'] as Map?)?.containsKey('text-field') == true,
          )
          .toList();
      expect(textLayers, isNotEmpty);
      for (final layer in textLayers) {
        final layout = layer['layout'] as Map;
        expect(
          layout['text-rotation-alignment'],
          'viewport',
          reason: layer['id'] as String,
        );
        expect(layout['text-pitch-alignment'], 'viewport');
        expect(layout['text-rotate'], 0);
        expect(layout['symbol-placement'], isNot(anyOf('line', 'line-center')));
      }
    },
  );
}
