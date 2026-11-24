import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

import 'src/workflow_validator.dart';

/// Validates the OCI-layered Context DAG (`.context/graph/knowledge_graph.yaml`),
/// `.context/contracts/registry.yaml`, `.context/` & `.github/` YAML files,
/// `.github/workflows/` schema/parity + `actions/github-script` JS syntax, and
/// active Markdown links.
///
/// Usage:
///   dart run tool/check_context.dart [--require-node]
///   dart run tool/check_context.dart --resolve `<node-id-or-path>` [--json]
Future<void> main(List<String> args) async {
  final root = Directory.current;
  String? resolveTarget;
  var jsonOut = false;
  var requireNode = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--json') {
      jsonOut = true;
    } else if (arg == '--require-node') {
      requireNode = true;
    } else if (arg == '--resolve' && i + 1 < args.length) {
      resolveTarget = args[++i];
    } else if (arg.startsWith('--resolve=')) {
      resolveTarget = arg.substring('--resolve='.length);
    } else if (arg == '--help' || arg == '-h') {
      stdout.writeln(
        'Usage: dart run tool/check_context.dart [--require-node] [--resolve <node-or-path>] [--json]',
      );
      return;
    } else {
      stderr.writeln('Unknown argument: $arg');
      exitCode = 2;
      return;
    }
  }

  final errors = <String>[];
  final yamlCount = _validateAllYaml(root, errors);
  await validateWorkflows(root, errors, requireNode: requireNode);

  final kgDoc = _loadYamlMap(
    File('${root.path}/.context/graph/knowledge_graph.yaml'),
    errors,
  );
  final regDoc = _loadYamlMap(
    File('${root.path}/.context/contracts/registry.yaml'),
    errors,
  );

  if (kgDoc == null || regDoc == null) {
    _fail(errors);
    return;
  }

  final invariants = _indexById(_asList(kgDoc['invariants']));
  final layers = _asMap(kgDoc['layers']);
  final nodes = _indexById(_asList(kgDoc['nodes']));
  final contracts = _indexById(_asList(regDoc['contracts']));

  _validateInvariants(root, invariants, errors);
  _validateLayers(root, layers, invariants, errors);
  _validateNodes(root, nodes, layers, invariants, contracts, errors);
  _validateRegistry(root, contracts, nodes, errors);
  final mdCount = _validateMarkdownLinks(root, errors);

  if (errors.isNotEmpty) {
    _fail(errors);
    return;
  }

  if (resolveTarget != null) {
    final node = _findNode(nodes, resolveTarget);
    if (node == null) {
      stderr.writeln('No node matches "$resolveTarget".');
      exitCode = 1;
      return;
    }
    final resolved = _resolveContext(node, layers, nodes);
    if (jsonOut) {
      stdout.writeln(const JsonEncoder.withIndent('  ').convert(resolved));
    } else {
      _printResolved(resolved);
    }
    return;
  }

  stdout.writeln(
    'Context check passed: $yamlCount YAML files, ${layers.length} layers, '
    '${nodes.length} nodes, ${contracts.length} contracts, $mdCount Markdown files.',
  );
}

int _validateAllYaml(Directory root, List<String> errors) {
  var count = 0;
  for (final dirName in const ['.context', '.github']) {
    final dir = Directory('${root.path}/$dirName');
    if (!dir.existsSync()) continue;
    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File) continue;
      if (!entity.path.endsWith('.yaml') && !entity.path.endsWith('.yml')) {
        continue;
      }
      count++;
      try {
        loadYaml(entity.readAsStringSync());
      } on Object catch (e) {
        errors.add('YAML parse error in ${_rel(root, entity.path)}: $e');
      }
    }
  }
  return count;
}

void _validateInvariants(
  Directory root,
  Map<String, Map<String, Object?>> invariants,
  List<String> errors,
) {
  for (final entry in invariants.entries) {
    final inv = entry.value;
    for (final key in const ['authority', 'enforced_by']) {
      for (final p in _stringList(inv[key])) {
        _checkPathExists(root, p, 'invariants[${entry.key}].$key', errors);
      }
    }
  }
}

