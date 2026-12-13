import 'package:facetd_codegen/facetd_codegen.dart';

/// Emits the body of a `$<Class>Federation` part implementing
/// `JasprMicroModule` (imported by the parent library).
///
/// Route builders wrap the user method (or `FacetdJasprViewHost` for controller
/// routes) in `JasprMicroBoundary` and a per-route child scope. Node ids match
/// `facetd_codegen` descriptors so the shared graph dispatches identically.
class JasprFederationEmitter {
  const JasprFederationEmitter();

  static const onRegisterHook = FacetdFederationEmitter.onRegisterHook;
  static final segmentToken = FacetdFederationEmitter.segmentToken;

  String emit({
    required String className,
    required String mfeId,
    required List<FacetdRouteSpec> routes,
    required bool hasOnRegisterHook,
    bool onRegisterTakesScope = false,
    Map<String, String> requires = const {},
    String? sourceClassName,
  }) {
    final targetClassName = sourceClassName ?? className;
    final buffer = StringBuffer();
    final federationClassName = '\$${className}Federation';
    buffer.writeln('// Generated Jaspr federation for $className.');
    buffer.writeln('class $federationClassName implements JasprMicroModule {');
    buffer.writeln(
      '  /// Module-level scope shared by every route of this MFE.',
    );
    buffer.writeln(
      '  /// Each mounted route receives `scope.createChildScope()`',
    );
    buffer.writeln(
      '  /// so popping a route only disposes route-level resources.',
    );
    buffer.writeln('  final MicroScope scope;');
    buffer.writeln('  $federationClassName(this.scope);');
    buffer.writeln();
    buffer.writeln("  static const String mfeId = '$mfeId';");
    final requiresEntries = requires.entries
        .map((entry) => "'${entry.key}': '${entry.value}'")
        .join(', ');
    buffer.writeln(
      '  static const Map<String, String> contractRequirements = '
      '{$requiresEntries};',
    );
    final routeList = routes.map((route) => "'${route.path}'").join(', ');
    buffer.writeln('  static const List<String> routePatterns = [$routeList];');
    final nodeIdList = routes
        .map((route) => "'${route.resolvedId}'")
        .join(', ');
    buffer.writeln('  static const Set<String> nodeIds = {$nodeIdList};');
    buffer.writeln();
    _writeBuilders(buffer, targetClassName, mfeId, routes);
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  void registerOnBus(MicroContractBus bus) {');
    if (hasOnRegisterHook) {
      final args = onRegisterTakesScope ? 'bus, scope' : 'bus';
      buffer.writeln('    $targetClassName.$onRegisterHook($args);');
    } else {
      buffer.writeln(
        '    // No `static void $onRegisterHook(MicroContractBus bus)` hook on $targetClassName.',
      );
    }
    buffer.writeln('  }');
    buffer.writeln('}');
    return buffer.toString();
  }

  void _writeBuilders(
    StringBuffer buffer,
    String className,
    String mfeId,
    List<FacetdRouteSpec> routes,
  ) {
    buffer.writeln('  @override');
    buffer.writeln('  late final Map<String, JasprRouteBuilder> builders = {');
    for (final route in routes) {
      buffer.writeln("    '${route.resolvedId}': (context, params) {");
      _writeBuilderParamExtraction(buffer, route);
      buffer.writeln(
        '      return ${_page(className, mfeId, route, indent: 6)};',
      );
      buffer.writeln('    },');
    }
    buffer.writeln('  };');
  }

  void _writeBuilderParamExtraction(
    StringBuffer buffer,
    FacetdRouteSpec route,
  ) {
    var rawIndex = 0;
    for (final param in route.parameters) {
      if (param.isContext) continue;
      final rawName = 'raw${rawIndex++}';
      buffer.writeln(
        "      final $rawName = params['${param.extractedName}'];",
      );
      buffer.writeln(
        '      final ${param.name} = ${_coerceParam(param, rawName)};',
      );
    }
  }

  String _coerceParam(FacetdParamSpec param, String raw) {
    final bare = param.typeName.replaceAll('?', '');
    final isNullable = param.isNullable || param.typeName.endsWith('?');
    final fallback = param.defaultValueCode;
    if (bare == 'int') {
      final parsed = "$raw is int ? $raw : int.tryParse('\$$raw')";
      if (fallback != null) return '($parsed) ?? $fallback';
      return isNullable ? parsed : '($parsed) ?? 0';
    }
    if (bare == 'double') {
      final parsed = "$raw is double ? $raw : double.tryParse('\$$raw')";
      if (fallback != null) return '($parsed) ?? $fallback';
      return isNullable ? parsed : '($parsed) ?? 0.0';
    }
    if (bare == 'bool') {
      final parsed =
          "$raw is bool ? $raw : switch ($raw?.toString().toLowerCase()) { 'true' => true, 'false' => false, _ => null }";
      if (fallback != null) return '($parsed) ?? $fallback';
      return isNullable ? parsed : '($parsed) ?? false';
    }
    if (bare == 'String') {
      final parsed = '$raw?.toString()';
      if (fallback != null) return '$parsed ?? $fallback';
      return isNullable ? parsed : "$parsed ?? ''";
    }
    if (fallback != null) return '($raw as $bare?) ?? $fallback';
    return '$raw as ${param.typeName}';
  }

  String _page(
    String className,
    String mfeId,
    FacetdRouteSpec route, {
    required int indent,
  }) {
    final pad = ' ' * indent;
    if (route.isViewController) {
      final factoryCall = _callExpression(
        className,
        route,
        contextVar: 'viewContext',
      );
      return 'JasprMicroBoundary(\n'
          '$pad  scope: scope.createChildScope(),\n'
          '$pad  mfeId: mfeId,\n'
          "$pad  routeName: '${route.path}',\n"
          '$pad  builder: (context) => FacetdJasprViewHost(\n'
          '$pad    params: params,\n'
          '$pad    controllerFactory: (viewContext) => $factoryCall,\n'
          '$pad  ),\n'
          '$pad)';
    }
    return 'JasprMicroBoundary(\n'
        '$pad  scope: scope.createChildScope(),\n'
        '$pad  mfeId: mfeId,\n'
        "$pad  routeName: '${route.path}',\n"
        '$pad  builder: (context) => ${_callExpression(className, route)},\n'
        '$pad)';
  }

  String _callExpression(
    String className,
    FacetdRouteSpec route, {
    String contextVar = 'context',
  }) {
    final callTarget = route.isStatic
        ? '$className.${route.methodName}'
        : '$className().${route.methodName}';
    final callArgs = route.parameters
        .map((param) {
          if (param.isContext) {
            return param.isNamed ? '${param.name}: $contextVar' : contextVar;
          }
          if (param.isNamed) return '${param.name}: ${param.name}';
          return param.name;
        })
        .join(', ');
    return '$callTarget($callArgs)';
  }
}
