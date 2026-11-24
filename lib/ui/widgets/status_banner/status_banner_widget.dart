import 'package:flutter/material.dart';

class StatusBannerWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onSettings;
  final VoidCallback? onRetry;
  const StatusBannerWidget({
    super.key,
    required this.message,
    this.onSettings,
    this.onRetry,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(child: Text(message)),
          if (onSettings != null)
            TextButton(onPressed: onSettings, child: const Text('Settings')),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}
