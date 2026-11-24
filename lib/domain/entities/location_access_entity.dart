import 'package:equatable/equatable.dart';

enum LocationAuthorization { granted, denied, permanentlyDenied }

enum LocationAccessLoss { denied, permanentlyDenied, servicesDisabled }

class LocationAccessEntity extends Equatable {
  final LocationAuthorization authorization;
  final bool servicesEnabled;
  final bool precise;

  const LocationAccessEntity({
    required this.authorization,
    required this.servicesEnabled,
    required this.precise,
  });

  bool get canTrack =>
      authorization == LocationAuthorization.granted && servicesEnabled;

  LocationAccessEntity copyWith({
    LocationAuthorization? authorization,
    bool? servicesEnabled,
    bool? precise,
  }) => LocationAccessEntity(
    authorization: authorization ?? this.authorization,
    servicesEnabled: servicesEnabled ?? this.servicesEnabled,
    precise: precise ?? this.precise,
  );

  @override
  List<Object?> get props => [authorization, servicesEnabled, precise];
}
