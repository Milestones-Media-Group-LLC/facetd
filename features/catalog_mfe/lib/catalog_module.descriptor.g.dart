// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroDescriptorGenerator
// **************************************************************************

// Eager graph spec for `catalog`. Import this library instead of the deferred module.
// ignore_for_file: depend_on_referenced_packages
import 'package:facetd_core/facetd_core.dart';
import 'package:catalog_contract/catalog_contract.dart';

const FacetdGraphDescriptor catalogDescriptor = FacetdGraphDescriptor(
  mfeId: 'catalog',
  moduleUri: 'package:catalog_mfe/catalog_module.dart',
  requires: {'checkout': '^1.0.0'},
  intents: {BrowseCatalogIntent, InspectProductIntent},
  nodes: [
    PageNodeSpec(
      id: 'catalogPage',
      segments: [LiteralSegment('catalog')],
      transition: MicroTransition.fade,
    ),
    PageNodeSpec(
      id: 'productPage',
      parent: 'catalogPage',
      segments: [LiteralSegment('product'), ParamSegment('productId')],
      transition: MicroTransition.modal,
    ),
  ],
);
