import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Map Torch',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const MapPage(),
    );
  }
}

class MapPage extends StatelessWidget {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Map Torch')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: FlutterMap(
                options: const MapOptions(
                  // Start near Ramat Aviv; this is not the device's location.
                  initialCenter: LatLng(32.112, 34.796),
                  initialZoom: 16,
                  minZoom: 2,
                  maxZoom: 19,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.maptorch.map_torch',
                    maxNativeZoom: 19,
                    // flutter_map's default network provider caches tiles
                    // according to the server's cache headers.
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () async {
                final opened = await launchUrl(
                  Uri.parse('https://www.openstreetmap.org/copyright'),
                );
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not open the credits page.'),
                    ),
                  );
                }
              },
              child: const Text('© OpenStreetMap contributors'),
            ),
          ],
        ),
      ),
    );
  }
}
