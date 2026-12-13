# Facetd Workspace Ground-Truth Map

Use this reference to load only the layer, packages, contracts, invariants, and commands needed for the current task.

---

## 1. Workspace DAG & Source Layout

| Package | Layer | Entry & Key Source Files | Tests |
| :--- | :--- | :--- | :--- |
| `packages/facetd_core` | `pure-dart-foundation` | `lib/facetd_core.dart`, `lib/src/{annotations,contracts,graph,graph_engine,host,mermaid}.dart` | `test/{graph_test,mermaid_test,resolution_test}.dart` |
| `packages/facetd_runtime` | `pure-dart-foundation` | `lib/facetd_runtime.dart`, `lib/src/{capability_grants,dag_scope_pool,facetd_load_errors,facetd_loader,micro_contract_bus,micro_fault_reporter,micro_scope,micro_telemetry,runtime_value}.dart` | `test/{runtime_test,loader_acl_test}.dart` |
| `contracts/checkout_contract` | `domain-contract` | `lib/checkout_contract.dart`, `contract.lock.json` (`checkout@1.1.0`) | `test/checkout_contract_test.dart` |
| `contracts/catalog_contract` | `domain-contract` | `lib/catalog_contract.dart`, `contract.lock.json` (`catalog@1.1.0`) | `test/catalog_contract_test.dart` |
| `contracts/launchpad_tasks_contract` | `domain-contract` | `lib/launchpad_tasks_contract.dart`, `lib/tasks_graph.dart`, `contract.lock.json` (`launchpad_tasks@0.1.0`) | `test/contract_test.dart` |
| `packages/facetd_flutter` | `flutter-runtime` | `lib/facetd_flutter.dart`, `lib/src/{micro_contract_bus,micro_scope,micro_app,micro_boundary,micro_fault_reporter,micro_federation_registry,facetd_loader,micro_page,micro_restoration,micro_router,micro_telemetry,shell_navigator,facetd_bundles_panel}.dart` | `test/{facetd_flutter_test,facetd_loader_test,micro_app_test,micro_router_test,micro_telemetry_test}.dart` |
| `packages/facetd_concurrency` | `flutter-concurrency` | `lib/facetd_concurrency.dart`, `lib/src/{data_envelope,isolate_manager,headless_micro_module}.dart` | `test/facetd_concurrency_test.dart` |
| `packages/facetd_tokens_core` | `pure-dart-foundation` | `lib/facetd_tokens_core.dart`, `lib/ir.dart`, `lib/src/{dtcg_ir,dtcg_parsing,dtcg_roles,dtcg_values}.dart` | `test/facetd_tokens_core_test.dart` |
| `packages/facetd_tokens_flutter` | `design-system` | `build.yaml`, `lib/src/{builder,flutter_token_emitter}.dart`, `lib/testing.dart`, `lib/tokens/default.tokens.{json,g.dart}` | `test/facetd_tokens_flutter_test.dart`, `test/goldens/tokens_golden_test.dart` |
| `packages/facetd_tokens_jaspr` | `pure-dart-foundation` | `build.yaml`, `lib/src/{builder,css_token_emitter,jaspr_theme}.dart`, `lib/tokens/default.{tokens.json,css_tokens.g.dart}` | `test/facetd_tokens_jaspr_test.dart` |
| `packages/facetd_ui` | `pure-dart-foundation` | `lib/facetd_ui.dart`, `lib/src/{navigator,nodes,tree_query,view_controller}.dart` | `test/facetd_ui_test.dart` |
| `packages/facetd_ui_flutter` | `flutter-runtime` | `lib/facetd_ui_flutter.dart`, `lib/src/{flutter_node_renderer,flutter_view_host,token_mapping}.dart` | `test/facetd_ui_flutter_test.dart` |
| `packages/facetd_jaspr` | `pure-dart-foundation` | `lib/facetd_jaspr.dart`, `lib/src/{jaspr_chunk_loader,jaspr_federation_registry,jaspr_micro_app,jaspr_micro_boundary,jaspr_micro_module,jaspr_micro_router,jaspr_micro_scope,jaspr_route_resolution}.dart` | `test/{jaspr_micro_boundary_test,jaspr_micro_router_test}.dart` |
| `packages/facetd_ui_jaspr` | `pure-dart-foundation` | `lib/facetd_ui_jaspr.dart`, `lib/src/{jaspr_icons,jaspr_node_renderer,jaspr_view_host}.dart` | `test/facetd_ui_jaspr_test.dart` |
| `packages/facetd_codegen` | `build-codegen` | `build.yaml`, `lib/facetd_codegen.dart`, `lib/src/{facetd_descriptor_emitter,facetd_descriptor_generator,facetd_federation_emitter,facetd_host_emitter,facetd_host_generator,facetd_module_generator,facetd_module_reader,facetd_sandbox_generator}.dart` | `test/{facetd_codegen_test,facetd_descriptor_test,facetd_host_test}.dart` |
| `packages/facetd_jaspr_codegen` | `build-codegen` | `build.yaml`, `lib/facetd_jaspr_codegen.dart`, `lib/src/{jaspr_federation_emitter,jaspr_host_emitter,jaspr_host_generator,jaspr_module_generator}.dart` | `test/jaspr_emitters_test.dart` |
| `packages/facetd_lints` | `static-analysis-cli` | `bin/facetd_lint.dart`, `lib/facetd_lints.dart`, `lib/src/{contract_surface,graph_descriptor_surface,lint_rules,workspace_scanner}.dart` | `test/{contract_surface_test,graph_descriptor_surface_test,facetd_lints_test}.dart` |
| `features/checkout_mfe` | `ui-feature-mfe` | `lib/checkout_module.dart`, `lib/checkout_module.{descriptor,mfe,sandbox}.g.dart` | `test/{checkout_module_test,accessibility_test}.dart`, `test/goldens/checkout_golden_test.dart` |
| `features/catalog_mfe` | `ui-feature-mfe` | `lib/catalog_module.dart`, `lib/catalog_module.{descriptor,mfe,sandbox}.g.dart` | `test/{catalog_module_test,accessibility_test}.dart`, `test/goldens/catalog_golden_test.dart` |
| `features/receipt_mfe` | `headless-feature-mfe` | `lib/receipt_module.dart` (extends `HeadlessMicroModule`, no descriptor) | `test/receipt_module_test.dart` |
| `apps/host_shell` | `host-application` | `lib/app.dart` (`@MicroHost ShowcaseApp`), `lib/app.host.g.dart`, `lib/main.dart` | `test/{host_shell_test,federation_integration_test,accessibility_test}.dart` |

