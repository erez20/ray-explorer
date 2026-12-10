import 'package:equatable/equatable.dart';

class LocationSettingsEffect extends Equatable {
  final int id;

  const LocationSettingsEffect({required this.id});

  @override
  List<Object> get props => [id];
}
