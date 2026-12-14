import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';

void main() {
  const sampleSource = '''
import 'package:catalog_mfe/catalog_module.dart';

class CheckoutWidget {}
''';

  final violations = FacetdLinter.analyzeSource(
    filePath: 'features/checkout_mfe/lib/checkout_module.dart',
    sourceCode: sampleSource,
  );

  for (final violation in violations) {
    stdout.writeln(violation.toString());
  }
  assert(violations.length == 1);
  assert(violations.first.ruleId == 'INV-01');
}