Adding any new package requires appending it to root `pubspec.yaml` `workspace:` and setting `resolution: workspace` in the package `pubspec.yaml`.

---

## 2. Live Contract & Token Baseline

- **`checkout_contract` (`1.1.0`):** `CheckoutRoutes`, `CheckoutIntent` (`StartCheckoutIntent`, `OneClickBuyIntent`), `CheckoutResult` (`CartModifiedResult`), `PaymentAuthorized`, `CheckoutAddress` (`CheckoutCartAddress` with `nodeId = 'checkout.cart'`).
- **`catalog_contract` (`1.1.0`):** `CatalogRoutes`, `CatalogIntent` (`BrowseCatalogIntent`, `InspectProductIntent`), `CatalogResult` (`CatalogBrowsedResult`, `ProductSelectedResult`), `CartUpdatedEvent`, `ReceiptGeneratedEvent` (`receiptEnvelope` typed `Object` to preserve `INV-02`), `CatalogAddress` (`CatalogPageAddress` `'catalog.page'`, `CatalogProductAddress` `'catalog.product'`).
- **`facetd_tokens_core` / `facetd_tokens_flutter` / `facetd_tokens_jaspr`:** Six sealed families (`SurfaceToken`, `SpacingToken`, `RadiusToken`, `TypographyToken`, `ElevationToken`, `MotionToken`), `FacetdDesignTokens` (`ThemeExtension`), CSS tokens (`FacetdCssDesignTokens`), and `context.tokens`.

---

## 3. Architectural Invariants (`INV-01..INV-08`)

