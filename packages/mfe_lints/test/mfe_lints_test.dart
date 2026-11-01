import 'package:mfe_lints/mfe_lints.dart';
import 'package:test/test.dart';

void main() {
  group('MfeLinter', () {
    test('enforces INV-01: detects cross-MFE imports', () {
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
    });

    test('enforces INV-02: detects flutter imports in pure Dart contracts', () {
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

    test('enforces INV-04: detects raw Color instantiation in feature MFE', () {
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
}
