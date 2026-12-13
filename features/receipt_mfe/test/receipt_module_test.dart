import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_concurrency/facetd_concurrency.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:receipt_mfe/receipt_module.dart';

void main() {
  late MicroContractBus bus;
  late DefaultMicroScope scope;
  late ReceiptServiceModule module;
  final fixedClock = DateTime.utc(2026, 11, 2, 12, 30);

  setUp(() {
    bus = MicroContractBus();
    scope = DefaultMicroScope(bus: bus);
    module = ReceiptServiceModule(scope: scope, clock: () => fixedClock);
  });

  tearDown(() async {
    await scope.dispose();
    bus.dispose();
  });

  test('exposes headless module metadata', () {
    expect(module.moduleId, 'receipt');
    expect(module.history, isEmpty);
    expect(module.isBusy, isFalse);
  });

  test('generates a SHA-256 verified receipt for each PaymentAuthorized event', () async {
    await module.onInitialize();
    module.registerOnBus(bus);

    final events = <ReceiptGeneratedEvent>[];
    bus.on<ReceiptGeneratedEvent>().listen(events.add);

    bus.fireEvent(PaymentAuthorized(transactionId: 'tx_test_1'));
    await module.drain();
    await Future<void>.delayed(Duration.zero);

    expect(events, hasLength(1));
    final event = events.single;
    expect(event.transactionId, 'tx_test_1');
    expect(event.issuedAt, fixedClock);
    expect(event.sha256Digest, matches(RegExp(r'^[0-9a-f]{64}$')));

    final envelope = event.receiptEnvelope;
    expect(envelope, isA<TransferableDataEnvelope>());
    envelope as TransferableDataEnvelope;

    // Re-reading the envelope returns the cached bytes (no double-materialize).
    final first = envelope.materializeBytes();
    final second = envelope.materializeBytes();
    expect(second, same(first));
    expect(event.byteLength, first.length);

    final json = envelope.materializeJson();
    expect(json['transactionId'], 'tx_test_1');
    expect(json['issuer'], 'receipt');
    expect(json['issuedAt'], fixedClock.toIso8601String());

    // Digest computed on the isolate matches an in-process SHA-256.
    expect(event.sha256Digest, sha256.convert(first).toString());
    expect(module.history, hasLength(1));
    expect(module.isBusy, isFalse);
  });

  test('processes concurrent payments independently', () async {
    module.registerOnBus(bus);
    final events = <ReceiptGeneratedEvent>[];
    bus.on<ReceiptGeneratedEvent>().listen(events.add);

    bus.fireEvent(PaymentAuthorized(transactionId: 'tx_a'));
    bus.fireEvent(PaymentAuthorized(transactionId: 'tx_b'));
    await module.drain();
    await Future<void>.delayed(Duration.zero);

    expect(events.map((e) => e.transactionId).toSet(), {'tx_a', 'tx_b'});
    expect(events[0].sha256Digest, isNot(events[1].sha256Digest));
  });

  test('generateReceipt before registerOnBus fails fast', () {
    expect(
      () => module.generateReceipt(PaymentAuthorized(transactionId: 'x')),
      throwsStateError,
    );
  });

  test('stops listening once its scope is disposed', () async {
    module.registerOnBus(bus);
    final events = <ReceiptGeneratedEvent>[];
    bus.on<ReceiptGeneratedEvent>().listen(events.add);

    await scope.dispose();
    bus.fireEvent(PaymentAuthorized(transactionId: 'tx_late'));
    await module.drain();
    await Future<void>.delayed(Duration.zero);

    expect(events, isEmpty);
    expect(module.history, isEmpty);
  });
}
