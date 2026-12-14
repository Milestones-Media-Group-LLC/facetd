import 'package:catalog_contract/catalog_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:storefront_catalog_jaspr_mfe/storefront_catalog_module.descriptor.g.dart';

/// Host composition for the Hybrid Jaspr SSR Storefront Shell.
///
/// The storefront landing page (`home`) and Jaspr catalog MFE (`catalog`) render
/// pure indexable HTML + W3C DTCG CSS tokens with zero Flutter Web engine code.
/// The `/checkout/:cartId` route (`checkout_island`) is gated by
/// `checkout.access` and lazily mounts the deferred Flutter Web checkout island.
@MicroHost(
  host: <MicroNodeSpec>[
    PageNodeSpec(id: 'home', segments: <PathSegment>[]),
    PageNodeSpec(
      id: 'checkout_island',
      segments: <PathSegment>[
        LiteralSegment('checkout'),
        ParamSegment('cartId'),
      ],
      requiredCaps: <String>{'checkout.access'},
    ),
  ],
  mounts: <Mount>[
    Mount(
      storefront_catalogDescriptor,
      under: 'home',
      addressId: CatalogPageAddress.nodeId,
    ),
  ],
)
class HybridStorefrontHost {
  const HybridStorefrontHost();
}
