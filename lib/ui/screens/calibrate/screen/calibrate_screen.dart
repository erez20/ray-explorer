import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';
import 'package:ray_explorer/ui/theme/app_colors.dart';
import 'package:ray_explorer/ui/theme/app_fonts.dart';
import 'package:ray_explorer/ui/widgets/compass/compass_widget.dart';
import 'package:ray_explorer/ui/widgets/sky_dial/sky_widget.dart';

import 'calibrate_cubit.dart';
import 'calibrate_state.dart';

class CalibrateScreen extends StatelessWidget {
  final VoidCallback onConfirmed;

  const CalibrateScreen({super.key, required this.onConfirmed});

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: _Const.contentWidth,
                ),
                child: const _CalibrationGuide(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _Const.contentWidth),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brassDark,
                  foregroundColor: AppColors.brassLight,
                  minimumSize: const Size.fromHeight(48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onPressed: onConfirmed,
                child: const Text(
                  'Calibration done',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CalibrationGuide extends StatelessWidget {
  const _CalibrationGuide();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.dialPaper,
      border: Border.all(color: AppColors.instrumentOutline),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: AppColors.instrumentInk,
          fontSize: 15,
          height: 1.4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Calibrate compass', style: _Const.titleStyle),
            const SizedBox(height: 8),
            const Text(
              'Ray Explorer uses your phone’s compass to point the map beam and place the Sun and Moon relative to the direction you face.',
            ),
            const SizedBox(height: 12),
            Center(
              child: Lottie.asset(
                _Const.animation,
                height: 164,
                fit: BoxFit.contain,
                animate: !MediaQuery.disableAnimationsOf(context),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Hold your phone in front of you. Move it slowly in a sideways figure eight a few times, gently turning your wrist as shown.',
            ),
            const SizedBox(height: 20),
            const Text('Check your readings', style: _Const.sectionStyle),
            const _LiveInstruments(),
            const Text('Compass', style: _Const.labelStyle),
            const Text(
              'Hold the phone flat and check that N points toward a known north direction.',
            ),
            const SizedBox(height: 10),
            const Text('Sun & Moon', style: _Const.labelStyle),
            const Text(
              'The symbols should line up with the Sun and Moon when they’re visible. A dashed line marks a body below the horizon.',
            ),
            const SizedBox(height: 10),
            const Text(
              'If either reading points the wrong way, repeat the figure eight and check again.',
            ),
          ],
        ),
      ),
    ),
  );
}

class _LiveInstruments extends StatelessWidget {
  const _LiveInstruments();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CalibrateCubit, CalibrateState>(
        builder: (context, state) => SizedBox(
          height: 158,
          child: Row(
            children: [
              Expanded(child: CompassWidget(headingRadians: state.heading)),
              const SizedBox(width: 12),
              Expanded(
                child: SkyWidget(
                  headingRadians: state.heading,
                  sunAzimuthRadians: state.sky?.sun.azimuthRadians,
                  sunAltitudeRadians: state.sky?.sun.altitudeRadians,
                  moonAzimuthRadians: state.sky?.moon.azimuthRadians,
                  moonAltitudeRadians: state.sky?.moon.altitudeRadians,
                ),
              ),
            ],
          ),
        ),
      );
}

abstract final class _Const {
  static const animation = 'assets/animations/compass_calibration.json';
  static const contentWidth = 560.0;
  static const titleStyle = TextStyle(
    fontFamily: AppFonts.nauticalFamily,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.1,
  );
  static const sectionStyle = TextStyle(
    fontFamily: AppFonts.nauticalFamily,
    fontSize: 25,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
  static const labelStyle = TextStyle(fontWeight: FontWeight.w700);
}
