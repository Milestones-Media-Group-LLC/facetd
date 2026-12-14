import 'dart:convert';

import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';

/// Current wire protocol version exchanged between the Jaspr host shell and
/// the deferred Flutter Web MFE island.
const int hybridIslandProtocolVersion = 1;

/// Capability required to mount and interact with the checkout island.
const String checkoutAccessCapability = 'checkout.access';

/// Helper extension for checking effective capability grants (deny overrides allow).
extension HybridCapabilityGrantsExt on CapabilityGrants {
  bool allowsCapability(String capability) =>
      caps.contains(capability) && !denied.contains(capability);
}

/// Thrown when an incoming wire message fails schema or version validation.
final class HybridBridgeProtocolException implements Exception {
  final String message;

  const HybridBridgeProtocolException(this.message);

  @override
  String toString() => 'HybridBridgeProtocolException: $message';
}

/// Sealed union of every message allowed across the Jaspr <-> Flutter island
/// boundary. No Dart object identity, DI scope, or secret crosses this wire.
sealed class HybridIslandMessage {
  const HybridIslandMessage();

  String get kind;

  Map<String, Object?> toJson();

  /// Encodes this message into a versioned wire envelope JSON string.
  String encodeEnvelope() => jsonEncode(<String, Object?>{
    'channel': 'facetd.hybrid.island',
    'version': hybridIslandProtocolVersion,
    'kind': kind,
    'payload': toJson(),
  });

  /// Decodes and strictly validates a wire envelope JSON string.
  static HybridIslandMessage decodeEnvelope(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (e) {
      throw HybridBridgeProtocolException(
        'Invalid JSON envelope: ${e.message}',
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw const HybridBridgeProtocolException(
        'Envelope must be a JSON object.',
      );
    }
    return fromEnvelopeMap(decoded);
  }

  /// Decodes and validates a wire envelope from a parsed JSON map.
  static HybridIslandMessage fromEnvelopeMap(Map<String, Object?> map) {
    final channel = map['channel'];
    if (channel != 'facetd.hybrid.island') {
      throw HybridBridgeProtocolException('Unexpected channel: $channel');
    }
    final version = map['version'];
    if (version != hybridIslandProtocolVersion) {
      throw HybridBridgeProtocolException(
        'Unsupported protocol version: $version (expected $hybridIslandProtocolVersion)',
      );
    }
    final kind = map['kind'];
    final payload = map['payload'];
    if (kind is! String || payload is! Map<String, Object?>) {
      throw const HybridBridgeProtocolException(
        'Envelope requires string "kind" and object "payload".',
      );
    }

    return switch (kind) {
      'island.ready' => IslandReadyMessage.fromJson(payload),
      'island.teardown' => IslandTeardownMessage.fromJson(payload),
      'acl.snapshot' => CapabilitySnapshotMessage.fromJson(payload),
      'bus.intent' => IntentDispatchMessage.fromJson(payload),
      'bus.result' => IntentResultMessage.fromJson(payload),
      'bus.event' => EventBroadcastMessage.fromJson(payload),
      _ => throw HybridBridgeProtocolException('Unknown message kind: $kind'),
    };
  }
}

/// Emitted by the Flutter Web island once its deferred MFE host is initialized.
final class IslandReadyMessage extends HybridIslandMessage {
  final String islandId;
  final String route;

  const IslandReadyMessage({required this.islandId, required this.route});

  @override
  String get kind => 'island.ready';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'islandId': islandId,
    'route': route,
  };

  factory IslandReadyMessage.fromJson(Map<String, Object?> json) {
    final islandId = _requireString(json, 'islandId');
    final route = _requireString(json, 'route');
    return IslandReadyMessage(islandId: islandId, route: route);
  }
}

/// Emitted by the host shell before unmounting the island so it can release
/// scopes and subscriptions cleanly.
final class IslandTeardownMessage extends HybridIslandMessage {
  final String reason;

  const IslandTeardownMessage({required this.reason});

  @override
  String get kind => 'island.teardown';

  @override
  Map<String, Object?> toJson() => <String, Object?>{'reason': reason};

