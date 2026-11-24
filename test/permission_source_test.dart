import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ray_explorer/data/sources/device/location/permission_source_impl.dart';
import 'package:ray_explorer/domain/entities/location_access_entity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GeolocatorPlatform original;
  late _Permissions platform;
  setUp(() {
    original = GeolocatorPlatform.instance;
    platform = _Permissions();
    GeolocatorPlatform.instance = platform;
  });
  tearDown(() => GeolocatorPlatform.instance = original);

  for (final (native, domain) in [
    (LocationPermission.denied, LocationAuthorization.denied),
    (LocationPermission.deniedForever, LocationAuthorization.permanentlyDenied),
    (LocationPermission.whileInUse, LocationAuthorization.granted),
    (LocationPermission.always, LocationAuthorization.granted),
  ]) {
    test('Passive check maps $native without a native prompt', () async {
      platform.permission = native;
      final access = await PermissionSourceImpl().checkAccess();
      expect(access.authorization, domain);
      expect(platform.requests, 0);
    });
  }
  test('Explicit request returns the native decision', () async {
    final access = await PermissionSourceImpl().requestAccess();
    expect(access.authorization, LocationAuthorization.granted);
    expect(platform.requests, 1);
  });
  test(
    'Permanent denial does not try to open another permission dialog',
    () async {
      platform.permission = LocationPermission.deniedForever;
      final access = await PermissionSourceImpl().requestAccess();
      expect(access.authorization, LocationAuthorization.permanentlyDenied);
      expect(platform.requests, 0);
    },
  );
  test(
    'Reduced accuracy remains usable and services off prevents tracking',
    () async {
      platform.permission = LocationPermission.whileInUse;
      platform.accuracy = LocationAccuracyStatus.reduced;
      final approximate = await PermissionSourceImpl().checkAccess();
      expect(approximate.precise, isFalse);
      expect(approximate.canTrack, isTrue);
      platform.servicesEnabled = false;
      expect((await PermissionSourceImpl().checkAccess()).canTrack, isFalse);
    },
  );
  test(
    'Indeterminate native permission fails instead of reporting denial',
    () async {
      platform.permission = LocationPermission.unableToDetermine;
      await expectLater(PermissionSourceImpl().checkAccess(), throwsStateError);
    },
  );
}

class _Permissions extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.denied;
  LocationAccuracyStatus accuracy = LocationAccuracyStatus.precise;
  bool servicesEnabled = true;
  int requests = 0;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return permission = LocationPermission.whileInUse;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => servicesEnabled;
  @override
  Future<LocationAccuracyStatus> getLocationAccuracy() async => accuracy;
}
