import 'dart:async';

/// Shares one subscription while there are listeners, and reconnects on return.
class SensorFeed<T> {
  final Stream<T> Function() connect;
  late final _controller = StreamController<T>.broadcast(
    onListen: _start,
    onCancel: _stop,
  );
  StreamSubscription<T>? _subscription;
  Future<void> _stopping = Future.value();
  int _generation = 0;
  bool _disposed = false;

  SensorFeed({required this.connect});

  Stream<T> get stream => _controller.stream;

  Future<void> _start() async {
    final generation = ++_generation;
    await _stopping;
    if (_disposed || generation != _generation || !_controller.hasListener) {
      return;
    }
    _subscription = connect().listen(
      _controller.add,
      onError: _controller.addError,
    );
  }

  void _stop() {
    ++_generation;
    final subscription = _subscription;
    _subscription = null;
    _stopping = subscription?.cancel() ?? _stopping;
  }

  Future<void> dispose() async {
    _disposed = true;
    _stop();
    await _stopping;
    await _controller.close();
  }
}