  factory IslandTeardownMessage.fromJson(Map<String, Object?> json) {
    return IslandTeardownMessage(reason: _requireString(json, 'reason'));
  }
}

/// Host-authoritative [CapabilityGrants] snapshot pushed from the Jaspr shell
/// to the Flutter island. The island never grants itself capabilities.
final class CapabilitySnapshotMessage extends HybridIslandMessage {
  final Set<String> caps;
  final Set<String> denied;

  const CapabilitySnapshotMessage({
    required this.caps,
    this.denied = const <String>{},
  });

  factory CapabilitySnapshotMessage.fromGrants(CapabilityGrants grants) {
    return CapabilitySnapshotMessage(
      caps: Set<String>.unmodifiable(grants.caps),
      denied: Set<String>.unmodifiable(grants.denied),
    );
  }

  CapabilityGrants toGrants() => CapabilityGrants(caps, denied: denied);

  @override
  String get kind => 'acl.snapshot';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'caps': (caps.toList()..sort()),
    'denied': (denied.toList()..sort()),
  };

  factory CapabilitySnapshotMessage.fromJson(Map<String, Object?> json) {
    return CapabilitySnapshotMessage(
      caps: _requireStringSet(json, 'caps'),
      denied: _requireStringSet(json, 'denied'),
    );
  }
}

/// Correlated [MicroIntent] dispatched across the hybrid boundary.
final class IntentDispatchMessage extends HybridIslandMessage {
  final String requestId;
  final String intentType;
  final Map<String, Object?> data;

  const IntentDispatchMessage({
    required this.requestId,
    required this.intentType,
    required this.data,
  });

  factory IntentDispatchMessage.fromIntent({
    required String requestId,
    required CheckoutIntent intent,
  }) {
    return switch (intent) {
      StartCheckoutIntent(:final cartId) => IntentDispatchMessage(
        requestId: requestId,
        intentType: 'checkout.start',
        data: <String, Object?>{'cartId': cartId},
      ),
      OneClickBuyIntent(:final productId) => IntentDispatchMessage(
        requestId: requestId,
        intentType: 'checkout.one_click_buy',
        data: <String, Object?>{'productId': productId},
      ),
    };
  }

  CheckoutIntent toCheckoutIntent() {
    return switch (intentType) {
      'checkout.start' => StartCheckoutIntent(
        cartId: _requireString(data, 'cartId'),
      ),
      'checkout.one_click_buy' => OneClickBuyIntent(
        productId: _requireString(data, 'productId'),
      ),
      _ => throw HybridBridgeProtocolException(
        'Unsupported checkout intentType: $intentType',
      ),
    };
  }

  @override
  String get kind => 'bus.intent';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'requestId': requestId,
    'intentType': intentType,
    'data': data,
  };

  factory IntentDispatchMessage.fromJson(Map<String, Object?> json) {
    final requestId = _requireString(json, 'requestId');
    final intentType = _requireString(json, 'intentType');
    final data = json['data'];
    if (data is! Map<String, Object?>) {
      throw const HybridBridgeProtocolException(
        'IntentDispatchMessage requires object "data".',
      );
    }
    return IntentDispatchMessage(
      requestId: requestId,
      intentType: intentType,
      data: Map<String, Object?>.unmodifiable(data),
    );
  }
}

/// Correlated [MicroResolution<CheckoutResult>] returned over the wire.
final class IntentResultMessage extends HybridIslandMessage {
  final String requestId;
  final String status;
  final Map<String, Object?> data;

  const IntentResultMessage({
    required this.requestId,
    required this.status,
    required this.data,
  });

  factory IntentResultMessage.fromResolution({
    required String requestId,
    required MicroResolution<CheckoutResult> resolution,
  }) {
    return switch (resolution) {
      MicroCompleted<CheckoutResult>(result: final CartModifiedResult res) =>
        IntentResultMessage(
          requestId: requestId,
          status: 'completed',
          data: <String, Object?>{
            'resultType': 'checkout.cart_modified',
            'cartId': res.cartId,
          },
        ),
      MicroCancelled<CheckoutResult>(:final reason) => IntentResultMessage(
        requestId: requestId,
        status: 'cancelled',
        data: <String, Object?>{'reason': reason},
      ),
      MicroFaulted<CheckoutResult>(:final error) => IntentResultMessage(
        requestId: requestId,
        status: 'faulted',
        data: <String, Object?>{'error': '$error'},
      ),
    };
  }

