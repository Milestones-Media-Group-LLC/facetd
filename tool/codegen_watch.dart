import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// Concurrent, topologically ordered `build_runner watch` launcher for the
/// Facetd workspace.
///
/// Replaces `melos exec -c 1 ... build_runner watch` (which blocks indefinitely
/// on the first package because `build_runner watch` never exits).
///
/// Usage:
///   dart run tool/codegen_watch.dart [--dry-run] [--scope=<pkg>]
Future<void> main(List<String> args) async {
  var dryRun = false;
  final scopes = <String>{};

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--dry-run') {
      dryRun = true;
    } else if (arg == '--scope' && i + 1 < args.length) {
      scopes.add(args[++i]);
    } else if (arg.startsWith('--scope=')) {
      scopes.add(arg.substring('--scope='.length));
    } else if (arg == '-h' || arg == '--help') {
      stdout.writeln(
        'Usage: dart run tool/codegen_watch.dart [--dry-run] [--scope=<pkg>]',
      );
      return;
    } else {
      stderr.writeln('codegen_watch: unknown option "$arg".');
      exitCode = 2;
      return;
    }
  }

  final root = _findWorkspaceRoot(Directory.current);
  final packages = _discoverBuildRunnerPackages(root, scopes: scopes);

  if (packages.isEmpty) {
    stdout.writeln('codegen_watch: no build_runner-enabled packages matched.');
    return;
  }

  if (dryRun) {
    for (final pkg in packages) {
      stdout.writeln('${pkg.name}\t${pkg.relativePath}');
    }
    return;
  }

  stdout.writeln(
    'codegen_watch: starting ${packages.length} concurrent watcher(s) '
    'in topological order: ${packages.map((p) => p.name).join(', ')}',
  );

  final processes = <Process>[];
  var shuttingDown = false;

  Future<void> shutdown(int code) async {
    if (shuttingDown) return;
    shuttingDown = true;
    for (final process in processes) {
      process.kill(ProcessSignal.sigterm);
    }
    exitCode = code;
  }

  StreamSubscription<ProcessSignal>? sigintSub;
  StreamSubscription<ProcessSignal>? sigtermSub;
  sigintSub = ProcessSignal.sigint.watch().listen((_) => shutdown(0));
  if (!Platform.isWindows) {
    sigtermSub = ProcessSignal.sigterm.watch().listen((_) => shutdown(0));
  }

  try {
    final exits = <Future<int>>[];
    for (final pkg in packages) {
      final process = await Process.start(
        'dart',
        const ['run', 'build_runner', 'watch', '--delete-conflicting-outputs'],
        workingDirectory: pkg.directory.path,
      );
      processes.add(process);
      _pipeLines(process.stdout, stdout, '[${pkg.name}] ');
      _pipeLines(process.stderr, stderr, '[${pkg.name}] ');
      exits.add(
        process.exitCode.then((code) {
          if (!shuttingDown && code != 0) {
            stderr.writeln(
              '[${pkg.name}] watcher exited unexpectedly with code $code.',
            );
            shutdown(code);
          }
          return code;
        }),
      );
    }

    final codes = await Future.wait(exits);
    if (!shuttingDown) {
      final failed = codes.where((c) => c != 0).firstOrNull;
      if (failed != null) exitCode = failed;
    }
  } finally {
    await sigintSub.cancel();
    await sigtermSub?.cancel();
  }
}

class _WorkspacePackage {
  final String name;
  final String relativePath;
  final Directory directory;
  final Set<String> dependencies;

  const _WorkspacePackage({
    required this.name,
    required this.relativePath,
    required this.directory,
    required this.dependencies,
  });
}

List<_WorkspacePackage> _discoverBuildRunnerPackages(
  Directory root, {
  Set<String> scopes = const {},
}) {
  final rootPubspec = File('${root.path}/pubspec.yaml');
  if (!rootPubspec.existsSync()) return const [];
  final parsedRoot = loadYaml(rootPubspec.readAsStringSync());
  if (parsedRoot is! YamlMap) return const [];
  final workspaceList = parsedRoot['workspace'];
  if (workspaceList is! YamlList) return const [];

  final discovered = <String, _WorkspacePackage>{};
  for (final entry in workspaceList) {
    final rel = entry.toString();
    final dir = Directory('${root.path}/$rel');
    final pubspecFile = File('${dir.path}/pubspec.yaml');
    if (!pubspecFile.existsSync()) continue;
    final parsed = loadYaml(pubspecFile.readAsStringSync());
    if (parsed is! YamlMap) continue;
    final name = parsed['name']?.toString();
    if (name == null || name.isEmpty) continue;

    final deps = _depNames(parsed['dependencies']);
    final devDeps = _depNames(parsed['dev_dependencies']);
    final allDeps = <String>{...deps, ...devDeps};
    if (!allDeps.contains('build_runner')) continue;
    if (scopes.isNotEmpty && !scopes.contains(name)) continue;

    discovered[name] = _WorkspacePackage(
      name: name,
      relativePath: rel,
      directory: dir,
      dependencies: allDeps,
    );
  }

  return _topologicalSort(discovered);
}

Set<String> _depNames(Object? section) {
  if (section is! YamlMap) return const {};
  return {for (final key in section.keys) key.toString()};
}

List<_WorkspacePackage> _topologicalSort(Map<String, _WorkspacePackage> nodes) {
  final inDegree = <String, int>{for (final name in nodes.keys) name: 0};
  final dependents = <String, List<String>>{
    for (final name in nodes.keys) name: <String>[],
  };

  for (final pkg in nodes.values) {
    for (final dep in pkg.dependencies) {
      if (dep == pkg.name || !nodes.containsKey(dep)) continue;
      dependents[dep]!.add(pkg.name);
      inDegree[pkg.name] = inDegree[pkg.name]! + 1;
    }
  }

  final ready = [
    for (final entry in inDegree.entries)
      if (entry.value == 0) entry.key,
  ]..sort();

  final ordered = <_WorkspacePackage>[];
  while (ready.isNotEmpty) {
    final current = ready.removeAt(0);
    ordered.add(nodes[current]!);
    final next = dependents[current]!..sort();
    for (final depName in next) {
      inDegree[depName] = inDegree[depName]! - 1;
      if (inDegree[depName] == 0) {
        ready.add(depName);
        ready.sort();
      }
    }
  }

  // Fallback for any cycle: append remaining alphabetically.
  if (ordered.length < nodes.length) {
    final remaining = nodes.keys
        .where((name) => !ordered.any((p) => p.name == name))
        .toList()
      ..sort();
    for (final name in remaining) {
      ordered.add(nodes[name]!);
    }
  }

  return ordered;
}

void _pipeLines(Stream<List<int>> source, IOSink sink, String prefix) {
  source
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) => sink.writeln('$prefix$line'));
}

Directory _findWorkspaceRoot(Directory start) {
  var current = start.absolute;
  while (true) {
    final pubspec = File('${current.path}/pubspec.yaml');
    if (pubspec.existsSync()) {
      final parsed = loadYaml(pubspec.readAsStringSync());
      if (parsed is YamlMap && parsed['workspace'] != null) {
        return current;
      }
    }
    final parent = current.parent;
    if (parent.path == current.path) return start.absolute;
    current = parent;
  }
}
