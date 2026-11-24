import 'package:equatable/equatable.dart';
import 'package:ray_explorer/domain/entities/sky_entity.dart';

import 'celestial_position_ui.dart';

class SkyUI extends Equatable {
  final CelestialPositionUI sun;
  final CelestialPositionUI moon;
  const SkyUI({required this.sun, required this.moon});
  factory SkyUI.fromEntity(SkyEntity entity) {
    final sun = CelestialPositionUI.fromEntity(entity.sun);
    final moon = CelestialPositionUI.fromEntity(entity.moon);
    return SkyUI(sun: sun, moon: moon);
  }
  SkyUI copyWith({CelestialPositionUI? sun, CelestialPositionUI? moon}) =>
      SkyUI(sun: sun ?? this.sun, moon: moon ?? this.moon);
  @override
  List<Object?> get props => [sun, moon];
}
