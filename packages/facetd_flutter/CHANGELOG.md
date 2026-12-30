## 0.4.0 - 2026-12-25

## 0.4.1

- Publish pub.dev pana readiness improvements (formatting, Dartdoc coverage, and `build` compatibility range).

### Bug Fixes

 - **a11y**: render clickable tiles as native buttons and restore shared focus styles. ([acac785a](https://github.com/Milestones-Media-Group-LLC/facetd/commit/acac785a3aea2f29c80d8de3b683de92540ed692))

### Code Refactoring

 - remove deprecated fallbackBuilder and migrate host codegen to errorBuilder. ([67938daa](https://github.com/Milestones-Media-Group-LLC/facetd/commit/67938daa1f1f8f21bc2f773de3e9ca1f87301bfd))
 - **facetd_runtime**: extract shared pure-Dart composition helpers. ([d72ea240](https://github.com/Milestones-Media-Group-LLC/facetd/commit/d72ea24089bea4062a3e79cd39c7f3a32a6c4ab5))

### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

## 0.3.0 - 2026-12-22

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 0.3.0-dev.0 - 2026-12-22

> Note: This release has breaking changes.

### Code Refactoring

 - **BREAKING** **facetd**: trim dead APIs, simplify codegen, and document trade-offs. ([f41a2e53](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f41a2e53646ae64917827660529903a0b0192c14))

    - facetd_flutter: remove zero-caller MicroBoundary.scopeFactory and drop
      the deprecated FakeFacetdClock production re-export from facetd_loader.
    - facetd_codegen: stop emitting redundant fallbackBuilder/localeOverride
      lookups in MicroBoundary (already resolved from scope at runtime) and
      follow same-library helper calls when collecting owned intents in
      onRegister (fixing the silent helper-extraction footgun).
    - Regenerate affected *.mfe.g.dart outputs and clean stale lint comment.
    - docs/comparisons.md: add Objective Criticisms and Limitations section.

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


### Documentation

 - **media**: add WebP screenshots and animated clips for pub.dev and README. ([bf4bf3da](https://github.com/Milestones-Media-Group-LLC/facetd/commit/bf4bf3da17f29d6a3d7b3756a4ac4d26fc97118d))

## 0.2.0

- Add `FacetdLocalizations`, ambient `Directionality` and `ThemeData.colorScheme` support, `MicroBoundary` max-retry circuit breaker, scope reset, Back/Dismiss escape hatch, async `runGuarded`/`captureError` fault capture, `FacetdLoader` timeouts/grace delay/progress, `FacetdRetryPage` live countdown & immediate retry, `FacetdBundlesPanel` >=48x48dp tap targets, focus transfer and live-region semantics, `MicroSlot`, and deprecate `FakeFacetdClock` in favor of `facetd_test`.

## 0.1.0

- Initial release under the Facetd namespace: contract bus, scoped DI, `MicroBoundary`, graph router, `MicroApp`, `FacetdLoader`, and deferred loading.
- Default fault, load-failure, and incompatible-contract screens use theme colors and show exception details only in debug builds. The `MicroBoundary` fallback adds a "Go back" button when the route can pop.
