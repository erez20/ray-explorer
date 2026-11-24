import 'package:equatable/equatable.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/position_ui.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/sky_ui.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/map_pose_ui.dart';

enum LocationStatus {
  locating,
  ready,
  denied,
  permanentlyDenied,
  disabled,
  unavailable,
  accessUnavailable,
}

class MapState extends Equatable {
  final PositionUI? position;
  final double? heading;
  final LocationStatus locationStatus;
  final bool headingUnavailable;
  final double beamAngleDegrees;
  final double visibleNauticalMiles;
  final MapPoseUI? frozenMap;
  final SkyUI? sky;
  final bool isForeground;
  final bool routeVisible;

  bool get shouldTrack => isForeground && routeVisible;
  bool get canZoomIn => visibleNauticalMiles > .25;
  bool get canZoomOut => visibleNauticalMiles < 80;
  bool get mapLocked => frozenMap != null;
  PositionUI? get mapPosition =>
      (locationStatus == LocationStatus.ready ||
          (mapLocked && locationStatus == LocationStatus.unavailable))
      ? (mapLocked ? frozenMap!.position : position)
      : null;
  double? get mapHeading => mapLocked ? frozenMap!.heading : heading;

  const MapState({
    this.position,
    this.heading,
    required this.locationStatus,
    required this.headingUnavailable,
    this.beamAngleDegrees = 30,
    this.visibleNauticalMiles = 10,
    this.frozenMap,
    this.sky,
    this.isForeground = false,
    this.routeVisible = false,
  });
  factory MapState.init() => const MapState(
    locationStatus: LocationStatus.locating,
    headingUnavailable: false,
  );

  String? get message => switch (locationStatus) {
    LocationStatus.locating => null,
    LocationStatus.denied ||
    LocationStatus.permanentlyDenied ||
    LocationStatus.disabled ||
    LocationStatus.accessUnavailable => null,
    LocationStatus.unavailable => 'Location is unavailable. Please retry.',
    LocationStatus.ready =>
      headingUnavailable
          ? 'Direction unavailable. Move away from magnetic interference and retry.'
          : null,
  };
  bool get canRetry =>
      locationStatus == LocationStatus.unavailable ||
      (locationStatus == LocationStatus.ready && headingUnavailable);

  MapState copyWith({
    PositionUI? position,
    bool clearPosition = false,
    double? heading,
    bool clearHeading = false,
    LocationStatus? locationStatus,
    bool? headingUnavailable,
    double? beamAngleDegrees,
    double? visibleNauticalMiles,
    MapPoseUI? frozenMap,
    bool clearFrozenMap = false,
    SkyUI? sky,
    bool clearSky = false,
    bool? isForeground,
    bool? routeVisible,
  }) => MapState(
    position: clearPosition ? null : position ?? this.position,
    heading: clearHeading ? null : heading ?? this.heading,
    locationStatus: locationStatus ?? this.locationStatus,
    headingUnavailable: headingUnavailable ?? this.headingUnavailable,
    beamAngleDegrees: beamAngleDegrees ?? this.beamAngleDegrees,
    visibleNauticalMiles: visibleNauticalMiles ?? this.visibleNauticalMiles,
    frozenMap: clearFrozenMap ? null : frozenMap ?? this.frozenMap,
    sky: clearSky ? null : sky ?? this.sky,
    isForeground: isForeground ?? this.isForeground,
    routeVisible: routeVisible ?? this.routeVisible,
  );
  @override
  List<Object?> get props => [
    position,
    heading,
    locationStatus,
    headingUnavailable,
    beamAngleDegrees,
    visibleNauticalMiles,
    frozenMap,
    sky,
    isForeground,
    routeVisible,
  ];
}
