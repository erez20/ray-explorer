import 'dart:async';

import 'package:fimber/fimber.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/data/sources/device/lifecycle/lifecycle_source.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/repos/lifecycle_repo.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:rxdart/rxdart.dart';

@LazySingleton(as: LifecycleRepo)
class LifecycleRepoImpl implements LifecycleRepo {
  final LifecycleSource source;
  LifecycleRepoImpl({required this.source});

  @override
  Stream<DomainResponse<AppActivity>>
  watchActivity() => Rx.defer(source.watchActivity).transform(
    StreamTransformer<AppActivity, DomainResponse<AppActivity>>.fromHandlers(
      handleData: (activity, sink) => sink.add(Success(activity)),
      handleError: (Object error, StackTrace stackTrace, sink) {
        Fimber.e(
          'App lifecycle observation failed',
          ex: error,
          stacktrace: stackTrace,
        );
        sink.add(const Failure(error: UnknownError()));
      },
    ),
  );

  @disposeMethod
  @override
  Future<void> dispose() async {
    await source.dispose();
  }
}
