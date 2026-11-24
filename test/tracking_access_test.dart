import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/data/repos/lifecycle_repo_impl.dart';
import 'package:ray_explorer/data/repos/location_access_repo_impl.dart';
import 'package:ray_explorer/data/repos/sky_repo_impl.dart';
import 'package:ray_explorer/data/repos/tracking_repo_impl.dart';
import 'package:ray_explorer/data/sources/device/location/location_source.dart';
import 'package:ray_explorer/data/sources/local/astronomy/sky_source.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/entities/position_entity.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_heading_use_case.dart';
import 'package:ray_explorer/domain/use_cases/tracking/watch_position_use_case.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';
import 'package:ray_explorer/ui/screens/map/screen/map_state.dart';

import 'support/permission_source.dart';
import 'support/tracking_sources.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestPermissionSource permissions;
  late LocationAccessRepoImpl access;
  late TestLocationSource location;
  late TestMotionSource motion;
  late TrackingRepoImpl tracking;
  late TestLifecycleSource activity;
  late LifecycleRepoImpl lifecycle;
  late MapCubit cubit;
  const fix = PositionEntity(latitude: 32, longitude: 34, accuracy: 5);

  setUp(() {
    permissions = TestPermissionSource();
    access = LocationAccessRepoImpl(source: permissions);
    location = TestLocationSource();
    motion = TestMotionSource();
    tracking = TrackingRepoImpl(locationSource: location, motionSource: motion);
    activity = TestLifecycleSource();
    lifecycle = LifecycleRepoImpl(source: activity);
    cubit = MapCubit(
      watchPosition: WatchPositionUseCase(repo: tracking, accessRepo: access),
      watchHeading: WatchHeadingUseCase(repo: tracking, accessRepo: access),
      watchAppActivity: WatchAppActivityUseCase(repo: lifecycle),
      watchLocationAccess: WatchLocationAccessUseCase(repo: access),
      calculateSky: CalculateSkyUseCase(repo: SkyRepoImpl(source: SkySource())),
    );
  });
  tearDown(() async {
    await cubit.close();
    await tracking.dispose();
    await access.dispose();
    await lifecycle.dispose();
    await location.events.close();
    await motion.events.close();
  });

  Future<void> locate() async {
    await access.checkAccess();
    await cubit.init();
    await pumpEventQueue();
    location.events.add(fix);
    await pumpEventQueue();
    motion.events.add(1);
    await pumpEventQueue();
  }

  test('Denied access prevents both sensors starting', () async {
    permissions.access = deniedAccess;
    await access.checkAccess();
    await cubit.init();
    await pumpEventQueue();
    expect(location.starts, 0);
    expect(motion.starts, 0);
    expect(cubit.state.locationStatus, LocationStatus.denied);
  });

  test(
    'Revocation clears frozen and live data and stops both sensors',
    () async {
      await locate();
      cubit.toggleMapLock();
      expect(cubit.state.mapLocked, isTrue);
      expect(cubit.state.sky, isNotNull);
      permissions.access = deniedAccess;
      await access.checkAccess();
      await pumpEventQueue();
      expect(location.stops, 1);
      expect(motion.stops, 1);
      expect(cubit.state.mapLocked, isFalse);
      expect(cubit.state.mapPosition, isNull);
      expect(cubit.state.heading, isNull);
      expect(cubit.state.sky, isNull);
      location.events.add(fix);
      motion.events.add(2);
      await pumpEventQueue();
      expect(cubit.state.mapPosition, isNull);
      expect(cubit.state.heading, isNull);
    },
  );

  test(
    'Granting access resumes tracking only for a visible foreground route',
    () async {
      permissions.access = deniedAccess;
      await access.checkAccess();
      await cubit.init();
      await pumpEventQueue();
      permissions.access = grantedAccess;
      await access.checkAccess();
      await pumpEventQueue();
      expect(location.starts, 1);
      activity.events.add(AppActivity.background);
      await pumpEventQueue();
      await access.checkAccess();
      await pumpEventQueue();
      expect(location.starts, 1);
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      expect(location.starts, 2);
    },
  );

  test(
    'Two consumers share one sensor and both lose access together',
    () async {
      await access.checkAccess();
      final a = WatchPositionUseCase(
        repo: tracking,
        accessRepo: access,
      ).stream(const NoParams()).listen((_) {});
      final b = WatchPositionUseCase(
        repo: tracking,
        accessRepo: access,
      ).stream(const NoParams()).listen((_) {});
      await pumpEventQueue();
      expect(location.starts, 1);
      permissions.access = deniedAccess;
      await access.checkAccess();
      await pumpEventQueue();
      expect(location.stops, 1);
      await a.cancel();
      await b.cancel();
    },
  );

  test(
    'Native permission loss updates shared access and cancels heading',
    () async {
      await locate();
      location.events.addError(
        const LocationPermissionException(permanently: true),
      );
      await pumpEventQueue();
      expect((await access.watchAccess().first).data!.canTrack, isFalse);
      expect(motion.stops, 1);
      expect(cubit.state.locationStatus, LocationStatus.permanentlyDenied);
    },
  );

  test(
    'A covered map discards a frozen pose when access is revoked elsewhere',
    () async {
      await locate();
      cubit.toggleMapLock();
      await cubit.setRouteVisible(visible: false);
      await pumpEventQueue();
      permissions.access = deniedAccess;
      await access.checkAccess();
      await pumpEventQueue();
      permissions.access = grantedAccess;
      await access.checkAccess();
      await pumpEventQueue();
      expect(cubit.state.mapLocked, isFalse);
      expect(location.starts, 1);
      await cubit.setRouteVisible(visible: true);
      await pumpEventQueue();
      location.events.add(
        const PositionEntity(latitude: 33, longitude: 35, accuracy: 5),
      );
      await pumpEventQueue();
      expect(cubit.state.mapPosition!.latitude, 33);
    },
  );

  test(
    'An ordinary GPS error preserves the intentional frozen map pose',
    () async {
      await locate();
      cubit.toggleMapLock();
      location.events.addError(StateError('temporary GPS error'));
      await pumpEventQueue();
      expect(cubit.state.mapLocked, isTrue);
      expect(cubit.state.mapPosition!.latitude, 32);
      location.events.add(
        const PositionEntity(latitude: 33, longitude: 35, accuracy: 5),
      );
      await pumpEventQueue();
      expect(cubit.state.mapPosition!.latitude, 32);
    },
  );
}
