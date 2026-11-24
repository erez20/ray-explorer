import 'package:equatable/equatable.dart';

class CelestialPositionEntity extends Equatable {
  final double azimuthRadians;
  final double altitudeRadians;
  const CelestialPositionEntity({
    required this.azimuthRadians,
    required this.altitudeRadians,
  });
  bool get aboveHorizon => altitudeRadians >= 0;
  @override
  List<Object?> get props => [azimuthRadians, altitudeRadians];
}

class SkyEntity extends Equatable {
  final CelestialPositionEntity sun;
  final CelestialPositionEntity moon;
  const SkyEntity({required this.sun, required this.moon});
  @override
  List<Object?> get props => [sun, moon];
}
