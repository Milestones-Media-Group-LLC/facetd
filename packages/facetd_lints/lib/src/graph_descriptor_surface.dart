import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

/// Unresolved-AST view of one `*.descriptor.g.dart` library.
///
/// Sibling of [ContractSurface]. The file walk opts `*.descriptor.g.dart` in
/// and ignores every other `*.g.dart`. Workspace rules (IdClash,
/// DanglingAddress, the import whitelist) stay in the scanner; this type only
/// reads the const graph the descriptor builder emitted.
class GraphDescriptorSurface {
  final String? variableName;
  final String? mfeId;
  final String? moduleUri;
  final Map<String, String> requires;
  final List<String> intents;
  final List<String> imports;
  final List<GraphNodeSurface> nodes;
  final String? defaultPolicy;
  final List<String> problems;

  const GraphDescriptorSurface({
    required this.variableName,
    required this.mfeId,
    required this.moduleUri,
    required this.requires,
    required this.intents,
    required this.imports,
    required this.nodes,
    required this.defaultPolicy,
    this.problems = const [],
  });

  /// True only for the descriptor builder's output, not `.mfe.g.dart` or
  /// other generated Dart.
  static bool isDescriptorPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final slash = normalized.lastIndexOf('/');
    final name = slash == -1 ? normalized : normalized.substring(slash + 1);
    return name.endsWith('.descriptor.g.dart');
  }

  /// Reads every descriptor under [packagePath]`/lib`.
  ///
  /// Other generated files are skipped. More than one descriptor is reported
  /// as a problem; the first file's spec is still returned.
  static GraphDescriptorSurface extract(Directory packagePath) {
    final libDir = Directory('${packagePath.path}/lib');
    final sources = <String>[];
    if (libDir.existsSync()) {
      final files =
          libDir
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()
              .where((file) => isDescriptorPath(file.path))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      sources.addAll(files.map((file) => file.readAsStringSync()));
    }
    return fromSources(sources);
  }

  /// Parses one descriptor library per source string.
  static GraphDescriptorSurface fromSources(Iterable<String> sources) {
    final libraries = sources.toList();
    if (libraries.isEmpty) {
      return const GraphDescriptorSurface(
        variableName: null,
        mfeId: null,
        moduleUri: null,
        requires: {},
        intents: [],
        imports: [],
        nodes: [],
        defaultPolicy: null,
        problems: ['No descriptor source.'],
      );
    }
    final parsed = [for (final source in libraries) _parse(source)];
    if (parsed.length == 1) return parsed.single;
    return GraphDescriptorSurface(
      variableName: parsed.first.variableName,
      mfeId: parsed.first.mfeId,
      moduleUri: parsed.first.moduleUri,
      requires: parsed.first.requires,
      intents: parsed.first.intents,
      imports: parsed.first.imports,
      nodes: parsed.first.nodes,
      defaultPolicy: parsed.first.defaultPolicy,
      problems: [
        'Expected one descriptor library, found ${parsed.length}.',
        for (final surface in parsed) ...surface.problems,
      ],
    );
  }

  static GraphDescriptorSurface _parse(String source) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final problems = <String>[];
    final imports = <String>[];
    for (final directive in unit.directives.whereType<ImportDirective>()) {
      if (directive.deferredKeyword != null) {
        problems.add('Deferred imports are not allowed in a descriptor.');
      }
      if (directive.combinators.isNotEmpty) {
        problems.add('Import combinators are not allowed in a descriptor.');
      }
      final uri = directive.uri.stringValue;
      if (uri == null) {
        problems.add('Import URI is not a string literal.');
      } else {
        imports.add(uri);
      }
    }

    String? variableName;
    String? mfeId;
    String? moduleUri;
    var requires = const <String, String>{};
    var intents = const <String>[];
    var nodes = const <GraphNodeSurface>[];
    String? defaultPolicy;
    var descriptors = 0;

    for (final declaration in unit.declarations) {
      if (declaration is! TopLevelVariableDeclaration) {
        problems.add('Descriptor library has an extra top-level declaration.');
        continue;
      }
      for (final variable in declaration.variables.variables) {
        if (!_isDescriptor(declaration.variables, variable)) {
          problems.add(
            "Extra top-level '${variable.name.lexeme}' is not an "
            'FacetdGraphDescriptor.',
          );
          continue;
        }
        descriptors++;
        if (descriptors > 1) {
          problems.add('More than one FacetdGraphDescriptor.');
          continue;
        }
        variableName = variable.name.lexeme;
        final initializer = variable.initializer;
        if (initializer == null) {
          problems.add('FacetdGraphDescriptor has no initializer.');
          continue;
        }
        final call = _asCall(initializer);
        if (call == null || call.name != 'FacetdGraphDescriptor') {
          problems.add(
            'FacetdGraphDescriptor initializer is not a constructor.',
          );
          continue;
        }
        final args = _splitArgs(call, problems, 'FacetdGraphDescriptor');
        _rejectUnknown(
          args.named.keys,
          _descriptorArgs,
          problems,
          'FacetdGraphDescriptor',
        );
        mfeId = _string(args.named['mfeId'], problems, 'mfeId');
        moduleUri = _string(args.named['moduleUri'], problems, 'moduleUri');
        requires = _stringMap(args.named['requires'], problems, 'requires');
        intents = _typeSet(args.named['intents'], problems, 'intents');
        nodes = _nodes(args.named['nodes'], problems);
        defaultPolicy = _enumSuffix(
          args.named['defaultPolicy'],
          problems,
          'defaultPolicy',
          'FacetdLoadPolicy',
        );
      }
    }
    if (descriptors == 0) {
      problems.add('Missing FacetdGraphDescriptor.');
    }

    return GraphDescriptorSurface(
      variableName: variableName,
      mfeId: mfeId,
      moduleUri: moduleUri,
      requires: requires,
      intents: intents,
      imports: imports,
      nodes: nodes,
      defaultPolicy: defaultPolicy,
      problems: problems,
    );
  }

  /// Serializes this descriptor surface to a deterministic JSON object.
  Map<String, Object?> toJson({String? path}) => {
    'path': ?path,
    'variableName': variableName,
    'mfeId': mfeId,
    'moduleUri': moduleUri,
    'requires': requires,
    'intents': intents,
    'imports': imports,
    'defaultPolicy': defaultPolicy,
    'nodes': [for (final node in nodes) node.toJson()],
    if (problems.isNotEmpty) 'problems': problems,
  };

  static const _descriptorArgs = {
    'mfeId',
    'moduleUri',
    'requires',
    'intents',
    'nodes',
    'defaultPolicy',
  };

  static bool _isDescriptor(
    VariableDeclarationList list,
    VariableDeclaration variable,
  ) {
    final type = list.type;
    if (type is NamedType && type.name.lexeme == 'FacetdGraphDescriptor') {
      return true;
    }
    final call = variable.initializer == null
        ? null
        : _asCall(variable.initializer!);
    return call?.name == 'FacetdGraphDescriptor';
  }
}

