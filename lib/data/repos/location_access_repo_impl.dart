import 'package:fimber/fimber.dart';
import 'package:injectable/injectable.dart';
import 'package:ray_explorer/data/sources/device/location/permission_source.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/repos/location_access_repo.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:rxdart/rxdart.dart';

@LazySingleton(as: LocationAccessRepo)
class LocationAccessRepoImpl implements LocationAccessRepo {
  final PermissionSource source;
  final _access = BehaviorSubject<DomainResponse<LocationAccessEntity>>.seeded(
    const Loading(),
  );
  Future<DomainResponse<LocationAccessEntity>>? _pending;
  Future<DomainResponse<LocationAccessEntity>>? _pendingRequest;
  bool _knownPermanentlyDenied = false;
  bool _disposed = false;
  int _generation = 0;
  int _pendingGeneration = 0;

  LocationAccessRepoImpl({required this.source});

  @override
  Stream<DomainResponse<LocationAccessEntity>> watchAccess() => _access.stream;

  @override
  Future<DomainResponse<void>> reportAccessLoss({
    required LocationAccessLoss loss,
  }) async {
    if (_disposed) return const Failure(error: UnknownError());
    // Native tracking failure is newer evidence than an in-flight access check.
    ++_generation;
    if (loss == LocationAccessLoss.permanentlyDenied) {
      _knownPermanentlyDenied = true;
    }
    final previous = _access.value.data;
    final access = LocationAccessEntity(
      authorization: switch (loss) {
        LocationAccessLoss.denied =>
          _knownPermanentlyDenied
              ? LocationAuthorization.permanentlyDenied
              : LocationAuthorization.denied,
        LocationAccessLoss.permanentlyDenied =>
          LocationAuthorization.permanentlyDenied,
        LocationAccessLoss.servicesDisabled =>
          previous?.authorization ?? LocationAuthorization.denied,
      },
      servicesEnabled:
          loss != LocationAccessLoss.servicesDisabled &&
          (previous?.servicesEnabled ?? true),
      precise: previous?.precise ?? false,
    );
    _access.add(Success(access));
    return const Success(null);
  }

  @override
  Future<DomainResponse<LocationAccessEntity>> checkAccess() {
    final pending = _pending;
    if (pending != null && _pendingGeneration == _generation) {
      return pending;
    }
    return _start(request: false, after: pending);
  }

  @override
  Future<DomainResponse<void>> invalidateAccess() async {
    if (_disposed) return const Failure(error: UnknownError());
    // Preserve the native prompt itself, but require fresh evidence on return.
    ++_generation;
    _access.add(const Loading());
    return const Success(null);
  }

  @override
  Future<DomainResponse<LocationAccessEntity>> requestAccess() {
    if (_disposed) return Future.value(const Failure(error: UnknownError()));
    if (_pendingRequest case final pending?) return pending;
    return _start(request: true, after: _pending);
  }

  Future<DomainResponse<LocationAccessEntity>> _start({
    required bool request,
    Future<DomainResponse<LocationAccessEntity>>? after,
  }) {
    if (_disposed) {
      return Future.value(const Failure(error: UnknownError()));
    }
    final generation = ++_generation;
    _pendingGeneration = generation;
    _access.add(Loading(data: _access.value.data));
    late final Future<DomainResponse<LocationAccessEntity>> operation;
    operation =
        () async {
          DomainResponse<LocationAccessEntity> response;
          try {
            if (after != null) await after;
            if (_disposed) {
              return const Failure<LocationAccessEntity>(error: UnknownError());
            }
            final nativeAccess = await (request
                ? source.requestAccess()
                : source.checkAccess());
            if (nativeAccess.authorization ==
                LocationAuthorization.permanentlyDenied) {
              _knownPermanentlyDenied = true;
            }
            // Android's passive check cannot distinguish a known permanent
            // denial from a requestable denial. A confirmed grant clears it.
            final access =
                !request &&
                    _knownPermanentlyDenied &&
                    nativeAccess.authorization == LocationAuthorization.denied
                ? nativeAccess.copyWith(
                    authorization: LocationAuthorization.permanentlyDenied,
                  )
                : nativeAccess;
            response = Success(access);
          } catch (error, stackTrace) {
            Fimber.e(
              'Could not read location access',
              ex: error,
              stacktrace: stackTrace,
            );
            response = const Failure(error: UnknownError());
          }
          if (!_disposed && generation == _generation) {
            if (response case Success(
              :final data,
            ) when data.authorization == LocationAuthorization.granted) {
              _knownPermanentlyDenied = false;
            }
            _access.add(response);
          }
          return response;
        }().whenComplete(() {
          if (identical(_pending, operation)) {
            _pending = null;
          }
          if (identical(_pendingRequest, operation)) _pendingRequest = null;
        });
    _pending = operation;
    if (request) _pendingRequest = operation;
    return operation;
  }

  @disposeMethod
  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    ++_generation;
    await _access.close();
  }
}
