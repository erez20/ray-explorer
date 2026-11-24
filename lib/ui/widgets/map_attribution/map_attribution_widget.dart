import 'package:fimber/fimber.dart';
import 'package:flutter/material.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/theme/app_fonts.dart';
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
      style: TextButton.styleFrom(
        foregroundColor: AppColors.attributionText,
        backgroundColor: Colors.transparent,
        minimumSize: const Size(44, 44),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: AppFonts.attribution,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      ),
      onPressed: () => _openCredits(context: context),
      child: SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.bottomLeft,
          widthFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.attributionBackground,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                '© OpenStreetMap',
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
