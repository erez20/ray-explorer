import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_heading_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_position_use_case.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/position_ui.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/sky_ui.dart';
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart';

import 'map_state.dart';
import 'package:ray_explorer/ui/screens/map/ui_models/map_pose_ui.dart';

class MapCubit extends Cubit<MapState> {
  final WatchAppActivityUseCase watchAppActivity;
  final WatchLocationAccessUseCase watchLocationAccess;
  final CalculateSkyUseCase calculateSky;
  final DateTime Function() now;
  Timer? _skyTimer;
  int _skyRequest = 0;
  StreamSubscription<Object?>? _activitySubscription;
  StreamSubscription<Object?>? _accessSubscription;
  bool _closing = false;
  final WatchPositionUseCase watchPosition;
  final WatchHeadingUseCase watchHeading;
  StreamSubscription<Object?>? _positionSubscription;
  StreamSubscription<Object?>? _headingSubscription;
  bool _active = false;
  bool _wantsActive = false;
  int _intent = 0;
  int _generation = 0;
  int _headingGeneration = 0;

  MapCubit({
    required this.watchPosition,
    required this.watchHeading,
    required this.watchAppActivity,
    required this.watchLocationAccess,
    required this.calculateSky,
    this.now = DateTime.now,
  }) : super(MapState.init());

  Future<void> init({bool routeVisible = true}) async {
    _accessSubscription ??= watchLocationAccess.stream(const NoParams()).listen(
      (response) {
        if (_closing || isClosed) return;
        switch (response) {
          case Success(:final data) when !data.canTrack:
            final status = !data.servicesEnabled
                ? LocationStatus.disabled
                : data.authorization == LocationAuthorization.permanentlyDenied
                ? LocationStatus.permanentlyDenied
                : LocationStatus.denied;
            _locationFailed(status: status, clearFrozenMap: true);
          case Failure():
            _locationFailed(
              status: LocationStatus.accessUnavailable,
              clearFrozenMap: true,
            );
          case Success() || Loading():
            break;
        }
      },
    );
    _activitySubscription ??= watchAppActivity
        .stream(const NoParams())
        .listen(
          (response) {
            if (_closing || isClosed) return;
            final foreground =
                response is Success<AppActivity> &&
                response.data == AppActivity.foreground;
            emit(state.copyWith(isForeground: foreground));
            _syncTracking();
          },
          onDone: () {
            if (_closing || isClosed) return;
            emit(state.copyWith(isForeground: false));
            _syncTracking();
          },
        );
    await setRouteVisible(visible: routeVisible);
  }

  Future<void> setRouteVisible({required bool visible}) {
    if (isClosed || _closing) return Future.value();
    emit(state.copyWith(routeVisible: visible));
    return _syncTracking();
  }

  Future<void> _syncTracking() {
    _wantsActive = state.shouldTrack;
    ++_intent;
    return _setTracking(active: _wantsActive);
  }

