import 'package:fimber/fimber.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/widgets/location_access_notice/location_access_notice_widget.dart';

import 'app_permissions_cubit.dart';
import 'app_permissions_state.dart';

class AppPermissionsBoundary extends StatelessWidget {
  final Widget child;
  final bool requiresLocation;
  final Future<bool> Function() onOpenAppSettings;
  final Future<bool> Function() onOpenLocationSettings;

  const AppPermissionsBoundary({
    super.key,
    required this.child,
    required this.requiresLocation,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
  });

  Future<void> _openSettings({
    required BuildContext context,
    required bool systemLocationSettings,
  }) async {
    final cubit = context.read<AppPermissionsCubit>();
    if (cubit.state.openingSettings) return;
    cubit.settingsOpening();
    var opened = false;
    try {
      opened = await (systemLocationSettings
          ? onOpenLocationSettings()
          : onOpenAppSettings());
    } catch (error, stackTrace) {
      Fimber.e(
        'Could not open permission settings',
        ex: error,
        stacktrace: stackTrace,
      );
    }
    if (context.mounted) cubit.settingsOpened(opened: opened);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<AppPermissionsCubit, AppPermissionsState>(
    builder: (context, state) {
      final locationServicesDisabled =
          state.status == AppLocationAccessStatus.servicesDisabled;
      final iOS = Theme.of(context).platform == TargetPlatform.iOS;
      final systemLocationSettings = locationServicesDisabled && !iOS;
      final message = locationServicesDisabled && iOS
          ? 'Turn on Location Services in iPhone Settings under Privacy (or Privacy & Security) → Location Services.'
          : state.message;
      final visible = requiresLocation && state.foreground && message != null;
      return Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (visible)
            Positioned(
              top: 0,
              left: 8,
              right: 8,
              child: SafeArea(
                bottom: false,
                child: LocationAccessNoticeWidget(
                  message: message,
                  busy: state.requesting || state.openingSettings,
                  settingsFailed: state.settingsFailed,
                  locationServicesDisabled: locationServicesDisabled,
                  settingsLabel: systemLocationSettings
                      ? 'Location Settings'
                      : 'Open App Settings',
                  onAllowLocation: state.canRequest
                      ? context.read<AppPermissionsCubit>().requestLocation
                      : null,
                  onOpenSettings: () => _openSettings(
                    context: context,
                    systemLocationSettings: systemLocationSettings,
                  ),
                  onRetry: state.status == AppLocationAccessStatus.unavailable
                      ? context.read<AppPermissionsCubit>().retry
                      : null,
                ),
              ),
            ),
        ],
      );
    },
  );
}
