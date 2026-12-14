import 'dart:async';

import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

import 'protocol.dart';
import 'transport.dart';

/// Host-shell side of the hybrid bridge.
///
/// Registers typed [CheckoutIntent] handlers on the Jaspr shell's
/// [MicroContractBus] that forward over [transport] to the deferred Flutter
/// Web island, pushes host-authoritative [CapabilityGrants] snapshots whenever
/// [grantController] changes, and relays [PaymentAuthorized] events from the
/// island back onto the shell's [MicroContractBus].
final class HybridShellBridge {
  HybridShellBridge({
    required this.bus,
    required this.grantController,
    required this.transport,
    this.onProtocolError,
    this.onIslandReady,
    this.intentTimeout = const Duration(seconds: 5),
  }) {
    _transportSub = transport.incoming.listen(_onRawMessage);
    _cartSub = bus.on<CartUpdatedEvent>().listen(_onShellCartUpdated);
    grantController.addListener(_pushGrantsSnapshot);
    _registerCheckoutHandlers();
    _pushGrantsSnapshot();
  }

  final MicroContractBus bus;
  final RuntimeCapabilityGrantController grantController;
  final HybridIslandTransport transport;
  final void Function(HybridBridgeProtocolException error)? onProtocolError;
  final void Function(IslandReadyMessage ready)? onIslandReady;
  final Duration intentTimeout;

  final Map<String, Completer<MicroResolution<CheckoutResult>>> _pending =
      <String, Completer<MicroResolution<CheckoutResult>>>{};
  final List<BusSubscription> _busSubscriptions = <BusSubscription>[];
  late final StreamSubscription<String> _transportSub;
  late final StreamSubscription<CartUpdatedEvent> _cartSub;
  int _nextRequestId = 0;
  bool _islandReady = false;
  bool _disposed = false;

  bool get isIslandReady => _islandReady;

  void _registerCheckoutHandlers() {
    _busSubscriptions.add(
      bus.registerIntentHandler<StartCheckoutIntent, CheckoutResult>(
        _forwardCheckoutIntent,
      ),
    );
    _busSubscriptions.add(
      bus.registerIntentHandler<OneClickBuyIntent, CheckoutResult>(
        _forwardCheckoutIntent,
      ),
    );
  }

  Future<MicroResolution<CheckoutResult>> _forwardCheckoutIntent(
    CheckoutIntent intent,
  ) async {
    if (_disposed) {
      return const MicroCancelled<CheckoutResult>(
        'HybridShellBridge is disposed.',
      );
    }
    final grants = grantController.value;
    if (!grants.allowsCapability(checkoutAccessCapability)) {
      return MicroFaulted<CheckoutResult>(
        StateError(
          'Checkout intent denied; missing capability: $checkoutAccessCapability.',
        ),
        StackTrace.current,
      );
    }

    final requestId = 'req_${++_nextRequestId}';
    final completer = Completer<MicroResolution<CheckoutResult>>();
    _pending[requestId] = completer;

    final message = IntentDispatchMessage.fromIntent(
      requestId: requestId,
      intent: intent,
    );
    transport.send(message.encodeEnvelope());

    try {
      return await completer.future.timeout(intentTimeout);
    } on TimeoutException catch (e, st) {
      _pending.remove(requestId);
      return MicroFaulted<CheckoutResult>(e, st);
    }
  }

  void _onShellCartUpdated(CartUpdatedEvent event) {
    if (_disposed) return;
    transport.send(
      EventBroadcastMessage.fromCartUpdated(event).encodeEnvelope(),
    );
  }

  void _pushGrantsSnapshot() {
    if (_disposed) return;
    final snapshot = CapabilitySnapshotMessage.fromGrants(
      grantController.value,
    );
    transport.send(snapshot.encodeEnvelope());
  }

  void _onRawMessage(String raw) {
    if (_disposed) return;
    final HybridIslandMessage message;
    try {
      message = HybridIslandMessage.decodeEnvelope(raw);
    } on HybridBridgeProtocolException catch (e) {
      onProtocolError?.call(e);
      return;
    }

    switch (message) {
      case IslandReadyMessage():
        _islandReady = true;
        _pushGrantsSnapshot();
        onIslandReady?.call(message);
      case IntentResultMessage(:final requestId):
        final completer = _pending.remove(requestId);
        if (completer != null && !completer.isCompleted) {
          try {
            completer.complete(message.toCheckoutResolution());
          } on HybridBridgeProtocolException catch (e, st) {
            onProtocolError?.call(e);
            completer.complete(MicroFaulted<CheckoutResult>(e, st));
          }
        }
      case EventBroadcastMessage():
        try {
          final event = message.toMicroEvent();
          if (event is PaymentAuthorized) {
            bus.fireEvent(event);
          }
        } on HybridBridgeProtocolException catch (e) {
          onProtocolError?.call(e);
        }
      case CapabilitySnapshotMessage():
        // Host owns authorization; ignore any capability grants sent by island.
        onProtocolError?.call(
          const HybridBridgeProtocolException(
            'Rejected untrusted acl.snapshot from island (host is authoritative).',
          ),
        );
      case IntentDispatchMessage():
      case IslandTeardownMessage():
        break;
    }
  }

