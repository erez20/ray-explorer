import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';

import 'lifecycle_source.dart';

@Injectable(as: LifecycleSource)
class LifecycleSourceImpl implements LifecycleSource {
  AppLifecycleListener? _listener;
  late final _events = StreamController<AppActivity>.broadcast(
    onListen: _start,
    onCancel: _stop,
  );

  AppActivity _activity({required AppLifecycleState? state}) =>
      state == null || state == AppLifecycleState.resumed
      ? AppActivity.foreground
      : AppActivity.background;

  void _start() {
    _listener = AppLifecycleListener(
      onStateChange: (state) => _events.add(_activity(state: state)),
    );
  }

  void _stop() {
    _listener?.dispose();
    _listener = null;
  }

  @override
  Stream<AppActivity> watchActivity() => Stream.multi((controller) {
    final subscription = _events.stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.add(_activity(state: WidgetsBinding.instance.lifecycleState));
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<void> dispose() async {
    _stop();
    await _events.close();
  }
}
