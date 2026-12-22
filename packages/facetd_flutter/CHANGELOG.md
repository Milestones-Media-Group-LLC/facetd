## 0.2.1 - 2026-12-22

 - Bump version to keep all packages in the workspace in lockstep.

## 0.2.0

- Add `FacetdLocalizations`, ambient `Directionality` and `ThemeData.colorScheme` support, `MicroBoundary` max-retry circuit breaker, scope reset, Back/Dismiss escape hatch, async `runGuarded`/`captureError` fault capture, `FacetdLoader` timeouts/grace delay/progress, `FacetdRetryPage` live countdown & immediate retry, `FacetdBundlesPanel` >=48x48dp tap targets, focus transfer and live-region semantics, `MicroSlot`, and deprecate `FakeFacetdClock` in favor of `facetd_test`.

## 0.1.0

- Initial release under the Facetd namespace: contract bus, scoped DI, `MicroBoundary`, graph router, `MicroApp`, `FacetdLoader`, and deferred loading.
- Default fault, load-failure, and incompatible-contract screens use theme colors and show exception details only in debug builds. The `MicroBoundary` fallback adds a "Go back" button when the route can pop.
