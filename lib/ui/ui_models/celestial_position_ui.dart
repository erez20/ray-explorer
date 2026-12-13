import 'package:equatable/equatable.dart';
import 'package:ray_explorer/domain/entities/sky_entity.dart';

class CelestialPositionUI extends Equatable {
  final double azimuthRadians;
  final double altitudeRadians;
  const CelestialPositionUI({
    required this.azimuthRadians,
    required this.altitudeRadians,
  });
  factory CelestialPositionUI.fromEntity(CelestialPositionEntity entity) =>
      CelestialPositionUI(
        azimuthRadians: entity.azimuthRadians,
        altitudeRadians: entity.altitudeRadians,
      );
  bool get aboveHorizon => altitudeRadians >= 0;
  CelestialPositionUI copyWith({
    double? azimuthRadians,
    double? altitudeRadians,
  }) => CelestialPositionUI(
    azimuthRadians: azimuthRadians ?? this.azimuthRadians,
    altitudeRadians: altitudeRadians ?? this.altitudeRadians,
  );
  @override
  List<Object?> get props => [azimuthRadians, altitudeRadians];
}
