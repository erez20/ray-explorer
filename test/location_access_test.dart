import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ray_explorer/data/repos/location_access_repo_impl.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';
import 'package:ray_explorer/domain/responses/domain_response.dart';
import 'package:ray_explorer/domain/use_cases/base/no_params.dart';
import 'package:ray_explorer/domain/use_cases/location_access/check_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/request_location_access_use_case.dart';
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart';

import 'support/permission_source.dart';

void main() {
  late TestPermissionSource source;
  late LocationAccessRepoImpl repo;
  setUp(() {
    source = TestPermissionSource();
    repo = LocationAccessRepoImpl(source: source);
  });
  tearDown(() => repo.dispose());

  test(
    'Denial is a successful check and does not request permission',
    () async {
      source.access = deniedAccess;
      final response = await CheckLocationAccessUseCase(
        repo: repo,
      ).exec(const NoParams());
      expect(response, isA<Success<LocationAccessEntity>>());
      expect(response.data, deniedAccess);
      expect(source.requests, 0);
    },
  );

  test(
    'Two consumers observe the same latest access and later changes',
    () async {
      final first = <DomainResponse<LocationAccessEntity>>[];
      final second = <DomainResponse<LocationAccessEntity>>[];
      final watch = WatchLocationAccessUseCase(repo: repo);
      final a = watch.stream(const NoParams()).listen(first.add);
      await repo.checkAccess();
      final b = watch.stream(const NoParams()).listen(second.add);
      await pumpEventQueue();
      expect(second.last.data, grantedAccess);
      source.access = deniedAccess;
      await repo.checkAccess();
      await pumpEventQueue();
      expect(first.last.data, deniedAccess);
      expect(second.last.data, deniedAccess);
      await a.cancel();
      await b.cancel();
    },
  );

  test('Overlapping passive checks execute one native check', () async {
    source.pendingCheck = Completer();
    final first = repo.checkAccess();
    final second = repo.checkAccess();
    await pumpEventQueue();
    expect(source.checks, 1);
    source.pendingCheck!.complete(grantedAccess);
    expect((await first).data, grantedAccess);
    expect((await second).data, grantedAccess);
  });

  test(
    'Resume checks during a prompt share its result without another prompt',
    () async {
      source.pendingRequest = Completer();
      final action = RequestLocationAccessUseCase(repo: repo);
      final request = action.exec(const NoParams());
      final duplicate = action.exec(const NoParams());
      final resumeCheck = repo.checkAccess();
      await pumpEventQueue();
      expect(source.requests, 1);
      expect(source.checks, 0);
      source.pendingRequest!.complete(grantedAccess);
      for (final result in await Future.wait([
        request,
        duplicate,
        resumeCheck,
      ])) {
        expect(result.data, grantedAccess);
      }
    },
  );

  test(
    'Request queued behind a check is not lost or overwritten by that check',
    () async {
      source.pendingCheck = Completer();
      source.pendingRequest = Completer();
      final published = <DomainResponse<LocationAccessEntity>>[];
      final sub = repo.watchAccess().listen(published.add);
      final check = repo.checkAccess();
      final request = repo.requestAccess();
      await pumpEventQueue();
      source.pendingCheck!.complete(deniedAccess);
      await check;
      await pumpEventQueue();
      expect(source.requests, 1);
      expect(published.whereType<Success<LocationAccessEntity>>(), isEmpty);
      source.pendingRequest!.complete(grantedAccess);
      await request;
      await pumpEventQueue();
      expect(published.last.data, grantedAccess);
      await sub.cancel();
    },
  );

  test('Check errors close access and a later check recovers', () async {
    source.error = StateError('device unavailable');
    expect(await repo.checkAccess(), isA<Failure<LocationAccessEntity>>());
    source.error = null;
    expect((await repo.checkAccess()).data!.canTrack, isTrue);
  });

  test('Approximate location is usable but disabled services are not', () {
    expect(grantedAccess.copyWith(precise: false).canTrack, isTrue);
    expect(grantedAccess.copyWith(servicesEnabled: false).canTrack, isFalse);
    expect(deniedAccess.canTrack, isFalse);
  });

  test('Disposal during a native request prevents late publication', () async {
    source.pendingCheck = Completer();
    final check = repo.checkAccess();
    await repo.dispose();
    source.pendingCheck!.complete(grantedAccess);
    await check;
    expect(await repo.checkAccess(), isA<Failure<LocationAccessEntity>>());
  });

  test(
    'Known permanent denial survives ambiguous Android passive checks',
    () async {
      source.access = deniedAccess.copyWith(
        authorization: LocationAuthorization.permanentlyDenied,
      );
      await repo.requestAccess();
      source.access = deniedAccess;
      expect(
        (await repo.checkAccess()).data!.authorization,
        LocationAuthorization.permanentlyDenied,
      );
      source.access = grantedAccess;
      await repo.checkAccess();
      source.access = deniedAccess;
      expect(
        (await repo.checkAccess()).data!.authorization,
        LocationAuthorization.denied,
      );
    },
  );
}
