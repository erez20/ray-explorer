// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:ray_explorer/data/repos/lifecycle_repo_impl.dart' as _i553;
import 'package:ray_explorer/data/repos/location_access_repo_impl.dart'
    as _i537;
import 'package:ray_explorer/data/repos/orientation_repo_impl.dart' as _i959;
import 'package:ray_explorer/data/repos/sky_repo_impl.dart' as _i679;
import 'package:ray_explorer/data/repos/tracking_repo_impl.dart' as _i766;
import 'package:ray_explorer/data/sources/device/display/orientation_source.dart'
    as _i501;
import 'package:ray_explorer/data/sources/device/lifecycle/lifecycle_source.dart'
    as _i136;
import 'package:ray_explorer/data/sources/device/lifecycle/lifecycle_source_impl.dart'
    as _i685;
import 'package:ray_explorer/data/sources/device/location/location_source.dart'
    as _i343;
import 'package:ray_explorer/data/sources/device/location/location_source_impl.dart'
    as _i1040;
import 'package:ray_explorer/data/sources/device/location/permission_source.dart'
    as _i1035;
import 'package:ray_explorer/data/sources/device/location/permission_source_impl.dart'
    as _i672;
import 'package:ray_explorer/data/sources/device/motion/motion_source.dart'
    as _i30;
import 'package:ray_explorer/data/sources/device/motion/motion_source_impl.dart'
    as _i246;
import 'package:ray_explorer/data/sources/local/astronomy/sky_source.dart'
    as _i417;
import 'package:ray_explorer/domain/repos/lifecycle_repo.dart' as _i781;
import 'package:ray_explorer/domain/repos/location_access_repo.dart' as _i398;
import 'package:ray_explorer/domain/repos/orientation_repo.dart' as _i175;
import 'package:ray_explorer/domain/repos/sky_repo.dart' as _i740;
import 'package:ray_explorer/domain/repos/tracking_repo.dart' as _i816;
import 'package:ray_explorer/domain/use_cases/lifecycle/watch_app_activity_use_case.dart'
    as _i548;
import 'package:ray_explorer/domain/use_cases/location_access/check_location_access_use_case.dart'
    as _i797;
import 'package:ray_explorer/domain/use_cases/location_access/invalidate_location_access_use_case.dart'
    as _i815;
import 'package:ray_explorer/domain/use_cases/location_access/report_location_access_loss_use_case.dart'
    as _i402;
import 'package:ray_explorer/domain/use_cases/location_access/request_location_access_use_case.dart'
    as _i149;
import 'package:ray_explorer/domain/use_cases/location_access/watch_location_access_use_case.dart'
    as _i640;
import 'package:ray_explorer/domain/use_cases/orientation/set_orientation_lock_use_case.dart'
    as _i923;
import 'package:ray_explorer/domain/use_cases/sky/calculate_sky_use_case.dart'
    as _i554;
import 'package:ray_explorer/domain/use_cases/tracking/watch_heading_use_case.dart'
    as _i159;
import 'package:ray_explorer/domain/use_cases/tracking/watch_position_use_case.dart'
    as _i938;
import 'package:ray_explorer/main/injection/module/map_module.dart' as _i82;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final mapModule = _$MapModule();
    gh.factory<_i501.OrientationSource>(() => _i501.OrientationSource());
    gh.factory<_i417.SkySource>(() => _i417.SkySource());
    gh.factory<_i343.LocationSource>(() => _i1040.LocationSourceImpl());
    gh.factory<String>(
      () => mapModule.mapStyleAsset,
      instanceName: 'mapStyleAsset',
    );
    gh.factory<_i1035.PermissionSource>(() => _i672.PermissionSourceImpl());
    gh.lazySingleton<_i175.OrientationRepo>(
      () => _i959.OrientationRepoImpl(source: gh<_i501.OrientationSource>()),
      dispose: (i) => i.dispose(),
    );
    gh.factory<_i30.MotionSource>(() => _i246.MotionSourceImpl());
    gh.lazySingleton<_i740.SkyRepo>(
      () => _i679.SkyRepoImpl(source: gh<_i417.SkySource>()),
    );
    gh.factory<String>(
      () => mapModule.mapUserAgent,
      instanceName: 'mapUserAgent',
    );
    gh.factory<_i136.LifecycleSource>(() => _i685.LifecycleSourceImpl());
    gh.lazySingleton<_i816.TrackingRepo>(
      () => _i766.TrackingRepoImpl(
        locationSource: gh<_i343.LocationSource>(),
        motionSource: gh<_i30.MotionSource>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i398.LocationAccessRepo>(
      () => _i537.LocationAccessRepoImpl(source: gh<_i1035.PermissionSource>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i781.LifecycleRepo>(
      () => _i553.LifecycleRepoImpl(source: gh<_i136.LifecycleSource>()),
      dispose: (i) => i.dispose(),
    );
    gh.factory<_i554.CalculateSkyUseCase>(
      () => _i554.CalculateSkyUseCase(repo: gh<_i740.SkyRepo>()),
    );
    gh.factory<_i159.WatchHeadingUseCase>(
      () => _i159.WatchHeadingUseCase(
        repo: gh<_i816.TrackingRepo>(),
        accessRepo: gh<_i398.LocationAccessRepo>(),
      ),
    );
    gh.factory<_i938.WatchPositionUseCase>(
      () => _i938.WatchPositionUseCase(
        repo: gh<_i816.TrackingRepo>(),
        accessRepo: gh<_i398.LocationAccessRepo>(),
      ),
    );
    gh.factory<_i923.SetOrientationLockUseCase>(
      () => _i923.SetOrientationLockUseCase(repo: gh<_i175.OrientationRepo>()),
    );
    gh.factory<_i548.WatchAppActivityUseCase>(
      () => _i548.WatchAppActivityUseCase(repo: gh<_i781.LifecycleRepo>()),
    );
    gh.factory<_i797.CheckLocationAccessUseCase>(
      () => _i797.CheckLocationAccessUseCase(
        repo: gh<_i398.LocationAccessRepo>(),
      ),
    );
    gh.factory<_i815.InvalidateLocationAccessUseCase>(
      () => _i815.InvalidateLocationAccessUseCase(
        repo: gh<_i398.LocationAccessRepo>(),
      ),
    );
    gh.factory<_i402.ReportLocationAccessLossUseCase>(
      () => _i402.ReportLocationAccessLossUseCase(
        repo: gh<_i398.LocationAccessRepo>(),
      ),
    );
    gh.factory<_i149.RequestLocationAccessUseCase>(
      () => _i149.RequestLocationAccessUseCase(
        repo: gh<_i398.LocationAccessRepo>(),
      ),
    );
    gh.factory<_i640.WatchLocationAccessUseCase>(
      () => _i640.WatchLocationAccessUseCase(
        repo: gh<_i398.LocationAccessRepo>(),
      ),
    );
    return this;
  }
}

class _$MapModule extends _i82.MapModule {}
