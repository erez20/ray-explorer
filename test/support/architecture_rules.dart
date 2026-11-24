import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

List<String> architectureViolations({required Map<String, String> sources}) {
  final failures = <String>[];
  const roots = {'main', 'core', 'domain', 'data', 'ui'};
  const layers = {
    'core': {'core'},
    'domain': {'domain', 'core'},
    'data': {'data', 'domain', 'core'},
    'ui': {'ui', 'domain', 'core'},
  };
  final dialogConsumers = <String, Set<String>>{};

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
      if (uri.startsWith('package:map_torch/')) {
        target = uri.substring('package:map_torch/'.length);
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
      final allowed = layers[layer];
      if (allowed != null && !allowed.contains(target.split('/').first)) {
        failures.add('$path: forbidden dependency on $target');
      }
      if (target.startsWith('ui/dialogs/') && path.startsWith('ui/screens/')) {
        final screen = _screenScope(path: path);
        dialogConsumers.putIfAbsent(target.split('/')[2], () => {}).add(screen);
      }
    }
    if (!generated) unit.accept(_RulesVisitor(path: path, failures: failures));
  }
  for (final path in sources.keys.where(
    (path) => path.startsWith('ui/dialogs/') && path.endsWith('_dialog.dart'),
  )) {
    final dialog = path.split('/')[2];
    if ((dialogConsumers[dialog]?.length ?? 0) < 2) {
      failures.add('$path: reusable dialog requires two consuming screens');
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

  _RulesVisitor({required this.path, required this.failures});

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
