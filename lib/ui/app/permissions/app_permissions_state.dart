import 'package:equatable/equatable.dart';

import 'location_settings_effect.dart';

enum AppLocationAccessStatus {
  checking,
  granted,
  denied,
  permanentlyDenied,
  servicesDisabled,
  unavailable,
}

class AppPermissionsState extends Equatable {
  final AppLocationAccessStatus status;
  final bool foreground;
  final bool requesting;
  final bool approximate;
  final bool openingSettings;
  final bool settingsFailed;
  final LocationSettingsEffect? effect;

  const AppPermissionsState({
    required this.status,
    this.foreground = false,
    this.requesting = false,
    this.approximate = false,
    this.openingSettings = false,
    this.settingsFailed = false,
    this.effect,
  });

  factory AppPermissionsState.init() =>
      const AppPermissionsState(status: AppLocationAccessStatus.checking);

  String? get message => switch (status) {
    AppLocationAccessStatus.permanentlyDenied when settingsFailed =>
      'Enable location access in app settings.',
    AppLocationAccessStatus.servicesDisabled =>
      'Turn on Location Services to show your position.',
    AppLocationAccessStatus.unavailable =>
      'Could not check location access. Please retry.',
    _ => null,
  };

  AppPermissionsState copyWith({
    AppLocationAccessStatus? status,
    bool? foreground,
    bool? requesting,
    bool? approximate,
    bool? openingSettings,
    bool? settingsFailed,
    LocationSettingsEffect? effect,
    bool clearEffect = false,
  }) => AppPermissionsState(
    status: status ?? this.status,
    foreground: foreground ?? this.foreground,
    requesting: requesting ?? this.requesting,
    approximate: approximate ?? this.approximate,
    openingSettings: openingSettings ?? this.openingSettings,
    settingsFailed: settingsFailed ?? this.settingsFailed,
    effect: clearEffect ? null : effect ?? this.effect,
  );

  @override
  List<Object?> get props => [
    status,
    foreground,
    requesting,
    approximate,
    openingSettings,
    settingsFailed,
    effect,
  ];
}
