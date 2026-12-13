import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';
import 'package:test/test.dart';

String _contract({
  String version = '1.0.0',
  String routes = "static const String prefix = '/checkout';",
  String startParams = 'required this.cartId',
  String extraLeaves = '',
}) =>
    '''
@MicroContract('checkout', version: '$version')
library checkout_contract;

import 'package:facetd_annotations/facetd_annotations.dart';

const String checkoutContractVersion = '$version';

abstract final class CheckoutRoutes {
  $routes
  static String cart(String cartId) => '/checkout/\$cartId';
}

sealed class CheckoutIntent implements MicroIntent {}

final class StartCheckoutIntent extends CheckoutIntent {
  final String cartId;
  StartCheckoutIntent({$startParams});
}

final class OneClickBuyIntent extends CheckoutIntent {
  final String productId;
  OneClickBuyIntent({required this.productId});
}

final class PaymentAuthorized implements MicroEvent {
  final String transactionId;
  const PaymentAuthorized(this.transactionId, [this.note]);
  final String? note;
}
$extraLeaves
''';

ContractDiff _diff(String before, String after) => ContractDiff.compare(
  ContractSurface.fromSources([before]),
  ContractSurface.fromSources([after]),
);

void main() {
  group('ContractSurface', () {
    test('extracts annotation, sealed roots, leaves and route constants', () {
      final surface = ContractSurface.fromSources([_contract()]);

      expect(surface.name, 'checkout');
      expect(surface.version, '1.0.0');
      expect(surface.isVersioned, isTrue);
      expect(surface.sealedRoots, {
        'CheckoutIntent': ['OneClickBuyIntent', 'StartCheckoutIntent'],
      });
      expect(surface.leaves, {
        'OneClickBuyIntent': ['{required String productId}'],
        'PaymentAuthorized': ['String transactionId', '[String? note]'],
        'StartCheckoutIntent': ['{required String cartId}'],
      });
      expect(surface.routes, {'CheckoutRoutes.prefix': '/checkout'});
      expect(surface.problems, isEmpty);
    });

    test('round-trips through the lock JSON', () {
      final surface = ContractSurface.fromSources([_contract()]);
      final restored = ContractSurface.fromJson(surface.toJson());

      expect(restored.toJson(), surface.toJson());
      expect(ContractDiff.compare(restored, surface).changes, isEmpty);
    });

    test(
      'flags a *ContractVersion constant that disagrees with the annotation',
      () {
        final source = _contract().replaceFirst(
          "checkoutContractVersion = '1.0.0'",
          "checkoutContractVersion = '1.1.0'",
        );

        expect(
          ContractSurface.fromSources([source]).problems.single,
          contains('checkoutContractVersion'),
        );
      },
    );

    test('unannotated packages are not versioned', () {
      final surface = ContractSurface.fromSources(['final class A {}']);
      expect(surface.isVersioned, isFalse);
    });
  });

  group('ContractDiff (INV-06)', () {
    test('identical surfaces produce no changes', () {
      final diff = _diff(_contract(), _contract());
      expect(diff.changes, isEmpty);
    });

    test('removed leaf without a major bump is breaking', () {
      final after = _contract().replaceFirst(
        RegExp(r'final class OneClickBuyIntent[\s\S]*?\n}\n'),
        '',
      );
      final diff = _diff(_contract(), after);

      expect(
        diff.unversionedBreaking.map((c) => '$c'),
        contains('Leaf OneClickBuyIntent was removed or renamed.'),
      );
    });

    test('renamed constructor param without a major bump is breaking', () {
      final after = _contract(startParams: 'required this.basketId')
          .replaceFirst('final String cartId;', 'final String basketId;');
      final diff = _diff(_contract(), after);

      expect(diff.unversionedBreaking, hasLength(2));
      expect(
        diff.unversionedBreaking.map((c) => '$c'),
        containsAll([
          contains('`{required String cartId}` was removed or changed'),
          contains(
            'gained required constructor parameter '
            '`{required String basketId}`',
          ),
        ]),
      );
    });

    test(
      'removed or changed route constant without a major bump is breaking',
      () {
        final removed = _diff(_contract(), _contract(routes: ''));
        final changed = _diff(
          _contract(),
          _contract(routes: "static const String prefix = '/pay';"),
        );

        expect(
          removed.unversionedBreaking.single.description,
          'Route constant CheckoutRoutes.prefix was removed.',
        );
        expect(
          changed.unversionedBreaking.single.description,
          contains('changed from "/checkout" to "/pay"'),
        );
      },
    );

    test('a new case of a sealed root is breaking (exhaustive switches)', () {
      final after = _contract(
        extraLeaves: '''
final class CancelCheckoutIntent extends CheckoutIntent {}''',
      );
      final diff = _diff(_contract(), after);

      expect(
        diff.unversionedBreaking.single.description,
        'Sealed root CheckoutIntent gained case CancelCheckoutIntent.',
      );
      expect(
        diff.unversionedAdditive.single.description,
        'Leaf CancelCheckoutIntent was added.',
      );
    });

    test('new leaf without a minor bump is an additive warning only', () {
      final after = _contract(
        extraLeaves: '''
final class CheckoutAbandoned implements MicroEvent {
  const CheckoutAbandoned({this.reason});
  final String? reason;
}''',
      );
      final diff = _diff(_contract(), after);

      expect(diff.unversionedBreaking, isEmpty);
      expect(
        diff.unversionedAdditive.single.description,
        'Leaf CheckoutAbandoned was added.',
      );
    });

    test('new optional param is additive, new required param is breaking', () {
      final optional = _diff(
        _contract(),
        _contract(startParams: 'required this.cartId, this.coupon')
            .replaceFirst(
              'final String cartId;',
              'final String cartId;\n  final String? coupon;',
            ),
      );

      expect(optional.unversionedBreaking, isEmpty);
      expect(
        optional.unversionedAdditive.single.description,
        contains('coupon'),
      );
    });

    test('a minor bump covers additive changes', () {
      final after = _contract(
        version: '1.1.0',
        extraLeaves: 'final class CheckoutAbandoned implements MicroEvent {}',
      );
      final diff = _diff(_contract(), after);

      expect(diff.changes, isNotEmpty);
      expect(diff.unversionedAdditive, isEmpty);
      expect(diff.unversionedBreaking, isEmpty);
    });

    test('a minor bump does not cover breaking changes', () {
      final diff = _diff(_contract(), _contract(version: '1.1.0', routes: ''));
      expect(diff.unversionedBreaking, hasLength(1));
    });

    test('a major bump covers breaking changes', () {
      final diff = _diff(_contract(), _contract(version: '2.0.0', routes: ''));

      expect(diff.changes, hasLength(1));
      expect(diff.unversionedBreaking, isEmpty);
    });

    test('pre-1.0 minor bumps count as breaking bumps (pub semantics)', () {
      final diff = _diff(
        _contract(version: '0.3.2'),
        _contract(version: '0.4.0', routes: ''),
      );
      expect(diff.unversionedBreaking, isEmpty);
    });
  });

  group('FacetdWorkspaceScanner contract checks', () {
    late Directory root;
    late Directory package;

    setUp(() {
      root = Directory.systemTemp.createTempSync('facetd_lints_contracts_');
      package = Directory('${root.path}/contracts/checkout_contract/lib')
        ..createSync(recursive: true);
      package = package.parent;
      File('${package.path}/lib/checkout_contract.dart')
          .writeAsStringSync(_contract());
    });

    tearDown(() => root.deleteSync(recursive: true));

    void rewrite(String source) =>
        File('${package.path}/lib/checkout_contract.dart')
            .writeAsStringSync(source);

    test('a versioned contract without a lock is a violation', () {
      final report = FacetdWorkspaceScanner.scan(root);

      expect(report.isClean, isFalse);
      expect(
        report.files.single.path,
        'contracts/checkout_contract/contract.lock.json',
      );
      expect(
        report.files.single.violations.single.message,
        contains('--update-contract-locks'),
      );
    });

    test('updateContractLocks writes a lock that scans clean', () {
      final written = FacetdWorkspaceScanner.updateContractLocks(root);

      expect(written, [package.path]);
      expect(File('${package.path}/contract.lock.json').existsSync(), isTrue);
      expect(FacetdWorkspaceScanner.scan(root).isClean, isTrue);
    });

    test('breaking change fails the scan, additive change only warns', () {
      FacetdWorkspaceScanner.updateContractLocks(root);

      rewrite(_contract(routes: ''));
      final breaking = FacetdWorkspaceScanner.scan(root);
      expect(breaking.isClean, isFalse);
      expect(breaking.countsByRule['INV-06'], 1);
      expect(breaking.renderViolations(), contains('[INV-06] Route constant'));

      rewrite(
        _contract(extraLeaves: 'final class Extra implements MicroEvent {}'),
      );
      final additive = FacetdWorkspaceScanner.scan(root);
      expect(additive.isClean, isTrue);
      expect(additive.totalWarnings, 1);
      expect(
        additive.renderViolations(),
        contains('[INV-06 warning] Leaf Extra'),
      );
      expect(additive.renderSummaryTable(), contains('Warnings'));
    });

    test('bumping the major version makes a breaking change clean', () {
      FacetdWorkspaceScanner.updateContractLocks(root);
      rewrite(_contract(version: '2.0.0', routes: ''));

      expect(FacetdWorkspaceScanner.scan(root).isClean, isTrue);
    });
  });
}
