import 'package:ray_explorer/domain/entities/sky_entity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';

abstract class SkyRepo {
  Future<DomainResponse<SkyEntity>> calculateSky({
    required double latitude,
    required double longitude,
    required DateTime time,
  });
}
