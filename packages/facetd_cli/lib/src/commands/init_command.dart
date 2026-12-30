import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:facetd_lints/facetd_lints.dart';
import 'package:path/path.dart' as p;

import '../prompts.dart';
import '../templates.dart';

/// `facetd init [dir]`
///
/// Scaffolds a minimal working Facetd workspace (1 host + 1 contract + 1 MFE +
/// `analysis_options.yaml` + starter `AGENTS.md`). Runs interactively in a TTY
/// when flags are omitted, and purely non-interactively whenever flags are
/// passed or `!stdin.hasTerminal`.
final class InitCommand extends Command<int> {
  final StringSink out;
  final StringSink err;
  final bool isInteractive;

  @override
  String get name => 'init';

  @override
  String get description =>
      'Scaffold a minimal Facetd workspace (host, contract, MFE, analysis_options.yaml, AGENTS.md).';

  @override
  String get invocation => 'facetd init [dir] [options]';

  InitCommand({
    required this.out,
    required this.err,
    required this.isInteractive,
  }) {
    argParser
      ..addOption('name', help: 'Workspace / app name (snake_case).')
      ..addOption(
        'feature',
        help: 'Initial starter feature name (default: tasks).',
      )
      ..addOption(
        'target',
        allowed: const ['flutter', 'jaspr', 'both'],
        help: 'UI target for the starter workspace (flutter, jaspr, or both).',
      )
      ..addOption(
        'local-sdk',
        help: 'Path to a local Facetd SDK checkout for dependency_overrides.',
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
      err.writeln('facetd init: expected at most one target directory.');
      return 2;
    }

    final hasExplicitFlags =
        results.wasParsed('name') ||
        results.wasParsed('feature') ||
        results.wasParsed('target') ||
        results.wasParsed('local-sdk') ||
        results.flag('non-interactive');

    final prompter = CliPrompter(
      out: out,
      interactive: isInteractive && !hasExplicitFlags,
    );

    final rawDir = positional.isNotEmpty
        ? positional.single
        : prompter.askText('Target directory', defaultValue: 'my_facetd_app');
    final targetDir = Directory(p.absolute(rawDir));

    final defaultName = toSnakeCase(p.basename(targetDir.path));
    final appName = toSnakeCase(
      results.option('name') ??
          prompter.askText('Workspace name', defaultValue: defaultName),
    );
    final featureName = toSnakeCase(
      results.option('feature') ??
          prompter.askText('Starter feature name', defaultValue: 'tasks'),
    );
    final target =
        results.option('target') ??
        prompter.askChoice(
          'Target platform',
          choices: const ['flutter', 'jaspr', 'both'],
          defaultValue: 'flutter',
        );
    final localSdk = results.option('local-sdk');
    final skipPubGet = results.flag('skip-pub-get');
    final skipCodegen = results.flag('skip-codegen');

    final includeFlutter = target == 'flutter' || target == 'both';
    final includeJaspr = target == 'jaspr' || target == 'both';

    final members = <String>[
      if (includeFlutter) 'apps/${appName}_host',
      'contracts/${featureName}_contract',
      if (includeFlutter) 'features/${featureName}_mfe',
      if (includeJaspr) 'features/${featureName}_jaspr_mfe',
    ];

    // Write root workspace files
    _writeFile(
      p.join(targetDir.path, 'pubspec.yaml'),
      FacetdTemplates.rootPubspec(
        workspaceName: appName,
        members: members,
        localSdkPath: localSdk != null ? p.absolute(localSdk) : null,
      ),
    );
    _writeFile(
      p.join(targetDir.path, 'analysis_options.yaml'),
      FacetdTemplates.analysisOptions(),
    );
    _writeFile(
      p.join(targetDir.path, 'AGENTS.md'),
      FacetdTemplates.agentsMd(workspaceName: appName),
    );

    // Contract package
    final contractDir = p.join(
      targetDir.path,
      'contracts',
      '${featureName}_contract',
    );
    _writeFile(
      p.join(contractDir, 'pubspec.yaml'),
      FacetdTemplates.contractPubspec(featureName: featureName),
    );
    _writeFile(
      p.join(contractDir, 'lib', '${featureName}_contract.dart'),
      FacetdTemplates.contractLibrary(featureName: featureName),
    );

    // Flutter MFE + Host
    if (includeFlutter) {
      final mfeDir = p.join(targetDir.path, 'features', '${featureName}_mfe');
      _writeFile(
        p.join(mfeDir, 'pubspec.yaml'),
        FacetdTemplates.flutterMfePubspec(
          featureName: featureName,
          headless: false,
        ),
      );
      _writeFile(
        p.join(mfeDir, 'lib', '${featureName}_module.dart'),
        FacetdTemplates.flutterMfeModule(
          featureName: featureName,
          routePath: '/$featureName',
          headless: false,
        ),
      );

      final hostDir = p.join(targetDir.path, 'apps', '${appName}_host');
      _writeFile(
        p.join(hostDir, 'pubspec.yaml'),
        FacetdTemplates.flutterHostPubspec(
          appName: appName,
          featureName: featureName,
        ),
      );
      _writeFile(
        p.join(hostDir, 'lib', 'app.dart'),
        FacetdTemplates.flutterHostApp(
          appName: appName,
          featureName: featureName,
        ),
      );
      _writeFile(
        p.join(hostDir, 'lib', 'main.dart'),
        FacetdTemplates.flutterHostMain(
          appName: appName,
          featureName: featureName,
          routePath: '/$featureName',
        ),
      );
    }

    // Jaspr MFE
    if (includeJaspr) {
      final jasprDir = p.join(
        targetDir.path,
        'features',
        '${featureName}_jaspr_mfe',
      );
      _writeFile(
        p.join(jasprDir, 'pubspec.yaml'),
        FacetdTemplates.jasprMfePubspec(featureName: featureName),
      );
      _writeFile(
        p.join(jasprDir, 'lib', '${featureName}_jaspr_module.dart'),
        FacetdTemplates.jasprMfeModule(
          featureName: featureName,
          routePath: '/$featureName',
        ),
      );
    }

    // Generate contract.lock.json via facetd_lints directly
    FacetdWorkspaceScanner.updateContractLocks(targetDir);

    if (!skipPubGet) {
      final pubGet = await Process.run('dart', const [
        'pub',
        'get',
      ], workingDirectory: targetDir.path);
      if (pubGet.exitCode != 0) {
        err.writeln('facetd init: `dart pub get` failed:\n${pubGet.stderr}');
        return 1;
      }
    }

    if (!skipPubGet && !skipCodegen) {
      // Run build_runner on MFEs first (descriptor/jaspr), then host
      final codegenTargets = <String>[
        if (includeFlutter) ...[
          'features/${featureName}_mfe',
          'apps/${appName}_host',
        ],
        if (includeJaspr) 'features/${featureName}_jaspr_mfe',
      ];
      for (final pkgRel in codegenTargets) {
        final pkgDir = p.join(targetDir.path, pkgRel);
        final br = await Process.run('dart', const [
          'run',
          'build_runner',
          'build',
          '--delete-conflicting-outputs',
        ], workingDirectory: pkgDir);
        if (br.exitCode != 0) {
          err.writeln(
            'facetd init: build_runner failed in $pkgRel:\n${br.stdout}\n${br.stderr}',
          );
          return 1;
        }
      }
    }

    out.writeln('Initialized Facetd workspace at ${targetDir.path}');
    final cmdParts = <String>[
      'facetd init $rawDir',
      '--name $appName',
      '--feature $featureName',
      '--target $target',
      if (localSdk != null) '--local-sdk $localSdk',
      if (skipPubGet) '--skip-pub-get',
      if (skipCodegen) '--skip-codegen',
    ];
    out.writeln('Equivalent command: ${cmdParts.join(' ')}');
    return 0;
  }

  void _writeFile(String path, String content) {
    final file = File(path);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }
}
