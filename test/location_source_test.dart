import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ray_explorer/data/sources/device/location/location_source.dart';
import 'package:ray_explorer/data/sources/device/location/location_source_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ray_explorer/geomagnetic');
  late GeolocatorPlatform previous;
  late _Locations platform;

  setUp(() {
    previous = GeolocatorPlatform.instance;
    platform = _Locations();
    GeolocatorPlatform.instance = platform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() async {
    GeolocatorPlatform.instance = previous;
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await platform.positions.close();
  });

  test('Android fixes include native declination in radians', () async {
    MethodCall? request;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          request = call;
          return 12.0;
        });
    final result = LocationSourceImpl().watchPosition().first;
    await pumpEventQueue();
    platform.positions.add(_fix());
    final position = await result;
    expect(position.northCorrectionRadians, closeTo(math.pi / 15, 0.000001));
    expect(request!.method, 'declination');
    expect(request!.arguments, {
      'latitude': 32.0,
      'longitude': 34.0,
      'altitude': 40.0,
    });
  });

  test('iOS fixes require no additional magnetic correction', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final result = LocationSourceImpl().watchPosition().first;
    await pumpEventQueue();
    platform.positions.add(_fix());
    expect((await result).northCorrectionRadians, 0);
  });

  test(
    'Native correction failure is surfaced instead of inventing north',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => throw PlatformException(code: 'unavailable'),
          );
      final result = LocationSourceImpl().watchPosition().first;
      final assertion = expectLater(result, throwsA(isA<PlatformException>()));
      await pumpEventQueue();
      platform.positions.add(_fix());
      await assertion;
    },
  );

  for (final (error, matcher) in [
    (PermissionDeniedException('revoked'), isA<LocationPermissionException>()),
    (
      const LocationServiceDisabledException(),
      isA<LocationDisabledException>(),
    ),
  ]) {
    test('Runtime $error is normalized at the source boundary', () async {
      final result = LocationSourceImpl().watchPosition().first;
      final assertion = expectLater(result, throwsA(matcher));
      await pumpEventQueue();
      platform.positions.addError(error);
      await assertion;
    });
  }

  test('Cancellation during native lookup cancels location demand', () async {
    final correction = Completer<double>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) => correction.future);
    final received = <Object>[];
    final subscription = LocationSourceImpl().watchPosition().listen(
      received.add,
    );
    await pumpEventQueue();
    platform.positions.add(_fix());
    await pumpEventQueue();
    await subscription.cancel();
    correction.complete(12);
    await pumpEventQueue();
    expect(platform.positions.hasListener, isFalse);
    expect(received, isEmpty);
  });
}

Position _fix() => Position(
  longitude: 34,
  latitude: 32,
  timestamp: DateTime.utc(2026),
  accuracy: 5,
  altitude: 40,
  altitudeAccuracy: 1,
  heading: 0,
  headingAccuracy: 1,
  speed: 0,
  speedAccuracy: 1,
);

class _Locations extends GeolocatorPlatform {
  final positions = StreamController<Position>.broadcast();
  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;
  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      positions.stream;
}
