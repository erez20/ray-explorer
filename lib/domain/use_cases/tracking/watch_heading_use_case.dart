import 'package:injectable/injectable.dart';
import 'package:ray_explorer/domain/repos/tracking_repo.dart';
import 'package:ray_explorer/domain/repos/location_access_repo.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/base/stream_use_case.dart';
import 'with_location_access.dart';

@injectable
class WatchHeadingUseCase
    extends StreamUseCase<DomainResponse<double>, NoParams> {
  final TrackingRepo repo;
  final LocationAccessRepo accessRepo;
  WatchHeadingUseCase({required this.repo, required this.accessRepo});
  @override
  Stream<DomainResponse<double>> stream(NoParams params) =>
      withLocationAccess(accessRepo: accessRepo, connect: repo.watchHeading);
}