/// One node inside a [GraphDescriptorSurface].
class GraphNodeSurface {
  /// `page`, `mount`, `redirect`, `group`, or `shell`.
  final String kind;
  final String? id;
  final String? parent;
  final List<GraphSegmentSurface> segments;
  final String? transition;
  final String? addressId;
  final String? toNodeId;
  final List<String> requiredCaps;
  final List<String> maskCaps;
  final List<String> deniedCaps;
  final String? restorationPrefix;

  const GraphNodeSurface({
    required this.kind,
    required this.id,
    required this.parent,
    required this.segments,
    required this.transition,
    required this.addressId,
    required this.toNodeId,
    required this.requiredCaps,
    this.maskCaps = const [],
    this.deniedCaps = const [],
    required this.restorationPrefix,
  });

  Map<String, Object?> toJson() => {
    'kind': kind,
    'id': id,
    if (parent != null) 'parent': parent,
    'segments': [for (final segment in segments) segment.toJson()],
    if (transition != null) 'transition': transition,
    if (addressId != null) 'addressId': addressId,
    if (toNodeId != null) 'toNodeId': toNodeId,
    if (requiredCaps.isNotEmpty) 'requiredCaps': requiredCaps,
    if (maskCaps.isNotEmpty) 'maskCaps': maskCaps,
    if (deniedCaps.isNotEmpty) 'deniedCaps': deniedCaps,
    if (restorationPrefix != null) 'restorationPrefix': restorationPrefix,
  };
}

/// One path segment inside a [GraphNodeSurface].
class GraphSegmentSurface {
  final bool isParam;
  final String value;

  /// `string`, `integer`, or `uuid` for parameters. Null for literals.
  final String? paramType;

  const GraphSegmentSurface.literal(this.value)
    : isParam = false,
      paramType = null;

  const GraphSegmentSurface.param(this.value, this.paramType) : isParam = true;

  Map<String, Object?> toJson() => {
    'kind': isParam ? 'param' : 'literal',
    'value': value,
    if (paramType != null) 'paramType': paramType,
  };
}

class _Call {
  final String name;
  final NodeList<Argument> arguments;

  const _Call(this.name, this.arguments);
}

