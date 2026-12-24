import 'package:facetd_codegen_core/facetd_codegen_core.dart';
import 'package:facetd_codegen_core/facetd_codegen_core.dart' as core;

/// Emits the Dart source of a `$<Class>Federation` from route metadata.
///
/// Kept free of `analyzer`/`build` types so the emitted shape (transition
/// pages, per-route child scopes, `MicroBoundary` wrapping) can be unit
/// tested without running a full `build_runner` build.
class FacetdFederationEmitter {
  const FacetdFederationEmitter();

  /// Name of the optional static self-registration hook on the module class.
  static const onRegisterHook = facetdOnRegisterHook;

  /// Matches `:name`, `:name?` (optional) and `*name` (catch-all) tokens.
  static final segmentToken = facetdSegmentToken;

  /// Default regex for a path segment based on the Dart parameter type.
  static String inferSegmentPattern(String typeName, bool isCatchAll) =>
      core.inferSegmentPattern(typeName, isCatchAll);

  /// Produces a demo path for [path] (`/x/:id` → `/x/demo-id`), used by the
  /// sandbox quick-launch chips.
  static String demoPath(String path) => core.demoPath(path);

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

    buffer.writeln('class $federationClassName implements MicroAppModule {');
    buffer.writeln(
      '  /// Module-level scope shared by every route of this MFE; each mounted',
    );
    buffer.writeln(
      '  /// route receives `scope.createChildScope()` so popping a route only',
    );
    buffer.writeln('  /// disposes route-level resources (INV-05).');
    buffer.writeln('  final MicroScope scope;');
    buffer.writeln('  $federationClassName(this.scope) {');
    buffer.writeln('    assert(() {');
    buffer.writeln('      const expected = <String>[');
    for (final route in routes) {
      buffer.writeln("        '${route.resolvedId}',");
    }
    buffer.writeln('      ];');
    buffer.writeln('      for (final id in expected) {');
    buffer.writeln('        if (!builders.containsKey(id)) {');
    buffer.writeln(
      "          throw StateError('builders map is missing node \"\$id\".');",
    );
    buffer.writeln('        }');
    buffer.writeln('      }');
    buffer.writeln('      return true;');
    buffer.writeln('    }());');
    buffer.writeln('  }');
    buffer.writeln();
    buffer.writeln("  static const String mfeId = '$mfeId';");
    final requiresEntries = requires.entries
        .map((e) => "'${e.key}': '${e.value}'")
        .join(', ');
    buffer.writeln(
      '  static const Map<String, String> contractRequirements = '
      '{$requiresEntries};',
    );
    final routeList = routes.map((r) => "'${r.path}'").join(', ');
    buffer.writeln('  static const List<String> routePatterns = [$routeList];');
    final transitionList = routes
        .map((r) => "'${r.path}': MicroTransition.${r.transition.name}")
        .join(', ');
    buffer.writeln(
      '  static const Map<String, MicroTransition> routeTransitions = {$transitionList};',
    );
    final nodeIdList = routes.map((r) => "'${r.resolvedId}'").join(', ');
    buffer.writeln('  static const Set<String> nodeIds = {$nodeIdList};');
    for (var i = 0; i < routes.length; i++) {
      buffer.writeln(
        "  static final RegExp _routeRegex$i = RegExp(r'${pathToRegex(routes[i])}');",
      );
    }
    buffer.writeln();
    _writeBuilders(buffer, targetClassName, routes);
    buffer.writeln();
    writeRegisterOnBusMethod(
      buffer,
      targetClassName: targetClassName,
      hasOnRegisterHook: hasOnRegisterHook,
      onRegisterTakesScope: onRegisterTakesScope,
    );
    buffer.writeln();

    // buildPage (Router API)
    buffer.writeln('  @override');
    buffer.writeln('  Page<Object?>? buildPage(');
    buffer.writeln('    RouteSettings settings, {');
    buffer.writeln('    LocalKey? key,');
    buffer.writeln('    String? restorationId,');
    buffer.writeln('  }) {');
    buffer.writeln('    final name = settings.name;');
    buffer.writeln('    if (name == null) return null;');
    buffer.writeln('    final uri = Uri.parse(name);');
    buffer.writeln('    final normalizedPath = uri.path;');
    buffer.writeln();
    for (var i = 0; i < routes.length; i++) {
      final route = routes[i];
      buffer.writeln(
        '    final match$i = _routeRegex$i.firstMatch(normalizedPath);',
      );
      buffer.writeln('    if (match$i != null) {');
      _writeParamExtraction(buffer, route, i);
      buffer.writeln('      return MicroPage<Object?>(');
      buffer.writeln('        key: key,');
      buffer.writeln('        name: name,');
      buffer.writeln('        arguments: settings.arguments,');
      buffer.writeln(
        "        restorationId: restorationId ?? '$mfeId:\$name',",
      );
      buffer.writeln(
        '        transition: MicroTransition.${route.transition.name},',
      );
      buffer.writeln(
        '        child: ${_pageWidget(targetClassName, route, indent: 8, paramsExpression: _buildPageParamsExpr(route))},',
      );
      buffer.writeln('      );');
      buffer.writeln('    }');
    }
    buffer.writeln('    return null;');
    buffer.writeln('  }');
    buffer.writeln('}');

