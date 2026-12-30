## 0.4.0 - 2026-12-25

## 0.4.1

- Publish pub.dev pana readiness improvements (formatting, Dartdoc coverage, and `build` compatibility range).

### Code Refactoring

 - remove deprecated fallbackBuilder and migrate host codegen to errorBuilder. ([67938daa](https://github.com/Milestones-Media-Group-LLC/facetd/commit/67938daa1f1f8f21bc2f773de3e9ca1f87301bfd))

### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

## 0.3.0 - 2026-12-22

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 0.3.0-dev.0 - 2026-12-22

> Note: This release has breaking changes.

### Bug Fixes

 - **docs**: implement MicroEvent interface in facetd_test example. ([145abe4b](https://github.com/Milestones-Media-Group-LLC/facetd/commit/145abe4bdc2869761dcdff1fc03a1bab141e3143))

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


## 0.2.0

- Initial release of `facetd_test` with `pumpMicroApp`, `pumpFacetdRoute`, `warmUpAndTest`, `settleFacetd`, `InlineIsolateManager`, `TestMicroScope`, `MockMicroContractBus`, `FakeFacetdClock`, and `expectFaultIsolated`.
