import 'package:fimber/fimber.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/data/sources/local/astronomy/sky_source.dart';
import 'package:ray_explorer/domain/entities/sky_entity.dart';
import 'package:ray_explorer/domain/repos/sky_repo.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';

@LazySingleton(as: SkyRepo)
class SkyRepoImpl implements SkyRepo {
  final SkySource source;
  SkyRepoImpl({required this.source});
  @override
  Future<DomainResponse<SkyEntity>> calculateSky({
    required double latitude,
    required double longitude,
    required DateTime time,
  }) async {
    try {
      return Success(
        source.calculate(latitude: latitude, longitude: longitude, time: time),
      );
    } catch (error, stackTrace) {
      Fimber.e('Sky calculation failed', ex: error, stacktrace: stackTrace);
      return const Failure(error: UnknownError());
    }
  }
}