    return buffer.toString();
  }

  void _writeBuilders(
    StringBuffer buffer,
    String className,
    List<FacetdRouteSpec> routes,
  ) {
    buffer.writeln('  @override');
    buffer.writeln('  late final Map<String, MicroRouteBuilder> builders = {');
    for (final route in routes) {
      buffer.writeln("    '${route.resolvedId}': (context, params) {");
      writeBuilderParamExtraction(buffer, route);
      buffer.writeln(
        '      return ${_pageWidget(className, route, indent: 6, paramsExpression: 'params')};',
      );
      buffer.writeln('    },');
    }
    buffer.writeln('  };');
  }

  String _buildPageParamsExpr(FacetdRouteSpec route) {
    final extracted = [
      for (final p in route.parameters)
        if (!p.isContext) p,
    ];
    if (extracted.isEmpty) return 'uri.queryParameters';
    final entries = extracted
        .map((p) => "'${p.extractedName}': ${p.name}")
        .join(', ');
    return '<String, Object?>{...uri.queryParameters, $entries}';
  }

  /// Builds the anchored regex (with named groups) that matches [route].
  String pathToRegex(FacetdRouteSpec route) {
    final patterns = {
      for (final p in route.parameters)
        if (p.isPathParam) p.extractedName: p.segmentPattern ?? '[^/?#]+',
    };

    final buffer = StringBuffer('^');
    var cursor = 0;
    for (final match in segmentToken.allMatches(route.path)) {
      var literal = route.path.substring(cursor, match.start);
      final name = match.group(2)!;
      final isOptional = match.group(3) != null;
      final pattern =
          patterns[name] ?? inferSegmentPattern('', match.group(1) == '*');

      if (isOptional && literal.endsWith('/')) {
        literal = literal.substring(0, literal.length - 1);
        buffer.write(RegExp.escape(literal));
        buffer.write('(?:/(?<$name>$pattern))?');
      } else if (isOptional) {
        buffer.write(RegExp.escape(literal));
        buffer.write('(?<$name>$pattern)?');
      } else {
        buffer.write(RegExp.escape(literal));
        buffer.write('(?<$name>$pattern)');
      }
      cursor = match.end;
    }
    buffer.write(RegExp.escape(route.path.substring(cursor)));
    buffer.write('/?\$');
    return buffer.toString();
  }

  /// The `MicroBoundary`-wrapped page widget for [route]; the boundary is
  /// tagged with the federation's `mfeId` and the route pattern so fault
  /// reports identify their origin.
  String _pageWidget(
    String className,
    FacetdRouteSpec route, {
    required int indent,
    String paramsExpression = 'params',
  }) {
    final pad = ' ' * indent;
    if (route.isViewController) {
      final factoryCall = routeCallExpression(
        className,
        route,
        contextVar: 'viewContext',
      );
      return 'MicroBoundary(\n'
          '$pad  scope: scope.createChildScope(),\n'
          '$pad  mfeId: mfeId,\n'
          "$pad  routeName: '${route.path}',\n"
          '$pad  child: FacetdFlutterViewHost(\n'
          '$pad    params: $paramsExpression,\n'
          '$pad    controllerFactory: (viewContext) => $factoryCall,\n'
          '$pad  ),\n'
          '$pad)';
    }
    return 'MicroBoundary(\n'
        '$pad  scope: scope.createChildScope(),\n'
        '$pad  mfeId: mfeId,\n'
        "$pad  routeName: '${route.path}',\n"
        '$pad  child: Builder(builder: (context) => ${routeCallExpression(className, route)}),\n'
        '$pad)';
  }

  void _writeParamExtraction(
    StringBuffer buffer,
    FacetdRouteSpec route,
    int matchIndex,
  ) {
    for (final param in route.parameters) {
      if (param.isContext) continue;

      if (param.isPathParam) {
        final groupName = param.extractedName;
        final raw = "match$matchIndex.namedGroup('$groupName')";
        final fallback = param.defaultValueCode;
        String expr;
        if (param.typeName.startsWith('int')) {
          expr = "int.tryParse($raw ?? '')";
          if (!param.isNullable) expr = '$expr ?? ${fallback ?? '0'}';
        } else if (param.typeName.startsWith('double')) {
          expr = "double.tryParse($raw ?? '')";
          if (!param.isNullable) expr = '$expr ?? ${fallback ?? '0.0'}';
        } else if (param.typeName.startsWith('bool')) {
          expr = param.isNullable
              ? "($raw == null ? null : $raw!.toLowerCase() == 'true')"
              : (fallback != null
                    ? "($raw == null ? $fallback : $raw!.toLowerCase() == 'true')"
                    : "($raw ?? '').toLowerCase() == 'true'");
        } else {
          expr = param.isNullable ? raw : "$raw ?? ${fallback ?? "''"}";
        }
        buffer.writeln('      final ${param.name} = $expr;');
      } else if (param.isQueryParam) {
        final queryKey = param.extractedName;
        if (param.typeName.startsWith('int')) {
          buffer.writeln(
            "      final ${param.name} = int.tryParse(uri.queryParameters['$queryKey'] ?? '') ?? 0;",
          );
        } else if (param.typeName.startsWith('double')) {
          buffer.writeln(
            "      final ${param.name} = double.tryParse(uri.queryParameters['$queryKey'] ?? '') ?? 0.0;",
          );
        } else if (param.typeName.startsWith('bool')) {
          buffer.writeln(
            "      final ${param.name} = (uri.queryParameters['$queryKey'] ?? '').toLowerCase() == 'true';",
          );
        } else {
          buffer.writeln(
            "      final ${param.name} = uri.queryParameters['$queryKey'] ?? '';",
          );
        }
      }
    }
  }
}