class _Args {
  final List<Expression> positional;
  final Map<String, Expression> named;

  const _Args(this.positional, this.named);
}

/// `Foo(...)` is a [MethodInvocation] on the unresolved AST. `const Foo(...)`
/// is an [InstanceCreationExpression]. Both are the same spec.
_Call? _asCall(Expression expression) {
  if (expression is InstanceCreationExpression) {
    if (expression.constructorName.name != null) return null;
    return _Call(
      expression.constructorName.type.name.lexeme,
      expression.argumentList.arguments,
    );
  }
  if (expression is MethodInvocation && expression.target == null) {
    return _Call(expression.methodName.name, expression.argumentList.arguments);
  }
  return null;
}

_Args _splitArgs(_Call call, List<String> problems, String label) {
  final positional = <Expression>[];
  final named = <String, Expression>{};
  for (final argument in call.arguments) {
    if (argument is NamedArgument) {
      named[argument.name.lexeme] = argument.argumentExpression;
    } else {
      positional.add(argument.argumentExpression);
    }
  }
  if (positional.isNotEmpty && label == 'FacetdGraphDescriptor') {
    problems.add('$label does not take positional arguments.');
  }
  return _Args(positional, named);
}

void _rejectUnknown(
  Iterable<String> actual,
  Set<String> allowed,
  List<String> problems,
  String label,
) {
  for (final name in actual) {
    if (!allowed.contains(name)) {
      problems.add("$label has unexpected argument '$name'.");
    }
  }
}

String? _string(Expression? expression, List<String> problems, String label) {
  if (expression == null) {
    problems.add('$label is missing.');
    return null;
  }
  if (expression is SimpleStringLiteral) return expression.value;
  if (expression is StringInterpolation) {
    problems.add('$label uses string interpolation.');
    return null;
  }
  if (expression is AdjacentStrings) {
    problems.add('$label uses adjacent strings.');
    return null;
  }
  if (expression is SimpleIdentifier || expression is PrefixedIdentifier) {
    problems.add('$label is a bare reference.');
    return null;
  }
  problems.add('$label is not a string literal.');
  return null;
}

Map<String, String> _stringMap(
  Expression? expression,
  List<String> problems,
  String label,
) {
  if (expression == null) return const {};
  if (expression is! SetOrMapLiteral) {
    problems.add('$label is not a map literal.');
    return const {};
  }
  final map = <String, String>{};
  for (final element in expression.elements) {
    if (element is! MapLiteralEntry) {
      problems.add('$label is not a string map literal.');
      return map;
    }
    final key = _string(element.key, problems, '$label key');
    final value = _string(element.value, problems, '$label value');
    if (key != null && value != null) map[key] = value;
  }
  return map;
}

List<String> _typeSet(
  Expression? expression,
  List<String> problems,
  String label,
) {
  if (expression == null) return const [];
  if (expression is! SetOrMapLiteral) {
    problems.add('$label is not a set literal.');
    return const [];
  }
  final names = <String>[];
  for (final element in expression.elements) {
    if (element is MapLiteralEntry) {
      problems.add('$label is a map, not a set of types.');
      continue;
    }
    if (element is! Expression) {
      problems.add('$label has a non-literal element.');
      continue;
    }
    if (element is SimpleIdentifier) {
      names.add(element.name);
    } else {
      problems.add('$label element is not a type identifier.');
    }
  }
  return names;
}

List<GraphNodeSurface> _nodes(Expression? expression, List<String> problems) {
  if (expression == null) {
    problems.add('nodes is missing.');
    return const [];
  }
  if (expression is! ListLiteral) {
    problems.add('nodes is not a list literal.');
    return const [];
  }
  final nodes = <GraphNodeSurface>[];
  for (final element in expression.elements) {
    if (element is! Expression) {
      problems.add('nodes has a non-literal element.');
      continue;
    }
    final call = _asCall(element);
    if (call == null) {
      problems.add('Node is not a spec constructor.');
      continue;
    }
    final node = _node(call, problems);
    if (node != null) nodes.add(node);
  }
  return nodes;
}

const _nodeArgs = {
  'id',
  'parent',
  'requiredCaps',
  'maskCaps',
  'deniedCaps',
  'segments',
  'transition',
  'restorationPrefix',
  'addressId',
  'toNodeId',
};

