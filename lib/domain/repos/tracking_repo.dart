import 'package:ray_explorer/domain/entities/position_entity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';

abstract class TrackingRepo {
  /// Composition-root cleanup, not a domain operation.
  Future<void> dispose();
  Stream<DomainResponse<PositionEntity>> watchPosition();
  Stream<DomainResponse<double>> watchHeading();
}