| ID | Rule | Enforced / Checked By |
| :--- | :--- | :--- |
| `INV-01` | `features/*_mfe` never imports another `features/*_mfe`; cross-MFE calls use `contracts/*` via `MicroContractBus` | `packages/facetd_lints/lib/src/lint_rules.dart` |
| `INV-02` | `packages/facetd_core`, `packages/facetd_runtime`, pure-Dart packages, and `contracts/*` never depend on `flutter` or `dart:ui` | `packages/facetd_lints/lib/src/lint_rules.dart` |
| `INV-03` | `MicroIntent`, `MicroResult`, `MicroNodeAddress`, `MicroResolution<R>`, and token families use `sealed` roots + `final` leaves; address leaves are `const` with `static const String nodeId` | `packages/facetd_lints/lib/src/lint_rules.dart` |
| `INV-04` | Feature MFEs (incl. `test/` and `*.sandbox.g.dart`) never use `Color(0x...)` or `Colors.*`; resolve via `context.tokens.resolve*(...)` | `packages/facetd_lints/lib/src/lint_rules.dart` |
| `INV-05` | Mounted MFE routes wrap widgets in `MicroBoundary` (`buildPage` + per-route child `MicroScope` disposed on pop while module scope survives) | `packages/facetd_lints/lib/src/lint_rules.dart`, `micro_boundary.dart` |
| `INV-06` | Contracts carry `@MicroContract(name, version:)`, `*ContractVersion`, and committed `contract.lock.json` (major = breaking, minor = additive); `@MicroFrontend(requires:)` checked by host | `packages/facetd_lints/lib/src/contract_surface.dart` |
| `INV-07` | `*.descriptor.g.dart` is scanner-literal importing only `facetd_core` and `*_contract` (`IdClash`, `DanglingAddress`); UI MFEs imported `deferred as` externally (`*.descriptor.g.dart` eager exception; headless MFEs eager) | `packages/facetd_lints/lib/src/graph_descriptor_surface.dart`, `workspace_scanner.dart`, `lint_rules.dart` |
| `INV-08` | Non-pure-Dart Flutter packages import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart` rather than legacy `flutter/material.dart` / `flutter/cupertino.dart` | `packages/facetd_lints/lib/src/lint_rules.dart` |

---

## 4. Codegen Dependency Order & Suffixes

Generated artifacts are `build_to: source` and committed (never hand-edited):
1. `packages/facetd_tokens_flutter` (`lib/tokens/default.tokens.g.dart`) and `packages/facetd_tokens_jaspr` (`lib/tokens/default.css_tokens.g.dart`) — regenerate **first** if token JSON/builder changes.
2. `features/*_mfe` (`*.mfe.g.dart`, `*.jaspr.g.dart`, `*.sandbox.g.dart`, `*.descriptor.g.dart`) — regenerate via `dart run melos run codegen`.
3. `apps/*` (`lib/app.host.g.dart`, `lib/app.jaspr_host.g.dart`) — regenerated via `dart run melos run codegen` after MFE descriptors update.
4. `contracts/*/contract.lock.json` — regenerate via `dart run packages/facetd_lints/bin/facetd_lint.dart --update-contract-locks` after deliberate `@MicroContract` semver bumps.

---

## 5. Verification Gates & Testing Gotchas

### Standard 4-Gate (Matches `.github/workflows/ci.yaml`)
```bash
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run lint:invariants
dart run melos run codegen:check
```

### Conditional Gates
- Web build (`.github/workflows/ci.yaml`): `cd apps/host_shell && flutter build web`
- Pixel goldens (macOS only, `.github/workflows/goldens.yaml`): `dart run melos run test:goldens` (or `test:goldens:update`)
- Pure-Dart single package test: `cd packages/<pkg> && dart test`
- Flutter single package test: `cd packages/<pkg> && flutter test`

### 5 Mandatory Testing Gotchas
1. Under `flutter test` fake-async, only the first deferred `loadLibrary()` per isolate completes without a real event-loop turn — host tests call `setUpAll(warmUpFederatedLibraries)`.
2. The host dashboard has a perpetual spinner, so `pumpAndSettle` never settles while it is the top route — pump fixed durations instead.
3. Awaiting a real isolate (`compute`) from fake-async code deadlocks inside `tester.runAsync` — inject an inline `IsolateManager` subclass or alternate `runAsync(delay)` with `pump()`.
4. `find.widgetWithText(ElevatedButton, ...)` does not match `ElevatedButton.icon` (private subclass) — use `find.text(...)`.
5. Golden tests are tagged `@Tags(['golden'])` under `test/goldens/`, call `setUpAll(loadGoldenFonts)`, and are excluded from `test:changed`.

---

## 6. Codebase Notes

Live code includes:
- M17 typed navigation graph (`FacetdGraphDescriptor`, `MicroNodeSpec`, `match`, `locate`, `pathFor`, `validate`, `MicroApp`, `FacetdLoader`).
- M18–M21 (`ShellNodeSpec` + `ShellNavigator`, `locate(via:)`, `FacetdLoader.prefetchNear(k)`, `CapabilityGrants.denied` deny-override + `reevaluateGrants()`, `CompositeMicroScope` / `DagScopePool` / `DagScopeLease`, sealed `ParamType` + `RegexParam`, `toMermaid` + `FacetdBundlesPanel`).
- M27 pure-Dart extraction (`facetd_runtime`), W3C token IR (`facetd_tokens_*`), declarative UI AST (`facetd_ui`, `facetd_ui_flutter`, `facetd_ui_jaspr`), and Jaspr SSR runtime/codegen (`facetd_jaspr`, `facetd_jaspr_codegen`).