GraphNodeSurface? _node(_Call call, List<String> problems) {
  final kind = switch (call.name) {
    'PageNodeSpec' => 'page',
    'MountNodeSpec' => 'mount',
    'RedirectNodeSpec' => 'redirect',
    'GroupNodeSpec' => 'group',
    'ShellNodeSpec' => 'shell',
    _ => null,
  };
  if (kind == null) {
    problems.add("Unknown node constructor '${call.name}'.");
    return null;
  }
  final args = _splitArgs(call, problems, call.name);
  if (args.positional.isNotEmpty) {
    problems.add('${call.name} does not take positional arguments.');
  }
  _rejectUnknown(args.named.keys, _nodeArgs, problems, call.name);
  return GraphNodeSurface(
    kind: kind,
    id: _string(args.named['id'], problems, '${call.name}.id'),
    parent: args.named.containsKey('parent')
        ? _string(args.named['parent'], problems, '${call.name}.parent')
        : null,
    segments: _segments(args.named['segments'], problems, call.name),
    transition: _enumSuffix(
      args.named['transition'],
      problems,
      '${call.name}.transition',
      'MicroTransition',
    ),
    addressId: args.named.containsKey('addressId')
        ? _string(args.named['addressId'], problems, '${call.name}.addressId')
        : null,
    toNodeId: args.named.containsKey('toNodeId')
        ? _string(args.named['toNodeId'], problems, '${call.name}.toNodeId')
        : null,
    requiredCaps: _stringSet(
      args.named['requiredCaps'],
      problems,
      '${call.name}.requiredCaps',
    ),
    maskCaps: _stringSet(
      args.named['maskCaps'],
      problems,
      '${call.name}.maskCaps',
    ),
    deniedCaps: _stringSet(
      args.named['deniedCaps'],
      problems,
      '${call.name}.deniedCaps',
    ),
    restorationPrefix: args.named.containsKey('restorationPrefix')
        ? _string(
            args.named['restorationPrefix'],
            problems,
            '${call.name}.restorationPrefix',
          )
        : null,
  );
}

List<GraphSegmentSurface> _segments(
  Expression? expression,
  List<String> problems,
  String owner,
) {
  if (expression == null) return const [];
  if (expression is! ListLiteral) {
    problems.add('$owner.segments is not a list literal.');
    return const [];
  }
  final segments = <GraphSegmentSurface>[];
  for (final element in expression.elements) {
    if (element is! Expression) {
      problems.add('$owner.segments has a non-literal element.');
      continue;
    }
    final call = _asCall(element);
    if (call == null) {
      problems.add('Segment is not a LiteralSegment or ParamSegment.');
      continue;
    }
    final args = _splitArgs(call, problems, call.name);
    if (call.name == 'LiteralSegment') {
      if (args.positional.length != 1 || args.named.isNotEmpty) {
        problems.add('LiteralSegment must be a single string literal.');
        continue;
      }
      final value = _string(args.positional.single, problems, 'LiteralSegment');
      if (value != null) segments.add(GraphSegmentSurface.literal(value));
    } else if (call.name == 'ParamSegment') {
      if (args.positional.length != 1) {
        problems.add('ParamSegment must name its parameter.');
        continue;
      }
      _rejectUnknown(args.named.keys, const {'type'}, problems, 'ParamSegment');
      final name = _string(args.positional.single, problems, 'ParamSegment');
      final type =
          _enumSuffix(
            args.named['type'],
            problems,
            'ParamSegment.type',
            'ParamType',
          ) ??
          'string';
      if (name != null) segments.add(GraphSegmentSurface.param(name, type));
    } else {
      problems.add("Unknown segment constructor '${call.name}'.");
    }
  }
  return segments;
}

List<String> _stringSet(
  Expression? expression,
  List<String> problems,
  String label,
) {
  if (expression == null) return const [];
  if (expression is! SetOrMapLiteral) {
    problems.add('$label is not a set literal.');
    return const [];
  }
  final values = <String>[];
  for (final element in expression.elements) {
    if (element is! Expression) {
      problems.add('$label has a non-literal element.');
      continue;
    }
    final value = _string(element, problems, label);
    if (value != null) values.add(value);
  }
  return values;
}

/// `MicroTransition.fade` → `fade`. A missing expression yields null.
String? _enumSuffix(
  Expression? expression,
  List<String> problems,
  String label,
  String enumName,
) {
  if (expression == null) return null;
  String? prefix;
  String? suffix;
  if (expression is PrefixedIdentifier) {
    prefix = expression.prefix.name;
    suffix = expression.identifier.name;
  } else if (expression is PropertyAccess &&
      expression.target is SimpleIdentifier) {
    prefix = (expression.target! as SimpleIdentifier).name;
    suffix = expression.propertyName.name;
  }
  if (prefix == enumName && suffix != null) return suffix;
  if (expression is SimpleIdentifier) {
    problems.add('$label is a bare reference.');
    return null;
  }
  problems.add('$label is not $enumName.<value>.');
  return null;
}
