// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroDescriptorGenerator
// **************************************************************************

// Eager graph spec for `storefront_catalog`. Import this library instead of the deferred module.
// ignore_for_file: depend_on_referenced_packages
import 'package:facetd_core/facetd_core.dart';
import 'package:catalog_contract/catalog_contract.dart';

const FacetdGraphDescriptor storefront_catalogDescriptor =
    FacetdGraphDescriptor(
      mfeId: 'storefront_catalog',
      moduleUri:
          'package:storefront_catalog_jaspr_mfe/storefront_catalog_module.dart',
      requires: {'catalog': '^1.1.0', 'checkout': '^1.1.0'},
      intents: {BrowseCatalogIntent, InspectProductIntent},
      nodes: [
        PageNodeSpec(
          id: 'catalogPage',
          segments: [LiteralSegment('catalog')],
          transition: MicroTransition.native,
        ),
        PageNodeSpec(
          id: 'productDetailPage',
          segments: [
            LiteralSegment('catalog'),
            LiteralSegment('product'),
            ParamSegment('productId'),
          ],
          transition: MicroTransition.native,
        ),
      ],
    );
