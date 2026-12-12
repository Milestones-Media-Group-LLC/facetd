# `flutter_mfe` Workspace Ground-Truth Map (Baseline: `0.1.0` / `origin/integration`)

Use this reference to load only the layer, packages, contracts, invariants, and commands needed for the current task.

---

## 1. 12-Package DAG & Source Layout

| Package | Layer | Entry & Key Source Files | Tests |
| :--- | :--- | :--- | :--- |
| `packages/mfe_annotations` | `pure-dart-foundation` | `lib/mfe_annotations.dart`, `lib/src/{annotations,contracts,graph,graph_engine,host,mermaid}.dart` | `test/{graph_test,mermaid_test,resolution_test}.dart` |
| `contracts/checkout_contract` | `domain-contract` | `lib/checkout_contract.dart`, `contract.lock.json` (`checkout@1.1.0`) | `test/checkout_contract_test.dart` |
| `contracts/catalog_contract` | `domain-contract` | `lib/catalog_contract.dart`, `contract.lock.json` (`catalog@1.1.0`) | `test/catalog_contract_test.dart` |
| `packages/mfe_core` | `flutter-runtime` | `lib/mfe_core.dart`, `lib/src/{micro_contract_bus,micro_scope,micro_app,micro_boundary,micro_fault_reporter,micro_federation_registry,mfe_loader,micro_graph_adapter,micro_page,micro_restoration,micro_router,micro_telemetry,shell_navigator,mfe_bundles_panel}.dart` | `test/{mfe_core_test,mfe_loader_test,micro_app_test,micro_graph_adapter_test,micro_router_test,micro_telemetry_test}.dart` |
| `packages/mfe_concurrency` | `flutter-concurrency` | `lib/mfe_concurrency.dart`, `lib/src/{data_envelope,isolate_manager,headless_micro_module}.dart` | `test/mfe_concurrency_test.dart` |
| `packages/mfe_tokens_core` | `pure-dart-foundation` | `lib/mfe_tokens_core.dart`, `lib/src/{dtcg_ir,semantic_roles}.dart` | `test/mfe_tokens_core_test.dart` |
| `packages/mfe_tokens_flutter` | `design-system` | `build.yaml`, `lib/src/{builder,flutter_token_emitter}.dart`, `lib/testing.dart`, `lib/tokens/default.tokens.{json,g.dart}` | `test/mfe_tokens_flutter_test.dart`, `test/goldens/tokens_golden_test.dart` |
| `packages/mfe_tokens_jaspr` | `pure-dart-foundation` | `build.yaml`, `lib/src/{builder,css_token_emitter,jaspr_theme}.dart`, `lib/tokens/default.{tokens.json,css_tokens.g.dart}` | `test/mfe_tokens_jaspr_test.dart` |
| `packages/mfe_codegen` | `build-codegen` | `build.yaml`, `lib/mfe_codegen.dart`, `lib/src/{mfe_descriptor_emitter,mfe_descriptor_generator,mfe_federation_emitter,mfe_host_emitter,mfe_host_generator,mfe_module_generator,mfe_module_reader,mfe_sandbox_generator}.dart` | `test/{mfe_codegen_test,mfe_descriptor_test,mfe_host_test}.dart` |
| `packages/mfe_lints` | `static-analysis-cli` | `bin/mfe_lint.dart`, `lib/mfe_lints.dart`, `lib/src/{contract_surface,graph_descriptor_surface,lint_rules,workspace_scanner}.dart` | `test/{contract_surface_test,graph_descriptor_surface_test,mfe_lints_test}.dart` |
| `features/checkout_mfe` | `ui-feature-mfe` | `lib/checkout_module.dart`, `lib/checkout_module.{descriptor,mfe,sandbox}.g.dart` | `test/{checkout_module_test,accessibility_test}.dart`, `test/goldens/checkout_golden_test.dart` |
| `features/catalog_mfe` | `ui-feature-mfe` | `lib/catalog_module.dart`, `lib/catalog_module.{descriptor,mfe,sandbox}.g.dart` | `test/{catalog_module_test,accessibility_test}.dart`, `test/goldens/catalog_golden_test.dart` |
| `features/receipt_mfe` | `headless-feature-mfe` | `lib/receipt_module.dart` (extends `HeadlessMicroModule`, no descriptor) | `test/receipt_module_test.dart` |
| `apps/host_shell` | `host-application` | `lib/app.dart` (`@MicroHost ShowcaseApp`), `lib/app.host.g.dart`, `lib/main.dart` | `test/{host_shell_test,federation_integration_test,accessibility_test}.dart` |

Adding any new package requires appending it to root `pubspec.yaml` `workspace:` and setting `resolution: workspace` in the package `pubspec.yaml`.

---

## 2. Live Contract & Token Baseline

