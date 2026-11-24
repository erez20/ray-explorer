import 'package:injectable/injectable.dart';
import 'package:map_torch/core/di/di.dart';

import 'injection.config.dart';

@InjectableInit(preferRelativeImports: false)
void configureDependencies({String? environment}) =>
    getIt.init(environment: environment);
