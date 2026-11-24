import 'package:flutter/material.dart';

class LocationAccessNoticeWidget extends StatelessWidget {
  final String message;
  final bool busy;
  final bool settingsFailed;
  final bool locationServicesDisabled;
  final String settingsLabel;
  final VoidCallback? onAllowLocation;
  final VoidCallback onOpenSettings;
  final VoidCallback? onRetry;

  const LocationAccessNoticeWidget({
    super.key,
    required this.message,
    required this.busy,
    required this.settingsFailed,
    required this.locationServicesDisabled,
    required this.settingsLabel,
    required this.onOpenSettings,
    this.onAllowLocation,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, semanticsLabel: message),
          if (settingsFailed)
            Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                locationServicesDisabled
                    ? 'Could not open Settings. Open your phone’s Settings and turn on Location Services.'
                    : 'Could not open Settings. Open your phone’s Settings and select RayExplorer.',
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              if (onAllowLocation != null)
                TextButton(
                  onPressed: busy ? null : onAllowLocation,
                  child: const Text('Allow location'),
                ),
              TextButton(
                onPressed: busy ? null : onOpenSettings,
                child: Text(settingsLabel),
              ),
              if (onRetry != null)
                TextButton(
                  onPressed: busy ? null : onRetry,
                  child: const Text('Retry'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
