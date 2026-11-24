import 'dart:async';

import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/repos/location_access_repo.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:rxdart/rxdart.dart';

/// Permission state owns the native stream's lifetime, independent of any screen.
Stream<DomainResponse<T>> withLocationAccess<T>({
  required LocationAccessRepo accessRepo,
  required Stream<DomainResponse<T>> Function() connect,
}) => accessRepo.watchAccess().switchMap((response) {
  switch (response) {
    case Success(:final data) when data.canTrack:
      return connect().doOnData((event) {
        if (event case Failure(:final error)) {
          final loss = switch (error) {
            LocationAccessDenied(permanently: true) =>
              LocationAccessLoss.permanentlyDenied,
            LocationAccessDenied() => LocationAccessLoss.denied,
            LocationDisabled() => LocationAccessLoss.servicesDisabled,
            _ => null,
          };
          if (loss != null) unawaited(accessRepo.reportAccessLoss(loss: loss));
        }
      });
    case Success(:final data):
      final DomainError error = !data.servicesEnabled
          ? const LocationDisabled()
          : LocationAccessDenied(
              permanently:
                  data.authorization == LocationAuthorization.permanentlyDenied,
            );
      return Stream.value(Failure<T>(error: error));
    case Failure():
      return Stream.value(Failure<T>(error: const LocationAccessUnavailable()));
    case Loading():
      return Stream.value(Loading<T>());
  }
});
