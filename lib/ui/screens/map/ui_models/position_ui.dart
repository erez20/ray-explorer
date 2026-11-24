import 'package:equatable/equatable.dart';
import 'package:ray_explorer/domain/entities/position_entity.dart';

class PositionUI extends Equatable {
  final double latitude;
  final double longitude;
  final double accuracy;
  const PositionUI({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });
  factory PositionUI.fromEntity(PositionEntity entity) => PositionUI(
    latitude: entity.latitude,
    longitude: entity.longitude,
    accuracy: entity.accuracy,
  );
  PositionUI copyWith({
    double? latitude,
    double? longitude,
    double? accuracy,
  }) => PositionUI(
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    accuracy: accuracy ?? this.accuracy,
  );
  @override
  List<Object?> get props => [latitude, longitude, accuracy];
}
