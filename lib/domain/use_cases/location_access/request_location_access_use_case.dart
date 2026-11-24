import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/repos/location_access_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/exec_use_case.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';

@injectable
class RequestLocationAccessUseCase
    extends ExecUseCase<LocationAccessEntity, NoParams> {
  final LocationAccessRepo repo;
  RequestLocationAccessUseCase({required this.repo});

  @override
  Future<DomainResponse<LocationAccessEntity>> exec(NoParams params) =>
      repo.requestAccess();
}
