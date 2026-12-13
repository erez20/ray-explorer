import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/data/repos/lifecycle_repo_impl.dart';
import 'package:ray_explorer/data/repos/location_access_repo_impl.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';
import 'package:ray_explorer/data/repos/tracking_repo_impl.dart';
import 'package:ray_explorer/data/sources/device/location/location_source.dart';
import 'package:ray_explorer/domain/entities/position_entity.dart';
import 'package:ray_explorer/domain/responses/domain_error.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_heading_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_position_use_case.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';

import 'support/tracking_sources.dart';
import 'support/permission_source.dart';
import 'package:ray_explorer/data/repos/sky_repo_impl.dart';
import 'package:ray_explorer/data/sources/local/astronomy/sky_source.dart';
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart';
import 'package:ray_explorer/domain/entities/sky_entity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestLocationSource location;
  late TestMotionSource motion;
  late TrackingRepoImpl repo;
  late LifecycleRepoImpl lifecycle;
  late TestLifecycleSource activity;
  late MapCubit cubit;
  late LocationAccessRepoImpl access;
  late DateTime time;
  late _RecordingSkySource skySource;
  const fix = PositionEntity(latitude: 32.112, longitude: 34.796, accuracy: 5);

  setUp(() async {
    access = LocationAccessRepoImpl(source: TestPermissionSource());
    await access.checkAccess();
    location = TestLocationSource();
    motion = TestMotionSource();
    repo = TrackingRepoImpl(locationSource: location, motionSource: motion);
    activity = TestLifecycleSource();
    lifecycle = LifecycleRepoImpl(source: activity);
    time = DateTime.utc(2026, 6, 21, 9);
    skySource = _RecordingSkySource();
    cubit = MapCubit(
      now: () => time,
      calculateSky: CalculateSkyUseCase(repo: SkyRepoImpl(source: skySource)),
      watchAppActivity: WatchAppActivityUseCase(repo: lifecycle),
      watchLocationAccess: WatchLocationAccessUseCase(repo: access),
      watchPosition: WatchPositionUseCase(repo: repo, accessRepo: access),
      watchHeading: WatchHeadingUseCase(repo: repo, accessRepo: access),
    );
  });
  tearDown(() async {
    await cubit.close();
    await repo.dispose();
    await lifecycle.dispose();
    await access.dispose();
    await location.events.close();
    await motion.events.close();
  });

  test('Cubit lifecycle state gates tracking', () async {
    activity.events.add(AppActivity.background);
    await cubit.init();
    await pumpEventQueue();
    expect(cubit.state.isForeground, isFalse);
    expect(location.starts, 0);
    activity.events.add(AppActivity.foreground);
    await pumpEventQueue();
    expect(cubit.state.isForeground, isTrue);
    expect(location.starts, 1);
    activity.events.add(AppActivity.background);
    await pumpEventQueue();
    expect(cubit.state.isForeground, isFalse);
    expect(location.stops, 1);
    expect(cubit.state.shouldTrack, isFalse);
  });

  test(
    'Sky calculation uses the injected clock and refreshes after resuming',
    () async {
      await cubit.init();
      await pumpEventQueue();
      location.events.add(fix);
      await pumpEventQueue();
      expect(skySource.times, [time]);
      final firstSky = cubit.state.sky;
      activity.events.add(AppActivity.background);
      await pumpEventQueue();
      time = time.add(const Duration(hours: 6));
      expect(cubit.state.sky, firstSky);
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      expect(location.starts, 2);
      location.events.add(fix);
      await pumpEventQueue();
      expect(skySource.times.last, time);
      expect(cubit.state.sky, isNot(firstSky));
    },
  );

  test(
    'Lifecycle stream errors pause tracking and later foreground events recover',
    () async {
      await cubit.init();
      await pumpEventQueue();
      activity.events.addError(StateError('lifecycle unavailable'));
      await pumpEventQueue();
      expect(cubit.state.shouldTrack, isFalse);
      expect(location.stops, 1);
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      expect(cubit.state.shouldTrack, isTrue);
      expect(location.starts, 2);
    },
  );

  test('Foreground events do not start sensors for a covered route', () async {
    await cubit.init(routeVisible: false);
    await pumpEventQueue();
    activity.events.add(AppActivity.background);
    activity.events.add(AppActivity.foreground);
    await pumpEventQueue();
    expect(cubit.state.isForeground, isTrue);
    expect(location.starts, 0);
  });

  test(
    'Repository replays the current reading only while the sensor is active',
    () async {
      expect(location.starts, 0);
      final first = repo.watchPosition().listen((_) {});
      await pumpEventQueue();
      location.events.add(fix);
      await pumpEventQueue();
      final sharedReadings = <DomainResponse<PositionEntity>>[];
      final second = repo.watchPosition().listen(sharedReadings.add);
      await pumpEventQueue();
      expect(location.starts, 1);
      expect(sharedReadings.single.data, fix);
      await first.cancel();
      expect(location.stops, 0);
      await second.cancel();
      await pumpEventQueue();
      expect(location.stops, 1);
      final reconnectedReadings = <DomainResponse<PositionEntity>>[];
      final third = repo.watchPosition().listen(reconnectedReadings.add);
      await pumpEventQueue();
      expect(location.starts, 2);
      expect(reconnectedReadings, isEmpty);
      await third.cancel();
    },
  );

  test(
    'Repository maps stream creation failures into domain responses',
    () async {
      location.creationError = const LocationPermissionException(
        permanently: true,
      );
      final result = await repo.watchPosition().first;
      expect(result, isA<Failure<PositionEntity>>());
      expect(
        (result as Failure).error,
        const LocationAccessDenied(permanently: true),
      );
    },
  );

  test('Repository recovers after an emitted source error', () async {
    final results = <DomainResponse<PositionEntity>>[];
    final subscription = repo.watchPosition().listen(results.add);
    await pumpEventQueue();
    location.events.addError(const LocationDisabledException());
    location.events.add(fix);
    await pumpEventQueue();
    expect(results.first, isA<Failure<PositionEntity>>());
    expect(results.last.data, fix);
    await subscription.cancel();
  });

  test(
    'Tracking waits for location then starts heading and stops both when inactive',
    () async {
      await cubit.init();
      await pumpEventQueue();
      expect(location.starts, 1);
      expect(motion.starts, 0);
      location.events.add(fix);
      await pumpEventQueue();
      expect(cubit.state.position?.latitude, fix.latitude);
      expect(motion.starts, 1);
      motion.events.add(math.pi / 2);
      await pumpEventQueue();
      expect(cubit.state.heading, math.pi / 2);
      await cubit.setRouteVisible(visible: false);
      await pumpEventQueue();
      expect(location.stops, 1);
      expect(motion.stops, 1);
      expect(cubit.state.heading, isNull);
      await cubit.setRouteVisible(visible: true);
      await pumpEventQueue();
      location.events.add(fix);
      await pumpEventQueue();
      expect(location.starts, 2);
      expect(motion.starts, 2);
    },
  );

  test(
    'Android magnetic correction aligns heading with geographic north',
    () async {
      await cubit.init();
      await pumpEventQueue();
      location.events.add(
        const PositionEntity(
          latitude: 32,
          longitude: 34,
          accuracy: 5,
          northCorrectionRadians: 0.1,
        ),
      );
      await pumpEventQueue();
      motion.events.add(0.2);
      await pumpEventQueue();
      expect(cubit.state.heading, closeTo(0.3, 0.00001));
    },
  );

  test('Heading crosses north using the shortest turn', () async {
    await cubit.init();
    await pumpEventQueue();
    location.events.add(fix);
    await pumpEventQueue();
    motion.events.add(359 * math.pi / 180);
    await pumpEventQueue();
    motion.events.add(1 * math.pi / 180);
    await pumpEventQueue();
    expect(cubit.state.heading! * 180 / math.pi, closeTo(359.7, 0.01));
  });

  test('Missing heading preserves position without inventing north', () async {
    await cubit.init();
    await pumpEventQueue();
    location.events.add(fix);
    await pumpEventQueue();
    motion.events.addError(StateError('No sensor'));
    await pumpEventQueue();
    expect(cubit.state.position, isNotNull);
    expect(cubit.state.heading, isNull);
    expect(cubit.state.headingUnavailable, isTrue);
  });

  test(
    'Denied permission clears map state and restored access can recover',
    () async {
      location.creationError = const LocationPermissionException(
        permanently: true,
      );
      await cubit.init();
      await pumpEventQueue();
      expect(cubit.state.locationStatus, LocationStatus.permanentlyDenied);
      expect(cubit.state.message, isNull);
      location.creationError = null;
      await access.checkAccess();
      await cubit.retry();
      await pumpEventQueue();
      location.events.add(fix);
      await pumpEventQueue();
      expect(cubit.state.locationStatus, LocationStatus.ready);
    },
  );

  test(
    'Retry cannot restart tracking after the screen becomes inactive',
    () async {
      await cubit.init();
      await pumpEventQueue();
      final retry = cubit.retry();
      await cubit.setRouteVisible(visible: false);
      await retry;
      await pumpEventQueue();
      expect(location.starts - location.stops, 0);
    },
  );

  test('Beam width stays within 5 to 90 degrees and rejects invalid input', () {
    cubit.setBeamAngle(degrees: 1);
    expect(cubit.state.beamAngleDegrees, 5);
    cubit.setBeamAngle(degrees: 120);
    expect(cubit.state.beamAngleDegrees, 90);
    cubit.setBeamAngle(degrees: double.nan);
    expect(cubit.state.beamAngleDegrees, 90);
  });

  test(
    'Zoom controls change visible distance and reset to 10 nautical miles',
    () {
      cubit.zoomIn();
      expect(cubit.state.visibleNauticalMiles, 9);
      cubit.zoomOut();
      expect(cubit.state.visibleNauticalMiles, 10);
      for (var i = 0; i < 12; i++) {
        cubit.zoomIn();
      }
      expect(cubit.state.visibleNauticalMiles, 0.25);
      for (var i = 0; i < 100; i++) {
        cubit.zoomOut();
      }
      expect(cubit.state.visibleNauticalMiles, 80);
      cubit.resetZoom();
      expect(cubit.state.visibleNauticalMiles, 10);
    },
  );

  test('Map lock keeps controls and live tracking active', () async {
    await cubit.init();
    await pumpEventQueue();
    location.events.add(fix);
    await pumpEventQueue();
    cubit.toggleMapLock();
    cubit.zoomIn();
    cubit.setBeamAngle(degrees: 60);
    motion.events.add(math.pi / 2);
    await pumpEventQueue();
    expect(cubit.state.mapLocked, isTrue);
    expect(cubit.state.visibleNauticalMiles, 9);
    expect(cubit.state.beamAngleDegrees, 60);
    expect(cubit.state.heading, closeTo(math.pi / 2, 0.001));
    expect(cubit.state.sky, isNotNull);
    cubit.toggleMapLock();
    cubit.zoomIn();
    expect(cubit.state.visibleNauticalMiles, 8);
  });

  test(
    'Rapid lifecycle changes do not leave duplicate subscriptions',
    () async {
      await cubit.init();
      await pumpEventQueue();
      final start = cubit.setRouteVisible(visible: true);
      final stop = cubit.setRouteVisible(visible: false);
      final resume = cubit.setRouteVisible(visible: true);
      await Future.wait([start, stop, resume]);
      await pumpEventQueue();
      expect(location.starts - location.stops, 1);
    },
  );
}

class _RecordingSkySource extends SkySource {
  final times = <DateTime>[];
  @override
  SkyEntity calculate({
    required double latitude,
    required double longitude,
    required DateTime time,
  }) {
    times.add(time);
    return super.calculate(
      latitude: latitude,
      longitude: longitude,
      time: time,
    );
  }
}
