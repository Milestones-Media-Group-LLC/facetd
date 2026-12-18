import 'dart:convert';
import 'dart:io';

import 'package:facetd_cli/facetd_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

Directory _findRepoRoot() {
  var dir = Directory.current.absolute;
  while (true) {
    if (File(p.join(dir.path, 'VERSION')).existsSync() &&
        Directory(p.join(dir.path, 'packages', 'facetd_core')).existsSync()) {
      return dir;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError('Could not locate facetd repository root.');
    }
    dir = parent;
  }
}

void main() {
  test(
    'facetd init + facetd add produces a workspace passing facetd check --json and dart analyze --fatal-infos',
    () async {
      final repoRoot = _findRepoRoot();
      final tempDir = Directory.systemTemp.createTempSync('facetd_cli_e2e_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final workspaceDir = p.join(tempDir.path, 'demo_app');
      final initOut = StringBuffer();
      final initErr = StringBuffer();
      final initCode = await runFacetdCli(
        [
          'init',
          workspaceDir,
          '--name',
          'demo',
          '--feature',
          'tasks',
          '--target',
          'flutter',
          '--local-sdk',
          repoRoot.path,
        ],
        out: initOut,
        err: initErr,
        isInteractive: false,
      );
      expect(
        initCode,
        0,
        reason: 'facetd init failed:\nstdout: $initOut\nstderr: $initErr',
      );
      expect(initOut.toString(), contains('Equivalent command:'));
      expect(File(p.join(workspaceDir, 'AGENTS.md')).existsSync(), isTrue);
      expect(
        File(p.join(workspaceDir, 'analysis_options.yaml')).existsSync(),
        isTrue,
      );

      // Add a headless feature pair (pub get runs in the next add step)
      final headlessOut = StringBuffer();
      final headlessErr = StringBuffer();
      final headlessCode = await runFacetdCli(
        [
          'add',
          'telemetry',
          '--dir',
          workspaceDir,
          '--headless',
          '--skip-pub-get',
        ],
        out: headlessOut,
        err: headlessErr,
        isInteractive: false,
      );
      expect(
        headlessCode,
        0,
        reason:
            'facetd add --headless failed:\nstdout: $headlessOut\nstderr: $headlessErr',
      );

      // Add a second compliant feature pair
      final addOut = StringBuffer();
      final addErr = StringBuffer();
      final addCode = await runFacetdCli(
        [
          'add',
          'billing',
          '--dir',
          workspaceDir,
          '--target',
          'flutter',
          '--route',
          '/billing',
        ],
        out: addOut,
        err: addErr,
        isInteractive: false,
      );
      expect(
        addCode,
        0,
        reason: 'facetd add failed:\nstdout: $addOut\nstderr: $addErr',
      );
      expect(addOut.toString(), contains('Mount('));
      expect(addOut.toString(), contains('billingDescriptor'));

      // Verify `facetd check --json` exits 0 and emits valid JSON
      final checkOut = StringBuffer();
      final checkErr = StringBuffer();
      final checkCode = await runFacetdCli(
        ['check', workspaceDir, '--json'],
        out: checkOut,
        err: checkErr,
        isInteractive: false,
      );
      expect(
        checkCode,
        0,
        reason: 'facetd check --json failed:\nstdout: $checkOut\nstderr: $checkErr',
      );
      final decoded = jsonDecode(checkOut.toString()) as Map<String, Object?>;
      expect(decoded['violations'], isEmpty);

      // Verify `facetd inspect --json` exits 0 and emits valid JSON
      final inspectOut = StringBuffer();
      final inspectErr = StringBuffer();
      final inspectCode = await runFacetdCli(
        ['inspect', workspaceDir, '--json'],
        out: inspectOut,
        err: inspectErr,
        isInteractive: false,
      );
      expect(inspectCode, 0, reason: 'facetd inspect failed: $inspectErr');
      expect(jsonDecode(inspectOut.toString()), isA<Map<String, Object?>>());

      // Verify `dart analyze --fatal-infos` exits 0 on the generated workspace
      final analyze = await Process.run(
        'dart',
        const ['analyze', '--fatal-infos'],
        workingDirectory: workspaceDir,
      );
      expect(
        analyze.exitCode,
        0,
        reason:
            'dart analyze --fatal-infos failed:\n${analyze.stdout}\n${analyze.stderr}',
      );
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );

  test(
    'facetd init --target jaspr + facetd add --target jaspr runs codegen and passes dart analyze --fatal-infos',
    () async {
      final repoRoot = _findRepoRoot();
      final tempDir = Directory.systemTemp.createTempSync('facetd_cli_jaspr_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final workspaceDir = p.join(tempDir.path, 'jaspr_app');
      final initOut = StringBuffer();
      final initErr = StringBuffer();
      final initCode = await runFacetdCli(
        [
          'init',
          workspaceDir,
          '--name',
          'web',
          '--feature',
          'home',
          '--target',
          'jaspr',
          '--local-sdk',
          repoRoot.path,
        ],
        out: initOut,
        err: initErr,
        isInteractive: false,
      );
      expect(
        initCode,
        0,
        reason: 'facetd init --target jaspr failed:\nstdout: $initOut\nstderr: $initErr',
      );
      expect(
        File(
          p.join(
            workspaceDir,
            'features',
            'home_jaspr_mfe',
            'lib',
            'home_jaspr_module.jaspr.g.dart',
          ),
        ).existsSync(),
        isTrue,
      );

      final jasprOut = StringBuffer();
      final jasprErr = StringBuffer();
      final jasprCode = await runFacetdCli(
        [
          'add',
          'catalog',
          '--dir',
          workspaceDir,
          '--target',
          'jaspr',
          '--route',
          '/catalog',
        ],
        out: jasprOut,
        err: jasprErr,
        isInteractive: false,
      );
      expect(
        jasprCode,
        0,
        reason:
            'facetd add --target jaspr failed:\nstdout: $jasprOut\nstderr: $jasprErr',
      );
      expect(
        File(
          p.join(
            workspaceDir,
            'features',
            'catalog_jaspr_mfe',
            'lib',
            'catalog_jaspr_module.jaspr.g.dart',
          ),
        ).existsSync(),
        isTrue,
      );

      final checkOut = StringBuffer();
      final checkErr = StringBuffer();
      final checkCode = await runFacetdCli(
        ['check', workspaceDir, '--json'],
        out: checkOut,
        err: checkErr,
        isInteractive: false,
      );
      expect(
        checkCode,
        0,
        reason: 'facetd check --json failed:\nstdout: $checkOut\nstderr: $checkErr',
      );
      final decoded = jsonDecode(checkOut.toString()) as Map<String, Object?>;
      expect(decoded['violations'], isEmpty);

      final analyze = await Process.run(
        'dart',
        const ['analyze', '--fatal-infos'],
        workingDirectory: workspaceDir,
      );
      expect(
        analyze.exitCode,
        0,
        reason:
            'dart analyze --fatal-infos failed:\n${analyze.stdout}\n${analyze.stderr}',
      );
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
