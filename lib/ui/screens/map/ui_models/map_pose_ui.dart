import 'package:equatable/equatable.dart';

import 'position_ui.dart';

class MapPoseUI extends Equatable {
  final PositionUI? position;
  final double? heading;

  const MapPoseUI({required this.position, required this.heading});

  MapPoseUI copyWith({
    PositionUI? position,
    double? heading,
    bool clearPosition = false,
    bool clearHeading = false,
  }) => MapPoseUI(
    position: clearPosition ? null : position ?? this.position,
    heading: clearHeading ? null : heading ?? this.heading,
  );

  @override
  List<Object?> get props => [position, heading];
}
