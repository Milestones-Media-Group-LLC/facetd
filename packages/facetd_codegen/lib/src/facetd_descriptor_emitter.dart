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
    final variable = descriptorName(model.mfeId);
    final buffer = StringBuffer();
    buffer.writeln(
      '// Eager graph spec for `${model.mfeId}`. Import this library '
      'instead of the deferred module.',
    );
    buffer.writeln(
      "import 'package:facetd_annotations/facetd_annotations.dart';",
    );
    final imports =
        model.intents.map((intent) => intent.importUri).toSet().toList()
          ..sort();
    for (final uri in imports) {
      _rejectLiteral(uri, 'intent import');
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
  static String descriptorName(String mfeId) {
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(mfeId)) {
      throw ArgumentError(
        "mfe id '$mfeId' is not a Dart identifier; cannot name the descriptor.",
      );
    }
    return '${mfeId}Descriptor';
  }

  /// The const constructor expression, without a trailing semicolon.
  String descriptorExpression(FacetdModuleModel model) {
    _rejectLiteral(model.moduleUri, 'moduleUri');
    final buffer = StringBuffer('FacetdGraphDescriptor(');
    buffer.write("mfeId: '${model.mfeId}', ");
    buffer.write("moduleUri: '${model.moduleUri}', ");
    buffer.write('requires: {');
    buffer.write(
      model.requires.entries
          .map((entry) {
            _rejectLiteral(entry.key, 'requires key');
            _rejectLiteral(entry.value, 'requires value');
            return "'${entry.key}': '${entry.value}'";
          })
          .join(', '),
    );
    buffer.write('}, intents: {');
    final intentNames = <String>[];
    final seenIntents = <String>{};
    for (final intent in model.intents) {
      if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(intent.name)) {
        throw ArgumentError(
          "Intent '${intent.name}' is not a type identifier.",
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
    final segments = segmentsFor(route, model.routes);
    final kind = route.shell ? 'ShellNodeSpec' : 'PageNodeSpec';
    final buffer = StringBuffer('$kind(');
    _rejectLiteral(route.resolvedId, 'node id');
    buffer.write("id: '${route.resolvedId}', ");
    final parent = route.parentId;
    if (parent != null) {
      _rejectLiteral(parent, 'parent id');
      buffer.write("parent: '$parent', ");
    }
    if (route.requiredCaps.isNotEmpty) {
      final sortedCaps = route.requiredCaps.toList()..sort();
      final quotedCaps = sortedCaps
          .map((cap) {
            _rejectLiteral(cap, 'requiredCap');
            return "'$cap'";
          })
          .join(', ');
      buffer.write('requiredCaps: {$quotedCaps}, ');
    }
    buffer.write('segments: [');
    for (final segment in segments) {
      if (!segment.isParam) {
        _rejectLiteral(segment.value, 'literal segment');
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
    List<FacetdRouteSpec> routes,
  ) {
    final full = _tokenize(route);
    final parentId = route.parentId;
    if (parentId == null) return full;
    FacetdRouteSpec? parent;
    for (final candidate in routes) {
      if (candidate.resolvedId == parentId) parent = candidate;
    }
    if (parent == null) {
      throw ArgumentError(
        "Route '${route.resolvedId}' parent '$parentId' is not in this module.",
      );
    }
    final parentSegments = _tokenize(parent);
    if (full.length < parentSegments.length) {
      throw ArgumentError(
        "Route '${route.path}' is not under parent '${parent.path}'.",
      );
    }
    for (var i = 0; i < parentSegments.length; i++) {
      final expected = parentSegments[i];
      final actual = full[i];
      if (expected.isParam != actual.isParam ||
          expected.value != actual.value) {
        throw ArgumentError(
          "Route '${route.path}' does not extend parent '${parent.path}'.",
        );
      }
    }
    return full.sublist(parentSegments.length);
  }

  List<DescriptorSegment> _tokenize(FacetdRouteSpec route) {
    final params = {
      for (final param in route.parameters)
        if (param.isPathParam) param.extractedName: param,
    };
    final segments = <DescriptorSegment>[];
    final path = route.path;
    if (path.contains("'") || path.contains(r'$') || path.contains('\\')) {
      throw ArgumentError(
        "Route '$path' must be a single-quoted scanner literal.",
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
        throw ArgumentError(
          "Route '$path' uses an optional or catch-all segment. "
          'The graph only has literal, string, integer and uuid segments.',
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

  void _rejectLiteral(String value, String label) {
    if (value.contains("'") || value.contains(r'$') || value.contains('\\')) {
      throw ArgumentError(
        "$label must not contain quotes, '\$' or backslashes.",
      );
    }
  }
}
