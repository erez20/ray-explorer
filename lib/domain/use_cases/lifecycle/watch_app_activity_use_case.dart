import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/repos/lifecycle_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/base/stream_use_case.dart';

@injectable
class WatchAppActivityUseCase
    extends StreamUseCase<DomainResponse<AppActivity>, NoParams> {
  final LifecycleRepo repo;
  WatchAppActivityUseCase({required this.repo});
  @override
  Stream<DomainResponse<AppActivity>> stream(NoParams params) =>
      repo.watchActivity();
}
