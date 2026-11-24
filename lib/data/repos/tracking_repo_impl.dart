import 'dart:async';
import 'dart:math' as math;

import 'package:fimber/fimber.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/data/sources/device/location/location_source.dart';
import 'package:ray_explorer/data/sources/device/motion/motion_source.dart';
import 'package:ray_explorer/domain/entities/position_entity.dart';
import 'package:ray_explorer/domain/repos/tracking_repo.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:rxdart/rxdart.dart';

import 'sensor_feed.dart';

@LazySingleton(as: TrackingRepo)
class TrackingRepoImpl implements TrackingRepo {
  final LocationSource locationSource;
  final MotionSource motionSource;
  double _northCorrectionRadians = 0;
  late final _positions = SensorFeed<DomainResponse<PositionEntity>>(
    connect: () => _responses(
      connect: () => locationSource.watchPosition().map((position) {
        _northCorrectionRadians = position.northCorrectionRadians;
        return position;
      }),
      mapError: _locationError,
    ),
  );
  late final _headings = SensorFeed<DomainResponse<double>>(
    connect: () => _responses(
      connect: () => motionSource.watchHeading().map(
        (heading) => (heading + _northCorrectionRadians) % (2 * math.pi),
      ),
      mapError: ({required Object error}) => const HeadingUnavailable(),
    ),
  );

  TrackingRepoImpl({required this.locationSource, required this.motionSource});

  @override
  Stream<DomainResponse<PositionEntity>> watchPosition() => _positions.stream;
  @override
  Stream<DomainResponse<double>> watchHeading() => _headings.stream;

  @disposeMethod
  @override
  Future<void> dispose() async {
    await Future.wait([_positions.dispose(), _headings.dispose()]);
  }

  DomainError _locationError({required Object error}) => switch (error) {
    LocationPermissionException(:final permanently) => LocationAccessDenied(
      permanently: permanently,
    ),
    LocationDisabledException() => const LocationDisabled(),
    _ => const UnknownError(),
  };

  Stream<DomainResponse<T>> _responses<T>({
    required Stream<T> Function() connect,
    required DomainError Function({required Object error}) mapError,
  }) => Rx.defer(connect).transform(
    StreamTransformer<T, DomainResponse<T>>.fromHandlers(
      handleData: (value, sink) => sink.add(Success(value)),
      handleError: (Object error, StackTrace stackTrace, sink) {
        Fimber.e('Tracking source failed', ex: error, stacktrace: stackTrace);
        sink.add(Failure(error: mapError(error: error)));
      },
    ),
  );
}
