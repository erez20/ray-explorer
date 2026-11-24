import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/repos/location_access_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/base/stream_use_case.dart';

@injectable
class WatchLocationAccessUseCase
    extends StreamUseCase<DomainResponse<LocationAccessEntity>, NoParams> {
  final LocationAccessRepo repo;
  WatchLocationAccessUseCase({required this.repo});

  @override
  Stream<DomainResponse<LocationAccessEntity>> stream(NoParams params) =>
      repo.watchAccess();
}
