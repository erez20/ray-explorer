import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/repos/orientation_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/exec_use_case.dart';

@injectable
class SetOrientationLockUseCase
    extends ExecUseCase<void, SetOrientationLockUseCaseParams> {
  final OrientationRepo repo;
  SetOrientationLockUseCase({required this.repo});
  @override
  Future<DomainResponse<void>> exec(SetOrientationLockUseCaseParams params) =>
      repo.setLocked(locked: params.locked);
}

class SetOrientationLockUseCaseParams {
  final bool locked;
  const SetOrientationLockUseCaseParams({required this.locked});
}
