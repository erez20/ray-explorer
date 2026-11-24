import 'package:ray_explorer/domain/responses/domain_response.dart';

abstract class ExecUseCase<T, Params> {
  Future<DomainResponse<T>> exec(Params params);
}
