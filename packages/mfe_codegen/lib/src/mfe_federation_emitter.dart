import 'package:mfe_annotations/mfe_annotations.dart';

/// Describes one `@MicroRoute` builder method discovered on an MFE class.
class MfeRouteSpec {
  final String methodName;
  final bool isStatic;
  final String path;
  final MicroTransition transition;
  final List<MfeParamSpec> parameters;

  /// Descriptor / builders-map id. Null uses [methodName].
  final String? nodeId;

  /// Id of the parent node in the same module.
  final String? parentId;

  /// When true, emit a ShellNodeSpec instead of a PageNodeSpec.
  final bool shell;

  const MfeRouteSpec({
    required this.methodName,
    required this.isStatic,
    required this.path,
    this.transition = MicroTransition.native,
    this.parameters = const [],
    this.nodeId,
    this.parentId,
    this.shell = false,
  });

  /// Id written into the descriptor and the builders map.
  String get resolvedId {
    final id = nodeId;
    if (id == null || id.isEmpty) return methodName;
    return id;
  }
}

/// Describes one parameter of a `@MicroRoute` builder method.
class MfeParamSpec {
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

  const MfeParamSpec({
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
  const MfeParamSpec.context()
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
/// routes, per-route child scopes, `MicroBoundary` wrapping) can be unit
/// tested without running a full `build_runner` build.
class MfeFederationEmitter {
  const MfeFederationEmitter();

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
    required List<MfeRouteSpec> routes,
    required bool hasOnRegisterHook,
    Map<String, String> requires = const {},
  }) {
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
    buffer.writeln();
    _writeBuilders(buffer, className, routes);
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  void registerOnBus(MicroContractBus bus) {');
    if (hasOnRegisterHook) {
      buffer.writeln('    $className.$onRegisterHook(bus);');
    } else {
      buffer.writeln(
        '    // No `static void $onRegisterHook(MicroContractBus bus)` hook declared on $className.',
      );
    }
    buffer.writeln('  }');
    buffer.writeln();

    // handleRoute
    buffer.writeln(
      "  @Deprecated('Legacy pageless route. Prefer buildPage. Removed in M18.')",
    );
    buffer.writeln('  @override');
    buffer.writeln(
      '  Widget? handleRoute(String path, BuildContext context) {',
    );
    buffer.writeln('    final uri = Uri.parse(path);');
    buffer.writeln('    final normalizedPath = uri.path;');
    buffer.writeln();
    for (var i = 0; i < routes.length; i++) {
      final route = routes[i];
      buffer.writeln(
        "    final match$i = RegExp(r'${pathToRegex(route)}').firstMatch(normalizedPath);",
      );
      buffer.writeln('    if (match$i != null) {');
      _writeParamExtraction(buffer, route, i);
      buffer.writeln(
        '      return ${_pageWidget(className, route, indent: 6)};',
      );
      buffer.writeln('    }');
    }
    buffer.writeln('    return null;');
    buffer.writeln('  }');
    buffer.writeln();

    // onGenerateRoute
    buffer.writeln(
      "  @Deprecated('Legacy pageless route. Prefer buildPage. Removed in M18.')",
    );
    buffer.writeln('  @override');
    buffer.writeln(
      '  Route<dynamic>? onGenerateRoute(RouteSettings settings) {',
    );
    buffer.writeln('    final name = settings.name;');
    buffer.writeln('    if (name == null) return null;');
    buffer.writeln('    final uri = Uri.parse(name);');
    buffer.writeln('    final normalizedPath = uri.path;');
    buffer.writeln();
    for (var i = 0; i < routes.length; i++) {
      final route = routes[i];
      buffer.writeln(
        "    final match$i = RegExp(r'${pathToRegex(route)}').firstMatch(normalizedPath);",
      );
      buffer.writeln('    if (match$i != null) {');
      _writeParamExtraction(buffer, route, i);
      buffer.writeln('      return ${_routeExpression(className, route)};');
      buffer.writeln('    }');
    }
    buffer.writeln('    return null;');
    buffer.writeln('  }');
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
        "    final match$i = RegExp(r'${pathToRegex(route)}').firstMatch(normalizedPath);",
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
        '        child: ${_pageWidget(className, route, indent: 8)},',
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
    List<MfeRouteSpec> routes,
  ) {
    buffer.writeln(
      '  static final Map<String, MicroRouteBuilder> builders = {',
    );
    for (final route in routes) {
      buffer.writeln(
        "    '${route.resolvedId}': (context, params) => ${_buildersCall(className, route)},",
      );
    }
    buffer.writeln('  };');
  }

  String _buildersCall(String className, MfeRouteSpec route) {
    final callTarget = route.isStatic
        ? '$className.${route.methodName}'
        : '$className().${route.methodName}';
    final callArgs = route.parameters
        .map((param) {
          if (param.isContext) return 'context';
          final value = _paramRead(param);
          if (param.isNamed) return '${param.name}: $value';
          return value;
        })
        .join(', ');
    return '$callTarget($callArgs)';
  }

  String _paramRead(MfeParamSpec param) {
    final bare = param.typeName.replaceAll('?', '');
    final key = param.extractedName;
    if (param.defaultValueCode != null) {
      return "(params['$key'] as $bare?) ?? ${param.defaultValueCode}";
    }
    return "params['$key'] as ${param.typeName}";
  }

  /// Builds the anchored regex (with named groups) that matches [route].
  String pathToRegex(MfeRouteSpec route) {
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

  String _callExpression(String className, MfeRouteSpec route) {
    final callTarget = route.isStatic
        ? '$className.${route.methodName}'
        : '$className().${route.methodName}';
    final callArgs = route.parameters
        .map((p) {
          if (p.isContext) return 'context';
          if (p.isNamed) return '${p.name}: ${p.name}';
          return p.name;
        })
        .join(', ');
    return '$callTarget($callArgs)';
  }

  /// The `MicroBoundary`-wrapped page widget for [route]; the boundary is
  /// tagged with the federation's `mfeId` and the route pattern so fault
  /// reports identify their origin.
  String _pageWidget(
    String className,
    MfeRouteSpec route, {
    required int indent,
  }) {
    final pad = ' ' * indent;
    return 'MicroBoundary(\n'
        '$pad  scope: scope.createChildScope(),\n'
        '$pad  mfeId: mfeId,\n'
        "$pad  routeName: '${route.path}',\n"
        '$pad  child: Builder(builder: (context) => ${_callExpression(className, route)}),\n'
        '$pad)';
  }

  /// A transition-aware `Route<dynamic>` for [route].
  String _routeExpression(String className, MfeRouteSpec route) {
    final page = _pageWidget(className, route, indent: 8);
    return switch (route.transition) {
      MicroTransition.native =>
        'MaterialPageRoute<dynamic>(\n'
            '        settings: settings,\n'
            '        builder: (context) => $page,\n'
            '      )',
      MicroTransition.fade =>
        'PageRouteBuilder<dynamic>(\n'
            '        settings: settings,\n'
            '        transitionDuration: const Duration(milliseconds: 250),\n'
            '        reverseTransitionDuration: const Duration(milliseconds: 250),\n'
            '        pageBuilder: (context, animation, secondaryAnimation) => $page,\n'
            '        transitionsBuilder: (context, animation, secondaryAnimation, child) =>\n'
            '            FadeTransition(opacity: animation, child: child),\n'
            '      )',
      MicroTransition.modal =>
        'PageRouteBuilder<dynamic>(\n'
            '        settings: settings,\n'
            '        fullscreenDialog: true,\n'
            '        transitionDuration: const Duration(milliseconds: 300),\n'
            '        reverseTransitionDuration: const Duration(milliseconds: 250),\n'
            '        pageBuilder: (context, animation, secondaryAnimation) => $page,\n'
            '        transitionsBuilder: (context, animation, secondaryAnimation, child) =>\n'
            '            SlideTransition(\n'
            '              position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(\n'
            '                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),\n'
            '              ),\n'
            '              child: child,\n'
            '            ),\n'
            '      )',
      MicroTransition.none =>
        'PageRouteBuilder<dynamic>(\n'
            '        settings: settings,\n'
            '        transitionDuration: Duration.zero,\n'
            '        reverseTransitionDuration: Duration.zero,\n'
            '        pageBuilder: (context, animation, secondaryAnimation) => $page,\n'
            '      )',
    };
  }

  void _writeParamExtraction(
    StringBuffer buffer,
    MfeRouteSpec route,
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
