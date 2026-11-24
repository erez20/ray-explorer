import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';

abstract class LifecycleRepo {
  Stream<DomainResponse<AppActivity>> watchActivity();
  Future<void> dispose();
}
