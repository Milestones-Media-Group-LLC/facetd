import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';
import 'package:test/test.dart';

void main() {
  group('Config-driven INV-07 deferred package discovery', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('facetd_inv07_patterns_');
    });

    tearDown(() => root.deleteSync(recursive: true));

    void writeBrownfieldWorkspace({bool eagerImport = true}) {
      Directory('${root.path}/packages/mfe_control_center/lib/src')
          .createSync(recursive: true);
      File('${root.path}/packages/mfe_control_center/lib/src/internal.dart')
          .writeAsStringSync('class InternalHelper {}\n');
      File(
        '${root.path}/packages/mfe_control_center/lib/mfe_control_center.dart',
      ).writeAsStringSync('''
import 'package:mfe_control_center/src/internal.dart';

class ControlCenterWidget {
  final InternalHelper helper = InternalHelper();
}
''');

      Directory('${root.path}/apps/rivet_app/lib').createSync(recursive: true);
      File('${root.path}/apps/rivet_app/lib/workstation.dart')
          .writeAsStringSync(
            eagerImport
                ? '''
import 'package:mfe_control_center/mfe_control_center.dart';

void mount() {
  ControlCenterWidget();
}
'''
                : '''
import 'package:mfe_control_center/mfe_control_center.dart'
    deferred as control_center;

Future<void> mount() async {
  await control_center.loadLibrary();
}
''',
          );
    }

    test('flags eager import of configured mfe_* packages with INV-07-NON-DEFERRED-IMPORT without descriptors', () {
      writeBrownfieldWorkspace(eagerImport: true);

      // Without configured patterns or descriptors, INV-07 does not flag mfe_*.
      final unconfigured = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
      );
      expect(unconfigured.isClean, isTrue);

      // With deferredPackagePatterns, eager import is flagged while intra-package import is allowed.
      final configured = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
        deferredPackagePatterns: const ['mfe_*'],
      );
      expect(configured.isClean, isFalse);
      expect(configured.countsByRule['INV-07'], 1);
      expect(configured.files, hasLength(1));
      expect(
        configured.files.single.path,
        'apps/rivet_app/lib/workstation.dart',
      );
      expect(
        configured.files.single.violations.single.effectiveSubCode,
        'INV-07-NON-DEFERRED-IMPORT',
      );
    });

    test('reads deferred_packages from facetd.yaml automatically', () {
      writeBrownfieldWorkspace(eagerImport: true);
      File('${root.path}/facetd.yaml').writeAsStringSync('''
# Brownfield Rivet layout
deferred_packages:
  - mfe_*
''');

      final report = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
      );
      expect(report.isClean, isFalse);
      expect(report.countsByRule['INV-07'], 1);
      expect(
        report.files.single.violations.single.effectiveSubCode,
        'INV-07-NON-DEFERRED-IMPORT',
      );
    });

    test('passes when configured mfe_* package is imported deferred as', () {
      writeBrownfieldWorkspace(eagerImport: false);
      File('${root.path}/facetd.yaml')
          .writeAsStringSync('deferred_packages: [packages/mfe_*]\n');

      final report = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['apps', 'packages'],
      );
      expect(report.isClean, isTrue);
    });
  });

  group('facetd.yaml roots, package roles, and INV-04 config', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('facetd_yaml_config_');
    });

    tearDown(() => root.deleteSync(recursive: true));

    void writeBrownfieldAllInvariantsWorkspace({String? facetdYaml}) {
      Directory('${root.path}/packages/mfe_a/lib').createSync(recursive: true);
      File('${root.path}/packages/mfe_a/lib/mfe_a.dart').writeAsStringSync('''
import 'package:mfe_b/mfe_b.dart';

class MfeAModule {
  Object buildPage(Object context) {
    Navigator.pushNamed(context, '/b');
    final a = const Color(0xFF112233);
    final b = Colors.red;
    final c = RivetTokens.surface(const Color(0xFF445566));
    return [a, b, c, MfeBWidget()];
  }
}
''');

      Directory('${root.path}/packages/mfe_b/lib').createSync(recursive: true);
      File('${root.path}/packages/mfe_b/lib/mfe_b.dart').writeAsStringSync('''
class MfeBWidget {}
''');

      Directory('${root.path}/apps/host_app/lib').createSync(recursive: true);
      File('${root.path}/apps/host_app/lib/main.dart').writeAsStringSync('''
import 'package:mfe_a/mfe_a.dart';

void boot() {
  MfeAModule();
}
''');

      if (facetdYaml != null) {
        File('${root.path}/facetd.yaml').writeAsStringSync(facetdYaml);
      }
    }

    test('enforces INV-01, INV-04, INV-05, INV-07, and INV-09 on configured mfe_packages without extra args', () {
      writeBrownfieldAllInvariantsWorkspace(
        facetdYaml: '''
roots:
  - apps
  - packages
mfe_packages:
  - mfe_*
''',
      );

      final report = FacetdWorkspaceScanner.scan(root);
      expect(report.isClean, isFalse);
      expect(report.countsByRule['INV-01'], 1);
      expect(report.countsByRule['INV-04'], 3);
      expect(report.countsByRule['INV-05'], 1);
      expect(report.countsByRule['INV-07'], 2);
      expect(report.countsByRule['INV-09'], 1);
    });

    test('legacy deferred_packages-only facetd.yaml also enforces INV-01, INV-04, INV-05, INV-07, and INV-09', () {
      writeBrownfieldAllInvariantsWorkspace(
        facetdYaml: '''
deferred_packages:
  - mfe_*
''',
      );

      final report = FacetdWorkspaceScanner.scan(root);
      expect(report.countsByRule['INV-01'], 1);
      expect(report.countsByRule['INV-04'], 3);
      expect(report.countsByRule['INV-05'], 1);
      expect(report.countsByRule['INV-07'], 2);
      expect(report.countsByRule['INV-09'], 1);
    });

    test('INV-04 custom token wrapper allowlist suppresses only matching usages while keeping other invariants active', () {
      writeBrownfieldAllInvariantsWorkspace(
        facetdYaml: '''
roots: [apps, packages]
mfe_packages: [mfe_*]
rules:
  INV-04:
    mode: strict
    allowlist:
      - RivetTokens
''',
      );

      final report = FacetdWorkspaceScanner.scan(root);
      expect(report.countsByRule['INV-01'], 1);
      // Only the 2 raw Color/Colors.* usages remain; RivetTokens.surface(Color(...)) is suppressed.
      expect(report.countsByRule['INV-04'], 2);
      expect(report.countsByRule['INV-05'], 1);
      expect(report.countsByRule['INV-07'], 2);
      expect(report.countsByRule['INV-09'], 1);
    });

    test('INV-04 opt-out disables INV-04 while keeping INV-01, INV-05, INV-07, and INV-09 active', () {
      writeBrownfieldAllInvariantsWorkspace(
        facetdYaml: '''
roots:
  - apps
  - packages
mfe_packages:
  - mfe_*
rules:
  INV-04:
    enabled: false
''',
      );

      final report = FacetdWorkspaceScanner.scan(root);
      expect(report.disabledRules, contains('INV-04'));
      expect(report.countsByRule.containsKey('INV-04'), isFalse);
      expect(report.countsByRule['INV-01'], 1);
      expect(report.countsByRule['INV-05'], 1);
      expect(report.countsByRule['INV-07'], 2);
      expect(report.countsByRule['INV-09'], 1);
    });

    test(
      'contract_packages glob enforces INV-02 and INV-03 outside contracts/',
      () {
        Directory('${root.path}/modules/shared_contracts/lib')
            .createSync(recursive: true);
        File('${root.path}/modules/shared_contracts/lib/shared.dart')
            .writeAsStringSync('''
import 'package:flutter/widgets.dart';

class BadIntent implements MicroIntent {}
''');
        File('${root.path}/facetd.yaml').writeAsStringSync('''
roots: [modules]
contract_packages:
  - "*_contracts"
''');

        final report = FacetdWorkspaceScanner.scan(root);
        expect(report.countsByRule['INV-02'], 1);
        expect(report.countsByRule['INV-03'], 1);
      },
    );

    test('CLI applies facetd.yaml roots when --roots is omitted and allows --roots override', () {
      Directory('${root.path}/custom_modules/mfe_alpha/lib')
          .createSync(recursive: true);
      File('${root.path}/custom_modules/mfe_alpha/lib/alpha.dart')
          .writeAsStringSync('''
class Alpha {
  final c = const Color(0xFF000000);
}
''');
      Directory('${root.path}/other_root/clean_pkg/lib')
          .createSync(recursive: true);
      File('${root.path}/other_root/clean_pkg/lib/clean.dart')
          .writeAsStringSync('class Clean {}\n');
      File('${root.path}/facetd.yaml').writeAsStringSync('''
roots:
  - custom_modules
mfe_packages:
  - mfe_*
''');

      final packageRoot = File('bin/facetd_lint.dart').existsSync()
          ? Directory.current.path
          : '${Directory.current.path}/packages/facetd_lints';
      final exe = Platform.resolvedExecutable;
      final base = exe.split(Platform.pathSeparator).last;
      final dartExe = (base == 'dart' || base == 'dart.exe') ? exe : 'dart';

      // Without --roots, facetd.yaml roots (custom_modules) apply and INV-04 fires.
      final defaultRes = Process.runSync(dartExe, [
        'bin/facetd_lint.dart',
        root.path,
      ], workingDirectory: packageRoot);
      expect(defaultRes.exitCode, 1, reason: '${defaultRes.stdout}');
      expect(defaultRes.stdout as String, contains('[INV-04]'));

      // Explicit --roots overrides facetd.yaml roots.
      final overrideRes = Process.runSync(dartExe, [
        'bin/facetd_lint.dart',
        root.path,
        '--roots=other_root',
      ], workingDirectory: packageRoot);
      expect(
        overrideRes.exitCode,
        0,
        reason: '${overrideRes.stdout}\n${overrideRes.stderr}',
      );
    });
  });
}
