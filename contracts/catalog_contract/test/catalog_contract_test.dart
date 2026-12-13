import 'package:catalog_contract/catalog_contract.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:test/test.dart';

// Exhaustive switches without a default branch: if either hierarchy stops
// being sealed (INV-03) or gains a leaf, these stop compiling.
String describeIntent(CatalogIntent intent) => switch (intent) {
  BrowseCatalogIntent(:final category) => 'browse:${category ?? '*'}',
  InspectProductIntent(:final productId) => 'inspect:$productId',
};

String describeResult(CatalogResult result) => switch (result) {
  CatalogBrowsedResult(:final productIds) => 'browsed:${productIds.length}',
  ProductSelectedResult(:final productId, :final priceCents) =>
    'selected:$productId@$priceCents',
};

void main() {
  group('CatalogRoutes', () {
    test('catalog is /catalog', () {
      expect(CatalogRoutes.catalog, '/catalog');
    });

    test('product builds a path under the catalog route', () {
      expect(CatalogRoutes.product('p-2'), '/catalog/product/p-2');
      expect(
        CatalogRoutes.product('p-2'),
        startsWith('${CatalogRoutes.catalog}/'),
      );
    });
  });

  group('CatalogIntent', () {
    test('BrowseCatalogIntent defaults to no category', () {
      const intent = BrowseCatalogIntent();
      expect(intent.category, isNull);
      expect(intent, isA<MicroIntent>());
      expect(describeIntent(intent), 'browse:*');
    });

    test('BrowseCatalogIntent carries an optional category', () {
      expect(
        describeIntent(const BrowseCatalogIntent(category: 'audio')),
        'browse:audio',
      );
    });

    test('InspectProductIntent carries its productId', () {
      const intent = InspectProductIntent(productId: 'p-3');
      expect(intent.productId, 'p-3');
      expect(intent, isA<MicroIntent>());
      expect(describeIntent(intent), 'inspect:p-3');
    });

    test('const intents with equal fields are canonicalized', () {
      expect(
        identical(
          const InspectProductIntent(productId: 'p-1'),
          const InspectProductIntent(productId: 'p-1'),
        ),
        isTrue,
      );
    });
  });

  group('CatalogResult', () {
    test('CatalogBrowsedResult carries its productIds', () {
      const result = CatalogBrowsedResult(productIds: ['p-1', 'p-2']);
      expect(result.productIds, ['p-1', 'p-2']);
      expect(result, isA<MicroResult>());
      expect(describeResult(result), 'browsed:2');
    });

    test('ProductSelectedResult carries id, name and price', () {
      const result = ProductSelectedResult(
        productId: 'p-1',
        name: 'Headphones',
        priceCents: 12999,
      );
      expect(result.name, 'Headphones');
      expect(describeResult(result), 'selected:p-1@12999');
    });

    test('pattern-matches inside a MicroResolution', () {
      const MicroResolution<CatalogResult> resolution =
          MicroCompleted<CatalogResult>(CatalogBrowsedResult(productIds: []));
      final outcome = switch (resolution) {
        MicroCompleted(:final result) => describeResult(result),
        MicroCancelled() => 'cancelled',
        MicroFaulted() => 'faulted',
      };
      expect(outcome, 'browsed:0');
    });
  });

  group('Events', () {
    test('CartUpdatedEvent carries cartId and itemCount', () {
      const event = CartUpdatedEvent(cartId: 'cart-1', itemCount: 3);
      expect(event.cartId, 'cart-1');
      expect(event.itemCount, 3);
      expect(event, isA<MicroEvent>());
    });

    test('ReceiptGeneratedEvent keeps an opaque envelope (INV-02)', () {
      final envelope = Object();
      final issuedAt = DateTime.utc(2026, 11, 2);
      final event = ReceiptGeneratedEvent(
        transactionId: 'tx-1',
        sha256Digest: 'a' * 64,
        byteLength: 128,
        issuedAt: issuedAt,
        receiptEnvelope: envelope,
      );
      expect(event, isA<MicroEvent>());
      expect(event.sha256Digest, hasLength(64));
      expect(event.byteLength, 128);
      expect(event.issuedAt, issuedAt);
      expect(identical(event.receiptEnvelope, envelope), isTrue);
    });
  });
}
