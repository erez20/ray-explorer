import 'package:equatable/equatable.dart';

class AppCalibrationState extends Equatable {
  final bool required;

  const AppCalibrationState({required this.required});

  factory AppCalibrationState.init() =>
      const AppCalibrationState(required: true);

  AppCalibrationState copyWith({bool? required}) =>
      AppCalibrationState(required: required ?? this.required);

  @override
  List<Object> get props => [required];
}
