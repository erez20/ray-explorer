import 'dart:async';

import 'package:fimber/fimber.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ray_explorer/ui/app/permissions/dialogs/location_settings_dialog/location_settings_dialog.dart';
import 'package:ray_explorer/ui/widgets/location_access_notice/location_access_notice_widget.dart';

import 'app_permissions_cubit.dart';
import 'app_permissions_state.dart';

class AppPermissionsBoundary extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  final bool requiresLocation;
  final Future<bool> Function() onOpenAppSettings;
  final Future<bool> Function() onOpenLocationSettings;

  const AppPermissionsBoundary({
    super.key,
    required this.child,
    required this.navigatorKey,
    required this.requiresLocation,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
  });

  @override
  State<AppPermissionsBoundary> createState() => _AppPermissionsBoundaryState();
}

class _AppPermissionsBoundaryState extends State<AppPermissionsBoundary> {
  int _automaticRequests = 0;
  bool _handledInitialAccess = false;

  bool get _isAndroid => Theme.of(context).platform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _handlePermissionFlow(),
    );
  }

  @override
  void didUpdateWidget(covariant AppPermissionsBoundary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requiresLocation && !oldWidget.requiresLocation) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _handlePermissionFlow(),
      );
    }
  }

  void _handlePermissionFlow() {
    if (!mounted || !widget.requiresLocation) return;
    final cubit = context.read<AppPermissionsCubit>();
    final state = cubit.state;
    if (!state.foreground || state.status == AppLocationAccessStatus.checking) {
      return;
    }

    if (state.effect case final effect?) {
      if (state.status == AppLocationAccessStatus.permanentlyDenied) {
        final navigatorContext =
            widget.navigatorKey.currentState?.overlay?.context;
        if (navigatorContext == null) return;
        final result = LocationSettingsDialog.show(context: navigatorContext);
        cubit.acknowledgeEffect(effectId: effect.id);
        unawaited(_handleSettingsDecision(result: result));
      } else {
        cubit.acknowledgeEffect(effectId: effect.id);
      }
      return;
    }

    if (_handledInitialAccess || state.requesting) return;
    switch (state.status) {
      case AppLocationAccessStatus.denied:
        // Some Android versions keep denials requestable. Limit automatic prompts.
        final maxAutomaticRequests = _isAndroid ? 2 : 1;
        _handledInitialAccess = ++_automaticRequests >= maxAutomaticRequests;
        unawaited(cubit.requestLocation());
      case AppLocationAccessStatus.permanentlyDenied:
        _handledInitialAccess = true;
        unawaited(cubit.requestLocation());
      case AppLocationAccessStatus.granted:
        _handledInitialAccess = true;
      case AppLocationAccessStatus.checking ||
          AppLocationAccessStatus.servicesDisabled ||
          AppLocationAccessStatus.unavailable:
        break;
    }
  }

  Future<void> _handleSettingsDecision({required Future<bool?> result}) async {
    if (await result == true && mounted) {
      await _openSettings(systemLocationSettings: false);
    }
  }

  Future<void> _openSettings({required bool systemLocationSettings}) async {
    final cubit = context.read<AppPermissionsCubit>();
    if (cubit.state.openingSettings) return;
    cubit.settingsOpening();
    var opened = false;
    try {
      opened = await (systemLocationSettings
          ? widget.onOpenLocationSettings()
          : widget.onOpenAppSettings());
    } catch (error, stackTrace) {
      Fimber.e(
        'Could not open permission settings',
        ex: error,
        stacktrace: stackTrace,
      );
    }
    if (mounted) cubit.settingsOpened(opened: opened);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AppPermissionsCubit, AppPermissionsState>(
    listener: (_, _) => _handlePermissionFlow(),
    builder: (context, state) {
      final locationServicesDisabled =
          state.status == AppLocationAccessStatus.servicesDisabled;
      final iOS = Theme.of(context).platform == TargetPlatform.iOS;
      final systemLocationSettings = locationServicesDisabled && !iOS;
      final canRequestLocation =
          _isAndroid &&
          _handledInitialAccess &&
          state.status == AppLocationAccessStatus.denied &&
          !state.requesting;
      final message = locationServicesDisabled && iOS
          ? 'Turn on Location Services in iPhone Settings under Privacy (or Privacy & Security) → Location Services.'
          : canRequestLocation
          ? 'Allow location access to show your position and direction.'
          : state.message;
      final visible =
          widget.requiresLocation && state.foreground && message != null;
      final canOpenSettings =
          locationServicesDisabled ||
          state.status == AppLocationAccessStatus.permanentlyDenied;
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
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
                  onRequestLocation: canRequestLocation
                      ? context.read<AppPermissionsCubit>().requestLocation
                      : null,
                  onOpenSettings: canOpenSettings
                      ? () => _openSettings(
                          systemLocationSettings: systemLocationSettings,
                        )
                      : null,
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
