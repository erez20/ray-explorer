import 'dart:async';

import 'package:rxdart/rxdart.dart';

/// Shares an active sensor connection and its latest reading with new listeners.
class SensorFeed<T extends Object> {
  final Stream<T> Function() connect;
  late final _readings = BehaviorSubject<T?>(onListen: _start, onCancel: _stop);
  StreamSubscription<T>? _subscription;
  Future<void> _stopping = Future.value();
  int _generation = 0;
  bool _disposed = false;

  SensorFeed({required this.connect});

  Stream<T> get stream => _readings.stream.whereNotNull();

  Future<void> _start() async {
    final generation = ++_generation;
    await _stopping;
    if (_disposed || generation != _generation || !_readings.hasListener) {
      return;
    }
    _subscription = connect().listen(
      _readings.add,
      onError: _readings.addError,
    );
  }

  void _stop() {
    ++_generation;
    // Invalidate the replay when the native connection ends.
    if (!_readings.isClosed) _readings.add(null);
    final subscription = _subscription;
    _subscription = null;
    _stopping = subscription?.cancel() ?? _stopping;
  }

  Future<void> dispose() async {
    _disposed = true;
    _stop();
    await _stopping;
    await _readings.close();
  }
}
