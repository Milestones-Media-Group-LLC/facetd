import 'package:analyzer/dart/element/element.dart';
import 'package:source_gen/source_gen.dart';

import 'facetd_federation_emitter.dart';
import 'facetd_module_reader.dart';

/// One path segment in a generated [PageNodeSpec].
class DescriptorSegment {
  final bool isParam;
  final String value;

  /// `string`, `integer`, or `uuid`. Null on literals.
  final String? paramType;

  const DescriptorSegment.literal(this.value)
    : isParam = false,
      paramType = null;

  const DescriptorSegment.param(this.value, this.paramType) : isParam = true;
}

/// Emits `<module>.descriptor.g.dart` body: one inlined
/// `const FacetdGraphDescriptor`.
///
/// Every argument is a string literal, collection literal, dotted enum,
/// type name, or nested spec constructor. No other declarations, no
/// interpolation, no adjacent strings. Shared const fragments are forbidden;
/// [GraphDescriptorSurface] round-trips this text as the oracle.
class FacetdDescriptorEmitter {
  const FacetdDescriptorEmitter();

  String emit(FacetdModuleModel model) {
    final variable = descriptorName(model.mfeId, element: model.element);
    final buffer = StringBuffer();
    buffer.writeln(
      '// Eager graph spec for `${model.mfeId}`. Import this library '
      'instead of the deferred module.',
    );
    buffer.writeln('// ignore_for_file: depend_on_referenced_packages');
    buffer.writeln("import 'package:facetd_core/facetd_core.dart';");
    final imports =
        model.intents.map((intent) => intent.importUri).toSet().toList()
          ..sort();
    for (final uri in imports) {
      _rejectLiteral(uri, 'intent import', element: model.element);
      buffer.writeln("import '$uri';");
    }
    buffer.writeln();
    buffer.writeln(
      'const FacetdGraphDescriptor $variable = ${descriptorExpression(model)};',
    );
    return buffer.toString();
  }

