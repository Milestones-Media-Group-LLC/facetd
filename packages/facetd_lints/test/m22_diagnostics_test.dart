import 'dart:convert';
import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';
import 'package:test/test.dart';

void main() {
  group('INV-09 (no direct Navigator.pushNamed in feature MFEs)', () {
    test('flags Navigator.pushNamed and Navigator.of(context).pushNamed', () {
      const source = '''
import 'package:flutter/widgets.dart';

void open(BuildContext context) {
  Navigator.pushNamed(context, '/checkout');
  Navigator.of(context).pushNamed('/cart');
  Navigator.maybeOf(context)?.pushNamed('/orders');
}
''';
      final violations = FacetdLinter.analyzeSource(
        filePath: 'features/catalog_mfe/lib/src/nav.dart',
        sourceCode: source,
      );
      final inv09 = violations.where((v) => v.ruleId == 'INV-09').toList();
      expect(inv09, hasLength(3));
      expect(inv09[0].line, 4);
      expect(inv09[0].column, 3);
      expect(inv09[0].length, greaterThan(0));
      expect(inv09[0].subCode, 'INV-09-NAVIGATOR-PUSH-NAMED');
      expect(inv09[0].remediation, contains('MicroNavigation'));
      expect(inv09[1].line, 5);
      expect(inv09[2].line, 6);
    });

    test('is skipped in feature tests and outside features/', () {
      const source = '''
void open(dynamic context) {
  Navigator.pushNamed(context, '/checkout');
}
''';
      expect(
        FacetdLinter.analyzeSource(
          filePath: 'features/catalog_mfe/test/nav_test.dart',
          sourceCode: source,
        ).where((v) => v.ruleId == 'INV-09'),
        isEmpty,
      );
      expect(
        FacetdLinter.analyzeSource(
          filePath: 'apps/host_app/lib/main.dart',
          sourceCode: source,
        ).where((v) => v.ruleId == 'INV-09'),
        isEmpty,
      );
    });
  });

  group(
    'INV-06 unified ContractSurface (pubspec, exports, typedefs, spans)',
    () {
      late Directory root;
      late Directory pkg;

      setUp(() {
        root = Directory.systemTemp.createTempSync('facetd_m22_inv06_');
        pkg = Directory('${root.path}/contracts/billing_contract')
          ..createSync(recursive: true);
        Directory('${pkg.path}/lib').createSync();
        File('${pkg.path}/pubspec.yaml').writeAsStringSync('''
name: billing_contract
version: 1.0.0
''');
        File('${pkg.path}/lib/billing_contract.dart').writeAsStringSync('''
@MicroContract('billing', version: '1.0.0')
library;

export 'src/models.dart';

typedef InvoiceId = String;

sealed class BillingIntent {}
final class PayInvoiceIntent extends BillingIntent {
  final InvoiceId invoiceId;
  const PayInvoiceIntent({required this.invoiceId});
}
''');
        FacetdWorkspaceScanner.updateContractLocks(root);
      });

      tearDown(() => root.deleteSync(recursive: true));

      test('detects pubspec.yaml version mismatch with exact span', () {
        File('${pkg.path}/pubspec.yaml').writeAsStringSync('''
name: billing_contract
version: 0.9.0
''');
        final report = FacetdWorkspaceScanner.scan(root);
        expect(report.isClean, isFalse);
        final pubspecFile = report.files.singleWhere(
          (f) => f.path == 'contracts/billing_contract/pubspec.yaml',
        );
        final violation = pubspecFile.violations.single;
        expect(violation.ruleId, 'INV-06');
        expect(violation.subCode, 'INV-06-PUBSPEC-VERSION-MISMATCH');
        expect(violation.line, 2);
        expect(violation.column, 1);
        expect(violation.length, greaterThan(0));
        expect(violation.remediation, contains('1.0.0'));
      });

      test('tracks removed export and changed typedef as breaking with annotation span', () {
        File('${pkg.path}/lib/billing_contract.dart').writeAsStringSync('''
// Leading comment so @MicroContract is not on line 1
@MicroContract('billing', version: '1.0.0')
library;

typedef InvoiceId = int;

sealed class BillingIntent {}
final class PayInvoiceIntent extends BillingIntent {
  final InvoiceId invoiceId;
  const PayInvoiceIntent({required this.invoiceId});
}
''');
        final report = FacetdWorkspaceScanner.scan(root);
        expect(report.isClean, isFalse);
        final dartFile = report.files.singleWhere(
          (f) =>
              f.path == 'contracts/billing_contract/lib/billing_contract.dart',
        );
        final subCodes = dartFile.violations.map((v) => v.subCode).toList();
        expect(subCodes, everyElement('INV-06-UNVERSIONED-BREAKING'));
        expect(
          dartFile.violations.any((v) => v.message.contains('src/models.dart')),
          isTrue,
        );
        expect(
          dartFile.violations.any(
            (v) => v.message.contains('Typedef InvoiceId'),
          ),
          isTrue,
        );
        for (final v in dartFile.violations) {
          expect(v.line, 2);
          expect(v.length, greaterThan(0));
          expect(v.remediation, isNotNull);
        }
      });
    },
  );

  group('JSON, SARIF v2.1.0, exact spans, and AST introspection', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('facetd_m22_sarif_');
      Directory('${root.path}/contracts/alpha_contract/lib')
          .createSync(recursive: true);
      File('${root.path}/contracts/alpha_contract/pubspec.yaml')
          .writeAsStringSync('name: alpha_contract\nversion: 1.0.0\n');
      File('${root.path}/contracts/alpha_contract/lib/alpha_contract.dart')
          .writeAsStringSync('''
@MicroContract('alpha', version: '1.0.0')
library;

sealed class AlphaAddress {}
final class FirstAlpha extends AlphaAddress {
  static const String nodeId = 'shared.node';
  const FirstAlpha();
}
final class SecondAlpha extends AlphaAddress {
  static const String nodeId = 'shared.node';
  const SecondAlpha();
}
''');
      FacetdWorkspaceScanner.updateContractLocks(root);

      Directory('${root.path}/features/alpha_mfe/lib')
          .createSync(recursive: true);
      File('${root.path}/features/alpha_mfe/lib/alpha_module.descriptor.g.dart')
          .writeAsStringSync('''
import 'package:facetd_core/facetd_core.dart';

const FacetdGraphDescriptor alphaDescriptor = FacetdGraphDescriptor(
  mfeId: 'alpha',
  moduleUri: 'package:alpha_mfe/alpha_module.dart',
  nodes: [
    MountNodeSpec(
      id: 'missingMount',
      addressId: 'does.not.exist',
    ),
  ],
);
''');
    });

    tearDown(() => root.deleteSync(recursive: true));

    test('emits exact spans, JSON, and valid SARIF v2.1.0', () {
      final report = FacetdWorkspaceScanner.scan(root);
      expect(report.isClean, isFalse);

      final allViolations = [for (final f in report.files) ...f.violations];
      final idClash = allViolations.singleWhere(
        (v) => v.subCode == 'INV-07-ID-CLASH',
      );
      expect(idClash.line, 6);
      expect(idClash.column, greaterThan(1));
      expect(idClash.length, "'shared.node'".length);
      expect(idClash.remediation, isNotNull);

      final dangling = allViolations.singleWhere(
        (v) => v.subCode == 'INV-07-DANGLING-ADDRESS',
      );
      expect(dangling.line, 9);
      expect(dangling.column, greaterThan(1));
      expect(dangling.length, "addressId: 'does.not.exist'".length);
      expect(dangling.remediation, contains('shared.node'));

      final parsedJson =
          jsonDecode(report.renderJson()) as Map<String, Object?>;
      expect(parsedJson['schemaVersion'], '1.0.0');
      expect(parsedJson['isClean'], isFalse);
      final jsonViolations = parsedJson['violations'] as List<Object?>;
      expect(jsonViolations.length, greaterThanOrEqualTo(2));

      final parsedSarif =
          jsonDecode(report.renderSarif()) as Map<String, Object?>;
      expect(parsedSarif['version'], '2.1.0');
      final runs = parsedSarif['runs'] as List<Object?>;
      expect(runs, hasLength(1));
      final run = runs.single as Map<String, Object?>;
      final results = run['results'] as List<Object?>;
      expect(results.length, greaterThanOrEqualTo(2));
      final firstResult = results.first as Map<String, Object?>;
      final region =
          (((firstResult['locations'] as List<Object?>).first
                      as Map<String, Object?>)['physicalLocation']
                  as Map<String, Object?>)['region']
              as Map<String, Object?>;
      expect(region['startLine'], greaterThanOrEqualTo(1));
      expect(region['startColumn'], greaterThanOrEqualTo(1));
      expect(region['charLength'], greaterThan(0));
    });

    test('FacetdWorkspaceIntrospection emits unified JSON + Mermaid', () {
      final snapshot = FacetdWorkspaceIntrospection.scan(root);
      final decoded = jsonDecode(snapshot.renderJson()) as Map<String, Object?>;
      expect(decoded['schemaVersion'], '1.0.0');
      final contracts = decoded['contracts'] as Map<String, Object?>;
      expect(contracts.keys, contains('alpha_contract'));
      final descriptors = decoded['descriptors'] as List<Object?>;
      expect(descriptors, hasLength(1));
      final mermaid = decoded['mermaid'] as String;
      expect(mermaid, startsWith('flowchart TD\n'));
      expect(mermaid, contains('missingMount'));
    });
  });
}
