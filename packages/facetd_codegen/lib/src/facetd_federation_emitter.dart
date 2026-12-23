import 'package:facetd_core/facetd_core.dart';

/// Describes one `@MicroRoute` builder method discovered on an MFE class.
class FacetdRouteSpec {
  final String methodName;
  final bool isStatic;
  final String path;
  final MicroTransition transition;
  final List<FacetdParamSpec> parameters;

  /// Descriptor / builders-map id. Null uses [methodName].
  final String? nodeId;

  /// Id of the parent node in the same module.
  final String? parentId;

  /// When true, emit a ShellNodeSpec instead of a PageNodeSpec.
  final bool shell;

  /// Static capability names required to activate this route.
  final Set<String> requiredCaps;

  /// True when the method returns a `FacetdViewController<T>` rather than a widget.
  final bool isViewController;

  const FacetdRouteSpec({
    required this.methodName,
    required this.isStatic,
    required this.path,
    this.transition = MicroTransition.native,
    this.parameters = const [],
    this.nodeId,
    this.parentId,
    this.shell = false,
    this.requiredCaps = const {},
    this.isViewController = false,
  });

  /// Id written into the descriptor and the builders map.
  String get resolvedId {
    final id = nodeId;
    if (id == null || id.isEmpty) return methodName;
    return id;
  }
}

/// Describes one parameter of a `@MicroRoute` builder method.
class FacetdParamSpec {
  /// Dart parameter name.
  final String name;

  /// Path segment / query key the value is extracted from.
  final String extractedName;

  /// Display string of the parameter type (e.g. `String`, `int?`).
  final String typeName;
  final bool isContext;
  final bool isPathParam;
  final bool isQueryParam;
  final bool isNamed;
  final bool isNullable;
  final String? defaultValueCode;

  /// Regex (without anchors) the path segment must match.
  final String? segmentPattern;

  const FacetdParamSpec({
    required this.name,
    required this.extractedName,
    required this.typeName,
    this.isContext = false,
    this.isPathParam = false,
    this.isQueryParam = false,
    this.isNamed = false,
    this.isNullable = false,
    this.defaultValueCode,
    this.segmentPattern,
  });

  /// Convenience constructor for the `BuildContext context` parameter.
  const FacetdParamSpec.context()
    : this(
        name: 'context',
        extractedName: 'context',
        typeName: 'BuildContext',
        isContext: true,
      );
}

/// Emits the Dart source of a `$<Class>Federation` from route metadata.
///
/// Kept free of `analyzer`/`build` types so the emitted shape (transition
/// pages, per-route child scopes, `MicroBoundary` wrapping) can be unit
/// tested without running a full `build_runner` build.
class FacetdFederationEmitter {
  const FacetdFederationEmitter();

  /// Name of the optional static self-registration hook on the module class.
  static const onRegisterHook = 'onRegister';

  /// Matches `:name`, `:name?` (optional) and `*name` (catch-all) tokens.
  static final segmentToken = RegExp(r'([:*])([a-zA-Z_][a-zA-Z0-9_]*)(\?)?');

  /// Default regex for a path segment based on the Dart parameter type.
  static String inferSegmentPattern(String typeName, bool isCatchAll) {
    if (isCatchAll) return '.*';
    if (typeName.startsWith('int')) return r'-?\d+';
    if (typeName.startsWith('double')) return r'-?\d+(?:\.\d+)?';
    if (typeName.startsWith('bool')) return 'true|false';
    return '[^/?#]+';
  }

  /// Produces a demo path for [path] (`/x/:id` → `/x/demo-id`), used by the
  /// sandbox quick-launch chips.
  static String demoPath(String path) {
    return path.replaceAllMapped(
      segmentToken,
      (match) => 'demo-${match.group(2)}',
    );
  }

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
      final factoryCall = buildRouteCallExpression(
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
        '$pad  child: Builder(builder: (context) => ${buildRouteCallExpression(className, route)}),\n'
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

/// Writes `registerOnBus(MicroContractBus bus)` for a generated federation
/// class.
void writeRegisterOnBusMethod(
  StringBuffer buffer, {
  required String targetClassName,
  required bool hasOnRegisterHook,
  bool onRegisterTakesScope = false,
  String onRegisterHook = FacetdFederationEmitter.onRegisterHook,
}) {
  buffer.writeln('  @override');
  buffer.writeln('  void registerOnBus(MicroContractBus bus) {');
  if (hasOnRegisterHook) {
    final args = onRegisterTakesScope ? 'bus, scope' : 'bus';
    buffer.writeln('    $targetClassName.$onRegisterHook($args);');
  } else {
    buffer.writeln(
      '    // No `static void $onRegisterHook(MicroContractBus bus)` hook declared on $targetClassName.',
    );
  }
  buffer.writeln('  }');
}

/// Emits local parameter extraction and coercion statements for a route
/// builder's `params` map.
void writeBuilderParamExtraction(StringBuffer buffer, FacetdRouteSpec route) {
  var rawIndex = 0;
  for (final param in route.parameters) {
    if (param.isContext) continue;
    final rawName = 'raw${rawIndex++}';
    buffer.writeln("      final $rawName = params['${param.extractedName}'];");
    buffer.writeln(
      '      final ${param.name} = ${coerceRouteParam(param, rawName)};',
    );
  }
}

/// Returns a Dart expression that safely coerces [raw] to [param]'s declared
/// type with nullability and default-value fallbacks.
String coerceRouteParam(FacetdParamSpec param, String raw) {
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
  if (fallback != null) {
    return '($raw as $bare?) ?? $fallback';
  }
  return '$raw as ${param.typeName}';
}

/// Builds the Dart invocation expression for a `@MicroRoute` method on
/// [className].
String buildRouteCallExpression(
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
