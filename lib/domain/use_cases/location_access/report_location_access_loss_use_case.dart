import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/repos/location_access_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/exec_use_case.dart';

@injectable
class ReportLocationAccessLossUseCase
    extends ExecUseCase<void, ReportLocationAccessLossUseCaseParams> {
  final LocationAccessRepo repo;
  ReportLocationAccessLossUseCase({required this.repo});

  @override
  Future<DomainResponse<void>> exec(
    ReportLocationAccessLossUseCaseParams params,
  ) => repo.reportAccessLoss(loss: params.loss);
}

class ReportLocationAccessLossUseCaseParams {
  final LocationAccessLoss loss;
  const ReportLocationAccessLossUseCaseParams({required this.loss});
}
