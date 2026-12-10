import 'package:flutter/material.dart';

class LocationSettingsDialog extends StatelessWidget {
  const LocationSettingsDialog({super.key});

  static Future<bool?> show({required BuildContext context}) =>
      showDialog<bool>(
        context: context,
        builder: (_) => const LocationSettingsDialog(),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Location access'),
    content: Text(
      Theme.of(context).platform == TargetPlatform.android
          ? 'Location access lets Ray Explorer show your position and direction. '
                'In Settings, tap Permissions → Location, then choose Allow only while using the app.'
          : 'Allow location access in Settings to show your position and direction.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(true),
        child: const Text('Go to Settings'),
      ),
    ],
  );
}
