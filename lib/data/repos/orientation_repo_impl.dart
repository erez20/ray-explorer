import 'package:fimber/fimber.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/data/sources/device/display/orientation_source.dart';
import 'package:ray_explorer/domain/repos/orientation_repo.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';

@LazySingleton(as: OrientationRepo)
class OrientationRepoImpl implements OrientationRepo {
  final OrientationSource source;
  OrientationRepoImpl({required this.source});
  @override
  Future<DomainResponse<void>> setLocked({required bool locked}) async {
    try {
      await source.setLocked(locked: locked);
      return const Success(null);
    } catch (error, stackTrace) {
      Fimber.e(
        'Could not change orientation lock',
        ex: error,
        stacktrace: stackTrace,
      );
      return const Failure(error: UnknownError());
    }
  }

  @disposeMethod
  @override
  Future<void> dispose() async {
    await source.dispose();
  }
}
