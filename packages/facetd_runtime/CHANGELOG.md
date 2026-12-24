## 0.3.0 - 2026-12-22

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 0.3.0-dev.0 - 2026-12-22

> Note: This release has breaking changes.

### Code Refactoring

 - **BREAKING** **facetd_flutter**: remove unused generics from MicroBoundary. ([fa9aba2f](https://github.com/Milestones-Media-Group-LLC/facetd/commit/fa9aba2f4fd92442df77016c4d8ef1203eee373a))

    MicroBoundary<I extends MicroIntent, R extends MicroResult> never used
    I or R internally, and production/host callers erased them to the base
    types. Contract typing belongs on MicroContractBus.registerIntentHandler
    and MicroContractBus.dispatch.
    
    - Drop <I, R> from MicroBoundary, _MicroBoundaryState, createState,
      and didUpdateWidget, and remove the unused facetd_core import.
    - Update all call sites in packages/facetd_flutter and features/*_mfe
      tests (zero sibling repos pass type arguments to MicroBoundary).
    - Document that MicroBusInterceptor callbacks are unguarded and must
      not throw.


## 0.2.0

- Add per-attempt load timeouts (`attemptTimeout`) and `graceDelay` support to `RuntimeFacetdLoader`.

## 0.1.0

- Initial release under the Facetd namespace: pure-Dart contract bus, scopes, DAG scope pool, telemetry and fault contracts, capability rules, and `RuntimeFacetdLoader`.
