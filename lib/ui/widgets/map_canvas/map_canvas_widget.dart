import 'dart:async';
import 'dart:math' as math;

import 'package:fimber/fimber.dart';
import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'map_viewport.dart';

class MapCanvasWidget extends StatefulWidget {
  final String styleAsset;
  final String userAgent;
  final CameraPosition initialCameraPosition;
  final LatLng? target;
  final double? headingRadians;
  final double visibleNauticalMiles;
  final bool locked;
  final Offset? focalPoint;
  const MapCanvasWidget({
    super.key,
    required this.styleAsset,
    required this.userAgent,
    required this.initialCameraPosition,
    required this.target,
    required this.headingRadians,
    required this.visibleNauticalMiles,
    required this.locked,
    this.focalPoint,
  });
  @override
  State<MapCanvasWidget> createState() => _MapCanvasWidgetState();
}

class _MapCanvasWidgetState extends State<MapCanvasWidget> {
  MapLibreMapController? _controller;
  late CameraPosition _camera;

  @override
  void initState() {
    super.initState();
    _camera = widget.initialCameraPosition;
  }

  @override
  void didUpdateWidget(covariant MapCanvasWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locked != widget.locked) {
      _lockedCamera = widget.locked ? _camera : null;
    }
    if (oldWidget.target != widget.target ||
        oldWidget.headingRadians != widget.headingRadians ||
        oldWidget.visibleNauticalMiles != widget.visibleNauticalMiles ||
        oldWidget.locked != widget.locked ||
        oldWidget.focalPoint != widget.focalPoint) {
      _scheduleFit();
    }
  }

  Size _size = Size.zero;
  CameraPosition? _lockedCamera;
  EdgeInsets? _appliedInsets;
  bool _moving = false;
  bool _pending = false;
  bool _scheduled = false;

  Future<void> _follow() async {
    final controller = _controller;
    if (controller == null || _size.isEmpty || !mounted) return;
    if (_moving) {
      _pending = true;
      return;
    }
    _moving = true;
    try {
      do {
        _pending = false;
        _lockedCamera = widget.locked ? _lockedCamera ?? _camera : null;
        final target = widget.target ?? (_lockedCamera ?? _camera).target;
        final bearing = widget.headingRadians == null
            ? (_lockedCamera ?? _camera).bearing
            : (widget.headingRadians! * 180 / math.pi) % 360;
        final offset =
            (widget.focalPoint ?? _size.center(Offset.zero)) -
            _size.center(Offset.zero);
        final insets = EdgeInsets.only(
          top: math.max(0, offset.dy * 2),
          bottom: math.max(0, -offset.dy * 2),
          left: math.max(0, offset.dx * 2),
          right: math.max(0, -offset.dx * 2),
        );
        final paddingChanged = insets != _appliedInsets;
        if (paddingChanged) {
          await controller.updateContentInsets(insets);
          _appliedInsets = insets;
          if (!mounted) return;
        }
        final candidate = CameraPosition(
          target: target,
          bearing: bearing,
          zoom: _camera.zoom,
        );
        final zoom = MapViewport.zoomForSpan(
          camera: candidate,
          size: _size,
          nauticalMiles: widget.visibleNauticalMiles,
          focalPoint: widget.focalPoint,
        );
        final unchanged =
            (_camera.zoom - zoom).abs() < 0.00001 &&
            (((_camera.bearing - bearing + 180) % 360) - 180).abs() < 0.00001 &&
            (_camera.target.latitude - target.latitude).abs() < 0.0000001 &&
            (_camera.target.longitude - target.longitude).abs() < 0.0000001;
        _camera = CameraPosition(target: target, bearing: bearing, zoom: zoom);
        if (!unchanged || paddingChanged) {
          await controller.moveCamera(CameraUpdate.newCameraPosition(_camera));
        }
        if (!mounted) return;
      } while (_pending && mounted);
    } catch (error, stackTrace) {
      if (mounted) {
        Fimber.e(
          'Could not update map camera',
          ex: error,
          stacktrace: stackTrace,
        );
      }
    } finally {
      _moving = false;
    }
  }

  void _scheduleFit() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) unawaited(_follow());
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _onMapCreated({
    required MapLibreMapController controller,
  }) async {
    _controller = controller;
    await controller.setCustomHeaders(
      {'User-Agent': widget.userAgent},
      [r'^https://vector\.openstreetmap\.org/'],
    );
    if (mounted) await _follow();
  }

  @override
  void dispose() {
    _controller = null;
    // MapLibreMap owns and disposes its native controller.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      if (_size != size) {
        _size = size;
        _scheduleFit();
      }
      final target = widget.target ?? (_lockedCamera ?? _camera).target;
      return MapLibreMap(
        // Keep native frames visible after returning from permission/settings UI,
        // even while location access is denied and no camera updates arrive.
        androidView: const AndroidMapView(
          composition: AndroidComposition.hybridComposition,
        ),
        initialCameraPosition: _camera,
        styleString: widget.styleAsset,
        trackCameraPosition: true,
        scrollGesturesEnabled: false,
        zoomGesturesEnabled: false,
        doubleClickZoomEnabled: false,
        dragEnabled: false,
        cameraTargetBounds: CameraTargetBounds(
          LatLngBounds(southwest: target, northeast: target),
        ),
        compassEnabled: false,
        attributionEnabled: false,
        rotateGesturesEnabled: false,
        tiltGesturesEnabled: false,
        minMaxZoomPreference: const MinMaxZoomPreference(2, 19),
        onMapCreated: (controller) =>
            unawaited(_onMapCreated(controller: controller)),
        onStyleLoadedCallback: () => unawaited(_follow()),
        onCameraMove: (camera) {
          _camera = camera;
        },
        onCameraIdle: () => unawaited(_follow()),
      );
    },
  );
}
