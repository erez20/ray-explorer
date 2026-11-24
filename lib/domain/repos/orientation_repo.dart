import 'package:ray_explorer/domain/responses/domain_response.dart';

abstract class OrientationRepo {
  Future<DomainResponse<void>> setLocked({required bool locked});
  Future<void> dispose();
}
