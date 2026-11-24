import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as image;

// Run from the project root: fvm dart run tool/generate_app_icons.dart
Future<void> main() async {
  final square = image.decodePng(
    File('assets/icons/app_icon.png').readAsBytesSync(),
  )!;
  final round = image.decodePng(
    File('assets/icons/app_icon_round.png').readAsBytesSync(),
  )!;
  if (square.width != square.height || round.width != round.height) {
    throw StateError('Launcher artwork must be square.');
  }

  const android = 'android/app/src/main/res';
  const densities = {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  for (final entry in densities.entries) {
    writeIcon(
      source: square,
      size: entry.value,
      path: '$android/mipmap-${entry.key}/ic_launcher.png',
      opaque: true,
    );
    writeIcon(
      source: round,
      size: entry.value,
      path: '$android/mipmap-${entry.key}/ic_launcher_round.png',
    );
    writeIcon(
      source: round,
      size: entry.value * 108 ~/ 48,
      path: '$android/drawable-${entry.key}/ic_launcher_foreground.png',
    );
  }

  // Android supplies the final mask. The inset keeps the top loop and compass
  // inside the safe area for circular, rounded-square, and other launcher masks.
  const adaptive = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground>
        <inset android:drawable="@drawable/ic_launcher_foreground" android:inset="20%" />
    </foreground>
</adaptive-icon>
''';
  for (final name in ['ic_launcher', 'ic_launcher_round']) {
    final file = File('$android/mipmap-anydpi-v26/$name.xml');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(adaptive);
  }
  File('$android/values/launcher_icon.xml').writeAsStringSync(
    '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#F8BC50</color>
</resources>
''',
  );

  const catalog = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  final contents =
      jsonDecode(File('$catalog/Contents.json').readAsStringSync())
          as Map<String, dynamic>;
  final entries = contents['images'] as List<dynamic>;
  for (final entry in entries.cast<Map<String, dynamic>>()) {
    final points = double.parse((entry['size'] as String).split('x').first);
    final scale = double.parse((entry['scale'] as String).replaceAll('x', ''));
    // iOS receives opaque square artwork and applies its own system mask.
    writeIcon(
      source: square,
      size: (points * scale).round(),
      path: '$catalog/${entry['filename']}',
      opaque: true,
    );
  }
  stdout.writeln(
    'Generated Android legacy/round/adaptive icons and ${entries.length} iOS catalog entries.',
  );
}

void writeIcon({
  required image.Image source,
  required int size,
  required String path,
  bool opaque = false,
}) {
  final resized = image.copyResize(
    source,
    width: size,
    height: size,
    interpolation: image.Interpolation.average,
  );
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(
    image.encodePng(opaque ? resized.convert(numChannels: 3) : resized),
  );
}
