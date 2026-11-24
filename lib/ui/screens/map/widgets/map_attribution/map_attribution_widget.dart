import 'package:fimber/fimber.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class MapAttributionWidget extends StatelessWidget {
  const MapAttributionWidget({super.key});

  Future<void> _openCredits({required BuildContext context}) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse('https://www.openstreetmap.org/copyright'),
      );
    } catch (error, stackTrace) {
      Fimber.e(
        'Could not open map attribution',
        ex: error,
        stacktrace: stackTrace,
      );
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the credits page.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => _openCredits(context: context),
      child: const Text('© OpenStreetMap contributors'),
    );
  }
}
