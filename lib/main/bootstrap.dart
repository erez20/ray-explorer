import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:ray_explorer/core/logger/app_logger.dart';
import 'package:ray_explorer/main/injection/injection.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  initLogger();
  if (!kIsWeb) {
    await setHttpHeaders({
      'User-Agent': 'RayExplorer/1.0 (com.rayexplorer.app)',
    });
  }
  configureDependencies();
}
