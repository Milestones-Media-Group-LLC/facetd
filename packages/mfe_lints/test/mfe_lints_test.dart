import 'dart:io';

import 'package:mfe_lints/mfe_lints.dart';
import 'package:test/test.dart';

void main() {
  group('MfeLinter', () {
    group('INV-01 (no cross-MFE imports)', () {
      test('detects cross-MFE imports of a *_mfe.dart entrypoint', () {
        const code = '''
import 'package:catalog_mfe/catalog_mfe.dart';

class CheckoutWidget {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-01');
        expect(violations.first.message, contains('Cross-MFE import detected'));
        expect(violations.first.line, 1);
      });

      test('detects cross-MFE imports regardless of the imported basename', () {
        const code = '''
import 'package:checkout_mfe/checkout_module.dart';

class CatalogWidget {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/catalog_mfe/lib/catalog_module.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-01');
        expect(violations.first.message, contains('checkout_mfe'));
      });

      test('allows same-package imports from within the feature', () {
        const code = '''
import 'package:catalog_mfe/catalog_module.dart';
import 'package:catalog_contract/catalog_contract.dart';
import 'package:mfe_core/mfe_core.dart';
import '../lib/widgets/row.dart';

void main() {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/catalog_mfe/test/catalog_module_test.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('allows apps/ and packages/ to import MFEs freely', () {
        const code = '''
import 'package:checkout_mfe/checkout_module.dart' deferred as checkout;
import 'package:catalog_mfe/catalog_module.dart';

void main() {}
''';
        expect(
          MfeLinter.analyzeSource(
            filePath: 'apps/host_shell/lib/main.dart',
            sourceCode: code,
          ),
          isEmpty,
        );
        expect(
          MfeLinter.analyzeSource(
            filePath: 'packages/mfe_codegen/lib/src/generator.dart',
            sourceCode: code,
          ),
          isEmpty,
        );
      });
    });

    group('INV-02 (pure Dart contracts)', () {
      test('detects flutter imports in pure Dart contracts', () {
        const code = '''
import 'package:flutter/material.dart';

class MyContract {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-02');
        expect(violations.first.message, contains('Pure Dart contract violated'));
      });

      test('detects dart:ui imports in mfe_annotations', () {
        const code = '''
import 'dart:ui';

class Marker {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'packages/mfe_annotations/lib/src/marker.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-02');
      });
    });

    group('INV-03 (sealed contract hierarchies)', () {
      test('flags a non-sealed class implementing MicroIntent', () {
        const code = '''
import 'package:mfe_annotations/mfe_annotations.dart';

class BadIntent implements MicroIntent {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-03');
        expect(
          violations.first.message,
          "Contract class 'BadIntent' must be sealed or final so "
          'MicroContractBus switches stay exhaustive.',
        );
        expect(violations.first.line, 3);
      });

      test('flags a non-sealed class implementing MicroResult', () {
        const code = '''
class BadResult implements MicroResult {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/results.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-03');
        expect(violations.first.message, contains("'BadResult'"));
      });

      test('flags an open subclass of a sealed contract class', () {
        const code = '''
sealed class SealedBase implements MicroIntent {}

class Child extends SealedBase {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-03');
        expect(violations.first.message, contains("'Child'"));
        expect(violations.first.line, 3);
      });

      test('passes a sealed hierarchy with final leaves', () {
        const code = '''
import 'package:mfe_annotations/mfe_annotations.dart';

sealed class CheckoutIntent implements MicroIntent {}

final class StartCheckoutIntent extends CheckoutIntent {
  const StartCheckoutIntent(this.cartId);
  final String cartId;
}

sealed class CheckoutResult implements MicroResult {}

final class CartModifiedResult extends CheckoutResult {}

sealed class CheckoutEvent implements MicroEvent {}

class PaymentAuthorized extends CheckoutEvent {}
''';
        // Note: PaymentAuthorized extends a sealed class and is therefore
        // flagged by rule (b); MicroEvent implementers themselves are not
        // subject to rule (a).
        final violations = MfeLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.single.message, contains("'PaymentAuthorized'"));
      });

      test('passes a fully sealed/final hierarchy', () {
        const code = '''
import 'package:mfe_annotations/mfe_annotations.dart';

sealed class CheckoutIntent implements MicroIntent {}

final class StartCheckoutIntent extends CheckoutIntent {}

sealed class OneClickIntent extends CheckoutIntent {}

final class OneClickBuyIntent extends OneClickIntent {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('does not apply to classes implementing only MicroEvent', () {
        const code = '''
class PaymentAuthorized implements MicroEvent {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/events.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('is not applied outside contracts/', () {
        const code = '''
class BadIntent implements MicroIntent {}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/local.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });
    });

    group('INV-04 (no raw colors in feature MFEs)', () {
      test('detects raw Color instantiation in feature MFE', () {
        const code = '''
class BadWidget {
  final color = Color(0xFF112233);
}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/view.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-04');
        expect(violations.first.message, contains('Raw Color literal detected'));
      });

      test('detects const Color and Colors.* usages', () {
        const code = '''
class BadWidget {
  final a = const Color(0xFF112233);
  final b = Colors.red;
}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/view.dart',
          sourceCode: code,
        );

        expect(violations.map((v) => v.ruleId), everyElement('INV-04'));
        expect(violations, hasLength(2));
      });

      test('excludes generated token files', () {
        const code = '''
class Tokens {
  final color = Color(0xFF112233);
}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout.tokens.g.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });
    });

    group('INV-05 (routes wrapped in MicroBoundary)', () {
      test('flags a handleRoute that returns a bare widget', () {
        const code = '''
part of 'checkout_module.dart';

class \$CheckoutModuleFederation {
  Widget? handleRoute(String path, BuildContext context) {
    if (path.startsWith('/checkout')) {
      return Container();
    }
    return null;
  }
}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-05');
        expect(
          violations.first.message,
          "Route builder 'handleRoute' must wrap every mounted MFE route in "
          'MicroBoundary.',
        );
      });

      test('flags an onGenerateRoute that never constructs MicroBoundary', () {
        const code = '''
class \$CheckoutModuleFederation {
  Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (context) => Container(),
    );
  }
}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-05');
        expect(violations.first.message, contains("'onGenerateRoute'"));
      });

      test('passes a handleRoute that wraps the route in MicroBoundary', () {
        const code = '''
class \$CheckoutModuleFederation {
  Widget? handleRoute(String path, BuildContext context) {
    final match = RegExp(r'^/checkout/(?<cartId>[^/?#]+)\$').firstMatch(path);
    if (match != null) {
      return MicroBoundary(
        scope: scope,
        child: Builder(
          builder: (context) => CheckoutModule.checkoutPage(context),
        ),
      );
    }
    return null;
  }

  Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (context) => const MicroBoundary<StartCheckoutIntent, CheckoutResult>(
        scope: scope,
        child: SizedBox(),
      ),
    );
  }
}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('is not applied outside features/', () {
        const code = '''
class HostRouter {
  Widget? handleRoute(String path, BuildContext context) => Container();
}
''';
        final violations = MfeLinter.analyzeSource(
          filePath: 'apps/host_shell/lib/router.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });
    });

    test('passes compliant source code with zero violations', () {
      const contractCode = '''
import 'package:mfe_annotations/mfe_annotations.dart';

sealed class CheckoutIntent implements MicroIntent {}
''';
      final contractViolations = MfeLinter.analyzeSource(
        filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
        sourceCode: contractCode,
      );
      expect(contractViolations, isEmpty);
    });
  });

  group('MfeLintReport', () {
    test('countsByRule always contains every invariant', () {
      const report = MfeLintReport(
        rootPath: '/ws',
        filesScanned: 0,
        files: [],
        elapsed: Duration.zero,
      );

      expect(report.countsByRule.keys, MfeLinter.ruleIds);
      expect(report.countsByRule.values, everyElement(0));
      expect(report.isClean, isTrue);
      expect(report.totalViolations, 0);
    });

    test('aggregates violations and renders a summary table', () {
      final report = MfeLintReport(
        rootPath: '/ws',
        filesScanned: 3,
        files: [
          MfeLintFileResult(
            path: 'features/a_mfe/lib/a.dart',
            violations: [
              MfeLintViolation(
                ruleId: 'INV-01',
                message: 'x',
                offset: 0,
                line: 1,
              ),
              MfeLintViolation(
                ruleId: 'INV-04',
                message: 'y',
                offset: 10,
                line: 2,
              ),
            ],
          ),
          MfeLintFileResult(
            path: 'features/b_mfe/lib/b.dart',
            violations: [
              MfeLintViolation(
                ruleId: 'INV-04',
                message: 'z',
                offset: 0,
                line: 7,
              ),
            ],
          ),
        ],
        elapsed: const Duration(milliseconds: 42),
      );

      expect(report.totalViolations, 3);
      expect(report.isClean, isFalse);
      expect(report.countsByRule, {
        'INV-01': 1,
        'INV-02': 0,
        'INV-03': 0,
        'INV-04': 2,
        'INV-05': 0,
        'INV-06': 0,
      });

      final table = report.renderSummaryTable();
      expect(table, contains('Invariant'));
      expect(table, contains('Violations'));
      expect(table, contains('INV-04'));
      expect(table, contains('Files scanned: 3'));
      expect(table, contains('Elapsed: 42ms'));

      expect(
        report.renderViolations(),
        'features/a_mfe/lib/a.dart:1 [INV-01] x\n'
        'features/a_mfe/lib/a.dart:2 [INV-04] y\n'
        'features/b_mfe/lib/b.dart:7 [INV-04] z\n',
      );
    });
  });

  group('MfeWorkspaceScanner', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('mfe_lints_scanner_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('locateWorkspaceRoot finds the pubspec with a workspace: key', () {
      File('${tempDir.path}/pubspec.yaml')
          .writeAsStringSync('name: ws\nworkspace:\n  - apps/a\n');
      final nested = Directory('${tempDir.path}/apps/a/lib/src')
        ..createSync(recursive: true);

      final root = MfeWorkspaceScanner.locateWorkspaceRoot(nested);

      expect(root, isNotNull);
      expect(root!.path, tempDir.absolute.path);
    });

    test('locateWorkspaceRoot returns null when no root exists', () {
      final nested = Directory('${tempDir.path}/a/b')
        ..createSync(recursive: true);

      // A temp dir has no workspace pubspec and no apps+features pair above
      // it (unless the system temp lives inside a workspace, which it does
      // not on supported CI hosts).
      final root = MfeWorkspaceScanner.locateWorkspaceRoot(nested);

      expect(root, isNull);
    });

    test('scan reports root-relative paths and skips ignored directories', () {
      File('${tempDir.path}/pubspec.yaml').writeAsStringSync('workspace:\n');
      final feature = Directory('${tempDir.path}/features/catalog_mfe/lib')
        ..createSync(recursive: true);
      File('${feature.path}/catalog_module.dart').writeAsStringSync('''
import 'package:checkout_mfe/checkout_module.dart';
''');
      final skipped = Directory('${tempDir.path}/features/catalog_mfe/.dart_tool')
        ..createSync(recursive: true);
      File('${skipped.path}/junk.dart').writeAsStringSync('''
import 'package:checkout_mfe/checkout_module.dart';
''');
      final contract = Directory('${tempDir.path}/contracts/c_contract/lib')
        ..createSync(recursive: true);
      File('${contract.path}/c_contract.dart').writeAsStringSync('''
sealed class CIntent implements MicroIntent {}
''');

      final report = MfeWorkspaceScanner.scan(tempDir);

      expect(report.filesScanned, 2);
      expect(report.totalViolations, 1);
      expect(report.files.single.path,
          'features/catalog_mfe/lib/catalog_module.dart');
      expect(report.files.single.violations.single.ruleId, 'INV-01');
      expect(report.countsByRule['INV-01'], 1);
    });

    test('scans the real workspace quickly and reports it clean', () {
      final root = MfeWorkspaceScanner.locateWorkspaceRoot(Directory.current);
      expect(root, isNotNull,
          reason: 'tests must run from within the Pub workspace');

      final report = MfeWorkspaceScanner.scan(root!);

      expect(report.filesScanned, greaterThan(20));
      expect(report.elapsed, lessThan(const Duration(seconds: 2)));
      expect(
        report.isClean,
        isTrue,
        reason: '${report.renderSummaryTable()}\n${report.renderViolations()}',
      );
    });
  });
}
