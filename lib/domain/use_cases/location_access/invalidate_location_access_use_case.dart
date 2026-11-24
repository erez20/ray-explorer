import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/repos/location_access_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/exec_use_case.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';

@injectable
class InvalidateLocationAccessUseCase extends ExecUseCase<void, NoParams> {
  final LocationAccessRepo repo;
  InvalidateLocationAccessUseCase({required this.repo});

  @override
  Future<DomainResponse<void>> exec(NoParams params) => repo.invalidateAccess();
}
