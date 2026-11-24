import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/data/repos/sky_repo_impl.dart';
import 'package:ray_explorer/data/sources/local/astronomy/sky_source.dart';
import 'package:ray_explorer/domain/entities/sky_entity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart';

void main() {
  final useCase = CalculateSkyUseCase(repo: SkyRepoImpl(source: SkySource()));

  test(
    'Sky bearings convert south-origin astronomy angles to true north',
    () async {
      // SunCalc reference fixture: 2013-03-05, latitude 50.5, longitude 30.5.
      final result = await useCase.exec(
        CalculateSkyUseCaseParams(
          latitude: 50.5,
          longitude: 30.5,
          time: DateTime.utc(2013, 3, 5),
        ),
      );
      expect(result, isA<Success<SkyEntity>>());
      final sky = result.data!;
      expect(sky.sun.azimuthRadians, closeTo(0.64127506, 0.001));
      expect(sky.sun.altitudeRadians, closeTo(-0.70004, 0.001));
      expect(sky.moon.azimuthRadians, closeTo(2.1631927, 0.001));
      expect(sky.moon.altitudeRadians, closeTo(0.01455, 0.002));
      expect(sky.sun.aboveHorizon, isFalse);
      expect(sky.moon.aboveHorizon, isTrue);
    },
  );

  for (final latitude in [double.nan, double.infinity, 91.0]) {
    test(
      'Invalid latitude $latitude returns failure instead of a sky direction',
      () async {
        final result = await useCase.exec(
          CalculateSkyUseCaseParams(
            latitude: latitude,
            longitude: 0,
            time: DateTime.utc(2026),
          ),
        );
        expect(result, isA<Failure<SkyEntity>>());
      },
    );
  }

  test(
    'Polar and antimeridian positions remain finite and normalized',
    () async {
      for (final latitude in [-90.0, 90.0]) {
        for (final longitude in [-180.0, 180.0]) {
          final result = await useCase.exec(
            CalculateSkyUseCaseParams(
              latitude: latitude,
              longitude: longitude,
              time: DateTime.utc(2026, 6, 21),
            ),
          );
          for (final body in [result.data!.sun, result.data!.moon]) {
            expect(body.azimuthRadians, inInclusiveRange(0, 2 * math.pi));
            expect(body.altitudeRadians.isFinite, isTrue);
          }
        }
      }
    },
  );
}
