import 'dart:math' as math;
import 'package:flutter_rotation_sensor/flutter_rotation_sensor.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import 'motion_source.dart';

@Injectable(as: MotionSource)
class MotionSourceImpl implements MotionSource {
  @override
  Stream<double> watchHeading() => Rx.defer(() {
    if (!RotationSensor.isPlatformSupported) {
      return Stream<double>.error(
        UnsupportedError('Orientation is unavailable'),
      );
    }
    RotationSensor.samplingPeriod = SensorInterval.uiInterval;
    RotationSensor.referenceFrame = ReferenceFrame.trueNorth;
    // The default display coordinate system follows portrait/landscape rotation.
    return RotationSensor.orientationStream
        .timeout(const Duration(seconds: 5))
        .map((event) => event.eulerAngles.azimuth)
        .where((heading) => heading.isFinite)
        .map((heading) => heading % (2 * math.pi));
  });
}