  /// Notifies the island of teardown and releases all shell-side listeners.
  Future<void> dispose({String reason = 'shell_unmounted'}) async {
    if (_disposed) return;
    _disposed = true;
    transport.send(IslandTeardownMessage(reason: reason).encodeEnvelope());
    grantController.removeListener(_pushGrantsSnapshot);
    for (final sub in _busSubscriptions) {
      sub.cancel();
    }
    _busSubscriptions.clear();
    for (final completer in _pending.values) {
      if (!completer.isCompleted) {
        completer.complete(
          const MicroCancelled<CheckoutResult>(
            'HybridShellBridge disposed before island replied.',
          ),
        );
      }
    }
    _pending.clear();
    await _cartSub.cancel();
    await _transportSub.cancel();
  }
}

/// Flutter Web island side of the hybrid bridge.
///
/// Receives host-authoritative [CapabilityGrants] snapshots and applies them to
/// [grantController], executes incoming [CheckoutIntent] messages against the
/// island's local [MicroContractBus] (triggering deferred `checkout_mfe`
/// loading on demand), and forwards [PaymentAuthorized] events back to the
/// Jaspr host shell.
final class HybridIslandClientBridge {
  HybridIslandClientBridge({
    required this.islandId,
    required this.initialRoute,
    required this.bus,
    required this.grantController,
    required this.transport,
    this.onProtocolError,
    this.onTeardown,
    this.onCartUpdated,
  }) {
    _transportSub = transport.incoming.listen(_onRawMessage);
    _paymentSub = bus.on<PaymentAuthorized>().listen(_onPaymentAuthorized);
    transport.send(
      IslandReadyMessage(
        islandId: islandId,
        route: initialRoute,
      ).encodeEnvelope(),
    );
  }

  final String islandId;
  final String initialRoute;
  final MicroContractBus bus;
  final CapabilityGrantMutations grantController;
  final HybridIslandTransport transport;
  final void Function(HybridBridgeProtocolException error)? onProtocolError;
  final void Function(IslandTeardownMessage teardown)? onTeardown;
  final void Function(CartUpdatedEvent event)? onCartUpdated;

  late final StreamSubscription<String> _transportSub;
  late final StreamSubscription<PaymentAuthorized> _paymentSub;
  bool _disposed = false;

  void _onPaymentAuthorized(PaymentAuthorized event) {
    if (_disposed) return;
    transport.send(
      EventBroadcastMessage.fromPaymentAuthorized(event).encodeEnvelope(),
    );
  }

  void _onRawMessage(String raw) {
    if (_disposed) return;
    final HybridIslandMessage message;
    try {
      message = HybridIslandMessage.decodeEnvelope(raw);
    } on HybridBridgeProtocolException catch (e) {
      onProtocolError?.call(e);
      return;
    }

    switch (message) {
      case CapabilitySnapshotMessage():
        grantController.update(message.toGrants());
      case IntentDispatchMessage():
        unawaited(_handleIntent(message));
      case EventBroadcastMessage():
        try {
          final event = message.toMicroEvent();
          if (event is CartUpdatedEvent) {
            bus.fireEvent(event);
            onCartUpdated?.call(event);
          }
        } on HybridBridgeProtocolException catch (e) {
          onProtocolError?.call(e);
        }
      case IslandTeardownMessage():
        onTeardown?.call(message);
      case IslandReadyMessage():
      case IntentResultMessage():
        break;
    }
  }

  Future<void> _handleIntent(IntentDispatchMessage message) async {
    final CheckoutIntent intent;
    try {
      intent = message.toCheckoutIntent();
    } on HybridBridgeProtocolException catch (e, st) {
      onProtocolError?.call(e);
      transport.send(
        IntentResultMessage.fromResolution(
          requestId: message.requestId,
          resolution: MicroFaulted<CheckoutResult>(e, st),
        ).encodeEnvelope(),
      );
      return;
    }

    final grants = grantController.value;
    if (!grants.allowsCapability(checkoutAccessCapability)) {
      transport.send(
        IntentResultMessage.fromResolution(
          requestId: message.requestId,
          resolution: MicroFaulted<CheckoutResult>(
            StateError(
              'Checkout intent denied; missing capability: $checkoutAccessCapability.',
            ),
            StackTrace.current,
          ),
        ).encodeEnvelope(),
      );
      return;
    }

    MicroResolution<CheckoutResult> resolution;
    try {
      resolution = switch (intent) {
        StartCheckoutIntent() =>
          await bus.dispatch<StartCheckoutIntent, CheckoutResult>(intent),
        OneClickBuyIntent() =>
          await bus.dispatch<OneClickBuyIntent, CheckoutResult>(intent),
      };
    } catch (e, st) {
      resolution = MicroFaulted<CheckoutResult>(e, st);
    }

    if (_disposed) return;
    transport.send(
      IntentResultMessage.fromResolution(
        requestId: message.requestId,
        resolution: resolution,
      ).encodeEnvelope(),
    );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _paymentSub.cancel();
    await _transportSub.cancel();
  }
}
