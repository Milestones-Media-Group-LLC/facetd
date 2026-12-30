import 'package:facetd_core/facetd_core.dart';

/// Name of the optional static self-registration hook on a `@MicroFrontend`
/// module class.
const String facetdOnRegisterHook = 'onRegister';

/// Matches `:name`, `:name?` (optional) and `*name` (catch-all) tokens in
/// `@MicroRoute` path templates.
final RegExp facetdSegmentToken = RegExp(
  r'([:*])([a-zA-Z_][a-zA-Z0-9_]*)(\?)?',
);

/// Default regex for a path segment based on the Dart parameter type.
String inferSegmentPattern(String typeName, bool isCatchAll) {
  if (isCatchAll) return '.*';
  if (typeName.startsWith('int')) return r'-?\d+';
  if (typeName.startsWith('double')) return r'-?\d+(?:\.\d+)?';
  if (typeName.startsWith('bool')) return 'true|false';
  return '[^/?#]+';
}

/// Produces a demo path for [path] (`/x/:id` -> `/x/demo-id`), used by
/// sandbox quick-launch chips.
String demoPath(String path) {
  return path.replaceAllMapped(
    facetdSegmentToken,
    (match) => 'demo-${match.group(2)}',
  );
}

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

/// Emits local variable extraction and coercion statements for every
/// non-context parameter of [route] inside a `(context, params)` route builder.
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

/// Emits a safe runtime coercion expression converting [raw] to [param]'s Dart
/// type, respecting nullability and default values.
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

/// Builds the Dart invocation expression calling [route]'s builder method on
/// [className].
String routeCallExpression(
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

/// Emits the `@override void registerOnBus(MicroContractBus bus)` method for a
/// generated federation class.
void writeRegisterOnBusMethod(
  StringBuffer buffer, {
  required String targetClassName,
  required bool hasOnRegisterHook,
  required bool onRegisterTakesScope,
  String? noHookComment,
}) {
  buffer.writeln('  @override');
  buffer.writeln('  void registerOnBus(MicroContractBus bus) {');
  if (hasOnRegisterHook) {
    final args = onRegisterTakesScope ? 'bus, scope' : 'bus';
    buffer.writeln('    $targetClassName.$facetdOnRegisterHook($args);');
  } else {
    final comment =
        noHookComment ??
        'No `static void $facetdOnRegisterHook(MicroContractBus bus)` hook declared on $targetClassName.';
    buffer.writeln('    // $comment');
  }
  buffer.writeln('  }');
}
