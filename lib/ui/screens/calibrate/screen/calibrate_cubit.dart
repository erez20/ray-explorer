import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_heading_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_position_use_case.dart';
import 'package:ray_explorer/ui/ui_models/sky_ui.dart';

import 'calibrate_state.dart';

class CalibrateCubit extends Cubit<CalibrateState> {
  final WatchPositionUseCase watchPosition;
  final WatchHeadingUseCase watchHeading;
  final CalculateSkyUseCase calculateSky;
  final DateTime Function() now;

  StreamSubscription<Object?>? _positionSubscription;
  StreamSubscription<Object?>? _headingSubscription;
  ({double latitude, double longitude})? _coordinates;
  Timer? _skyTimer;
  int _skyRequest = 0;
  bool _closing = false;

  CalibrateCubit({
    required this.watchPosition,
    required this.watchHeading,
    required this.calculateSky,
    this.now = DateTime.now,
  }) : super(CalibrateState.init());

  void init() {
    _positionSubscription ??= watchPosition.stream(const NoParams()).listen((
      response,
    ) {
      if (_closing) return;
      if (response case Success(:final data)) {
        final latitude = data.latitude;
        final longitude = data.longitude;
        if (!latitude.isFinite ||
            !longitude.isFinite ||
            latitude.abs() > 90 ||
            longitude.abs() > 180) {
          return;
        }

        final coordinates = (latitude: latitude, longitude: longitude);
        if (_coordinates == coordinates) return;
        _coordinates = coordinates;
        _headingSubscription ??= watchHeading.stream(const NoParams()).listen((
          response,
        ) {
          if (_closing || _coordinates == null) return;
          switch (response) {
            case Success(:final data) when data.isFinite:
              emit(state.copyWith(heading: data));
            case Success() || Failure() || Loading():
              emit(state.copyWith(clearHeading: true));
          }
        });
        _skyTimer ??= Timer.periodic(
          const Duration(minutes: 1),
          (_) => unawaited(_refreshSky()),
        );
        unawaited(_refreshSky());
      } else {
        unawaited(_stopReadings());
        emit(state.copyWith(clearHeading: true, clearSky: true));
      }
    });
  }

  Future<void> _refreshSky() async {
    final coordinates = _coordinates;
    if (coordinates == null || _closing) return;
    final request = ++_skyRequest;
    final response = await calculateSky.exec(
      CalculateSkyUseCaseParams(
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
        time: now(),
      ),
    );
    if (_closing || request != _skyRequest) return;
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

  Future<void> _stopReadings() async {
    _coordinates = null;
    ++_skyRequest;
    _skyTimer?.cancel();
    _skyTimer = null;
    final heading = _headingSubscription;
    _headingSubscription = null;
    await heading?.cancel();
  }

  @override
  Future<void> close() async {
    _closing = true;
    await Future.wait([
      _stopReadings(),
      if (_positionSubscription case final position?) position.cancel(),
    ]);
    return super.close();
  }
}
