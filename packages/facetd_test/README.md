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
