import 'package:equatable/equatable.dart';
import 'package:ray_explorer/ui/ui_models/sky_ui.dart';

class CalibrateState extends Equatable {
  final double? heading;
  final SkyUI? sky;

  const CalibrateState({this.heading, this.sky});

  factory CalibrateState.init() => const CalibrateState();

  CalibrateState copyWith({
    double? heading,
    SkyUI? sky,
    bool clearHeading = false,
    bool clearSky = false,
  }) => CalibrateState(
    heading: clearHeading ? null : heading ?? this.heading,
    sky: clearSky ? null : sky ?? this.sky,
  );

  @override
  List<Object?> get props => [heading, sky];
}
