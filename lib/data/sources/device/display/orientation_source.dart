import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

@Injectable()
class OrientationSource {
  Future<void>? _pending;
  bool _locked = false;

  Future<void> setLocked({required bool locked}) async {
    final previous = _pending;
    final completed = Completer<void>();
    _pending = completed.future;
    try {
      if (previous != null) await previous;
      if (locked == _locked) return;
      final orientations = <DeviceOrientation>[];
      if (locked) {
        final size =
            WidgetsBinding.instance.platformDispatcher.views.first.physicalSize;
        orientations.addAll(
          size.width > size.height
              ? [
                  DeviceOrientation.landscapeLeft,
                  DeviceOrientation.landscapeRight,
                ]
              : [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
        );
      }
      await SystemChrome.setPreferredOrientations(orientations);
      _locked = locked;
    } finally {
      // Retain only in-flight work. Disposal can run in a different async scope.
      if (identical(_pending, completed.future)) _pending = null;
      completed.complete();
    }
  }

  Future<void> dispose() => setLocked(locked: false);
}
