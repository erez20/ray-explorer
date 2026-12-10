import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:ray_explorer/ui/app/permissions/app_permissions_boundary.dart';
import 'package:ray_explorer/ui/app/permissions/app_permissions_cubit.dart';
import 'package:ray_explorer/ui/widgets/location_access_notice/location_access_notice_widget.dart';

import 'support/permission_source.dart';
import 'support/tracking_sources.dart';

void main() {
  final permanentlyDeniedAccess = deniedAccess.copyWith(
    authorization: LocationAuthorization.permanentlyDenied,
  );
  late TestPermissionSource source;
  late LocationAccessRepoImpl access;
  late TestLifecycleSource activity;
  late LifecycleRepoImpl lifecycle;
  late AppPermissionsCubit cubit;
  int settingsOpened = 0;
  int locationSettingsOpened = 0;
  bool openResult = true;
  bool throwOnOpen = false;
  setUp(() {
    source = TestPermissionSource()..access = deniedAccess;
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
    settingsOpened = 0;
    locationSettingsOpened = 0;
    openResult = true;
    throwOnOpen = false;
  });
  tearDown(() async {
    await cubit.close();
    await access.dispose();
    await lifecycle.dispose();
  });

  Future<void> show(
    WidgetTester tester, {
    required bool requiredOnRoute,
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    cubit.init();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: ThemeData(platform: platform),
          builder: (context, child) => AppPermissionsBoundary(
            navigatorKey: navigatorKey,
            requiresLocation: requiredOnRoute,
            onOpenAppSettings: () async {
              settingsOpened++;
              if (throwOnOpen) throw StateError('settings unavailable');
              return openResult;
            },
            onOpenLocationSettings: () async {
              locationSettingsOpened++;
              return true;
            },
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) =>
                        const AlertDialog(content: Text('Help dialog')),
                  ),
                  child: const Text('Open help'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Android can prompt again after a denial and offers Settings after permanent denial',
    (tester) async {
      final firstRequest = Completer<LocationAccessEntity>();
      final secondRequest = Completer<LocationAccessEntity>();
      source.pendingRequest = firstRequest;
      await show(tester, requiredOnRoute: true);
      expect(source.requests, 1);
      expect(find.byType(LocationAccessNoticeWidget), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      activity.events.add(AppActivity.background);
      await tester.pump();
      source.pendingRequest = secondRequest;
      firstRequest.complete(deniedAccess);
      await tester.pumpAndSettle();
      activity.events.add(AppActivity.foreground);
      await tester.pumpAndSettle();

      expect(source.requests, 2);
      expect(find.byType(AlertDialog), findsNothing);

      source.access = permanentlyDeniedAccess;
      secondRequest.complete(permanentlyDeniedAccess);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Permissions → Location'), findsOneWidget);
      expect(settingsOpened, 0);
      await tester.tap(find.text('Go to Settings'));
      await tester.pumpAndSettle();
      expect(settingsOpened, 1);
      expect(locationSettingsOpened, 0);

      activity.events.add(AppActivity.background);
      await tester.pump();
      source.access = grantedAccess;
      activity.events.add(AppActivity.foreground);
      await tester.pumpAndSettle();
      expect(source.requests, 2);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(LocationAccessNoticeWidget), findsNothing);
    },
  );

  testWidgets('Repeated requestable denials leave a manual retry on Android', (
    tester,
  ) async {
    await show(tester, requiredOnRoute: true);
    expect(source.requests, 2);
    expect(find.byType(AlertDialog), findsNothing);

    source.access = grantedAccess;
    await tester.tap(find.text('Allow location'));
    await tester.pumpAndSettle();
    expect(source.requests, 3);
    expect(settingsOpened, 0);
    expect(find.byType(LocationAccessNoticeWidget), findsNothing);
  });

  testWidgets(
    'A second screen without location requirements remains unobstructed',
    (tester) async {
      await show(tester, requiredOnRoute: false);
      expect(find.byType(LocationAccessNoticeWidget), findsNothing);
      expect(source.requests, 0);
      expect(find.text('Open help'), findsOneWidget);
    },
  );

  for (final throws in [false, true]) {
    testWidgets(
      'Settings ${throws ? 'exception' : 'failure'} displays recovery guidance',
      (tester) async {
        openResult = false;
        throwOnOpen = throws;
        source.access = permanentlyDeniedAccess;
        await show(tester, requiredOnRoute: true);
        await tester.tap(find.text('Go to Settings'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Could not open Settings'), findsOneWidget);
      },
    );
  }

  testWidgets('Granting the native request leaves the map unobstructed', (
    tester,
  ) async {
    final request = Completer<LocationAccessEntity>();
    source.pendingRequest = request;
    await show(tester, requiredOnRoute: true);
    expect(source.requests, 1);
    request.complete(grantedAccess);
    await tester.pumpAndSettle();
    expect(find.byType(LocationAccessNoticeWidget), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets(
    'A permanent denial from the native request offers Settings after resume',
    (tester) async {
      final request = Completer<LocationAccessEntity>();
      source.pendingRequest = request;
      await show(tester, requiredOnRoute: true, platform: TargetPlatform.iOS);
      expect(source.requests, 1);
      expect(find.byType(AlertDialog), findsNothing);
      activity.events.add(AppActivity.background);
      await tester.pump();
      source.access = permanentlyDeniedAccess;
      request.complete(permanentlyDeniedAccess);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      activity.events.add(AppActivity.foreground);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(settingsOpened, 0);
      await tester.tap(find.text('Go to Settings'));
      await tester.pumpAndSettle();
      expect(settingsOpened, 1);
      expect(source.requests, 1);
    },
  );

  testWidgets(
    'An existing permanent denial offers Settings once without another request',
    (tester) async {
      source.access = permanentlyDeniedAccess;
      await show(tester, requiredOnRoute: true);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      activity.events.add(AppActivity.background);
      await tester.pump();
      activity.events.add(AppActivity.foreground);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(source.requests, 0);
      expect(settingsOpened, 0);
    },
  );

  testWidgets('Android disabled services opens the system location settings', (
    tester,
  ) async {
    source.access = grantedAccess.copyWith(servicesEnabled: false);
    await show(tester, requiredOnRoute: true);
    await tester.tap(find.text('Location Settings'));
    await tester.pumpAndSettle();
    expect(locationSettingsOpened, 1);
    expect(settingsOpened, 0);
  });

  testWidgets(
    'iOS disabled services explains the global control and labels its app shortcut',
    (tester) async {
      source.access = grantedAccess.copyWith(servicesEnabled: false);
      await show(tester, requiredOnRoute: true, platform: TargetPlatform.iOS);
      expect(find.textContaining('Privacy'), findsOneWidget);
      await tester.tap(find.text('Open App Settings'));
      await tester.pumpAndSettle();
      expect(settingsOpened, 1);
      expect(locationSettingsOpened, 0);
    },
  );

  testWidgets(
    'Disabled services Settings failure points to the global control',
    (tester) async {
      source.access = grantedAccess.copyWith(servicesEnabled: false);
      openResult = false;
      await show(tester, requiredOnRoute: true, platform: TargetPlatform.iOS);
      await tester.tap(find.text('Open App Settings'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not open Settings'), findsOneWidget);
      expect(find.textContaining('select RayExplorer'), findsNothing);
    },
  );

  testWidgets('Settings dialog adapts to narrow width and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    source.access = permanentlyDeniedAccess;
    await show(tester, requiredOnRoute: true);
    expect(tester.takeException(), isNull);
    expect(find.text('Go to Settings'), findsOneWidget);
  });
}
