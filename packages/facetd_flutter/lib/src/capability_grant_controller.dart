import 'package:flutter/foundation.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show
        CapabilityRevocationStrategy,
        TruncateToAllowed,
        TruncateWithDenialPage,
        PreserveInPlace;

/// Flutter observable bridge using the shared grant mutation rules.
class CapabilityGrantController extends ValueNotifier<CapabilityGrants>
    with CapabilityGrantMutations {
  CapabilityGrantController([super.value = const CapabilityGrants(<String>{})]);
}

/// Preserves the Flutter controller type while sharing enforcement logic.
class CapabilityBusInterceptor
    extends RuntimeCapabilityBusInterceptor<CapabilityGrantController> {
  const CapabilityBusInterceptor({
    required super.controller,
    required super.requiredCaps,
  });
}
