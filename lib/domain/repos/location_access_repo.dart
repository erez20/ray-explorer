import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';

abstract class LocationAccessRepo {
  Future<DomainResponse<LocationAccessEntity>> checkAccess();
  Future<DomainResponse<LocationAccessEntity>> requestAccess();
  Future<DomainResponse<void>> invalidateAccess();
  Stream<DomainResponse<LocationAccessEntity>> watchAccess();
  Future<DomainResponse<void>> reportAccessLoss({
    required LocationAccessLoss loss,
  });

  /// Composition-root cleanup, not a domain operation.
  Future<void> dispose();
}
