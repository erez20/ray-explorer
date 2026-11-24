import 'dart:io';

import 'package:test/test.dart';

import 'support/architecture_rules.dart';

void main() {
  test(
    'Explicit signal-only state exemptions permit sealed signal variants',
    () {
      const path = 'ui/app/restart_state.dart';
      final sources = {
        path: '''
sealed class RestartState {}
class RestartIdle extends RestartState {}
class RestartRequested extends RestartState {}
''',
      };
      expect(architectureViolations(sources: sources), isNotEmpty);
      expect(
        architectureViolations(sources: sources, signalStatePaths: {path}),
        isEmpty,
      );
    },
  );
  test('Cubit dependencies must expose domain operations through use cases', () {
    for (final dependency in ['TrackingRepo', 'LocationSource', 'Geolocator']) {
      expect(
        architectureViolations(
          sources: {
            'ui/screens/map/screen/map_cubit.dart':
                'class MapCubit { final $dependency dependency; MapCubit({required this.dependency}); }',
          },
        ),
        contains(contains('cubit dependencies')),
      );
    }
  });

  test('States and UI models require Equatable, props and copyWith', () {
    for (final suffix in ['state', 'ui']) {
      expect(
        architectureViolations(
          sources: {
            'ui/screens/map/ui_models/example_$suffix.dart': 'class Example {}',
          },
        ),
        contains(contains('Equatable')),
      );
    }
    expect(
      architectureViolations(
        sources: {
          'ui/screens/map/screen/map_state.dart':
              'class MapState extends Equatable { List<Object?> get props => []; MapState copyWith() => this; }',
        },
      ),
      contains(contains('factory init')),
    );
  });

  test('Renderable state must not carry domain entities', () {
    expect(
      architectureViolations(
        sources: {
          'ui/screens/map/screen/map_state.dart': '''
class MapState extends Equatable {
  final PositionEntity? position;
  const MapState({this.position});
  factory MapState.init() => const MapState();
  MapState copyWith() => this;
  List<Object?> get props => [position];
}
''',
        },
      ),
      contains(contains('state fields must use UI models')),
    );
  });

  test('Entity conversions must be assigned before being passed to calls', () {
    for (final expression in [
      'emit(state.copyWith(sky: SkyUI.fromEntity(entity)))',
      'useCase.exec(model.toEntity())',
    ]) {
      expect(
        architectureViolations(
          sources: {
            'ui/screens/map/screen/map_cubit.dart':
                'void update() { $expression; }',
          },
        ),
        contains(contains('conversion')),
      );
    }
    expect(
      architectureViolations(
        sources: {
          'ui/screens/map/screen/map_cubit.dart':
              'void update() { final sky = SkyUI.fromEntity(entity); emit(state.copyWith(sky: sky)); }',
        },
      ),
      isEmpty,
    );
  });

  test('Repository-owned sources use factory registration', () {
    expect(
      architectureViolations(
        sources: {
          'data/sources/device/location/location_source_impl.dart':
              '@LazySingleton(as: LocationSource) class LocationSourceImpl {}',
        },
      ),
      contains(contains('sources must use factory')),
    );
    expect(
      architectureViolations(
        sources: {
          'data/sources/device/location/location_source_impl.dart':
              '@Injectable(as: LocationSource) class LocationSourceImpl {}',
        },
      ),
      isEmpty,
    );
  });

  test('Cubits are constructed by providers rather than registered in DI', () {
    expect(
      architectureViolations(
        sources: {
          'ui/screens/map/screen/map_cubit.dart':
              '@injectable class MapCubit {}',
        },
      ),
      contains(contains('must not be registered')),
    );
  });

  test('Top-level UI models require consumers in distinct screens', () {
    final sources = {
      'ui/ui_models/sky_ui.dart': '''
class SkyUI extends Equatable {
  List<Object?> get props => [];
  SkyUI copyWith() => this;
}
''',
      'ui/widgets/sky/sky_widget.dart':
          "import 'package:ray_explorer/ui/ui_models/sky_ui.dart';",
      'ui/screens/map/screen/map_screen.dart':
          "import 'package:ray_explorer/ui/widgets/sky/sky_widget.dart';",
    };
    expect(
      architectureViolations(sources: sources),
      contains(contains('UI models require two consuming screens')),
    );
    sources['ui/screens/sky/screen/sky_screen.dart'] =
        "import 'package:ray_explorer/ui/widgets/sky/sky_widget.dart';";
    expect(architectureViolations(sources: sources), isEmpty);
  });

  test('Complete state and screen-local models satisfy their contracts', () {
    expect(
      architectureViolations(
        sources: {
          'ui/screens/map/screen/map_state.dart': '''
class MapState extends Equatable {
  final PositionUI? position;
  const MapState({this.position});
  factory MapState.init() => const MapState();
  MapState copyWith({PositionUI? position, bool clearPosition = false}) =>
    MapState(position: clearPosition ? null : position ?? this.position);
  List<Object?> get props => [position];
}
''',
          'ui/screens/map/ui_models/position_ui.dart': '''
class PositionUI extends Equatable {
  List<Object?> get props => [];
  PositionUI copyWith() => this;
}
''',
        },
      ),
      isEmpty,
    );
  });

  test('Reusable widgets reject direct and indirect screen dependencies', () {
    for (final dependency in [
      "import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';",
      "import 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart' as map;",
      "export 'base.dart' if (dart.library.io) 'package:ray_explorer/ui/screens/map/screen/map_state.dart';",
    ]) {
      expect(
        architectureViolations(
          sources: {'ui/widgets/example/example_widget.dart': dependency},
        ),
        isNotEmpty,
      );
    }
    expect(
      architectureViolations(
        sources: {
          'ui/widgets/example/example_widget.dart':
              "import 'package:ray_explorer/ui/ui_models/bridge.dart';",
          'ui/ui_models/bridge.dart':
              "export 'package:ray_explorer/ui/screens/map/screen/map_cubit.dart';",
        },
      ),
      isNotEmpty,
    );
  });

  test('Reusable widgets accept values and callbacks without screen state', () {
    expect(
      architectureViolations(
        sources: {
          'ui/widgets/example/example_widget.dart':
              'class ExampleWidget { final double value; final void Function(double) onChanged; ExampleWidget({required this.value, required this.onChanged}); }',
        },
      ),
      isEmpty,
    );
  });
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
                "import 'package:ray_explorer/${entry.value}/example.dart';",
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
          "import 'package:ray_explorer/ui/dialogs/confirm/confirm_dialog.dart';",
      'ui/screens/map/widgets/button/button_widget.dart':
          "import 'package:ray_explorer/ui/dialogs/confirm/confirm_dialog.dart';",
    };
    expect(architectureViolations(sources: sources), hasLength(1));
    sources['ui/screens/settings/screen/settings_screen.dart'] =
        "import 'package:ray_explorer/ui/dialogs/confirm/confirm_dialog.dart';";
    expect(architectureViolations(sources: sources), isEmpty);
  });
}
