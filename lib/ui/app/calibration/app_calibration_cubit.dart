import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';

import 'app_calibration_state.dart';

class AppCalibrationCubit extends Cubit<AppCalibrationState> {
  final WatchAppActivityUseCase watchAppActivity;
  final DateTime Function() now;
  StreamSubscription<DomainResponse<AppActivity>>? _activity;
  DateTime? _confirmedAt;
  bool _wasInForeground = false;

  AppCalibrationCubit({required this.watchAppActivity, this.now = DateTime.now})
    : super(AppCalibrationState.init());

  void init() {
    _activity ??= watchAppActivity.stream(const NoParams()).listen((response) {
      if (response case Success(:final data)) {
        final foreground = data == AppActivity.foreground;
        final resumed = foreground && !_wasInForeground;
        _wasInForeground = foreground;
        if (resumed && !state.required && _confirmationExpired) {
          emit(state.copyWith(required: true));
        }
      }
    });
  }

  bool get _confirmationExpired {
    final confirmedAt = _confirmedAt;
    return confirmedAt == null || now().difference(confirmedAt) >= _Const.grace;
  }

  void confirm() {
    if (!state.required) return;
    _confirmedAt = now();
    emit(state.copyWith(required: false));
  }

  @override
  Future<void> close() async {
    await _activity?.cancel();
    return super.close();
  }
}

abstract final class _Const {
  static const grace = Duration(seconds: 30);
}