void _validateLayers(
  Directory root,
  Map<String, Map<String, Object?>> layers,
  Map<String, Map<String, Object?>> invariants,
  List<String> errors,
) {
  for (final entry in layers.entries) {
    final id = entry.key;
    final layer = entry.value;
    for (final parent in _stringList(layer['inherits'])) {
      if (!layers.containsKey(parent)) {
        errors.add('layers.$id.inherits references unknown layer "$parent".');
      }
    }
    for (final inv in _stringList(layer['invariants'])) {
      if (!invariants.containsKey(inv)) {
        errors.add(
          'layers.$id.invariants references unknown invariant "$inv".',
        );
      }
    }
    for (final doc in _stringList(layer['docs'])) {
      _checkPathExists(root, doc, 'layers.$id.docs', errors);
    }
    _checkAcyclic(
      id,
      (name) => _stringList(layers[name]?['inherits']),
      'layers.inherits',
      errors,
    );
  }
}

void _validateNodes(
  Directory root,
  Map<String, Map<String, Object?>> nodes,
  Map<String, Map<String, Object?>> layers,
  Map<String, Map<String, Object?>> invariants,
  Map<String, Map<String, Object?>> contracts,
  List<String> errors,
) {
  for (final entry in nodes.entries) {
    final id = entry.key;
    final node = entry.value;

    final layer = node['layer'];
    if (layer is! String || !layers.containsKey(layer)) {
      errors.add('nodes[$id].layer references unknown layer "$layer".');
    }

    for (final dep in _stringList(node['depends_on'])) {
      if (!nodes.containsKey(dep)) {
        errors.add('nodes[$id].depends_on references unknown node "$dep".');
      }
    }
    for (final rel in _stringList(node['related'])) {
      if (!nodes.containsKey(rel)) {
        errors.add('nodes[$id].related references unknown node "$rel".');
      }
    }
    for (final c in _stringList(node['contracts'])) {
      if (!contracts.containsKey(c)) {
        errors.add('nodes[$id].contracts references unknown contract "$c".');
      }
    }
    for (final inv in _stringList(node['invariants'])) {
      if (!invariants.containsKey(inv)) {
        errors.add(
          'nodes[$id].invariants references unknown invariant "$inv".',
        );
      }
    }

    for (final key in const ['path', 'tests', 'docs']) {
      for (final p in _stringList(node[key])) {
        _checkPathExists(root, p, 'nodes[$id].$key', errors);
      }
    }

    _checkAcyclic(
      id,
      (name) => _stringList(nodes[name]?['depends_on']),
      'nodes.depends_on',
      errors,
    );
  }
}

void _validateRegistry(
  Directory root,
  Map<String, Map<String, Object?>> contracts,
  Map<String, Map<String, Object?>> nodes,
  List<String> errors,
) {
  for (final entry in contracts.entries) {
    final id = entry.key;
    final c = entry.value;
    for (final key in const ['authority', 'implementation', 'verification']) {
      for (final p in _stringList(c[key])) {
        _checkPathExists(root, p, 'registry[$id].$key', errors);
      }
    }
    for (final consumer in _stringList(c['consumers'])) {
      if (!nodes.containsKey(consumer)) {
        errors.add(
          'registry[$id].consumers references unknown node "$consumer".',
        );
      }
    }
  }
}

