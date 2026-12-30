import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:facetd_lints/facetd_lints.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../prompts.dart';
import '../templates.dart';

/// `facetd add [name]`
///
/// Scaffolds a compliant contract + MFE pair (`INV-01..INV-08` clean),
/// registers workspace paths in root `pubspec.yaml`, runs codegen + lockfile
/// update, and prints the 3-line `Mount(...)` snippet to paste into `@MicroHost`.
final class AddCommand extends Command<int> {
  final StringSink out;
  final StringSink err;
  final bool isInteractive;

  @override
  String get name => 'add';

  @override
  String get description =>
      'Add a compliant contract + MFE pair to an existing Facetd workspace.';

  @override
  String get invocation => 'facetd add [name] [options]';

  AddCommand({
    required this.out,
    required this.err,
    required this.isInteractive,
  }) {
    argParser
      ..addOption(
        'target',
        allowed: const ['flutter', 'jaspr', 'both'],
        help: 'UI target (flutter, jaspr, or both).',
      )
      ..addFlag(
        'headless',
        negatable: false,
        help: 'Generate a pure Dart headless MFE without UI routes.',
      )
      ..addFlag(
        'contract-only',
        negatable: false,
        help: 'Generate only the contract package.',
      )
      ..addFlag(
        'mfe-only',
        negatable: false,
        help: 'Generate only the MFE package (assumes contract exists).',
      )
      ..addOption(
        'route',
        help: 'Route path for the MFE entry (e.g. /billing).',
      )
      ..addOption(
        'dir',
        help: 'Workspace root directory (auto-detected if omitted).',
      )
      ..addFlag(
        'skip-pub-get',
        negatable: false,
        help: 'Skip running `dart pub get` after scaffolding.',
      )
      ..addFlag(
        'skip-codegen',
        negatable: false,
        help: 'Skip running `build_runner` after scaffolding.',
      )
      ..addFlag(
        'non-interactive',
        negatable: false,
        help: 'Never prompt for input; use flags and defaults.',
      );
  }

