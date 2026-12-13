import 'package:catalog_contract/catalog_contract.dart';
import 'package:catalog_mfe/catalog_module.descriptor.g.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:checkout_mfe/checkout_module.descriptor.g.dart';
import 'package:facetd_annotations/facetd_annotations.dart';

/// Host decision record. The generated composition is `app.host.g.dart`,
/// imported by `main.dart` so this library never imports its own output.
@MicroHost(
  host: [PageNodeSpec(id: 'home', segments: [])],
  mounts: [
    Mount(
      catalogDescriptor,
      under: 'home',
      addressId: CatalogPageAddress.nodeId,
    ),
    Mount(
      checkoutDescriptor,
      under: 'home',
      addressId: CheckoutCartAddress.nodeId,
      canonical: true,
    ),
  ],
)
final class ShowcaseApp {}
