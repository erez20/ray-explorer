import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

class TestVectorMapPlatform extends MapLibrePlatform {
  CameraPosition camera = const CameraPosition(
    target: LatLng(32.112, 34.796),
    zoom: 11,
  );
  Map<String, dynamic>? creationParams;
  final moves = <CameraPosition>[];
  bool _created = false;
  EdgeInsets contentInsets = EdgeInsets.zero;

  @override
  Future<void> updateContentInsets(EdgeInsets insets, bool animated) async {
    contentInsets = insets;
  }

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    OnPlatformViewCreatedCallback onPlatformViewCreated,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
  ) {
    this.creationParams = creationParams;
    if (!_created) {
      _created = true;
      onPlatformViewCreated(0);
    }
    return const SizedBox.expand();
  }

  @override
  Future<void> initPlatform(int id) async {}

  @override
  Future<CameraPosition?> updateMapOptions(
    Map<String, dynamic> optionsUpdate,
  ) async => camera;

  @override
  Future<void> setCustomHeaders(
    Map<String, String> headers,
    List<String> filter,
  ) async {}

  @override
  Future<bool?> moveCamera(CameraUpdate cameraUpdate) async {
    final update = cameraUpdate.toJson() as List;
    if (update.first != 'newCameraPosition') {
      throw UnsupportedError('Unsupported camera update');
    }
    final values = update[1] as Map;
    final target = values['target'] as List;
    camera = CameraPosition(
      target: LatLng(
        (target[0] as num).toDouble(),
        (target[1] as num).toDouble(),
      ),
      zoom: (values['zoom'] as num).toDouble(),
      bearing: (values['bearing'] as num).toDouble() % 360,
    );
    moves.add(camera);
    onCameraMovePlatform(camera);
    onCameraIdlePlatform(camera);
    return true;
  }

  void zoomFromGesture({required double zoom}) {
    onCameraMoveStartedPlatform(CameraMoveReason.gesture);
    camera = CameraPosition(
      target: camera.target,
      bearing: camera.bearing,
      zoom: zoom,
    );
    onCameraMovePlatform(camera);
    onCameraIdlePlatform(camera);
  }

  @override
  Future<Point> toScreenLocation(LatLng latLng) async =>
      const Point(400.0, 300.0);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