  @override
  Future<int> run() async {
    final results = argResults!;
    final positional = results.rest;
    if (positional.length > 1) {
      err.writeln('facetd add: expected at most one feature name.');
      return 2;
    }

    final contractOnly = results.flag('contract-only');
    final mfeOnly = results.flag('mfe-only');
    if (contractOnly && mfeOnly) {
      err.writeln(
        'facetd add: --contract-only and --mfe-only are mutually exclusive.',
      );
      return 2;
    }

    final hasExplicitFlags =
        positional.isNotEmpty ||
        results.wasParsed('target') ||
        results.flag('headless') ||
        contractOnly ||
        mfeOnly ||
        results.wasParsed('route') ||
        results.flag('non-interactive');

    final prompter = CliPrompter(
      out: out,
      interactive: isInteractive && !hasExplicitFlags,
    );

    final rawName = positional.isNotEmpty
        ? positional.single
        : prompter.askText('Feature name', defaultValue: 'billing');
    final featureName = toSnakeCase(rawName);
    final headless = results.flag('headless');
    final target =
        results.option('target') ??
        (headless
            ? 'flutter'
            : prompter.askChoice(
                'Target platform',
                choices: const ['flutter', 'jaspr', 'both'],
                defaultValue: 'flutter',
              ));
    final routePath =
        results.option('route') ??
        (headless || contractOnly
            ? '/$featureName'
            : prompter.askText('Entry route', defaultValue: '/$featureName'));
    final skipPubGet = results.flag('skip-pub-get');
    final skipCodegen = results.flag('skip-codegen');

    final rawDir = results.option('dir');
    final Directory root;
    if (rawDir != null) {
      root = Directory(p.absolute(rawDir));
    } else {
      final located = FacetdWorkspaceScanner.locateWorkspaceRoot(
        Directory.current,
      );
      if (located == null) {
        err.writeln(
          'facetd add: could not find workspace root (pubspec.yaml with workspace:).',
        );
        return 2;
      }
      root = located;
    }

    final rootPubspec = File(p.join(root.path, 'pubspec.yaml'));
    if (!rootPubspec.existsSync()) {
      err.writeln('facetd add: missing pubspec.yaml at ${root.path}.');
      return 2;
    }

    final addedMembers = <String>[];
    final codegenTargets = <String>[];

    if (!mfeOnly) {
      final rel = 'contracts/${featureName}_contract';
      final contractDir = p.join(root.path, rel);
      _writeFile(
        p.join(contractDir, 'pubspec.yaml'),
        FacetdTemplates.contractPubspec(featureName: featureName),
      );
      _writeFile(
        p.join(contractDir, 'lib', '${featureName}_contract.dart'),
        FacetdTemplates.contractLibrary(featureName: featureName),
      );
      addedMembers.add(rel);
    }

    if (!contractOnly) {
      final includeFlutter = target == 'flutter' || target == 'both';
      final includeJaspr = target == 'jaspr' || target == 'both';

      if (includeFlutter) {
        final rel = 'features/${featureName}_mfe';
        final mfeDir = p.join(root.path, rel);
        _writeFile(
          p.join(mfeDir, 'pubspec.yaml'),
          FacetdTemplates.flutterMfePubspec(
            featureName: featureName,
            headless: headless,
          ),
        );
        _writeFile(
          p.join(mfeDir, 'lib', '${featureName}_module.dart'),
          FacetdTemplates.flutterMfeModule(
            featureName: featureName,
            routePath: routePath,
            headless: headless,
          ),
        );
        addedMembers.add(rel);
        if (!headless) codegenTargets.add(rel);
      }

      if (includeJaspr && !headless) {
        final rel = 'features/${featureName}_jaspr_mfe';
        final jasprDir = p.join(root.path, rel);
        _writeFile(
          p.join(jasprDir, 'pubspec.yaml'),
          FacetdTemplates.jasprMfePubspec(featureName: featureName),
        );
        _writeFile(
          p.join(jasprDir, 'lib', '${featureName}_jaspr_module.dart'),
          FacetdTemplates.jasprMfeModule(
            featureName: featureName,
            routePath: routePath,
          ),
        );
        addedMembers.add(rel);
        codegenTargets.add(rel);
      }
    }

    _registerWorkspaceMembers(rootPubspec, addedMembers);

    // Update contract.lock.json via facetd_lints directly
    FacetdWorkspaceScanner.updateContractLocks(root);

    if (!skipPubGet) {
      final pubGet = await Process.run('dart', const [
        'pub',
        'get',
      ], workingDirectory: root.path);
      if (pubGet.exitCode != 0) {
        err.writeln('facetd add: `dart pub get` failed:\n${pubGet.stderr}');
        return 1;
      }
    }

    if (!skipPubGet && !skipCodegen) {
      for (final pkgRel in codegenTargets) {
        final br = await Process.run('dart', const [
          'run',
          'build_runner',
          'build',
          '--delete-conflicting-outputs',
        ], workingDirectory: p.join(root.path, pkgRel));
        if (br.exitCode != 0) {
          err.writeln(
            'facetd add: build_runner failed in $pkgRel:\n${br.stdout}\n${br.stderr}',
          );
          return 1;
        }
      }
    }

    out.writeln('Added ${addedMembers.join(', ')} to ${root.path}');
    if (!contractOnly &&
        !headless &&
        (target == 'flutter' || target == 'both')) {
      out.writeln();
      out.writeln('Mount in your @MicroHost:');
      out.writeln(FacetdTemplates.mountSnippet(featureName: featureName));
    }

    final cmdParts = <String>[
      'facetd add $featureName',
      if (!headless) '--target $target',
      if (headless) '--headless',
      if (contractOnly) '--contract-only',
      if (mfeOnly) '--mfe-only',
      if (!headless && !contractOnly) '--route $routePath',
      if (skipPubGet) '--skip-pub-get',
      if (skipCodegen) '--skip-codegen',
    ];
    out.writeln('Equivalent command: ${cmdParts.join(' ')}');
    return 0;
  }

  void _registerWorkspaceMembers(File pubspecFile, List<String> members) {
    final content = pubspecFile.readAsStringSync();
    final parsed = loadYaml(content);
    final existing = <String>{};
    if (parsed is YamlMap && parsed['workspace'] is YamlList) {
      for (final entry in parsed['workspace'] as YamlList) {
        existing.add(entry.toString().trim());
      }
    }
    final toAdd = members.where((m) => !existing.contains(m)).toList();
    if (toAdd.isEmpty) return;

    final lines = content.split('\n');
    final workspaceIdx = lines.indexWhere(
      (line) => line.trim() == 'workspace:',
    );
    if (workspaceIdx == -1) {
      final buffer = StringBuffer(content.trimRight())
        ..writeln()
        ..writeln()
        ..writeln('workspace:');
      for (final member in toAdd) {
        buffer.writeln('  - $member');
      }
      pubspecFile.writeAsStringSync(buffer.toString());
      return;
    }

    var insertIdx = workspaceIdx + 1;
    while (insertIdx < lines.length) {
      final line = lines[insertIdx];
      if (line.trim().isEmpty ||
          line.startsWith('  - ') ||
          line.startsWith('  #')) {
        if (line.trim().isEmpty) break;
        insertIdx++;
      } else {
        break;
      }
    }

    lines.insertAll(insertIdx, toAdd.map((m) => '  - $m'));
    pubspecFile.writeAsStringSync(lines.join('\n'));
  }

  void _writeFile(String path, String content) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }
}
