import 'package:equatable/equatable.dart';

class PositionEntity extends Equatable {
  final double latitude;
  final double longitude;
  final double accuracy;
  final double northCorrectionRadians;
  const PositionEntity({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.northCorrectionRadians = 0,
  });
  @override
  List<Object?> get props => [
    latitude,
    longitude,
    accuracy,
    northCorrectionRadians,
  ];
}
