import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

List<String> architectureViolations({
  required Map<String, String> sources,
  // Only reviewed, signal-only cubits may bypass renderable-state rules.
  // This app currently has none.
  Set<String> signalStatePaths = const {},
}) {
  final failures = <String>[];
  const roots = {'main', 'core', 'domain', 'data', 'ui'};
  const layers = {
    'core': {'core'},
    'domain': {'domain', 'core'},
    'data': {'data', 'domain', 'core'},
    'ui': {'ui', 'domain', 'core'},
  };
  final dialogConsumers = <String, Set<String>>{};
  final uiDependencies = <String, Set<String>>{};

  for (final entry in sources.entries) {
    final path = entry.key;
    final unit = parseString(
      content: entry.value,
      throwIfDiagnostics: false,
    ).unit;
    final segments = path.split('/');
    final layer = segments.first;
    final generated =
        path.endsWith('.g.dart') ||
        path.endsWith('.gr.dart') ||
        path.endsWith('.config.dart');
    if (path != 'main.dart' &&
        (segments.length < 2 || !roots.contains(layer))) {
      failures.add('$path: unsupported lib root');
    }
    if (path == 'main.dart' &&
        unit.declarations.any((node) => node is ClassDeclaration)) {
      failures.add('$path: app widgets belong under main/');
    }
    final dependencies = <String>[];
    for (final directive in unit.directives.whereType<UriBasedDirective>()) {
      if (directive is PartDirective || directive is PartOfDirective) continue;
      final uri = directive.uri.stringValue;
      if (uri != null) dependencies.add(uri);
      if (directive is ImportDirective) {
        dependencies.addAll(
          directive.configurations
              .map((config) => config.uri.stringValue)
              .whereType<String>(),
        );
      }
      if (directive is ExportDirective) {
        dependencies.addAll(
          directive.configurations
              .map((config) => config.uri.stringValue)
              .whereType<String>(),
        );
      }
    }
    for (final uri in dependencies) {
      if ((layer == 'core' || layer == 'domain') &&
          (uri == 'dart:ui' || uri.startsWith('package:flutter/')) &&
          !(layer == 'core' && uri == 'package:flutter/foundation.dart')) {
        failures.add('$path: Flutter dependency in pure Dart layer');
      }
      String? target;
      if (uri.startsWith('package:ray_explorer/')) {
        target = uri.substring('package:ray_explorer/'.length);
        if (!generated && _directory(path: target) == _directory(path: path)) {
          failures.add('$path: same-directory imports must be bare filenames');
        }
      } else if (!uri.contains(':')) {
        target = Uri(path: path).resolve(uri).path;
        if (!generated && uri.contains('/')) {
          failures.add('$path: cross-directory imports must use package paths');
        }
      }
      if (target == null) continue;
      uiDependencies.putIfAbsent(path, () => {}).add(target);
      final allowed = layers[layer];
      if (allowed != null && !allowed.contains(target.split('/').first)) {
        failures.add('$path: forbidden dependency on $target');
      }
      if (target.startsWith('ui/dialogs/') && path.startsWith('ui/screens/')) {
        final screen = _screenScope(path: path);
        dialogConsumers.putIfAbsent(target.split('/')[2], () => {}).add(screen);
      }
    }
    if (!generated) {
      unit.accept(
        _RulesVisitor(
          path: path,
          failures: failures,
          isSignalState: signalStatePaths.contains(path),
        ),
      );
    }
  }
  for (final path in sources.keys.where(
    (path) => path.startsWith('ui/widgets/'),
  )) {
    final pending = <String>[...uiDependencies[path] ?? <String>{}];
    final visited = <String>{};
    while (pending.isNotEmpty) {
      final dependency = pending.removeLast();
      if (!visited.add(dependency)) continue;
      if (dependency.startsWith('ui/screens/')) {
        failures.add(
          '$path: reusable widgets must not depend on screen code ($dependency)',
        );
        break;
      }
      pending.addAll(uiDependencies[dependency] ?? <String>{});
    }
  }
  for (final path in sources.keys.where(
    (path) => path.startsWith('ui/dialogs/') && path.endsWith('_dialog.dart'),
  )) {
    final dialog = path.split('/')[2];
    if ((dialogConsumers[dialog]?.length ?? 0) < 2) {
      failures.add('$path: reusable dialog requires two consuming screens');
    }
  }
  for (final model in sources.keys.where(
    (path) => path.startsWith('ui/ui_models/') && path.endsWith('_ui.dart'),
  )) {
    final consumers = <String>{};
    for (final screen in sources.keys.where(
      (path) => path.startsWith('ui/screens/'),
    )) {
      final pending = <String>[...uiDependencies[screen] ?? <String>{}];
      final visited = <String>{};
      while (pending.isNotEmpty) {
        final dependency = pending.removeLast();
        if (!visited.add(dependency)) continue;
        if (dependency == model) {
          consumers.add(_screenScope(path: screen));
          break;
        }
        pending.addAll(uiDependencies[dependency] ?? <String>{});
      }
    }
    if (consumers.length < 2) {
      failures.add('$model: top-level UI models require two consuming screens');
    }
  }
  return failures;
}

String _directory({required String path}) =>
    path.contains('/') ? path.substring(0, path.lastIndexOf('/')) : '';

String _screenScope({required String path}) {
  final segments = path.split('/');
  final unit = segments.indexWhere(
    (part) => {'screen', 'widgets', 'dialogs'}.contains(part),
  );
  return segments.take(unit < 0 ? segments.length - 1 : unit).join('/');
}

class _RulesVisitor extends RecursiveAstVisitor<void> {
  final String path;
  final List<String> failures;
  final bool isSignalState;

