import 'package:flutter/material.dart';
import 'package:map_torch/ui/screens/map/widgets/map_attribution/map_attribution_widget.dart';
import 'package:map_torch/ui/screens/map/widgets/map_canvas/map_canvas_widget.dart';

class MapScreen extends StatelessWidget {
  final String tileUrl;
  final String userAgent;

  const MapScreen({super.key, required this.tileUrl, required this.userAgent});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Map Torch')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: MapCanvasWidget(tileUrl: tileUrl, userAgent: userAgent),
            ),
            const MapAttributionWidget(),
          ],
        ),
      ),
    );
  }
}
