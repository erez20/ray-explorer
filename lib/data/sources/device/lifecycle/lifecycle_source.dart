import 'package:ray_explorer/domain/entities/app_activity.dart';

abstract class LifecycleSource {
  Stream<AppActivity> watchActivity();
  Future<void> dispose();
}
