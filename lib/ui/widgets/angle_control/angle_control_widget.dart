import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/widgets/brass_controls/brass_slider_thumb.dart';

class AngleControlWidget extends StatelessWidget {
  final double degrees;
  final ValueChanged<double> onChanged;
  const AngleControlWidget({
    super.key,
    required this.degrees,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 5,
        activeTrackColor: AppColors.brassDark,
        inactiveTrackColor: AppColors.brassMid.withValues(alpha: .5),
        overlayColor: AppColors.brassMid.withValues(alpha: .16),
        thumbShape: const BrassSliderThumb(),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        trackShape: const RoundedRectSliderTrackShape(),
        valueIndicatorColor: AppColors.brassDark,
        showValueIndicator: ShowValueIndicator.never,
      ),
      child: Slider(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        value: degrees,
        min: 5,
        max: 90,
        divisions: 85,
        semanticFormatterCallback: (value) =>
            'Beam angle ${value.round()} degrees',
        onChanged: onChanged,
      ),
    );
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          ExcludeSemantics(
            child: SvgPicture.asset(
              'assets/images/angle_aperture.svg',
              width: 20,
              height: 20,
              colorFilter: const ColorFilter.mode(
                AppColors.instrumentInk,
                BlendMode.srcIn,
              ),
            ),
          ),
          Expanded(child: slider),
        ],
      ),
    );
  }
}