int _validateMarkdownLinks(Directory root, List<String> errors) {
  final files = <File>[
    for (final rel in const [
      'AGENTS.md',
      'CLAUDE.md',
      'GEMINI.md',
      'CHATGPT.md',
      'GROK.md',
      '.cursorrules',
      '.junie/guidelines.md',
      'contracts/AGENTS.md',
      'features/AGENTS.md',
      'apps/host_shell/AGENTS.md',
    ])
      File('${root.path}/$rel'),
  ];

  final contextDir = Directory('${root.path}/.context');
  if (contextDir.existsSync()) {
    for (final entity in contextDir.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.md')) {
        final rel = _rel(root, entity.path);
        if (rel.startsWith('.context/docs/plans/') ||
            rel.startsWith('.context/docs/reviews/')) {
          continue;
        }
        files.add(entity);
      }
    }
  }

  final linkPattern = RegExp(r'\[[^\]]*\]\(([^)]+)\)');
  for (final file in files) {
    if (!file.existsSync()) {
      errors.add('Missing expected doc/shim: ${_rel(root, file.path)}');
      continue;
    }
    var inFence = false;
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();
      if (trimmed.startsWith('```') || trimmed.startsWith('````')) {
        inFence = !inFence;
        continue;
      }
      if (inFence) continue;
      for (final match in linkPattern.allMatches(line)) {
        final raw = match.group(1)?.trim() ?? '';
        if (raw.isEmpty ||
            raw.startsWith('http://') ||
            raw.startsWith('https://') ||
            raw.startsWith('mailto:') ||
            raw.startsWith('#')) {
          continue;
        }
        final url = raw.split(RegExp(r'\s+')).first.split('#').first;
        if (url.isEmpty) continue;
        final targetPath = url.startsWith('file:///')
            ? url.substring('file://'.length)
            : file.parent.uri.resolve(url).toFilePath();
        if (!FileSystemEntity.isDirectorySync(targetPath) &&
            !FileSystemEntity.isFileSync(targetPath)) {
          errors.add(
            'Broken link in ${_rel(root, file.path)}:${i + 1} -> "$raw"',
          );
        }
      }
    }
  }
  return files.length;
}

Map<String, Object?>? _findNode(
  Map<String, Map<String, Object?>> nodes,
  String target,
) {
  final exact = nodes[target];
  if (exact != null) return exact;
  final normalized = target.replaceAll(RegExp(r'^/+|/+$'), '');
  Map<String, Object?>? best;
  var bestLen = -1;
  for (final node in nodes.values) {
    final p = node['path'];
    if (p is! String) continue;
    if (normalized == p || normalized.startsWith('$p/')) {
      if (p.length > bestLen) {
        best = node;
        bestLen = p.length;
      }
    }
  }
  return best;
}

Map<String, Object?> _resolveContext(
  Map<String, Object?> node,
  Map<String, Map<String, Object?>> layers,
  Map<String, Map<String, Object?>> nodes,
) {
  final layerStack = <String>[];
  final seenLayers = <String>{};
  void visitLayer(String id) {
    if (!seenLayers.add(id)) return;
    final layer = layers[id];
    if (layer == null) return;
    for (final parent in _stringList(layer['inherits'])) {
      visitLayer(parent);
    }
    layerStack.add(id);
  }

  final depNodes = <String>[];
  final seenNodes = <String>{};
  void visitDeps(String id) {
    if (!seenNodes.add(id)) return;
    final n = nodes[id];
    if (n == null) return;
    for (final dep in _stringList(n['depends_on'])) {
      visitDeps(dep);
    }
    depNodes.add(id);
  }

  final rootId = node['id'] as String;
  visitDeps(rootId);
  for (final depId in depNodes) {
    final layerId = nodes[depId]?['layer'];
    if (layerId is String) visitLayer(layerId);
  }

  final invariants = <String>{};
  final docs = <String>{};
  final commands = <String>{};
  final contracts = <String>{};

  for (final layerId in layerStack) {
    final l = layers[layerId];
    if (l == null) continue;
    invariants.addAll(_stringList(l['invariants']));
    docs.addAll(_stringList(l['docs']));
    commands.addAll(_stringList(l['commands']));
  }
  for (final depId in depNodes) {
    final n = nodes[depId];
    if (n == null) continue;
    invariants.addAll(_stringList(n['invariants']));
    docs.addAll(_stringList(n['docs']));
    commands.addAll(_stringList(n['commands']));
    contracts.addAll(_stringList(n['contracts']));
  }

  return <String, Object?>{
    'id': rootId,
    'path': node['path'],
    'layer_stack': layerStack,
    'depends_on': depNodes.where((id) => id != rootId).toList(),
    'effective_invariants': invariants.toList()..sort(),
    'effective_contracts': contracts.toList()..sort(),
    'effective_docs': docs.toList(),
    'effective_commands': commands.toList(),
    'tests': _stringList(node['tests']),
  };
}

