import 'package:facetd_codegen_core/facetd_codegen_core.dart';

/// Emits the body of a `$<Class>Federation` part implementing
/// `JasprMicroModule` (imported by the parent library).
///
/// Route builders wrap the user method (or `FacetdJasprViewHost` for controller
/// routes) in `JasprMicroBoundary` and a per-route child scope. Node ids match
/// `facetd_codegen_core` descriptors so the shared graph dispatches identically.
class JasprFederationEmitter {
  const JasprFederationEmitter();

  static const onRegisterHook = facetdOnRegisterHook;
  static final segmentToken = facetdSegmentToken;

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
    writeRegisterOnBusMethod(
      buffer,
      targetClassName: targetClassName,
      hasOnRegisterHook: hasOnRegisterHook,
      onRegisterTakesScope: onRegisterTakesScope,
      noHookComment:
          'No `static void $onRegisterHook(MicroContractBus bus)` hook on $targetClassName.',
    );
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
      writeBuilderParamExtraction(buffer, route);
      buffer.writeln(
        '      return ${_page(className, mfeId, route, indent: 6)};',
      );
      buffer.writeln('    },');
    }
    buffer.writeln('  };');
  }

  String _page(
    String className,
    String mfeId,
    FacetdRouteSpec route, {
    required int indent,
  }) {
    final pad = ' ' * indent;
    if (route.isViewController) {
      final factoryCall = routeCallExpression(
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
        '$pad  builder: (context) => ${routeCallExpression(className, route)},\n'
        '$pad)';
  }
}
