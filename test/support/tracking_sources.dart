import 'dart:async';

import 'package:rxdart/rxdart.dart';
import 'package:ray_explorer/data/sources/device/lifecycle/lifecycle_source.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';

import 'package:ray_explorer/data/sources/device/location/location_source.dart';
import 'package:ray_explorer/data/sources/device/motion/motion_source.dart';
import 'package:ray_explorer/domain/entities/position_entity.dart';

class TestLocationSource implements LocationSource {
  int starts = 0;
  int stops = 0;
  Object? creationError;
  late final events = StreamController<PositionEntity>.broadcast(
    onListen: () => starts++,
    onCancel: () => stops++,
  );
  @override
  Stream<PositionEntity> watchPosition() {
    final error = creationError;
    if (error != null) throw error;
    return events.stream;
  }
}

class TestMotionSource implements MotionSource {
  int starts = 0;
  int stops = 0;
  late final events = StreamController<double>.broadcast(
    onListen: () => starts++,
    onCancel: () => stops++,
  );
  @override
  Stream<double> watchHeading() => events.stream;
}

class TestLifecycleSource implements LifecycleSource {
  final events = BehaviorSubject<AppActivity>.seeded(AppActivity.foreground);
  Object? creationError;

  @override
  Stream<AppActivity> watchActivity() {
    final error = creationError;
    if (error != null) throw error;
    return events.stream;
  }

  @override
  Future<void> dispose() => events.close();
}
