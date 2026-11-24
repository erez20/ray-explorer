import 'package:equatable/equatable.dart';

sealed class DomainError extends Equatable {
  const DomainError();
  @override
  List<Object?> get props => [];
}

class LocationAccessDenied extends DomainError {
  final bool permanently;
  const LocationAccessDenied({required this.permanently});
  @override
  List<Object?> get props => [permanently];
}

class LocationDisabled extends DomainError {
  const LocationDisabled();
}

class LocationAccessUnavailable extends DomainError {
  const LocationAccessUnavailable();
}

class HeadingUnavailable extends DomainError {
  const HeadingUnavailable();
}

class UnknownError extends DomainError {
  const UnknownError();
}