void _printResolved(Map<String, Object?> resolved) {
  stdout.writeln('${resolved['id']} (${resolved['path']})');
  stdout.writeln(
    '  layer_stack: ${(resolved['layer_stack'] as List<Object?>).join(' -> ')}',
  );
  stdout.writeln(
    '  depends_on:  ${(resolved['depends_on'] as List<Object?>).join(', ')}',
  );
  stdout.writeln(
    '  invariants:  ${(resolved['effective_invariants'] as List<Object?>).join(', ')}',
  );
  stdout.writeln(
    '  contracts:   ${(resolved['effective_contracts'] as List<Object?>).join(', ')}',
  );
  stdout.writeln('  docs:');
  for (final d in resolved['effective_docs'] as List<Object?>) {
    stdout.writeln('    - $d');
  }
  stdout.writeln('  commands:');
  for (final c in resolved['effective_commands'] as List<Object?>) {
    stdout.writeln('    - $c');
  }
  stdout.writeln('  tests:');
  for (final t in resolved['tests'] as List<Object?>) {
    stdout.writeln('    - $t');
  }
}

void _checkAcyclic(
  String start,
  List<String> Function(String) edges,
  String label,
  List<String> errors,
) {
  final visiting = <String>{};
  final visited = <String>{};
  void dfs(String current) {
    if (visited.contains(current)) return;
    if (!visiting.add(current)) {
      errors.add('Cycle detected in $label involving "$current".');
      return;
    }
    for (final next in edges(current)) {
      dfs(next);
    }
    visiting.remove(current);
    visited.add(current);
  }

  dfs(start);
}

void _checkPathExists(
  Directory root,
  String rawPath,
  String source,
  List<String> errors,
) {
  final clean = rawPath.split('#').first;
  if (clean.contains('*')) {
    final prefix = clean.split('*').first;
    final parent = Directory('${root.path}/$prefix');
    if (!parent.existsSync()) {
      errors.add('Missing glob prefix path for $source: "$rawPath"');
    }
    return;
  }
  final full = '${root.path}/$clean';
  if (!FileSystemEntity.isFileSync(full) &&
      !FileSystemEntity.isDirectorySync(full)) {
    errors.add('Missing path for $source: "$rawPath"');
  }
}

Map<String, Object?>? _loadYamlMap(File file, List<String> errors) {
  if (!file.existsSync()) {
    errors.add('Missing required file: ${file.path}');
    return null;
  }
  final doc = loadYaml(file.readAsStringSync());
  final converted = _toPlain(doc);
  if (converted is! Map<String, Object?>) {
    errors.add('Expected YAML map at root of ${file.path}');
    return null;
  }
  return converted;
}

Object? _toPlain(Object? value) {
  if (value is YamlMap) {
    return <String, Object?>{
      for (final entry in value.entries)
        entry.key.toString(): _toPlain(entry.value),
    };
  }
  if (value is YamlList) {
    return <Object?>[for (final item in value) _toPlain(item)];
  }
  return value;
}

Map<String, Map<String, Object?>> _asMap(Object? raw) {
  if (raw is! Map<String, Object?>) return const {};
  return <String, Map<String, Object?>>{
    for (final entry in raw.entries)
      if (entry.value is Map<String, Object?>)
        entry.key: entry.value! as Map<String, Object?>,
  };
}

List<Map<String, Object?>> _asList(Object? raw) {
  if (raw is! List<Object?>) return const [];
  return raw.whereType<Map<String, Object?>>().toList();
}

Map<String, Map<String, Object?>> _indexById(List<Map<String, Object?>> items) {
  return <String, Map<String, Object?>>{
    for (final item in items)
      if (item['id'] is String) item['id']! as String: item,
  };
}

List<String> _stringList(Object? raw) {
  if (raw is String) return <String>[raw];
  if (raw is List<Object?>) return raw.whereType<String>().toList();
  return const [];
}

String _rel(Directory root, String fullPath) {
  final prefix = '${root.path}/';
  return fullPath.startsWith(prefix)
      ? fullPath.substring(prefix.length)
      : fullPath;
}

void _fail(List<String> errors) {
  stderr.writeln('Context check failed (${errors.length} errors):');
  for (final err in errors) {
    stderr.writeln('  - $err');
  }
  exitCode = 1;
}
