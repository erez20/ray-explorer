import 'package:injectable/injectable.dart';
import 'package:ray_explorer/core/di/di.dart';

import 'injection.config.dart';

@InjectableInit(preferRelativeImports: false)
void configureDependencies({String? environment}) =>
    getIt.init(environment: environment);
