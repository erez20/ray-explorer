import 'package:fimber/fimber.dart';
import 'package:flutter/foundation.dart';

void initLogger() {
  if (kDebugMode) {
    Fimber.plantTree(DebugTree());
  }
}
