# Changelog

## Unreleased

### Added
- pub.dev and GitHub release readiness: MIT `LICENSE` files, public READMEs, `repository`/`issue_tracker`/`topics` metadata, and hosted `^0.1.0` constraints for the 13 framework packages, plus a root `README.md` with a quick start. Every framework package passes `dart pub publish --dry-run`.
- M21 DAG-scoped dependency injection (`docs/designs/m21-dag-scoped-di.md`): added `MicroScope.isDisposed` / `maybeGetLocal`, `CompositeMicroScope` (`route > innerMount > outerMount > shell > module > root`), ref-counted `DagScopePool` + `DagScopeLease`, `MicroDagScopeProvider` + `MicroBoundary` syncing, `mountScopes` / `shellScopes` / `rootScope` forwarding on `MicroApp` and `$HostMicroApp`, and optional 2-arg `static void onRegister(MicroContractBus bus, MicroScope scope)` codegen (adopted by `CatalogModule.onRegister`).
- M20 graph engine optimizations & helpers: cycle-safe `_staticSites()`, parent-linked `_MatchSearch` with polynomial diamond-DAG memoization (cutting `depth=500` cycle p95 from `27.981 ms` to `1.015 ms` and 12-layer diamond DAG `mostSpecific: true` p95 from `31.823 ms` to `0.152 ms`), `MatchedFrame`/`MatchedChain.resolvedFrames`, segment-kind `mostSpecific` ranking, `rootDescriptors`, `nearbyMfeIds()`, and `Mount`/`MountNodeSpec` `maskCaps`/`deniedCaps` + pure-Dart `evaluateAcl()` (`Denied.explicitlyDenied`).
- Direct `NodeKey` dispatch via instance `MicroAppModule.builders` (wrapped in `MicroBoundary` with safe `@QueryParam` coercion, fixing non-root mount 404s), `RedirectTo` + host transitions/ACLs, `CapabilityGrantController` + `CapabilityRevocationStrategy` (`TruncateToAllowed`, `TruncateWithDenialPage`, `PreserveInPlace`) + `CapabilityBusInterceptor`, persistent `ShellNavigator` grouping with inner-first back unwinding, and cancellable `MfeLoader.retryNow()` + automatic deep-link parallel loading and 1-hop `prefetchNear`.
- Live `MfeBundlesPanel` (seeded idle state + retry) and Mermaid topology card in `apps/host_shell`, `chunkInstaller` support on `$HostMicroApp`, `context` job in `.github/workflows/ci.yaml`, and `budget:check` in `.github/workflows/hardening.yml`.
- `MfeChunkInstaller` seam (`NoOpChunkInstaller`, `AndroidDeferredComponentInstaller`, `wrapWithChunkInstaller`) integrated into `MicroApp` and exported from `package:mfe_core/mfe_core.dart` (M19.2).
- CI web JS bundle & deferred chunk byte budgets (`tool/check_byte_budgets.dart`, `tool/byte_budgets.yaml`, `dart run melos run budget:check`, wired into `.github/workflows/ci.yaml`) (M19.3).
- Graph matcher profiling benchmark (`packages/mfe_annotations/tool/benchmark_graph_matcher.dart`) and profiling-backed `maxStates` guard returning sealed `MatchBudgetExceeded` (handled as fallback in `MicroApp` and `MicroRouterDelegate`) (M19.4).

### Changed
- Renamed `design_tokens` to `design_tokens_flutter` (directory, package, and `package:design_tokens_flutter/design_tokens_flutter.dart` barrel) because `design_tokens` is taken on pub.dev. `@MicroFrontend.tokensImport` now defaults to `package:design_tokens_flutter/tokens/default.tokens.g.dart`.
- `mfe_annotations` is versioned `0.1.0` (was `1.0.0`) to match its changelog and the workspace release; `mfe_core` depends on it through a hosted constraint instead of a path.
- Default fault screens (`MicroBoundary`, `JasprMicroBoundary`, deferred load failure, `MfeRetryPage`, incompatible contract) use theme colors and plain copy, and show exception text only in debug builds.
- `mfe_codegen` sandboxes no longer import `package:design_tokens_flutter` when the package cannot resolve it, and generated sandboxes ignore `deprecated_member_use`.
- `design_tokens_flutter/testing.dart` finds its bundled golden fonts through `package_config.json`, so it works outside this workspace.
- Melos auto-versioning enabled.
  - Each package has its own `version` and `CHANGELOG.md`.
  - `dart run melos version` bumps only the packages that changed (from conventional commits).
  - The root changelog records the set of compatible package versions that ship together as a repo release.
- `MicroFederationRegistry` now uses `MfeBundleRegistration` and `buildPage`-only dispatch; `INV-05` AST rule inspects `buildPage` in `features/*_mfe`.

### Removed
- Removed legacy `MfeManifest`, `MicroAppModule.handleRoute`, `MicroAppModule.onGenerateRoute`, `MicroFederationRegistry.onGenerateRoute`, `manifestForRoute`, and `micro_graph_adapter.dart` (`matchManifests` / `descriptorsFromManifests`) (M19.1).

## [0.1.0] - 2026-11-18

### Added
- Typed navigation graph (M17): sealed `MicroNodeSpec`, pure matcher, `locate` / `pathFor`, host composition.
- Shell nodes (M18.1): `ShellNodeSpec` + `ShellNavigator` with per-shell restoration scope.
- Deny-override ACL (M18.4): `CapabilityGrants.denied` takes precedence; `reevaluateGrants()`.
- Sealed `ParamType` + `RegexParam` (M18.5) with catalog category-tree demo.
- Mermaid exporter (`toMermaid`) and `MfeBundlesPanel` (M18.6).

### Changed
- Deprecated pageless route methods (`handleRoute`, `onGenerateRoute` on `MicroAppModule`) removed in favor of `buildPage` and generated host composition.
- `MfeManifest` remains for the non-composition path; prefer generated graph descriptors for new code.

### Next
- Finish `MfeManifest` removal once all call sites are on composition.
- Candidates for the next epic: Android deferred components, CI byte budgets, depth/resource guards (see epic #47 notes).