- **`checkout_contract` (`1.1.0`):** `CheckoutRoutes`, `CheckoutIntent` (`StartCheckoutIntent`, `OneClickBuyIntent`), `CheckoutResult` (`CartModifiedResult`), `PaymentAuthorized`, `CheckoutAddress` (`CheckoutCartAddress` with `nodeId = 'checkout.cart'`).
- **`catalog_contract` (`1.1.0`):** `CatalogRoutes`, `CatalogIntent` (`BrowseCatalogIntent`, `InspectProductIntent`), `CatalogResult` (`CatalogBrowsedResult`, `ProductSelectedResult`), `CartUpdatedEvent`, `ReceiptGeneratedEvent` (`receiptEnvelope` typed `Object` to preserve `INV-02`), `CatalogAddress` (`CatalogPageAddress` `'catalog.page'`, `CatalogProductAddress` `'catalog.product'`).
- **`mfe_tokens_core` / `mfe_tokens_flutter` / `mfe_tokens_jaspr`:** Six sealed families (`SurfaceToken`, `SpacingToken`, `RadiusToken`, `TypographyToken`, `ElevationToken`, `MotionToken`), `MfeDesignTokens` (`ThemeExtension`), CSS tokens (`MfeCssDesignTokens`), and `context.tokens`.

---

## 3. Architectural Invariants (`INV-01..INV-07`)

| ID | Rule | Enforced / Checked By |
| :--- | :--- | :--- |
| `INV-01` | `features/*_mfe` never imports another `features/*_mfe`; cross-MFE calls use `contracts/*` via `MicroContractBus` | `packages/mfe_lints/lib/src/lint_rules.dart` |
| `INV-02` | `packages/mfe_annotations` and `contracts/*` never depend on `flutter` or `dart:ui` | `packages/mfe_lints/lib/src/lint_rules.dart` |
| `INV-03` | `MicroIntent`, `MicroResult`, `MicroNodeAddress`, `MicroResolution<R>`, and token families use `sealed` roots + `final` leaves; address leaves are `const` with `static const String nodeId` | `packages/mfe_lints/lib/src/lint_rules.dart` |
| `INV-04` | Feature MFEs (incl. `test/` and `*.sandbox.g.dart`) never use `Color(0x...)` or `Colors.*`; resolve via `context.tokens.resolve*(...)` | `packages/mfe_lints/lib/src/lint_rules.dart` |
| `INV-05` | Mounted MFE routes wrap widgets in `MicroBoundary` (`buildPage` + per-route child `MicroScope` disposed on pop while module scope survives) | `packages/mfe_lints/lib/src/lint_rules.dart`, `micro_boundary.dart` |
| `INV-06` | Contracts carry `@MicroContract(name, version:)`, `*ContractVersion`, and committed `contract.lock.json` (major = breaking, minor = additive); `@MicroFrontend(requires:)` checked by host | `packages/mfe_lints/lib/src/contract_surface.dart` |
| `INV-07` | `*.descriptor.g.dart` is scanner-literal importing only `mfe_annotations` and `*_contract` (`IdClash`, `DanglingAddress`); UI MFEs imported `deferred as` externally (`*.descriptor.g.dart` eager exception; headless MFEs eager) | `packages/mfe_lints/lib/src/graph_descriptor_surface.dart`, `workspace_scanner.dart`, `lint_rules.dart` |

---

## 4. Codegen Dependency Order & Suffixes

Generated artifacts are `build_to: source` and committed (never hand-edited):
1. `packages/mfe_tokens_flutter` (`lib/tokens/default.tokens.g.dart`) and `packages/mfe_tokens_jaspr` (`lib/tokens/default.css_tokens.g.dart`) — regenerate **first** if token JSON/builder changes.
2. `features/*_mfe` (`*.mfe.g.dart`, `*.sandbox.g.dart`, `*.descriptor.g.dart`) — regenerate via `dart run melos run codegen`.
3. `apps/host_shell` (`lib/app.host.g.dart`) — regenerated via `dart run melos run codegen` after MFE descriptors update.
4. `contracts/*/contract.lock.json` — regenerate via `dart run packages/mfe_lints/bin/mfe_lint.dart --update-contract-locks` after deliberate `@MicroContract` semver bumps.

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

## 6. Current `0.1.0` Codebase Baseline & Known Doc Drift

Live code on `origin/integration` (`4fb160d`) already includes:
- M17 typed navigation graph (`MfeGraphDescriptor`, `MicroNodeSpec`, `match`, `locate`, `pathFor`, `validate`, `MicroApp`, `MfeLoader`).
- M18.1–M18.6 (`ShellNodeSpec` + `ShellNavigator`, `locate(via:)`, `MfeLoader.prefetchNear(k)`, `CapabilityGrants.denied` deny-override + `reevaluateGrants()`, sealed `ParamType` + `RegexParam`, `toMermaid` + `MfeBundlesPanel`).
- Removal of `MicroAppModule.handleRoute` and `onGenerateRoute` in favor of `buildPage` and `@MicroHost` composition.
- Remaining cleanup noted in `CHANGELOG.md`: `MfeManifest` removal once all call sites migrate to composition (M18.7), plus open M13 items (#12, #32) and M18 backlog notes (`.context/kanban/board.yaml`).
- Known pre-existing doc drift for `mfe-context-loop` to audit/sync: `.context/kanban/board.yaml` still lists M18 as unsliced backlog despite M18.1–M18.6 in `CHANGELOG.md`/source, and `AGENTS.md`/`CLAUDE.md` contain legacy `handleRoute`/`onGenerateRoute` references.
