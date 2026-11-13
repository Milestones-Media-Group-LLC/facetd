// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroDescriptorGenerator
// **************************************************************************

// Eager graph spec for `checkout`. Import this library instead of the deferred module.
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:checkout_contract/checkout_contract.dart';

const MfeGraphDescriptor checkoutDescriptor = MfeGraphDescriptor(
  mfeId: 'checkout',
  moduleUri: 'package:checkout_mfe/checkout_module.dart',
  requires: {},
  intents: {StartCheckoutIntent, OneClickBuyIntent},
  nodes: [
    PageNodeSpec(
      id: 'checkoutPage',
      segments: [LiteralSegment('checkout'), ParamSegment('cartId')],
      transition: MicroTransition.native,
    ),
  ],
);
