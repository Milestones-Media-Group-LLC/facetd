# facetd_concurrency

Background isolate work and headless modules for **[Facetd](https://github.com/Milestones-Media-Group-LLC/flutter_mfe)** (*Many facets. One experience.*).

## What it provides

- `IsolateManager`: runs work such as SHA-256 checksums (`computeSha256Checksum`) on a background isolate, plus `IsolateManager.inline()` for deterministic inline execution in unit and widget tests under `fake_async`.
- `TransferableDataEnvelope`: passes byte payloads between isolates without copying, and falls back to plain bytes on the web.
- `HeadlessMicroModule`: a `MicroAppModule` with no routes, for services that only listen and respond on the contract bus.

## Installation

```yaml
dependencies:
  facetd_concurrency: ^0.1.0
```

## Example

```dart
final class ReceiptService extends HeadlessMicroModule {
  ReceiptService({required super.scope, super.isolateManager});

  @override
  String get moduleId => 'receipts';

  @override
  Future<void> onInitialize() async {}

  @override
  void registerOnBus(MicroContractBus bus) {
    bus.on<PaymentAuthorized>().listen((event) async {
      final envelope = TransferableDataEnvelope.fromString(event.transactionId);
      final digest = await isolateManager.computeSha256Checksum(
        envelope.materializeBytes(),
      );
      bus.fireEvent(ReceiptGenerated(digest: digest));
    });
  }
}

// In tests: pass `IsolateManager.inline()` to execute background tasks inline.
```

## License

MIT. See [LICENSE](LICENSE).
