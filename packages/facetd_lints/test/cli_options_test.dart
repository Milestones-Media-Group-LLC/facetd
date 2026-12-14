import 'dart:convert';
import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';
import 'package:test/test.dart';

void main() {
  group('FacetdWorkspaceScanner disabledRules & custom roots', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('facetd_cli_options_');
    });

    tearDown(() => root.deleteSync(recursive: true));

    test(
      'disabledRules skips INV-04 and INV-08 across report, JSON, and SARIF',
      () {
        Directory('${root.path}/features/shop_mfe/lib')
            .createSync(recursive: true);
        File('${root.path}/features/shop_mfe/lib/shop_module.dart')
            .writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

class ShopPage extends StatelessWidget {
  const ShopPage({super.key});
  @override
  Widget build(BuildContext context) => Container(color: Color(0xFF112233));
}
''');

        final baseline = FacetdWorkspaceScanner.scan(root);
        expect(baseline.isClean, isFalse);
        expect(baseline.countsByRule['INV-04'], 1);
        expect(baseline.countsByRule['INV-08'], 1);
        expect(baseline.toJson().containsKey('disabledRules'), isFalse);

        final suppressed = FacetdWorkspaceScanner.scan(
          root,
          disabledRules: {'inv-04', 'INV-08'},
        );
        expect(suppressed.isClean, isTrue);
        expect(suppressed.countsByRule.containsKey('INV-04'), isFalse);
        expect(suppressed.countsByRule.containsKey('INV-08'), isFalse);

        final summary = suppressed.renderSummaryTable();
        final disabledIndex = summary.indexOf('Disabled: INV-04, INV-08');
        final filesIndex = summary.indexOf('Files scanned:');
        expect(disabledIndex, greaterThanOrEqualTo(0));
        expect(filesIndex, greaterThan(disabledIndex));

        final json = suppressed.toJson();
        expect(json['isClean'], isTrue);
        expect(json['disabledRules'], ['INV-04', 'INV-08']);

        final sarif = suppressed.toSarif();
        final runs = sarif['runs']! as List<Object?>;
        final driver =
            ((runs.single as Map<String, Object?>)['tool']!
                    as Map<String, Object?>)['driver']!
                as Map<String, Object?>;
        final ruleIds = [
          for (final r in driver['rules']! as List<Object?>)
            (r as Map<String, Object?>)['id'],
        ];
        expect(ruleIds, isNot(contains('INV-04')));
        expect(ruleIds, isNot(contains('INV-08')));
      },
    );

    test('disabledRules suppresses INV-06 and INV-07 workspace checks', () {
      Directory('${root.path}/contracts/billing_contract/lib')
          .createSync(recursive: true);
      File('${root.path}/contracts/billing_contract/pubspec.yaml')
          .writeAsStringSync('name: billing_contract\nversion: 1.0.0\n');
      File('${root.path}/contracts/billing_contract/lib/billing_contract.dart')
          .writeAsStringSync('''
@MicroContract('billing', version: '1.0.0')
library;
''');
      Directory('${root.path}/features/billing_mfe/lib')
          .createSync(recursive: true);
      File('${root.path}/features/billing_mfe/lib/billing.descriptor.g.dart')
          .writeAsStringSync('''
import 'package:facetd_core/facetd_core.dart';

const FacetdGraphDescriptor billingDescriptor = FacetdGraphDescriptor(
  mfeId: 'billing',
  moduleUri: 'package:billing_mfe/billing_module.dart',
  nodes: [
    MountNodeSpec(id: 'missing', addressId: 'unknown.node'),
  ],
);
''');

      expect(FacetdWorkspaceScanner.scan(root).isClean, isFalse);
      final report = FacetdWorkspaceScanner.scan(
        root,
        disabledRules: {'INV-06', 'INV-07'},
      );
      expect(report.isClean, isTrue);
    });

    test('custom roots enforce INV-01, INV-02, INV-06, INV-07 and support lock/introspection', () {
      Directory('${root.path}/modules/billing_contract/lib')
          .createSync(recursive: true);
      File('${root.path}/modules/billing_contract/pubspec.yaml')
          .writeAsStringSync('name: billing_contract\nversion: 1.0.0\n');
      File('${root.path}/modules/billing_contract/lib/billing_contract.dart')
          .writeAsStringSync('''
@MicroContract('billing', version: '1.0.0')
library;

import 'package:facetd_core/facetd_core.dart';

sealed class BillingAddress implements MicroNodeAddress {
  const BillingAddress();
}

final class PayAddress extends BillingAddress {
  static const String nodeId = 'billing.pay';
  const PayAddress();
}
''');

      Directory('${root.path}/modules/billing_mfe/lib')
          .createSync(recursive: true);
      File(
        '${root.path}/modules/billing_mfe/lib/billing_module.descriptor.g.dart',
      ).writeAsStringSync('''
import 'package:facetd_core/facetd_core.dart';

const FacetdGraphDescriptor billingDescriptor = FacetdGraphDescriptor(
  mfeId: 'billing',
  moduleUri: 'package:billing_mfe/billing_module.dart',
  nodes: [
    MountNodeSpec(id: 'payMount', addressId: 'billing.pay'),
  ],
);
''');
      File('${root.path}/modules/billing_mfe/lib/billing_module.dart')
          .writeAsStringSync('''
import 'package:facetd_flutter/facetd_flutter.dart';
''');

      Directory('${root.path}/modules/orders_mfe/lib')
          .createSync(recursive: true);
      File('${root.path}/modules/orders_mfe/lib/orders_module.dart')
          .writeAsStringSync('''
import 'package:billing_mfe/billing_module.dart';
''');

      Directory('${root.path}/shell/main_app/lib').createSync(recursive: true);
      File('${root.path}/shell/main_app/lib/main.dart').writeAsStringSync('''
import 'package:billing_mfe/billing_module.dart';
''');

      final missingLock = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['modules', 'shell'],
      );
      final initialRules = [
        for (final f in missingLock.files)
          for (final v in f.violations) v.ruleId,
      ];
      expect(initialRules, containsAll(['INV-01', 'INV-06', 'INV-07']));

      final written = FacetdWorkspaceScanner.updateContractLocks(
        root,
        roots: const ['modules'],
      );
      expect(written, hasLength(1));
      expect(
        File('${root.path}/modules/billing_contract/$contractLockFileName')
            .existsSync(),
        isTrue,
      );

      // Fix contract INV-02 test in-place, then restore for clean verification.
      File('${root.path}/modules/billing_contract/lib/billing_contract.dart')
          .writeAsStringSync('''
@MicroContract('billing', version: '1.0.0')
library;

import 'package:facetd_core/facetd_core.dart';
import 'package:flutter/widgets.dart';

sealed class BillingAddress implements MicroNodeAddress {
  const BillingAddress();
}

final class PayAddress extends BillingAddress {
  static const String nodeId = 'billing.pay';
  const PayAddress();
}
''');
      final withFlutterContract = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['modules', 'shell'],
      );
      expect(
        withFlutterContract.files.any(
          (f) =>
              f.path == 'modules/billing_contract/lib/billing_contract.dart' &&
              f.violations.any((v) => v.ruleId == 'INV-02'),
        ),
        isTrue,
      );

      // Clean up violations across custom roots.
      File('${root.path}/modules/billing_contract/lib/billing_contract.dart')
          .writeAsStringSync('''
@MicroContract('billing', version: '1.0.0')
library;

import 'package:facetd_core/facetd_core.dart';

sealed class BillingAddress implements MicroNodeAddress {
  const BillingAddress();
}

final class PayAddress extends BillingAddress {
  static const String nodeId = 'billing.pay';
  const PayAddress();
}
''');
      File('${root.path}/modules/orders_mfe/lib/orders_module.dart')
          .writeAsStringSync('''
import 'package:facetd_flutter/facetd_flutter.dart';
''');
      File('${root.path}/shell/main_app/lib/main.dart').writeAsStringSync('''
import 'package:billing_mfe/billing_module.dart' deferred as billing_mfe;
import 'package:billing_mfe/billing_module.descriptor.g.dart';
''');

      final clean = FacetdWorkspaceScanner.scan(
        root,
        roots: const ['modules', 'shell'],
      );
      expect(clean.isClean, isTrue, reason: clean.renderViolations());
      expect(clean.filesScanned, 5);

      final introspection = FacetdWorkspaceIntrospection.scan(
        root,
        roots: const ['modules', 'shell'],
      );
      expect(introspection.contracts.keys, ['billing_contract']);
      expect(introspection.descriptors, hasLength(1));
    });
  });

  group('facetd_lint CLI --disable and --roots', () {
    late String packageRoot;
    late String dartExecutable;
    late Directory root;

    setUpAll(() {
      if (File('bin/facetd_lint.dart').existsSync()) {
        packageRoot = Directory.current.path;
      } else if (File('packages/facetd_lints/bin/facetd_lint.dart')
          .existsSync()) {
        packageRoot = '${Directory.current.path}/packages/facetd_lints';
      } else {
        throw StateError(
          'Could not locate packages/facetd_lints from ${Directory.current.path}',
        );
      }

      final exe = Platform.resolvedExecutable;
      final base = exe.split(Platform.pathSeparator).last;
      dartExecutable = (base == 'dart' || base == 'dart.exe') ? exe : 'dart';
    });

    setUp(() {
      root = Directory.systemTemp.createTempSync('facetd_lint_bin_');
    });

    tearDown(() => root.deleteSync(recursive: true));

    ProcessResult runCli(List<String> args) => Process.runSync(dartExecutable, [
      'bin/facetd_lint.dart',
      ...args,
    ], workingDirectory: packageRoot);

    test('suppresses disabled rules via --disable and prints footer', () {
      Directory('${root.path}/features/shop_mfe/lib')
          .createSync(recursive: true);
      File('${root.path}/features/shop_mfe/lib/shop_module.dart')
          .writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

class ShopPage extends StatelessWidget {
  const ShopPage({super.key});
  @override
  Widget build(BuildContext context) => Container(color: Color(0xFF112233));
}
''');

      final res = runCli([root.path, '--disable=INV-04,INV-08']);
      expect(res.exitCode, 0, reason: '${res.stdout}\n${res.stderr}');
      expect(res.stdout as String, contains('Disabled: INV-04, INV-08'));
    });

    test(
      'scans custom directories with --roots and updates contract locks',
      () {
        Directory('${root.path}/modules/billing_contract/lib')
            .createSync(recursive: true);
        File('${root.path}/modules/billing_contract/pubspec.yaml')
            .writeAsStringSync('name: billing_contract\nversion: 1.0.0\n');
        File('${root.path}/modules/billing_contract/lib/billing_contract.dart')
            .writeAsStringSync('''
@MicroContract('billing', version: '1.0.0')
library;
''');
        Directory('${root.path}/shell/main_app/lib')
            .createSync(recursive: true);
        File('${root.path}/shell/main_app/lib/main.dart').writeAsStringSync(
          "import 'package:facetd_flutter/facetd_flutter.dart';\n",
        );

        final lockRes = runCli([
          root.path,
          '--roots=modules,shell',
          '--update-contract-locks',
        ]);
        expect(
          lockRes.exitCode,
          0,
          reason: '${lockRes.stdout}\n${lockRes.stderr}',
        );
        expect(
          File('${root.path}/modules/billing_contract/$contractLockFileName')
              .existsSync(),
          isTrue,
        );

        final scanRes = runCli([root.path, '--roots=modules,shell', '--json']);
        expect(
          scanRes.exitCode,
          0,
          reason: '${scanRes.stdout}\n${scanRes.stderr}',
        );
        final parsed =
            jsonDecode(scanRes.stdout as String) as Map<String, Object?>;
        expect(parsed['isClean'], isTrue);
        expect(parsed['filesScanned'], 2);
      },
    );

    test('exits with code 2 on unknown rule ID or unknown flag', () {
      Directory('${root.path}/apps').createSync();

      final badRule = runCli([root.path, '--disable=INV-99']);
      expect(badRule.exitCode, 2);
      expect(badRule.stderr as String, contains('INV-99'));

      final badFlag = runCli([root.path, '--unknown-flag']);
      expect(badFlag.exitCode, 2);
      expect(badFlag.stderr as String, contains('--unknown-flag'));
    });

    test('warns on stderr when disabling a core isolation/deferred rule', () {
      Directory('${root.path}/apps').createSync();

      final warnRes = runCli([root.path, '--disable=INV-07']);
      expect(warnRes.exitCode, 0);
      expect(warnRes.stderr as String, contains('Warning: disabling INV-07'));
    });
  });
}
