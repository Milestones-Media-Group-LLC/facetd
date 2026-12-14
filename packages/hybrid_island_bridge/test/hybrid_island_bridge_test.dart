import 'dart:async';

import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:test/test.dart';

void main() {
  group('HybridIslandMessage wire codec', () {
    test('round-trips capability snapshot, intents, results, and events', () {
      final messages = <HybridIslandMessage>[
        const IslandReadyMessage(
          islandId: 'checkout_island',
          route: '/checkout/cart_1',
        ),
        const CapabilitySnapshotMessage(
          caps: <String>{checkoutAccessCapability},
          denied: <String>{'admin.refund'},
        ),
        IntentDispatchMessage.fromIntent(
          requestId: 'req_1',
          intent: StartCheckoutIntent(cartId: 'cart_1'),
        ),
        IntentResultMessage.fromResolution(
          requestId: 'req_1',
          resolution: MicroCompleted<CheckoutResult>(
            CartModifiedResult(cartId: 'cart_1'),
          ),
        ),
        EventBroadcastMessage.fromPaymentAuthorized(
          PaymentAuthorized(transactionId: 'tx_99'),
        ),
        EventBroadcastMessage.fromCartUpdated(
          const CartUpdatedEvent(cartId: 'cart_1', itemCount: 3),
        ),
        const IslandTeardownMessage(reason: 'route_popped'),
      ];

      for (final msg in messages) {
        final raw = msg.encodeEnvelope();
        final decoded = HybridIslandMessage.decodeEnvelope(raw);
        expect(decoded.kind, msg.kind);
        expect(decoded.toJson(), msg.toJson());
      }
    });

    test('rejects invalid version, unknown channel, or malformed payload', () {
      expect(
        () => HybridIslandMessage.decodeEnvelope('not-json'),
        throwsA(isA<HybridBridgeProtocolException>()),
      );
      expect(
        () => HybridIslandMessage.decodeEnvelope(
          '{"channel":"wrong","version":1,"kind":"island.ready","payload":{}}',
        ),
        throwsA(isA<HybridBridgeProtocolException>()),
      );
      expect(
        () => HybridIslandMessage.decodeEnvelope(
          '{"channel":"facetd.hybrid.island","version":99,"kind":"island.ready","payload":{}}',
        ),
        throwsA(isA<HybridBridgeProtocolException>()),
      );
    });
  });

  group('HybridShellBridge <-> HybridIslandClientBridge', () {
    test('syncs CapabilityGrants, routes typed CheckoutIntent/Result, and relays PaymentAuthorized', () async {
      final pair = InMemoryIslandTransportPair();
      final shellBus = MicroContractBus();
      final islandBus = MicroContractBus();
      final shellGrants = RuntimeCapabilityGrantController(
        const CapabilityGrants(<String>{checkoutAccessCapability}),
      );
      final islandGrants = RuntimeCapabilityGrantController();

      islandBus.registerIntentHandler<StartCheckoutIntent, CheckoutResult>((
        intent,
      ) async {
        return MicroCompleted<CheckoutResult>(
          CartModifiedResult(cartId: intent.cartId),
        );
      });

      final readyCompleter = Completer<IslandReadyMessage>();
      final shellBridge = HybridShellBridge(
        bus: shellBus,
        grantController: shellGrants,
        transport: pair.shell,
        onIslandReady: readyCompleter.complete,
      );
      final islandBridge = HybridIslandClientBridge(
        islandId: 'checkout_island',
        initialRoute: '/checkout/cart_77',
        bus: islandBus,
        grantController: islandGrants,
        transport: pair.island,
      );
      addTearDown(() async {
        await shellBridge.dispose();
        await islandBridge.dispose();
        await pair.close();
        shellBus.dispose();
        islandBus.dispose();
      });

      final ready = await readyCompleter.future;
      expect(ready.islandId, 'checkout_island');
      await Future<void>.delayed(Duration.zero);
      expect(
        islandGrants.value.allowsCapability(checkoutAccessCapability),
        isTrue,
      );

      // Shell dispatches StartCheckoutIntent -> island handles it over wire.
      final resolution = await shellBus
          .dispatch<StartCheckoutIntent, CheckoutResult>(
            StartCheckoutIntent(cartId: 'cart_77'),
          );
      expect(resolution, isA<MicroCompleted<CheckoutResult>>());
      final result =
          (resolution as MicroCompleted<CheckoutResult>).result
              as CartModifiedResult;
      expect(result.cartId, 'cart_77');

      // Island fires PaymentAuthorized -> arrives on shell bus.
      final shellPayments = <PaymentAuthorized>[];
      final sub = shellBus.on<PaymentAuthorized>().listen(shellPayments.add);
      addTearDown(sub.cancel);

      islandBus.fireEvent(PaymentAuthorized(transactionId: 'tx_hybrid_1'));
      await Future<void>.delayed(Duration.zero);
      expect(shellPayments, hasLength(1));
      expect(shellPayments.single.transactionId, 'tx_hybrid_1');

      // Host revokes checkout.access -> propagates to island and blocks intent.
      shellGrants.deny(checkoutAccessCapability);
      await Future<void>.delayed(Duration.zero);
      expect(
        islandGrants.value.allowsCapability(checkoutAccessCapability),
        isFalse,
      );

      final denied = await shellBus
          .dispatch<StartCheckoutIntent, CheckoutResult>(
            StartCheckoutIntent(cartId: 'cart_77'),
          );
      expect(denied, isA<MicroFaulted<CheckoutResult>>());
      expect((denied as MicroFaulted<CheckoutResult>).error, isA<StateError>());
    });

    test('shell rejects untrusted acl.snapshot from island', () async {
      final pair = InMemoryIslandTransportPair();
      final shellBus = MicroContractBus();
      final shellGrants = RuntimeCapabilityGrantController();
      final errors = <HybridBridgeProtocolException>[];

      final shellBridge = HybridShellBridge(
        bus: shellBus,
        grantController: shellGrants,
        transport: pair.shell,
        onProtocolError: errors.add,
      );
      addTearDown(() async {
        await shellBridge.dispose();
        await pair.close();
        shellBus.dispose();
      });

      pair.island.send(
        const CapabilitySnapshotMessage(
          caps: <String>{checkoutAccessCapability},
        ).encodeEnvelope(),
      );
      await Future<void>.delayed(Duration.zero);

      expect(
        shellGrants.value.allowsCapability(checkoutAccessCapability),
        isFalse,
      );
      expect(errors, hasLength(1));
    });
  });
}
