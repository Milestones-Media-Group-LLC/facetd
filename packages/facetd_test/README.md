# facetd_test

Testing harness for Facetd microfrontends.

## Installation

```yaml
dev_dependencies:
  facetd_test: ^0.2.0
```

## Features

- `warmUpAndTest` — warms deferred `loadLibrary()` imports once outside fake-async.
- `pumpMicroApp` & `pumpFacetdRoute` — mounts federated apps and isolated routes with ticker-safe settling.
- `settleFacetd` — pumps a fixed frame budget without hanging on perpetual animations.
- `InlineIsolateManager` — deterministic inline SHA-256 isolate manager for widget tests.
- `TestMicroScope` — pre-configured scope with an `InMemoryFaultReporter`.
- `MockMicroContractBus` — records dispatched intents and emitted events with assertion helpers.
- `FakeFacetdClock` — deterministic clock for testing loader retry/backoff and timeouts.
- `expectFaultIsolated` — verifies `MicroBoundary` fault containment.

## Usage

```dart
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_test/facetd_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('records emitted events and isolates faults', () {
    final bus = MockMicroContractBus();
    final scope = TestMicroScope(bus: bus);

    // Assert intents, events, and fault reports without manual boilerplate.
    expect(scope.faultReporter.reports, isEmpty);

    scope.dispose();
    bus.dispose();
  });
}
```
