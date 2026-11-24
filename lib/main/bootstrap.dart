import 'package:flutter/widgets.dart';
import 'package:map_torch/core/logger/app_logger.dart';
import 'package:map_torch/main/injection/injection.dart';

import 'map_torch_app.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  initLogger();
  configureDependencies();
  runApp(const MapTorchApp());
}
