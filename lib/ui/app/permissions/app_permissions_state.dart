import 'package:equatable/equatable.dart';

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

  const AppPermissionsState({
    required this.status,
    this.foreground = false,
    this.requesting = false,
    this.approximate = false,
    this.openingSettings = false,
    this.settingsFailed = false,
  });

  factory AppPermissionsState.init() =>
      const AppPermissionsState(status: AppLocationAccessStatus.checking);

  String? get message => switch (status) {
    AppLocationAccessStatus.checking || AppLocationAccessStatus.granted => null,
    AppLocationAccessStatus.denied =>
      'Allow location access to show your position and direction.',
    AppLocationAccessStatus.permanentlyDenied =>
      'Enable location access in app settings.',
    AppLocationAccessStatus.servicesDisabled =>
      'Turn on Location Services to show your position.',
    AppLocationAccessStatus.unavailable =>
      'Could not check location access. Please retry.',
  };

  bool get canRequest => status == AppLocationAccessStatus.denied;

  AppPermissionsState copyWith({
    AppLocationAccessStatus? status,
    bool? foreground,
    bool? requesting,
    bool? approximate,
    bool? openingSettings,
    bool? settingsFailed,
  }) => AppPermissionsState(
    status: status ?? this.status,
    foreground: foreground ?? this.foreground,
    requesting: requesting ?? this.requesting,
    approximate: approximate ?? this.approximate,
    openingSettings: openingSettings ?? this.openingSettings,
    settingsFailed: settingsFailed ?? this.settingsFailed,
  );

  @override
  List<Object?> get props => [
    status,
    foreground,
    requesting,
    approximate,
    openingSettings,
    settingsFailed,
  ];
}