  /// `catalog` → `catalogDescriptor`. Rejects ids that are not identifiers
  /// so the declaration stays a single name.
  static String descriptorName(String mfeId, {Element? element}) {
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(mfeId)) {
      throw InvalidGenerationSourceError(
        "mfe id '$mfeId' is not a Dart identifier; cannot name the descriptor.",
        todo:
            "Rename the @MicroFrontend id '$mfeId' to a valid Dart identifier (matching ^[A-Za-z_][A-Za-z0-9_]*\$).",
        element: element,
      );
    }
    return '${mfeId}Descriptor';
  }

  /// The const constructor expression, without a trailing semicolon.
  String descriptorExpression(FacetdModuleModel model) {
    _rejectLiteral(model.moduleUri, 'moduleUri', element: model.element);
    final buffer = StringBuffer('FacetdGraphDescriptor(');
    buffer.write("mfeId: '${model.mfeId}', ");
    buffer.write("moduleUri: '${model.moduleUri}', ");
    buffer.write('requires: {');
    buffer.write(
      model.requires.entries
          .map((entry) {
            _rejectLiteral(entry.key, 'requires key', element: model.element);
            _rejectLiteral(
              entry.value,
              'requires value',
              element: model.element,
            );
            return "'${entry.key}': '${entry.value}'";
          })
          .join(', '),
    );
    buffer.write('}, intents: {');
    final intentNames = <String>[];
    final seenIntents = <String>{};
    for (final intent in model.intents) {
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(intent.name)) {
        throw InvalidGenerationSourceError(
          "Intent '${intent.name}' is not a type identifier.",
          todo:
              "Use a valid Dart class identifier for intent '${intent.name}'.",
          element: model.element,
        );
      }
      if (seenIntents.add(intent.name)) intentNames.add(intent.name);
    }
    buffer.write(intentNames.join(', '));
    buffer.write('}, nodes: [');
    for (final route in model.routes) {
      buffer.write(_page(model, route));
      buffer.write(', ');
    }
    buffer.write('])');
    return buffer.toString();
  }

  String _page(FacetdModuleModel model, FacetdRouteSpec route) {
    final routeElement = model.routeElements[route.resolvedId] ?? model.element;
    final segments = segmentsFor(route, model.routes, element: routeElement);
    final kind = route.shell ? 'ShellNodeSpec' : 'PageNodeSpec';
    final buffer = StringBuffer('$kind(');
    _rejectLiteral(route.resolvedId, 'node id', element: routeElement);
    buffer.write("id: '${route.resolvedId}', ");
    final parent = route.parentId;
    if (parent != null) {
      _rejectLiteral(parent, 'parent id', element: routeElement);
      buffer.write("parent: '$parent', ");
    }
    if (route.requiredCaps.isNotEmpty) {
      final sortedCaps = route.requiredCaps.toList()..sort();
      final quotedCaps = sortedCaps
          .map((cap) {
            _rejectLiteral(cap, 'requiredCap', element: routeElement);
            return "'$cap'";
          })
          .join(', ');
      buffer.write('requiredCaps: {$quotedCaps}, ');
    }
    buffer.write('segments: [');
    for (final segment in segments) {
      if (!segment.isParam) {
        _rejectLiteral(segment.value, 'literal segment', element: routeElement);
        buffer.write("LiteralSegment('${segment.value}'), ");
      } else if (segment.paramType == null || segment.paramType == 'string') {
        buffer.write("ParamSegment('${segment.value}'), ");
      } else {
        buffer.write(
          "ParamSegment('${segment.value}', type: ParamType.${segment.paramType}), ",
        );
      }
    }
    buffer.write(']');
    if (!route.shell) {
      buffer.write(', transition: MicroTransition.${route.transition.name}');
    }
    buffer.write(')');
    return buffer.toString();
  }

  /// Path segments this page consumes. A child keeps only the suffix after
  /// its parent's path, because the matcher applies child patterns to the
  /// remainder.
  List<DescriptorSegment> segmentsFor(
    FacetdRouteSpec route,
    List<FacetdRouteSpec> routes, {
    Element? element,
  }) {
    final full = _tokenize(route, element: element);
    final parentId = route.parentId;
    if (parentId == null) return full;
    FacetdRouteSpec? parent;
    for (final candidate in routes) {
      if (candidate.resolvedId == parentId) parent = candidate;
    }
    if (parent == null) {
      throw InvalidGenerationSourceError(
        "Route '${route.resolvedId}' parent '$parentId' is not in this module.",
        todo:
            "Declare a @MicroRoute with id '$parentId' in this module or fix the parent reference.",
        element: element,
      );
    }
    final parentSegments = _tokenize(parent, element: element);
    if (full.length < parentSegments.length) {
      throw InvalidGenerationSourceError(
        "Route '${route.path}' is not under parent '${parent.path}'.",
        todo:
            "Ensure child route '${route.path}' starts with parent path '${parent.path}'.",
        element: element,
      );
    }
    for (var i = 0; i < parentSegments.length; i++) {
      final expected = parentSegments[i];
      final actual = full[i];
      if (expected.isParam != actual.isParam ||
          expected.value != actual.value) {
        throw InvalidGenerationSourceError(
          "Route '${route.path}' does not extend parent '${parent.path}'.",
          todo:
              "Align the prefix segments of '${route.path}' with parent route '${parent.path}'.",
          element: element,
        );
      }
    }
    return full.sublist(parentSegments.length);
  }

  List<DescriptorSegment> _tokenize(FacetdRouteSpec route, {Element? element}) {
    final params = {
      for (final param in route.parameters)
        if (param.isPathParam) param.extractedName: param,
    };
    final segments = <DescriptorSegment>[];
    final path = route.path;
    if (path.contains("'") || path.contains(r'$') || path.contains('\\')) {
      throw InvalidGenerationSourceError(
        "Route '$path' must be a single-quoted scanner literal.",
        todo:
            "Remove single quotes, '\$' interpolation, and backslashes from @MicroRoute path '$path'.",
        element: element,
      );
    }
    var cursor = 0;
    for (final match in FacetdFederationEmitter.segmentToken.allMatches(path)) {
      final literal = path.substring(cursor, match.start);
      for (final piece in literal.split('/')) {
        if (piece.isNotEmpty) segments.add(DescriptorSegment.literal(piece));
      }
      final kind = match.group(1)!;
      final name = match.group(2)!;
      final optional = match.group(3) != null;
      if (optional || kind == '*') {
        throw InvalidGenerationSourceError(
          "Route '$path' uses an optional or catch-all segment. "
          'The graph only has literal, string, integer and uuid segments.',
          todo:
              "Replace optional ('?') or catch-all ('*') segments in '$path' with explicit literal or typed ':param' segments.",
          element: element,
        );
      }
      final param = params[name];
      segments.add(DescriptorSegment.param(name, _paramType(param)));
      cursor = match.end;
    }
    final tail = path.substring(cursor);
    for (final piece in tail.split('/')) {
      if (piece.isNotEmpty) segments.add(DescriptorSegment.literal(piece));
    }
    return segments;
  }

  String _paramType(FacetdParamSpec? param) {
    final bare = (param?.typeName ?? 'String').replaceAll('?', '');
    if (bare == 'int') return 'integer';
    if (bare == 'Uuid') return 'uuid';
    return 'string';
  }

  void _rejectLiteral(String value, String label, {Element? element}) {
    if (value.contains("'") || value.contains(r'$') || value.contains('\\')) {
      throw InvalidGenerationSourceError(
        "$label must not contain quotes, '\$' or backslashes.",
        todo: "Remove single quotes, '\$', and backslashes from $label.",
        element: element,
      );
    }
  }
}
