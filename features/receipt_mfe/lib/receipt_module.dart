import 'dart:async';
import 'dart:typed_data';

import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_concurrency/facetd_concurrency.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

/// Headless (UI-less) MFE that turns every [PaymentAuthorized] event into a
/// tamper-evident receipt.
///
/// For each payment it packages the receipt as JSON inside a
/// [TransferableDataEnvelope], computes the SHA-256 digest of those bytes on
/// a background isolate via [IsolateManager], and broadcasts a
/// [ReceiptGeneratedEvent] carrying the digest and the (cached, re-readable)
/// envelope. It never imports another `features/*_mfe` package (INV-01); it
/// only speaks `checkout_contract` and `catalog_contract`.
class ReceiptServiceModule extends HeadlessMicroModule {
  final DateTime Function() _clock;
  final void Function(Object error, StackTrace stackTrace)? _onError;

  MicroContractBus? _bus;
  StreamSubscription<PaymentAuthorized>? _subscription;
  final List<ReceiptGeneratedEvent> _history = <ReceiptGeneratedEvent>[];
  final Set<Future<void>> _inFlight = <Future<void>>{};

  ReceiptServiceModule({
    required super.scope,
    super.isolateManager,
    DateTime Function()? clock,
    this._onError,
  }) : _clock = clock ?? DateTime.now;

  @override
  String get moduleId => 'receipt';

  /// Receipts generated so far, oldest first.
  List<ReceiptGeneratedEvent> get history => List.unmodifiable(_history);

  /// Whether a receipt is currently being hashed on a background isolate.
  bool get isBusy => _inFlight.isNotEmpty;

  /// Warms up the worker pool so the first receipt is not delayed by isolate
  /// spawn latency. Safe to skip; [registerOnBus] does the real wiring.
  @override
  Future<void> onInitialize() async {
    await isolateManager.computeSha256Checksum(Uint8List(0));
  }

  /// Subscribes to [PaymentAuthorized] on [bus]; the subscription is torn down
  /// when the module's [scope] is disposed.
  @override
  void registerOnBus(MicroContractBus bus) {
    _bus = bus;
    _subscription?.cancel();
    _subscription = bus.on<PaymentAuthorized>().listen(_onPaymentAuthorized);
    scope.onDispose(() async {
      await _subscription?.cancel();
      _subscription = null;
      _bus = null;
    });
  }

  void _onPaymentAuthorized(PaymentAuthorized payment) {
    late final Future<void> work;
    work = generateReceipt(payment)
        .then<void>(
          (_) {},
          onError: (Object error, StackTrace stackTrace) {
            _onError?.call(error, stackTrace);
          },
        )
        .whenComplete(() => _inFlight.remove(work));
    _inFlight.add(work);
  }

  /// Builds, hashes and broadcasts the receipt for [payment].
  Future<ReceiptGeneratedEvent> generateReceipt(
    PaymentAuthorized payment,
  ) async {
    final bus = _bus;
    if (bus == null) {
      throw StateError(
        'ReceiptServiceModule.registerOnBus must run before generating receipts.',
      );
    }

    final issuedAt = _clock();
    final envelope = TransferableDataEnvelope.fromMap(
      <String, dynamic>{
        'schema': 'mfe.receipt.v1',
        'issuer': moduleId,
        'transactionId': payment.transactionId,
        'issuedAt': issuedAt.toIso8601String(),
        'status': 'authorized',
      },
      metadata: {'transactionId': payment.transactionId},
    );

    // Materializing here caches the bytes inside the envelope, so downstream
    // readers (host dashboards, audits) can re-read it without a
    // double-materialize error while the digest is computed off-thread.
    final bytes = envelope.materializeBytes();
    final digest = await isolateManager.computeSha256Checksum(bytes);

    final event = ReceiptGeneratedEvent(
      transactionId: payment.transactionId,
      sha256Digest: digest,
      byteLength: bytes.length,
      issuedAt: issuedAt,
      receiptEnvelope: envelope,
    );
    _history.add(event);
    bus.fireEvent(event);
    return event;
  }

  /// Completes once every in-flight receipt (including ones triggered by
  /// events still queued on the bus) has been processed.
  Future<void> drain() async {
    await Future<void>.delayed(Duration.zero);
    while (_inFlight.isNotEmpty) {
      await Future.wait(_inFlight.toList());
      await Future<void>.delayed(Duration.zero);
    }
  }
}