  Future<void> _setTracking({required bool active}) async {
    if (isClosed || _active == active) return;
    _active = active;
    _skyTimer?.cancel();
    _skyTimer = null;
    ++_skyRequest;
    if (active) {
      _skyTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => unawaited(_refreshSky()),
      );
    }
    final generation = ++_generation;
    final positionSubscription = _positionSubscription;
    final headingSubscription = _headingSubscription;
    _positionSubscription = null;
    _headingSubscription = null;
    emit(state.copyWith(clearHeading: true));
    await Future.wait([
      if (positionSubscription != null) positionSubscription.cancel(),
      if (headingSubscription != null) headingSubscription.cancel(),
    ]);
    if (isClosed || !active || generation != _generation) return;
    emit(
      state.copyWith(
        locationStatus: LocationStatus.locating,
        headingUnavailable: false,
      ),
    );
    _positionSubscription = watchPosition.stream(const NoParams()).listen((
      response,
    ) {
      if (generation != _generation || isClosed) return;
      switch (response) {
        case Success(:final data):
          final position = PositionUI.fromEntity(data);
          if (!position.latitude.isFinite ||
              !position.longitude.isFinite ||
              position.latitude.abs() > 90 ||
              position.longitude.abs() > 180) {
            return;
          }
          emit(
            state.copyWith(
              position: position,
              locationStatus: LocationStatus.ready,
            ),
          );
          // True-north orientation on iOS requires location access first.
          _startHeading(generation: generation);
          unawaited(_refreshSky());
        case Failure(:final error):
          final status = switch (error) {
            LocationAccessDenied(permanently: true) =>
              LocationStatus.permanentlyDenied,
            LocationAccessDenied() => LocationStatus.denied,
            LocationDisabled() => LocationStatus.disabled,
            LocationAccessUnavailable() => LocationStatus.accessUnavailable,
            _ => LocationStatus.unavailable,
          };
          _locationFailed(
            status: status,
            clearFrozenMap:
                error is LocationAccessDenied ||
                error is LocationDisabled ||
                error is LocationAccessUnavailable,
          );
        case Loading():
          _stopHeading();
          emit(
            state.copyWith(
              locationStatus: LocationStatus.locating,
              clearPosition: true,
              clearHeading: true,
              clearSky: true,
            ),
          );
          break;
      }
    });
  }

  void _startHeading({required int generation}) {
    if (_headingSubscription != null) return;
    final headingGeneration = ++_headingGeneration;
    _headingSubscription = watchHeading.stream(const NoParams()).listen((
      response,
    ) {
      if (generation != _generation ||
          headingGeneration != _headingGeneration ||
          isClosed ||
          state.position == null ||
          state.locationStatus != LocationStatus.ready) {
        return;
      }
      switch (response) {
        case Success(:final data):
          if (!data.isFinite) return;
          final next = data % (2 * math.pi);
          final previous = state.heading;
          final delta = previous == null
              ? 0.0
              : math.atan2(
                  math.sin(next - previous),
                  math.cos(next - previous),
                );
          final heading = previous == null ? next : previous + delta * 0.35;
          emit(state.copyWith(heading: heading, headingUnavailable: false));
        case Failure():
          emit(state.copyWith(clearHeading: true, headingUnavailable: true));
        case Loading():
          break;
      }
    });
  }

  void _stopHeading() {
    ++_headingGeneration;
    final subscription = _headingSubscription;
    _headingSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }

  void _locationFailed({
    required LocationStatus status,
    required bool clearFrozenMap,
  }) {
    _stopHeading();
    ++_skyRequest;
    emit(
      state.copyWith(
        locationStatus: status,
        clearPosition: true,
        clearHeading: true,
        clearSky: true,
        clearFrozenMap: clearFrozenMap,
      ),
    );
  }

  void setBeamAngle({required double degrees}) {
    if (!degrees.isFinite) return;
    emit(state.copyWith(beamAngleDegrees: degrees.clamp(5, 90)));
  }

  void zoomIn() => state.visibleNauticalMiles > 1
      ? _setZoom(nauticalMiles: state.visibleNauticalMiles - 1)
      : _setZoom(nauticalMiles: state.visibleNauticalMiles / 2);
  void zoomOut() => _setZoom(nauticalMiles: state.visibleNauticalMiles + 1);
  void resetZoom() => _setZoom(nauticalMiles: 10);

  void _setZoom({required double nauticalMiles}) {
    emit(state.copyWith(visibleNauticalMiles: nauticalMiles.clamp(0.25, 80)));
  }

  void toggleMapLock() {
    if (_closing || isClosed) return;
    emit(
      state.copyWith(
        clearFrozenMap: state.mapLocked,
        frozenMap: state.mapLocked
            ? null
            : MapPoseUI(position: state.position, heading: state.heading),
      ),
    );
  }

  Future<void> _refreshSky() async {
    final position = state.position;
    if (_closing || !state.shouldTrack || position == null) return;
    final request = ++_skyRequest;
    final response = await calculateSky.exec(
      CalculateSkyUseCaseParams(
        latitude: position.latitude,
        longitude: position.longitude,
        time: now(),
      ),
    );
    if (_closing ||
        isClosed ||
        request != _skyRequest ||
        !state.shouldTrack ||
        state.position != position) {
      return;
    }
    switch (response) {
      case Success(:final data):
        final sky = SkyUI.fromEntity(data);
        emit(state.copyWith(sky: sky));
      case Failure():
        emit(state.copyWith(clearSky: true));
      case Loading():
        break;
    }
  }

  Future<void> retry() async {
    if (!_wantsActive || isClosed) return;
    final intent = _intent;
    await _setTracking(active: false);
    if (_wantsActive && intent == _intent && !isClosed) {
      await _setTracking(active: true);
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    _skyTimer?.cancel();
    _skyTimer = null;
    ++_skyRequest;
    await _activitySubscription?.cancel();
    await _accessSubscription?.cancel();
    _accessSubscription = null;
    _activitySubscription = null;
    _wantsActive = false;
    ++_intent;
    await _setTracking(active: false);
    return super.close();
  }
}
