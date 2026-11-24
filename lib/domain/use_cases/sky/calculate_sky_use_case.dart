import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/sky_entity.dart';
import 'package:ray_explorer/domain/repos/sky_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/exec_use_case.dart';

@injectable
class CalculateSkyUseCase
    extends ExecUseCase<SkyEntity, CalculateSkyUseCaseParams> {
  final SkyRepo repo;
  CalculateSkyUseCase({required this.repo});
  @override
  Future<DomainResponse<SkyEntity>> exec(CalculateSkyUseCaseParams params) =>
      repo.calculateSky(
        latitude: params.latitude,
        longitude: params.longitude,
        time: params.time,
      );
}

class CalculateSkyUseCaseParams {
  final double latitude;
  final double longitude;
  final DateTime time;
  const CalculateSkyUseCaseParams({
    required this.latitude,
    required this.longitude,
    required this.time,
  });
}
