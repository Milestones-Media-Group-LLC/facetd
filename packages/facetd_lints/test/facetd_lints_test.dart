import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';
import 'package:test/test.dart';

void main() {
  group('FacetdLinter', () {
    group('INV-01 (no cross-MFE imports)', () {
      test('detects cross-MFE imports of a *_mfe.dart entrypoint', () {
        const code = '''
import 'package:catalog_mfe/catalog_mfe.dart';

class CheckoutWidget {}
''';
        final violations = FacetdLinter.analyzeSource(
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
        final violations = FacetdLinter.analyzeSource(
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
import 'package:facetd_flutter/facetd_flutter.dart';
import '../lib/widgets/row.dart';

void main() {}
''';
        final violations = FacetdLinter.analyzeSource(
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
          FacetdLinter.analyzeSource(
            filePath: 'apps/host_shell/lib/main.dart',
            sourceCode: code,
          ),
          isEmpty,
        );
        expect(
          FacetdLinter.analyzeSource(
            filePath: 'packages/facetd_codegen/lib/src/generator.dart',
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
        final violations = FacetdLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-02');
        expect(
          violations.first.message,
          contains('Pure Dart contract violated'),
        );
      });

      test('detects flutter imports in facetd_jaspr', () {
        const code = '''
import 'package:flutter/widgets.dart';

class Adapter {}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'packages/facetd_jaspr/lib/src/adapter.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-02');
      });

      test('detects dart:ui imports in facetd_annotations', () {
        const code = '''
import 'dart:ui';

class Marker {}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'packages/facetd_annotations/lib/src/marker.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-02');
      });

      test(
        'detects flutter imports in pure-Dart UI, feature, and Jaspr packages',
        () {
          const code = "import 'package:flutter/material.dart';\n";
          for (final path in const [
            'packages/facetd_tokens_core/lib/ir.dart',
            'packages/facetd_tokens_jaspr/lib/facetd_tokens_jaspr.dart',
            'packages/facetd_ui/lib/facetd_ui.dart',
            'packages/facetd_ui_jaspr/lib/facetd_ui_jaspr.dart',
            'packages/facetd_jaspr_codegen/lib/src/gen.dart',
            'packages/launchpad_tasks_feature/lib/feature.dart',
            'features/launchpad_tasks_jaspr_mfe/lib/tasks_module.dart',
            'apps/launchpad_jaspr/lib/main.dart',
          ]) {
            final violations = FacetdLinter.analyzeSource(
              filePath: path,
              sourceCode: code,
            );
            expect(violations.map((v) => v.ruleId), [
              'INV-02',
            ], reason: 'Expected INV-02 violation for $path');
          }
        },
      );

      test('detects material_ui and cupertino_ui imports in pure Dart contracts and packages', () {
        for (final uri in const [
          'package:material_ui/material_ui.dart',
          'package:cupertino_ui/cupertino_ui.dart',
        ]) {
          final code = "import '$uri';\n";
          for (final path in const [
            'contracts/checkout_contract/lib/checkout_contract.dart',
            'packages/facetd_annotations/lib/src/marker.dart',
            'packages/facetd_tokens_core/lib/ir.dart',
            'packages/facetd_tokens_jaspr/lib/facetd_tokens_jaspr.dart',
            'packages/facetd_ui/lib/facetd_ui.dart',
            'packages/launchpad_tasks_feature/lib/feature.dart',
            'apps/launchpad_jaspr/lib/main.dart',
          ]) {
            final violations = FacetdLinter.analyzeSource(
              filePath: path,
              sourceCode: code,
            );
            expect(violations.map((v) => v.ruleId), [
              'INV-02',
            ], reason: 'Expected INV-02 violation for $uri in $path');
          }
        }
      });

      test('allows flutter widgets and separated UI libraries in Flutter packages, features, and hosts', () {
        const code = '''
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
''';
        for (final path in const [
          'packages/facetd_ui_flutter/lib/facetd_ui_flutter.dart',
          'features/launchpad_tasks_flutter_mfe/lib/tasks_module.dart',
          'apps/launchpad_flutter/lib/main.dart',
        ]) {
          final violations = FacetdLinter.analyzeSource(
            filePath: path,
            sourceCode: code,
          );
          expect(
            violations,
            isEmpty,
            reason: 'Expected separated UI imports to be allowed in $path',
          );
        }
      });
    });

    group('INV-08 (separate UI libraries)', () {
      test('flags legacy flutter/material.dart and flutter/cupertino.dart imports and exports', () {
        for (final uri in const [
          'package:flutter/material.dart',
          'package:flutter/cupertino.dart',
          'package:flutter/src/material/theme.dart',
          'package:flutter/src/cupertino/colors.dart',
        ]) {
          for (final code in ["import '$uri';\n", "export '$uri';\n"]) {
            for (final path in const [
              'packages/facetd_flutter/lib/src/micro_page.dart',
              'packages/facetd_tokens_flutter/lib/testing.dart',
              'packages/facetd_ui_flutter/lib/src/token_mapping.dart',
              'features/checkout_mfe/lib/checkout_module.dart',
              'apps/host_shell/lib/main.dart',
            ]) {
              final violations = FacetdLinter.analyzeSource(
                filePath: path,
                sourceCode: code,
              );
              expect(violations.map((v) => v.ruleId), [
                'INV-08',
              ], reason: 'Expected INV-08 for $code in $path');
              expect(
                violations.first.message,
                contains('package:material_ui/material_ui.dart'),
              );
            }
          }
        }
      });

      test('allows package:material_ui, package:cupertino_ui, and core flutter libraries', () {
        const code = '''
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
export 'package:material_ui/material_ui.dart';
''';
        for (final path in const [
          'packages/facetd_flutter/lib/src/micro_page.dart',
          'packages/facetd_tokens_flutter/lib/cupertino.dart',
          'packages/facetd_ui_flutter/lib/src/flutter_node_renderer.dart',
          'features/catalog_mfe/lib/catalog_module.dart',
          'apps/host_shell/lib/main.dart',
        ]) {
          final violations = FacetdLinter.analyzeSource(
            filePath: path,
            sourceCode: code,
          );
          expect(violations, isEmpty, reason: 'Unexpected violation in $path');
        }
      });
    });

    group('INV-03 (sealed contract hierarchies)', () {
      test('flags a non-sealed class implementing MicroIntent', () {
        const code = '''
import 'package:facetd_annotations/facetd_annotations.dart';

class BadIntent implements MicroIntent {}
''';
        final violations = FacetdLinter.analyzeSource(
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
        final violations = FacetdLinter.analyzeSource(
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
        final violations = FacetdLinter.analyzeSource(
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
import 'package:facetd_annotations/facetd_annotations.dart';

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
        final violations = FacetdLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.single.message, contains("'PaymentAuthorized'"));
      });

      test('passes a fully sealed/final hierarchy', () {
        const code = '''
import 'package:facetd_annotations/facetd_annotations.dart';

sealed class CheckoutIntent implements MicroIntent {}

final class StartCheckoutIntent extends CheckoutIntent {}

sealed class OneClickIntent extends CheckoutIntent {}

final class OneClickBuyIntent extends OneClickIntent {}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('does not apply to classes implementing only MicroEvent', () {
        const code = '''
class PaymentAuthorized implements MicroEvent {}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'contracts/checkout_contract/lib/events.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('flags an open MicroNodeAddress and an unconst address leaf', () {
        const code = '''
class OpenAddress implements MicroNodeAddress {}

sealed class CatalogAddress implements MicroNodeAddress {
  const CatalogAddress();
}

final class CatalogPageAddress extends CatalogAddress {
  CatalogPageAddress();
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'contracts/catalog_contract/lib/catalog_contract.dart',
          sourceCode: code,
        );

        expect(
          violations.map((violation) => violation.message),
          containsAll([
            contains("Address class 'OpenAddress' must be a sealed root"),
            contains("Address leaf 'CatalogPageAddress' must have a const"),
            contains("Address leaf 'CatalogPageAddress' must declare"),
          ]),
        );
      });

      test('passes a sealed address root with a const final leaf', () {
        const code = '''
sealed class CatalogAddress implements MicroNodeAddress {
  const CatalogAddress();
}

final class CatalogPageAddress extends CatalogAddress {
  static const String nodeId = 'catalog.page';
  const CatalogPageAddress();
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'contracts/catalog_contract/lib/catalog_contract.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('is not applied outside contracts/', () {
        const code = '''
class BadIntent implements MicroIntent {}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/local.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });
    });

    group('INV-07 (descriptor shape and deferred imports)', () {
      test(
        'flags a non-literal descriptor and an import outside the whitelist',
        () {
          const code = '''
import 'package:flutter/widgets.dart';
import 'package:facetd_annotations/facetd_annotations.dart';

const id = 'home';

const FacetdGraphDescriptor sampleDescriptor = FacetdGraphDescriptor(
  mfeId: id,
  moduleUri: 'package:sample_mfe/sample_module.dart',
  nodes: [
    PageNodeSpec(id: 'home', segments: [LiteralSegment('home')]),
    PageNodeSpec(id: 'home', segments: [LiteralSegment('other')]),
  ],
);
''';
          final violations = FacetdLinter.analyzeSource(
            filePath: 'features/sample_mfe/lib/sample_module.descriptor.g.dart',
            sourceCode: code,
          );

          expect(
            violations.map((violation) => violation.ruleId),
            everyElement('INV-07'),
          );
          expect(
            violations.map((violation) => violation.message).join('\n'),
            allOf(
              contains('Descriptor import whitelist'),
              contains('package:flutter/widgets.dart'),
              contains('Non-literal descriptor'),
              contains('mfeId is a bare reference'),
              contains('IdClash: node "home"'),
            ),
          );
        },
      );

      test('allows annotations, contracts, and deferred UI imports', () {
        const descriptor = '''
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:checkout_contract/checkout_contract.dart';

const FacetdGraphDescriptor sampleDescriptor = FacetdGraphDescriptor(
  mfeId: 'sample',
  moduleUri: 'package:sample_mfe/sample_module.dart',
  nodes: [PageNodeSpec(id: 'home', segments: [LiteralSegment('home')])],
);
''';
        expect(
          FacetdLinter.analyzeSource(
            filePath: 'features/sample_mfe/lib/sample_module.descriptor.g.dart',
            sourceCode: descriptor,
            deferredMfePackages: {'sample_mfe'},
          ),
          isEmpty,
        );

        const host = '''
import 'package:sample_mfe/sample_module.dart' deferred as sample_mfe;
import 'package:sample_mfe/sample_module.descriptor.g.dart';
import 'package:receipt_mfe/receipt_module.dart';
''';
        expect(
          FacetdLinter.analyzeSource(
            filePath: 'apps/host_shell/lib/main.dart',
            sourceCode: host,
            deferredMfePackages: {'sample_mfe'},
          ),
          isEmpty,
        );
        expect(
          FacetdLinter.analyzeSource(
            filePath: 'apps/host_shell/test/host_test.dart',
            sourceCode: "import 'package:sample_mfe/sample_module.dart';",
            deferredMfePackages: {'sample_mfe'},
          ),
          isEmpty,
        );
      });

      test(
        'allows MountNodeSpec with maskCaps and deniedCaps under INV-07',
        () {
          const descriptor = '''
import 'package:facetd_annotations/facetd_annotations.dart';

const FacetdGraphDescriptor sampleDescriptor = FacetdGraphDescriptor(
  mfeId: 'sample',
  moduleUri: 'package:sample_mfe/sample_module.dart',
  nodes: [
    MountNodeSpec(
      id: 'toCheckout',
      parent: 'home',
      addressId: 'checkout.cart',
      maskCaps: {'write'},
      deniedCaps: {'admin'},
    ),
  ],
);
''';
          expect(
            FacetdLinter.analyzeSource(
              filePath:
                  'features/sample_mfe/lib/sample_module.descriptor.g.dart',
              sourceCode: descriptor,
            ),
            isEmpty,
          );
        },
      );

      test('flags an eager import of a UI MFE library', () {
        final violations = FacetdLinter.analyzeSource(
          filePath: 'apps/host_shell/lib/main.dart',
          sourceCode: "import 'package:catalog_mfe/catalog_module.dart';",
          deferredMfePackages: {'catalog_mfe'},
        );

        expect(violations, hasLength(1));
        expect(violations.single.ruleId, 'INV-07');
        expect(violations.single.message, contains('Non-deferred MFE import'));
        expect(violations.single.message, contains('catalog_module.dart'));
      });
    });

    group('INV-04 (no raw colors in feature MFEs)', () {
      test('detects raw Color instantiation in feature MFE', () {
        const code = '''
class BadWidget {
  final color = Color(0xFF112233);
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/view.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-04');
        expect(
          violations.first.message,
          contains('Raw Color literal detected'),
        );
      });

      test('detects const Color and Colors.* usages', () {
        const code = '''
class BadWidget {
  final a = const Color(0xFF112233);
  final b = Colors.red;
}
''';
        final violations = FacetdLinter.analyzeSource(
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
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout.tokens.g.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });
    });

    group('INV-05 (routes wrapped in MicroBoundary)', () {
      test('flags a buildPage that returns a bare widget in MicroPage', () {
        const code = '''
part of 'checkout_module.dart';

class \$CheckoutModuleFederation {
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    if (settings.name?.startsWith('/checkout') ?? false) {
      return MicroPage<Object?>(
        key: key,
        child: Container(),
      );
    }
    return null;
  }
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.first.ruleId, 'INV-05');
        expect(
          violations.first.message,
          "Route builder 'buildPage' must wrap every mounted MFE route in "
          'MicroBoundary.',
        );
      });

      test(
        'flags a buildPage that constructs MaterialPage without MicroBoundary',
        () {
          const code = '''
class \$CheckoutModuleFederation {
  Page<Object?>? buildPage(RouteSettings settings) {
    return MaterialPage<Object?>(
      name: settings.name,
      child: Container(),
    );
  }
}
''';
          final violations = FacetdLinter.analyzeSource(
            filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
            sourceCode: code,
          );

          expect(violations, hasLength(1));
          expect(violations.first.ruleId, 'INV-05');
          expect(violations.first.message, contains("'buildPage'"));
        },
      );

      test('passes a buildPage that wraps the route in MicroBoundary', () {
        const code = '''
class \$CheckoutModuleFederation {
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    final match = RegExp(r'^/checkout/(?<cartId>[^/?#]+)\$').firstMatch(settings.name ?? '');
    if (match != null) {
      return MicroPage<Object?>(
        key: key,
        child: MicroBoundary(
          scope: scope,
          child: Builder(
            builder: (context) => CheckoutModule.checkoutPage(context),
          ),
        ),
      );
    }
    return null;
  }
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test('flags a builders field entry that omits MicroBoundary', () {
        const code = '''
class \$CheckoutModuleFederation {
  late final Map<String, MicroRouteBuilder> builders = {
    'checkoutPage': (context, params) => CheckoutModule.checkoutPage(context),
  };
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.single.ruleId, 'INV-05');
        expect(violations.single.message, contains("'builders'"));
      });

      test('flags a builders getter entry that omits MicroBoundary', () {
        const code = '''
class CustomModule {
  Map<String, MicroRouteBuilder> get builders => {
    'ok': (context, params) => MicroBoundary(scope: scope, child: Container()),
    'bad': (context, params) => Container(),
  };
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/custom_mfe/lib/custom_module.dart',
          sourceCode: code,
        );

        expect(violations, hasLength(1));
        expect(violations.single.ruleId, 'INV-05');
        expect(violations.single.message, contains("'builders'"));
      });

      test('passes builders field/getter when every entry uses MicroBoundary or map is empty', () {
        const code = '''
class \$CheckoutModuleFederation {
  late final Map<String, MicroRouteBuilder> builders = {
    'checkoutPage': (context, params) {
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/checkout',
        child: Builder(builder: (context) => CheckoutModule.checkoutPage(context)),
      );
    },
  };
}

class EmptyModule {
  Map<String, MicroRouteBuilder> get builders => const {};
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'features/checkout_mfe/lib/checkout_module.mfe.g.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });

      test(
        'passes builders map wrapping Jaspr MFE routes in JasprMicroBoundary',
        () {
          const code = '''
class \$TasksModuleFederation {
  late final Map<String, JasprRouteBuilder> builders = {
    'tasks': (context, params) {
      return JasprMicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/tasks',
        builder: (context) => FacetdJasprViewHost(),
      );
    },
  };
}
''';
          final violations = FacetdLinter.analyzeSource(
            filePath: 'features/launchpad_tasks_jaspr_mfe/lib/tasks_module.jaspr.g.dart',
            sourceCode: code,
          );

          expect(violations, isEmpty);
        },
      );

      test('is not applied outside features/', () {
        const code = '''
class HostRouter {
  Page<Object?>? buildPage(RouteSettings settings) =>
      MaterialPage<Object?>(child: Container());
  final Map<String, MicroRouteBuilder> builders = {
    'home': (context, params) => Container(),
  };
}
''';
        final violations = FacetdLinter.analyzeSource(
          filePath: 'apps/host_shell/lib/router.dart',
          sourceCode: code,
        );

        expect(violations, isEmpty);
      });
    });

    test('passes compliant source code with zero violations', () {
      const contractCode = '''
import 'package:facetd_annotations/facetd_annotations.dart';

sealed class CheckoutIntent implements MicroIntent {}
''';
      final contractViolations = FacetdLinter.analyzeSource(
        filePath: 'contracts/checkout_contract/lib/checkout_contract.dart',
        sourceCode: contractCode,
      );
      expect(contractViolations, isEmpty);
    });
  });

  group('FacetdLintReport', () {
    test('countsByRule always contains every invariant', () {
      const report = FacetdLintReport(
        rootPath: '/ws',
        filesScanned: 0,
        files: [],
        elapsed: Duration.zero,
      );

      expect(report.countsByRule.keys, FacetdLinter.ruleIds);
      expect(report.countsByRule.values, everyElement(0));
      expect(report.isClean, isTrue);
      expect(report.totalViolations, 0);
    });

    test('aggregates violations and renders a summary table', () {
      final report = FacetdLintReport(
        rootPath: '/ws',
        filesScanned: 3,
        files: [
          FacetdLintFileResult(
            path: 'features/a_mfe/lib/a.dart',
            violations: [
              FacetdLintViolation(
                ruleId: 'INV-01',
                message: 'x',
                offset: 0,
                line: 1,
              ),
              FacetdLintViolation(
                ruleId: 'INV-04',
                message: 'y',
                offset: 10,
                line: 2,
              ),
            ],
          ),
          FacetdLintFileResult(
            path: 'features/b_mfe/lib/b.dart',
            violations: [
              FacetdLintViolation(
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
        'INV-07': 0,
        'INV-08': 0,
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

  group('FacetdWorkspaceScanner', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('facetd_lints_scanner_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('locateWorkspaceRoot finds the pubspec with a workspace: key', () {
      File('${tempDir.path}/pubspec.yaml')
          .writeAsStringSync('name: ws\nworkspace:\n  - apps/a\n');
      final nested = Directory('${tempDir.path}/apps/a/lib/src')
        ..createSync(recursive: true);

      final root = FacetdWorkspaceScanner.locateWorkspaceRoot(nested);

      expect(root, isNotNull);
      expect(root!.path, tempDir.absolute.path);
    });

    test('locateWorkspaceRoot returns null when no root exists', () {
      final nested = Directory('${tempDir.path}/a/b')
        ..createSync(recursive: true);

      // A temp dir has no workspace pubspec and no apps+features pair above
      // it (unless the system temp lives inside a workspace, which it does
      // not on supported CI hosts).
      final root = FacetdWorkspaceScanner.locateWorkspaceRoot(nested);

      expect(root, isNull);
    });

    test('scan reports root-relative paths and skips ignored directories', () {
      File('${tempDir.path}/pubspec.yaml').writeAsStringSync('workspace:\n');
      final feature = Directory('${tempDir.path}/features/catalog_mfe/lib')
        ..createSync(recursive: true);
      File('${feature.path}/catalog_module.dart').writeAsStringSync('''
import 'package:checkout_mfe/checkout_module.dart';
''');
      final skipped = Directory(
        '${tempDir.path}/features/catalog_mfe/.dart_tool',
      )..createSync(recursive: true);
      File('${skipped.path}/junk.dart').writeAsStringSync('''
import 'package:checkout_mfe/checkout_module.dart';
''');
      final contract = Directory('${tempDir.path}/contracts/c_contract/lib')
        ..createSync(recursive: true);
      File('${contract.path}/c_contract.dart').writeAsStringSync('''
sealed class CIntent implements MicroIntent {}
''');

      final report = FacetdWorkspaceScanner.scan(tempDir);

      expect(report.filesScanned, 2);
      expect(report.totalViolations, 1);
      expect(
        report.files.single.path,
        'features/catalog_mfe/lib/catalog_module.dart',
      );
      expect(report.files.single.violations.single.ruleId, 'INV-01');
      expect(report.countsByRule['INV-01'], 1);
    });

    test(
      'fails on a dangling address, a nodeId clash, and an eager import',
      () {
        File('${tempDir.path}/pubspec.yaml').writeAsStringSync('workspace:\n');
        final contract = Directory(
          '${tempDir.path}/contracts/shop_contract/lib',
        )..createSync(recursive: true);
        File('${contract.path}/shop_contract.dart').writeAsStringSync('''
sealed class ShopAddress implements MicroNodeAddress {}

final class CartAddress extends ShopAddress {
  static const String nodeId = 'shop.cart';
}

final class OtherAddress extends ShopAddress {
  static const String nodeId = 'shop.cart';
}
''');
        final feature = Directory('${tempDir.path}/features/shop_mfe/lib')
          ..createSync(recursive: true);
        File('${feature.path}/shop_module.descriptor.g.dart')
            .writeAsStringSync('''
import 'package:facetd_annotations/facetd_annotations.dart';

const FacetdGraphDescriptor shopDescriptor = FacetdGraphDescriptor(
  mfeId: 'shop',
  moduleUri: 'package:shop_mfe/shop_module.dart',
  nodes: [MountNodeSpec(id: 'toMissing', addressId: 'missing.addr')],
);
''');
        final host = Directory('${tempDir.path}/apps/host_shell/lib')
          ..createSync(recursive: true);
        File('${host.path}/main.dart').writeAsStringSync('''
import 'package:shop_mfe/shop_module.dart';
''');

        final report = FacetdWorkspaceScanner.scan(tempDir);
        final messages = report.files
            .expand((file) => file.violations)
            .map((violation) => violation.message)
            .join('\n');

        expect(messages, contains('IdClash: address nodeId "shop.cart"'));
        expect(messages, contains('DanglingAddress'));
        expect(messages, contains('missing.addr'));
        expect(messages, contains('Non-deferred MFE import'));
        expect(report.countsByRule['INV-07'], greaterThan(0));
        expect(report.isClean, isFalse);
      },
    );

    test('scans the real workspace quickly and reports it clean', () {
      final root = FacetdWorkspaceScanner.locateWorkspaceRoot(
        Directory.current,
      );
      expect(
        root,
        isNotNull,
        reason: 'tests must run from within the Pub workspace',
      );

      final report = FacetdWorkspaceScanner.scan(root!);

      expect(report.filesScanned, greaterThan(20));
      // Allow headroom under 12-way parallel `melos exec` CI load across 89+ files.
      expect(report.elapsed, lessThan(const Duration(seconds: 10)));
      expect(
        report.isClean,
        isTrue,
        reason: '${report.renderSummaryTable()}\n${report.renderViolations()}',
      );
    });
  });
}
