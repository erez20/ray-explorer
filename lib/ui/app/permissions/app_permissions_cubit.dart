import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/check_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/invalidate_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/request_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';

import 'app_permissions_state.dart';
import 'location_settings_effect.dart';

class AppPermissionsCubit extends Cubit<AppPermissionsState> {
  final WatchAppActivityUseCase watchAppActivity;
  final CheckLocationAccessUseCase checkLocationAccess;
  final InvalidateLocationAccessUseCase invalidateLocationAccess;
  final RequestLocationAccessUseCase requestLocationAccess;
  final WatchLocationAccessUseCase watchLocationAccess;
  StreamSubscription<Object?>? _activitySubscription;
  StreamSubscription<Object?>? _accessSubscription;
  bool _closing = false;
  int _nextEffectId = 0;

  AppPermissionsCubit({
    required this.watchAppActivity,
    required this.checkLocationAccess,
    required this.invalidateLocationAccess,
    required this.requestLocationAccess,
    required this.watchLocationAccess,
  }) : super(AppPermissionsState.init());

  void init() {
    if (_closing || _accessSubscription != null) return;
    _accessSubscription = watchLocationAccess
        .stream(const NoParams())
        .listen((response) => _receiveAccess(response: response));
    _activitySubscription = watchAppActivity
        .stream(const NoParams())
        .listen(
          (response) {
            if (_closing) return;
            final foreground =
                response is Success<AppActivity> &&
                response.data == AppActivity.foreground;
            if (foreground == state.foreground) return;
            emit(state.copyWith(foreground: foreground));
            if (foreground) {
              unawaited(retry());
            } else {
              unawaited(invalidateLocationAccess.exec(const NoParams()));
            }
          },
          onDone: () {
            if (!_closing) emit(state.copyWith(foreground: false));
          },
        );
  }

  void _receiveAccess({
    required DomainResponse<LocationAccessEntity> response,
  }) {
    if (_closing) return;
    final status = switch (response) {
      Loading() => AppLocationAccessStatus.checking,
      Failure() => AppLocationAccessStatus.unavailable,
      Success(:final data) when !data.servicesEnabled =>
        AppLocationAccessStatus.servicesDisabled,
      Success(:final data) => switch (data.authorization) {
        LocationAuthorization.granted => AppLocationAccessStatus.granted,
        LocationAuthorization.denied => AppLocationAccessStatus.denied,
        LocationAuthorization.permanentlyDenied =>
          AppLocationAccessStatus.permanentlyDenied,
      },
    };
    emit(
      state.copyWith(
        status: status,
        approximate: response.data?.canTrack == true && !response.data!.precise,
        settingsFailed: false,
      ),
    );
  }

  Future<void> retry() async {
    if (_closing || !state.foreground) return;
    await checkLocationAccess.exec(const NoParams());
  }

  Future<void> requestLocation() async {
    if (_closing || !state.foreground || state.requesting) return;
    if (state.status == AppLocationAccessStatus.permanentlyDenied) {
      emit(state.copyWith(effect: LocationSettingsEffect(id: ++_nextEffectId)));
      return;
    }
    if (state.status != AppLocationAccessStatus.denied) return;
    emit(state.copyWith(requesting: true));
    LocationSettingsEffect? effect;
    try {
      final response = await requestLocationAccess.exec(const NoParams());
      if (response case Success(:final data)
          when data.servicesEnabled &&
              data.authorization == LocationAuthorization.permanentlyDenied) {
        effect = LocationSettingsEffect(id: ++_nextEffectId);
      }
    } finally {
      if (!_closing) emit(state.copyWith(requesting: false, effect: effect));
    }
  }

  void acknowledgeEffect({required int effectId}) {
    if (_closing || state.effect?.id != effectId) return;
    emit(state.copyWith(clearEffect: true));
  }

  void settingsOpening() {
    if (_closing) return;
    emit(state.copyWith(openingSettings: true, settingsFailed: false));
  }

  void settingsOpened({required bool opened}) {
    if (_closing) return;
    emit(state.copyWith(openingSettings: false, settingsFailed: !opened));
  }

  @override
  Future<void> close() async {
    if (_closing) return;
    _closing = true;
    await Future.wait([
      if (_activitySubscription != null) _activitySubscription!.cancel(),
      if (_accessSubscription != null) _accessSubscription!.cancel(),
    ]);
    return super.close();
  }
}
