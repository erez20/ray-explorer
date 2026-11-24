import 'dart:io';

import 'package:test/test.dart';

import 'support/architecture_rules.dart';

void main() {
  test('Architecture checker rejects all service locator lookup forms', () {
    for (final call in [
      'getIt<String>()',
      'getIt.get<String>()',
      'getIt.getAsync<String>()',
    ]) {
      expect(
        architectureViolations(
          sources: {'ui/screens/map/map_cubit.dart': 'void load() { $call; }'},
        ),
        isNotEmpty,
      );
    }
  });

  test('Architecture checker requires named app API parameters', () {
    expect(
      architectureViolations(
        sources: {
          'core/example.dart':
              'class Example { Example(String value); void select(String value) {} } void choose(String value) {}',
        },
      ),
      hasLength(3),
    );
  });

  test(
    'Architecture checker allows framework overrides and specified positional APIs',
    () {
      expect(
        architectureViolations(
          sources: {
            'ui/example.dart':
                'class Example { @override void build(Object context) {} void exec(Object params) {} Example.fromJson(Object json); }',
          },
        ),
        isEmpty,
      );
    },
  );

  test('Production code respects architecture boundaries', () {
    final root = Directory('lib').absolute;
    final sources = <String, String>{
      for (final file
          in root
              .listSync(recursive: true)
              .whereType<File>()
              .where((file) => file.path.endsWith('.dart')))
        file.path.substring(root.path.length).replaceFirst(RegExp(r'^/'), ''):
            file.readAsStringSync(),
    };
    expect(sources, isNotEmpty);
    expect(architectureViolations(sources: sources), isEmpty);
  });

  test('Architecture checker rejects forbidden layer imports', () {
    for (final entry in {
      'core': 'ui',
      'domain': 'data',
      'data': 'ui',
      'ui': 'main',
    }.entries) {
      expect(
        architectureViolations(
          sources: {
            '${entry.key}/example.dart':
                "import 'package:map_torch/${entry.value}/example.dart';",
          },
        ),
        isNotEmpty,
      );
    }
  });

  test('Architecture checker rejects Flutter in pure layers', () {
    expect(
      architectureViolations(
        sources: {
          'domain/example.dart': "import 'package:flutter/widgets.dart';",
          'core/example.dart': "import 'dart:ui';",
        },
      ),
      hasLength(2),
    );
  });

  test(
    'Architecture checker rejects unsupported roots and entrypoint widgets',
    () {
      expect(
        architectureViolations(
          sources: {
            'features/example.dart': 'class Example {}',
            'main.dart': 'class App {}',
          },
        ),
        hasLength(2),
      );
    },
  );

  test('Architecture checker rejects public cubit entity signatures', () {
    expect(
      architectureViolations(
        sources: {
          'ui/screens/map/map_cubit.dart':
              'class MapCubit { PlaceEntity? get selected => null; void select({required PlaceEntity place}) {} }',
        },
      ),
      hasLength(2),
    );
  });

  test('Architecture checker rejects hidden clock dependencies', () {
    expect(
      architectureViolations(
        sources: {'domain/example.dart': 'final now = DateTime.now();'},
      ),
      hasLength(1),
    );
  });

  test(
    'Architecture checker permits clock usage only in composition and cubits',
    () {
      expect(
        architectureViolations(
          sources: {
            'main/bootstrap.dart': 'final now = DateTime.now();',
            'ui/screens/map/map_cubit.dart': 'final now = DateTime.now();',
          },
        ),
        isEmpty,
      );
    },
  );

  test('Reusable dialogs require distinct consuming screens', () {
    final sources = {
      'ui/dialogs/confirm/confirm_dialog.dart': 'class ConfirmDialog {}',
      'ui/screens/map/screen/map_screen.dart':
          "import 'package:map_torch/ui/dialogs/confirm/confirm_dialog.dart';",
      'ui/screens/map/widgets/button/button_widget.dart':
          "import 'package:map_torch/ui/dialogs/confirm/confirm_dialog.dart';",
    };
    expect(architectureViolations(sources: sources), hasLength(1));
    sources['ui/screens/settings/screen/settings_screen.dart'] =
        "import 'package:map_torch/ui/dialogs/confirm/confirm_dialog.dart';";
    expect(architectureViolations(sources: sources), isEmpty);
  });
}
