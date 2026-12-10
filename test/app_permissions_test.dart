import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/data/repos/lifecycle_repo_impl.dart';
import 'package:ray_explorer/data/repos/location_access_repo_impl.dart';
import 'package:ray_explorer/domain/entities/app_activity.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/check_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/invalidate_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/request_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';
import 'package:ray_explorer/ui/app/permissions/app_permissions_cubit.dart';
import 'package:ray_explorer/ui/app/permissions/app_permissions_state.dart';

import 'support/permission_source.dart';
import 'support/tracking_sources.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestPermissionSource source;
  late LocationAccessRepoImpl access;
  late TestLifecycleSource activity;
  late LifecycleRepoImpl lifecycle;
  late AppPermissionsCubit cubit;

  setUp(() {
    source = TestPermissionSource();
    access = LocationAccessRepoImpl(source: source);
    activity = TestLifecycleSource();
    lifecycle = LifecycleRepoImpl(source: activity);
    cubit = AppPermissionsCubit(
      watchAppActivity: WatchAppActivityUseCase(repo: lifecycle),
      checkLocationAccess: CheckLocationAccessUseCase(repo: access),
      invalidateLocationAccess: InvalidateLocationAccessUseCase(repo: access),
      requestLocationAccess: RequestLocationAccessUseCase(repo: access),
      watchLocationAccess: WatchLocationAccessUseCase(repo: access),
    );
  });
  tearDown(() async {
    await cubit.close();
    await access.dispose();
    await lifecycle.dispose();
  });

  test(
    'Startup checks once and duplicate foreground events do not recheck',
    () async {
      cubit.init();
      await pumpEventQueue();
      expect(source.checks, 1);
      expect(cubit.state.status, AppLocationAccessStatus.granted);
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      expect(source.checks, 1);
      expect(source.requests, 0);
    },
  );

  test(
    'Every resume silently rechecks and notices revocation and recovery',
    () async {
      cubit.init();
      await pumpEventQueue();
      activity.events.add(AppActivity.background);
      await pumpEventQueue();
      source.access = deniedAccess;
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      expect(cubit.state.status, AppLocationAccessStatus.denied);
      expect(source.requests, 0);
      activity.events.add(AppActivity.background);
      await pumpEventQueue();
      source.access = grantedAccess;
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      expect(cubit.state.status, AppLocationAccessStatus.granted);
      expect(source.checks, 3);
    },
  );

  test(
    'A permission dialog resume and double taps cannot start a second prompt',
    () async {
      source.access = deniedAccess;
      cubit.init();
      await pumpEventQueue();
      source.pendingRequest = Completer();
      final first = cubit.requestLocation();
      final second = cubit.requestLocation();
      activity.events.add(AppActivity.background);
      await pumpEventQueue();
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      expect(source.requests, 1);
      expect(cubit.state.requesting, isTrue);
      source.access = grantedAccess;
      source.pendingRequest!.complete(grantedAccess);
      await Future.wait([first, second]);
      await pumpEventQueue();
      expect(cubit.state.status, AppLocationAccessStatus.granted);
      expect(cubit.state.requesting, isFalse);
    },
  );

  test('Check failures are visible and retry can recover', () async {
    source.error = StateError('unavailable');
    cubit.init();
    await pumpEventQueue();
    expect(cubit.state.status, AppLocationAccessStatus.unavailable);
    source.error = null;
    await cubit.retry();
    await pumpEventQueue();
    expect(cubit.state.status, AppLocationAccessStatus.granted);
  });

  test(
    'Acknowledging an older Settings effect preserves a newer one',
    () async {
      source.access = deniedAccess.copyWith(
        authorization: LocationAuthorization.permanentlyDenied,
      );
      cubit.init();
      await pumpEventQueue();

      await cubit.requestLocation();
      final first = cubit.state.effect!;
      cubit.acknowledgeEffect(effectId: first.id);
      expect(cubit.state.effect, isNull);

      await cubit.requestLocation();
      final second = cubit.state.effect!;
      expect(second.id, isNot(first.id));
      cubit.acknowledgeEffect(effectId: first.id);
      expect(cubit.state.effect, second);
    },
  );

  test('Closing while a check is pending ignores the late response', () async {
    source.pendingCheck = Completer();
    cubit.init();
    await pumpEventQueue();
    await cubit.close();
    source.pendingCheck!.complete(grantedAccess);
    await pumpEventQueue();
    expect(cubit.isClosed, isTrue);
  });

  test(
    'A resume supersedes a stale check from before the app was backgrounded',
    () async {
      final oldCheck = Completer<LocationAccessEntity>();
      source.pendingCheck = oldCheck;
      source.access = deniedAccess;
      final states = <AppLocationAccessStatus>[];
      final sub = cubit.stream.listen((state) => states.add(state.status));
      cubit.init();
      await pumpEventQueue();
      activity.events.add(AppActivity.background);
      await pumpEventQueue();
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      source.pendingCheck = null;
      oldCheck.complete(grantedAccess);
      await pumpEventQueue();
      expect(source.checks, 2);
      expect(cubit.state.status, AppLocationAccessStatus.denied);
      expect(states, isNot(contains(AppLocationAccessStatus.granted)));
      await sub.cancel();
    },
  );

  test(
    'Resume checks current access after a delayed permission request result',
    () async {
      source.access = deniedAccess;
      cubit.init();
      await pumpEventQueue();
      final states = <AppLocationAccessStatus>[];
      final sub = cubit.stream.listen((state) => states.add(state.status));
      source.pendingRequest = Completer();
      final request = cubit.requestLocation();
      await pumpEventQueue();
      activity.events.add(AppActivity.background);
      await pumpEventQueue();
      activity.events.add(AppActivity.foreground);
      await pumpEventQueue();
      source.pendingRequest!.complete(grantedAccess);
      await request;
      await pumpEventQueue();
      expect(source.requests, 1);
      expect(source.checks, 2);
      expect(cubit.state.status, AppLocationAccessStatus.denied);
      expect(states, isNot(contains(AppLocationAccessStatus.granted)));
      await sub.cancel();
    },
  );
}
