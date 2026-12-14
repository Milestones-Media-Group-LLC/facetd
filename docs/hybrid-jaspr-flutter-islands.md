# Hybrid Jaspr SSR Shell + Deferred Flutter Web MFE Islands

This guide explains how **Facetd** composes a fast-TTFB, SEO-indexable **Jaspr SSR** storefront shell with a capability-gated, on-demand **Flutter Web MFE island**, communicating strictly over pure-Dart `contracts/*_contract` packages and `MicroContractBus`.

## Architecture Overview

```mermaid
flowchart LR
    Browser["Browser (Initial Request: / or /catalog)"] -->|"Fast-TTFB SSR HTML + DTCG CSS (~26 KiB raw / ~4.6 KiB gzip)"| Shell["apps/hybrid_storefront_jaspr (Pure-Dart Jaspr SSR)"]
    Shell -->|"Deferred Jaspr MFE (INV-07)"| CatMFE["features/storefront_catalog_jaspr_mfe"]
    Shell -->|"CapabilityGrants ACL Gate (checkout.access)"| Gate{"checkout.access granted?"}
    Gate -- "No" --> Denied["Synchronous Access Denied (0 Flutter bytes fetched)"]
    Gate -- "Yes (User activates /checkout/:cartId)" --> Bridge["packages/hybrid_island_bridge (Versioned Wire Protocol v1)"]
    Bridge <-->|"Origin-validated postMessage (MicroIntent / MicroEvent / ACL snapshot)"| Island["apps/hybrid_checkout_island (Flutter Web Island)"]
    Island -->|"Deferred Flutter MFE chunk (main.dart.js_1.part.js)"| CheckoutMFE["features/checkout_mfe"]
```

### Workspace Components

| Package / App | Role | Flutter Dependency |
| :--- | :--- | :--- |
| `packages/hybrid_island_bridge` | Pure-Dart versioned wire protocol (`channel: "facetd.hybrid.island"`, `version: 1`), `HybridIslandTransport`, `HybridShellBridge`, and `HybridIslandClientBridge` | None (`INV-02`) |
| `features/storefront_catalog_jaspr_mfe` | Pure-Dart Jaspr MFE implementing `contracts/catalog_contract` (`/catalog`, `/catalog/product/:productId`) | None (`INV-02`) |
| `apps/hybrid_storefront_jaspr` | Jaspr SSR storefront shell (`@MicroHost`), W3C DTCG `--facetd-*` CSS tokens, `RuntimeCapabilityGrantController`, minimal `< 4 KiB` `island_loader.js`, and SSR HTTP server | None (`INV-02`) |
| `apps/hybrid_checkout_island` | Deferred Flutter Web MFE island (`@MicroHost`) mounting `features/checkout_mfe` (`deferred as checkout_mfe`) behind an `island_gate` (`requiredCaps: {'checkout.access'}`) | Flutter Web (`INV-08`) |

## Key Invariants & Security Boundaries

1. **Zero Eager Flutter Engine on Initial Routes:**
   - Initial SSR HTML for `/` and `/catalog` contains `<title>`, `<meta name="description">`, indexable product markup, W3C DTCG `--facetd-*` CSS custom properties, and only the tiny `/island_loader.js` script (~3.6 KiB raw / ~1.3 KiB gzip).
   - `flutter_bootstrap.js`, `main.dart.js`, and `canvaskit` are **never** referenced on storefront or catalog routes.
2. **Host-Authoritative `CapabilityGrants` ACLs:**
   - The Jaspr shell owns `RuntimeCapabilityGrantController`.
   - `/checkout/:cartId` is guarded by `requiredCaps: {'checkout.access'}` on both the Jaspr shell route (`checkout_island`) and the Flutter island route (`island_gate`).
   - When `checkout.access` is granted, the shell pushes an `acl.snapshot` envelope across the bridge; when revoked (`grantController.deny('checkout.access')`), the revocation propagates immediately and blocks both route access and `CheckoutIntent` dispatch.
   - The shell explicitly rejects any untrusted `acl.snapshot` sent from the island.
3. **Strict Contract Isolation (`INV-01`, `INV-02`, `INV-07`):**
   - No Dart object identity, `MicroScope` DI instance, or secret crosses the JS runtime boundary.
   - All cross-boundary traffic is explicitly validated and serialized as typed `contracts/checkout_contract` and `contracts/catalog_contract` messages (`StartCheckoutIntent`, `OneClickBuyIntent`, `CartModifiedResult`, `PaymentAuthorized`, `CartUpdatedEvent`).
   - On browsers, `island_loader.js` and `_WebPostMessageTransport` enforce `event.origin === window.location.origin` and mount the island inside a sandboxed `<iframe>`.

## Running Locally

### 1. Build the Deferred Flutter Web Checkout Island

```bash
cd apps/hybrid_checkout_island
flutter build web --base-href /island/
```

### 2. Render Static SSR Artifacts & Verify Byte Budgets

```bash
dart run apps/hybrid_storefront_jaspr/bin/render_ssr.dart
dart run melos run budget:check:hybrid
```

### 3. Run the Live Hybrid SSR Server

```bash
dart run apps/hybrid_storefront_jaspr/bin/server.dart --port 8090
```

Then open:
- `http://127.0.0.1:8090/` — Fast-TTFB Jaspr SSR storefront (0 Flutter bytes loaded)
- `http://127.0.0.1:8090/catalog` — Jaspr Catalog MFE (0 Flutter bytes loaded)
- `http://127.0.0.1:8090/checkout/cart_hybrid_1?deny=checkout` — ACL denied synchronously (0 Flutter bytes loaded)
- `http://127.0.0.1:8090/checkout/cart_hybrid_1` — Authorized route mounting the deferred Flutter Web Checkout MFE island on demand

## Verification & CI Gates

CI (`.github/workflows/ci.yaml`) enforces:
- **Pure-Dart isolation (`tool/test_jaspr.sh`):** Analyzes and tests `packages/hybrid_island_bridge`, `features/storefront_catalog_jaspr_mfe`, and `apps/hybrid_storefront_jaspr` in a Flutter-free workspace.
- **SSR & Island Integration Tests (`melos run test:changed`):** Verifies SSR HTML output, SEO tags, non-eager loading, deferred Jaspr/Flutter MFE loading, typed wire bridge round-trips (`StartCheckoutIntent` → `CartModifiedResult`, `PaymentAuthorized`), ACL revocation propagation, and two-session isolation.
- **Hybrid Byte Budgets (`melos run budget:check:hybrid`):** Runs `tool/check_byte_budgets.dart --hybrid` against the `hybrid:` section of `tool/byte_budgets.yaml` for initial SSR HTML/JS budgets alongside Flutter Web island `main.dart.js` and deferred `main.dart.js_*.part.js` chunk budgets.
