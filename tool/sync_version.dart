import 'dart:io';

import 'package:yaml/yaml.dart';

final RegExp _semverPattern = RegExp(
  r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$',
);

Future<void> main(List<String> args) async {
  var check = false;
  var stage = false;
  String? expected;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--check') {
      check = true;
    } else if (arg == '--stage') {
      stage = true;
    } else if (arg == '--expect') {
      if (i + 1 >= args.length) {
        stderr.writeln('Error: --expect requires a version argument.');
        exitCode = 2;
        return;
      }
      expected = args[++i].trim();
    } else if (arg.startsWith('--expect=')) {
      expected = arg.substring('--expect='.length).trim();
    } else if (arg == '-h' || arg == '--help') {
      stdout.writeln(
        'Usage: dart run tool/sync_version.dart [--check] [--stage] [--expect=<semver>]',
      );
      return;
    } else {
      stderr.writeln('Error: Unknown option "$arg".');
      exitCode = 2;
      return;
    }
  }

  final root = _findWorkspaceRoot(Directory.current);
  final packagesDir = Directory('${root.path}/packages');
  if (!packagesDir.existsSync()) {
    stderr.writeln('Error: Missing packages directory at ${packagesDir.path}.');
    exitCode = 1;
    return;
  }

  final pubspecs =
      packagesDir
          .listSync()
          .whereType<Directory>()
          .map((dir) => File('${dir.path}/pubspec.yaml'))
          .where((file) => file.existsSync())
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final versions = <String, String>{};
  for (final pubspec in pubspecs) {
    final parsed = loadYaml(pubspec.readAsStringSync());
    if (parsed is! YamlMap) {
      stderr.writeln('Error: Invalid YAML mapping in ${pubspec.path}.');
      exitCode = 1;
      return;
    }

    final publishTo = parsed['publish_to']?.toString().trim();
    if (publishTo == 'none') {
      continue;
    }

    final name = parsed['name']?.toString().trim();
    final version = parsed['version']?.toString().trim();
    if (name == null || name.isEmpty) {
      stderr.writeln('Error: Missing package name in ${pubspec.path}.');
      exitCode = 1;
      return;
    }
    if (version == null || !_semverPattern.hasMatch(version)) {
      stderr.writeln(
        'Error: Publishable package "$name" has invalid version "$version".',
      );
      exitCode = 1;
      return;
    }
    versions[name] = version;
  }

  if (versions.isEmpty) {
    stderr.writeln(
      'Error: No publishable packages found under ${packagesDir.path}.',
    );
    exitCode = 1;
    return;
  }

  final uniqueVersions = versions.values.toSet();
  if (uniqueVersions.length != 1) {
    stderr.writeln(
      'Error: Publishable packages must share a single lockstep version, '
      'found ${uniqueVersions.length} distinct versions:',
    );
    for (final entry in versions.entries) {
      stderr.writeln('  ${entry.key}: ${entry.value}');
    }
    exitCode = 1;
    return;
  }

  final sharedVersion = uniqueVersions.single;
  if (expected != null && sharedVersion != expected) {
    stderr.writeln(
      'Error: Lockstep package version "$sharedVersion" does not match '
      'expected "$expected".',
    );
    exitCode = 1;
    return;
  }

  final versionFile = File('${root.path}/VERSION');
  if (check) {
    if (!versionFile.existsSync()) {
      stderr.writeln(
        'Error: Missing root VERSION file at ${versionFile.path}.',
      );
      exitCode = 1;
      return;
    }
    final rootVersion = versionFile.readAsStringSync().trim();
    if (rootVersion != sharedVersion) {
      stderr.writeln(
        'Error: Root VERSION "$rootVersion" does not match lockstep '
        'package version "$sharedVersion". Run `dart run tool/sync_version.dart`.',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln(
      'OK: All ${versions.length} publishable packages and VERSION match '
      '$sharedVersion.',
    );
    return;
  }

  versionFile.writeAsStringSync('$sharedVersion\n');
  stdout.writeln(
    'Synced VERSION to $sharedVersion across ${versions.length} publishable '
    'packages.',
  );

  if (stage && Platform.environment['MELOS_NO_STAGE'] != '1') {
    final result = Process.runSync('git', [
      'add',
      'VERSION',
    ], workingDirectory: root.path);
    if (result.exitCode != 0) {
      stderr.writeln(
        'Error: git add VERSION failed (exit ${result.exitCode}): '
        '${result.stderr}',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln('Staged VERSION.');
  }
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
    if (parent.path == current.path) {
      return start.absolute;
    }
    current = parent;
  }
}
