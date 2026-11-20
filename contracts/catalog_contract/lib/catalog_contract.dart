/// Pure Dart contract shared by the catalog MFE, the headless receipt MFE and
/// the host shell (INV-02: no Flutter / dart:ui; INV-03: sealed hierarchies).
@MicroContract('catalog', version: '1.1.0')
library catalog_contract;

import 'package:mfe_annotations/mfe_annotations.dart';

/// Version of this contract; must match `@MicroContract` (checked by INV-06).
const String catalogContractVersion = '1.1.0';

// --- Routes ---

/// Route paths owned by the catalog MFE, so other parties can navigate into
/// it without importing `catalog_mfe` (INV-01).
abstract final class CatalogRoutes {
  static const String catalog = '/catalog';

  static String product(String productId) => '/catalog/product/$productId';
}

// --- Intents ---

sealed class CatalogIntent implements MicroIntent {
  const CatalogIntent();
}

/// Lists the catalog, optionally filtered by [category].
final class BrowseCatalogIntent extends CatalogIntent {
  final String? category;
  const BrowseCatalogIntent({this.category});
}

/// Looks up a single product by [productId].
final class InspectProductIntent extends CatalogIntent {
  final String productId;
  const InspectProductIntent({required this.productId});
}

// --- Results ---

sealed class CatalogResult implements MicroResult {
  const CatalogResult();
}

/// Resolution of [BrowseCatalogIntent].
final class CatalogBrowsedResult extends CatalogResult {
  final List<String> productIds;
  const CatalogBrowsedResult({required this.productIds});
}

/// Resolution of [InspectProductIntent].
final class ProductSelectedResult extends CatalogResult {
  final String productId;
  final String name;
  final int priceCents;
  const ProductSelectedResult({
    required this.productId,
    required this.name,
    required this.priceCents,
  });
}

// --- Events ---

/// Broadcast whenever the catalog adds items to a cart (one-click buy or
/// checkout hand-off).
final class CartUpdatedEvent implements MicroEvent {
  final String cartId;
  final int itemCount;
  const CartUpdatedEvent({required this.cartId, required this.itemCount});
}

/// Broadcast by the headless receipt MFE once a payment receipt has been
/// packaged and its SHA-256 digest computed on a background isolate.
final class ReceiptGeneratedEvent implements MicroEvent {
  final String transactionId;

  /// 64-character lowercase hex SHA-256 digest of the receipt bytes.
  final String sha256Digest;

  /// Size in bytes of the serialized receipt payload.
  final int byteLength;

  final DateTime issuedAt;

  /// The zero-copy receipt payload (a `TransferableDataEnvelope` from
  /// `mfe_concurrency`). Typed as [Object] so this contract stays pure Dart
  /// (INV-02); consumers pattern-match on the concrete type and may
  /// materialize it repeatedly thanks to the envelope's internal cache.
  final Object receiptEnvelope;

  const ReceiptGeneratedEvent({
    required this.transactionId,
    required this.sha256Digest,
    required this.byteLength,
    required this.issuedAt,
    required this.receiptEnvelope,
  });
}

// --- Addresses ---

/// Navigation addresses exported by the catalog contract.
sealed class CatalogAddress implements MicroNodeAddress {
  const CatalogAddress();
}

/// The catalog list. Mounted by hosts that own `/catalog`.
final class CatalogPageAddress extends CatalogAddress {
  static const String nodeId = 'catalog.page';

  const CatalogPageAddress();
}

/// A single product. [productId] is the path parameter of that page.
final class CatalogProductAddress extends CatalogAddress {
  static const String nodeId = 'catalog.product';

  final String productId;

  const CatalogProductAddress({required this.productId});
}