  _RulesVisitor({
    required this.path,
    required this.failures,
    required this.isSignalState,
  });

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final annotations = node.metadata
        .map((annotation) => annotation.name.toSource().split('.').last)
        .toSet();
    const registrations = {
      'injectable',
      'Injectable',
      'singleton',
      'Singleton',
      'lazySingleton',
      'LazySingleton',
    };
    if (path.startsWith('ui/') &&
        (path.endsWith('_cubit.dart') ||
            path.endsWith('_ui.dart') ||
            node.extendsClause?.superclass.toSource().endsWith('Widget') ==
                true) &&
        annotations.intersection(registrations).isNotEmpty) {
      failures.add(
        '$path: cubits, widgets and UI models must not be registered in DI',
      );
    }
    if (path.startsWith('data/sources/') &&
        !path.endsWith('/database.dart') &&
        annotations.intersection({
          'singleton',
          'Singleton',
          'lazySingleton',
          'LazySingleton',
        }).isNotEmpty) {
      failures.add(
        '$path: repository-owned sources must use factory registration',
      );
    }
    final isState = path.endsWith('_state.dart');
    if ((isState && !isSignalState) || path.endsWith('_ui.dart')) {
      final members = node.body.members;
      final methods = members.whereType<MethodDeclaration>();
      if (node.extendsClause?.superclass.toSource() != 'Equatable' ||
          !methods.any((method) => method.name.lexeme == 'props') ||
          !methods.any((method) => method.name.lexeme == 'copyWith')) {
        failures.add(
          '$path: renderable states and UI models require Equatable, props and copyWith',
        );
      }
      if (isState &&
          !members.whereType<ConstructorDeclaration>().any(
            (constructor) =>
                constructor.name?.lexeme == 'init' &&
                constructor.factoryKeyword != null,
          )) {
        failures.add(
          '$path: renderable states require a factory init constructor',
        );
      }
    }
    super.visitClassDeclaration(node);
  }

  @override
  void visitArgumentList(ArgumentList node) {
    for (final argument in node.arguments) {
      final expression = argument is NamedExpression
          ? argument.expression
          : argument;
      final conversion = switch (expression) {
        MethodInvocation(:final methodName) => {
          'fromEntity',
          'toEntity',
        }.contains(methodName.name),
        InstanceCreationExpression(:final constructorName) =>
          constructorName.name?.name == 'fromEntity',
        _ => false,
      };
      if (conversion && path.startsWith('ui/')) {
        failures.add(
          '$path: assign entity conversion to a named local before passing it',
        );
      }
    }
    super.visitArgumentList(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.constructorName.toSource() == 'DateTime.now' &&
        !path.startsWith('main/') &&
        !path.endsWith('_cubit.dart')) {
      failures.add('$path: current time must be injected');
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // Unresolved AST represents DateTime.now() as a method invocation.
    if (node.target?.toSource() == 'DateTime' &&
        node.methodName.name == 'now' &&
        !path.startsWith('main/') &&
        !path.endsWith('_cubit.dart')) {
      failures.add('$path: current time must be injected');
    }
    if ((node.methodName.name == 'getIt' ||
            node.target?.toSource() == 'getIt') &&
        !path.startsWith('main/') &&
        path != 'main.dart' &&
        !path.endsWith('_provider.dart')) {
      failures.add('$path: only composition and providers may resolve getIt');
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (!node.metadata.any(
      (annotation) => annotation.name.toSource() == 'override',
    )) {
      _checkParameters(name: node.name.lexeme, parameters: node.parameters);
    }
    if (path.endsWith('_cubit.dart') &&
        !node.name.lexeme.startsWith('_') &&
        _hasEntity(text: '${node.returnType} ${node.parameters}')) {
      failures.add('$path: public cubit API exposes an Entity');
    }
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    if (path.endsWith('_state.dart') &&
        _hasEntity(text: node.fields.toSource())) {
      failures.add('$path: state fields must use UI models, not entities');
    }
    if (path.endsWith('_cubit.dart') &&
        RegExp(
          r'\b(?:\w*Repo|\w*Source|Geolocator|Dio|RotationSensor)\b',
        ).hasMatch(node.fields.type?.toSource() ?? '')) {
      failures.add('$path: cubit dependencies must use domain use cases');
    }
    if (path.endsWith('_cubit.dart') &&
        _hasEntity(text: node.fields.toSource()) &&
        node.fields.variables.any(
          (variable) => !variable.name.lexeme.startsWith('_'),
        )) {
      failures.add('$path: public cubit field exposes an Entity');
    }
    super.visitFieldDeclaration(node);
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    _checkParameters(
      name: node.name?.lexeme ?? node.typeName?.name ?? '',
      parameters: node.parameters,
    );
    if (path.endsWith('_cubit.dart') &&
        !(node.name?.lexeme.startsWith('_') ?? false) &&
        _hasEntity(text: node.parameters.toSource())) {
      failures.add('$path: public cubit constructor exposes an Entity');
    }
    super.visitConstructorDeclaration(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    _checkParameters(
      name: node.name.lexeme,
      parameters: node.functionExpression.parameters,
    );
    super.visitFunctionDeclaration(node);
  }

  void _checkParameters({
    required String name,
    required FormalParameterList? parameters,
  }) {
    const exceptions = {'Success', 'fromEntity', 'fromJson', 'exec', 'stream'};
    if (!exceptions.contains(name) &&
        (parameters?.parameters.any((parameter) => !parameter.isNamed) ??
            false)) {
      failures.add('$path: $name must use named parameters');
    }
  }
}

bool _hasEntity({required String text}) =>
    RegExp(r'\b\w*Entity\b').hasMatch(text);
