import 'package:flutter/foundation.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_runtime/mfe_runtime.dart';

export 'package:mfe_runtime/mfe_runtime.dart'
    show CapabilityRevocationStrategy, TruncateToAllowed,
        TruncateWithDenialPage, PreserveInPlace;

/// Flutter observable bridge using the shared grant mutation rules.
class CapabilityGrantController extends ValueNotifier<CapabilityGrants>
    with CapabilityGrantMutations {
  CapabilityGrantController([
    super.value = const CapabilityGrants(<String>{}),
  ]);
}

/// Preserves the Flutter controller type while sharing enforcement logic.
class CapabilityBusInterceptor
    extends RuntimeCapabilityBusInterceptor<CapabilityGrantController> {
  const CapabilityBusInterceptor({
    required super.controller,
    required super.requiredCaps,
  });
}
