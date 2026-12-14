import 'package:checkout_contract/checkout_contract.dart';
import 'package:checkout_mfe/checkout_module.descriptor.g.dart';
import 'package:facetd_core/facetd_core.dart';

/// Host composition for the deferred Flutter Web Checkout MFE Island.
///
/// The `island_gate` group requires `checkout.access` so `checkout_mfe` is
/// never loaded or mounted unless the Jaspr host shell has granted that
/// capability.
@MicroHost(
  host: <MicroNodeSpec>[
    PageNodeSpec(id: 'home', segments: <PathSegment>[]),
    GroupNodeSpec(
      id: 'island_gate',
      parent: 'home',
      segments: <PathSegment>[],
      requiredCaps: <String>{'checkout.access'},
    ),
  ],
  mounts: <Mount>[
    Mount(
      checkoutDescriptor,
      under: 'island_gate',
      addressId: CheckoutCartAddress.nodeId,
      canonical: true,
    ),
  ],
)
final class HybridCheckoutIslandHost {}
