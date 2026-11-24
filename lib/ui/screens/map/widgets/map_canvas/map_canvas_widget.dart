import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapCanvasWidget extends StatelessWidget {
  final String tileUrl;
  final String userAgent;

  const MapCanvasWidget({
    super.key,
    required this.tileUrl,
    required this.userAgent,
  });

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: const MapOptions(
        // The starting view is fixed near Ramat Aviv, not GPS-derived.
        initialCenter: LatLng(32.112, 34.796),
        initialZoom: 16,
        minZoom: 2,
        maxZoom: 19,
      ),
      children: [
        TileLayer(
          urlTemplate: tileUrl,
          userAgentPackageName: userAgent,
          maxNativeZoom: 19,
          // Keep the SDK's default caching to honor OSM cache headers.
        ),
      ],
    );
  }
}