  MicroResolution<CheckoutResult> toCheckoutResolution() {
    return switch (status) {
      'completed' => MicroCompleted<CheckoutResult>(
        CartModifiedResult(cartId: _requireString(data, 'cartId')),
      ),
      'cancelled' => MicroCancelled<CheckoutResult>(data['reason'] as String?),
      'faulted' => MicroFaulted<CheckoutResult>(
        StateError(data['error'] as String? ?? 'Remote island intent fault'),
        StackTrace.current,
      ),
      _ => throw HybridBridgeProtocolException(
        'Unsupported result status: $status',
      ),
    };
  }

  @override
  String get kind => 'bus.result';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'requestId': requestId,
    'status': status,
    'data': data,
  };

  factory IntentResultMessage.fromJson(Map<String, Object?> json) {
    final requestId = _requireString(json, 'requestId');
    final status = _requireString(json, 'status');
    final data = json['data'];
    if (data is! Map<String, Object?>) {
      throw const HybridBridgeProtocolException(
        'IntentResultMessage requires object "data".',
      );
    }
    return IntentResultMessage(
      requestId: requestId,
      status: status,
      data: Map<String, Object?>.unmodifiable(data),
    );
  }
}

/// Typed [MicroEvent] broadcast across the Jaspr <-> Flutter island boundary.
final class EventBroadcastMessage extends HybridIslandMessage {
  final String eventType;
  final Map<String, Object?> data;

  const EventBroadcastMessage({required this.eventType, required this.data});

  factory EventBroadcastMessage.fromPaymentAuthorized(PaymentAuthorized event) {
    return EventBroadcastMessage(
      eventType: 'checkout.payment_authorized',
      data: <String, Object?>{'transactionId': event.transactionId},
    );
  }

  factory EventBroadcastMessage.fromCartUpdated(CartUpdatedEvent event) {
    return EventBroadcastMessage(
      eventType: 'catalog.cart_updated',
      data: <String, Object?>{
        'cartId': event.cartId,
        'itemCount': event.itemCount,
      },
    );
  }

  MicroEvent toMicroEvent() {
    return switch (eventType) {
      'checkout.payment_authorized' => PaymentAuthorized(
        transactionId: _requireString(data, 'transactionId'),
      ),
      'catalog.cart_updated' => CartUpdatedEvent(
        cartId: _requireString(data, 'cartId'),
        itemCount: _requireInt(data, 'itemCount'),
      ),
      _ => throw HybridBridgeProtocolException(
        'Unsupported eventType: $eventType',
      ),
    };
  }

  @override
  String get kind => 'bus.event';

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'eventType': eventType,
    'data': data,
  };

  factory EventBroadcastMessage.fromJson(Map<String, Object?> json) {
    final eventType = _requireString(json, 'eventType');
    final data = json['data'];
    if (data is! Map<String, Object?>) {
      throw const HybridBridgeProtocolException(
        'EventBroadcastMessage requires object "data".',
      );
    }
    return EventBroadcastMessage(
      eventType: eventType,
      data: Map<String, Object?>.unmodifiable(data),
    );
  }
}

String _requireString(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! String || value.isEmpty) {
    throw HybridBridgeProtocolException(
      'Missing or empty string field "$key".',
    );
  }
  return value;
}

int _requireInt(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! int) {
    throw HybridBridgeProtocolException('Missing integer field "$key".');
  }
  return value;
}

Set<String> _requireStringSet(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! List<Object?>) {
    throw HybridBridgeProtocolException('Missing list field "$key".');
  }
  final out = <String>{};
  for (final item in value) {
    if (item is! String) {
      throw HybridBridgeProtocolException(
        'List field "$key" must contain only strings.',
      );
    }
    out.add(item);
  }
  return Set<String>.unmodifiable(out);
}
