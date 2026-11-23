import 'package:flutter/foundation.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

import 'micro_contract_bus.dart';

/// Reactive holder for scoped [CapabilityGrants].
///
/// Mutating grants notifies listeners (such as [MicroRouterDelegate]) so the
/// active navigation stack can be reconciled immediately when capabilities are
/// granted, revoked, denied, or allowed.
class CapabilityGrantController extends ValueNotifier<CapabilityGrants> {
  CapabilityGrantController([
    super.value = const CapabilityGrants(<String>{}),
  ]);

  /// Adds [cap] to the granted capability set.
  void grant(String cap) {
    if (value.caps.contains(cap)) return;
    value = CapabilityGrants(
      <String>{...value.caps, cap},
      denied: value.denied,
    );
  }

  /// Removes [cap] from the granted capability set.
  void revoke(String cap) {
    if (!value.caps.contains(cap)) return;
    final next = Set<String>.of(value.caps)..remove(cap);
    value = CapabilityGrants(next, denied: value.denied);
  }

  /// Adds [cap] to the explicit-deny set (overrides any grant for [cap]).
  void deny(String cap) {
    if (value.denied.contains(cap)) return;
    value = CapabilityGrants(
      value.caps,
      denied: <String>{...value.denied, cap},
    );
  }

  /// Removes [cap] from the explicit-deny set.
  void allow(String cap) {
    if (!value.denied.contains(cap)) return;
    final next = Set<String>.of(value.denied)..remove(cap);
    value = CapabilityGrants(value.caps, denied: next);
  }

  /// Replaces the current [CapabilityGrants] snapshot with [next].
  void update(CapabilityGrants next) {
    value = next;
  }
}

/// Policy for reconciling an active navigation stack when capabilities change.
sealed class CapabilityRevocationStrategy {
  const CapabilityRevocationStrategy();
}

/// Truncates the stack back to the deepest still-allowed prefix entry
/// (keeping at least the bottom-most entry if the root itself is denied).
final class TruncateToAllowed extends CapabilityRevocationStrategy {
  const TruncateToAllowed();
}

/// Truncates the stack to the deepest allowed prefix and keeps a single
/// denial page on top representing the first newly-denied entry.
final class TruncateWithDenialPage extends CapabilityRevocationStrategy {
  const TruncateWithDenialPage();
}

/// Keeps all stack entries in place, replacing only entries whose ACL
/// decision flipped between allowed and denied.
final class PreserveInPlace extends CapabilityRevocationStrategy {
  const PreserveInPlace();
}

/// [MicroBusInterceptor] that enforces capability requirements on dispatched
/// [MicroIntent]s using a [CapabilityGrantController].
class CapabilityBusInterceptor extends MicroBusInterceptor {
  final CapabilityGrantController controller;
  final Map<Type, Set<String>> requiredCaps;

  const CapabilityBusInterceptor({
    required this.controller,
    required this.requiredCaps,
  });

  @override
  void onIntentDispatch(MicroIntent intent) {
    final required = requiredCaps[intent.runtimeType];
    if (required == null || required.isEmpty) return;
    final grants = controller.value;
    final effective = grants.caps.difference(grants.denied);
    final missing = required.difference(effective);
    if (missing.isNotEmpty) {
      final sorted = missing.toList()..sort();
      throw StateError(
        'Intent ${intent.runtimeType} denied; missing capabilities: '
        '${sorted.join(', ')}.',
      );
    }
  }
}
