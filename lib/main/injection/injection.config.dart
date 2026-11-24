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
import 'package:map_torch/main/injection/module/map_module.dart' as _i626;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final mapModule = _$MapModule();
    gh.factory<String>(() => mapModule.mapTileUrl, instanceName: 'mapTileUrl');
    gh.factory<String>(
      () => mapModule.mapUserAgent,
      instanceName: 'mapUserAgent',
    );
    return this;
  }
}

class _$MapModule extends _i626.MapModule {}
