# M27 Unified UI & Design Token Codegen (Flutter Material 3 + Jaspr HTML/CSS Parity)

**Status:** Implemented on `feat/m27.3-mfe-jaspr` (vertical proof on Launchpad)  
**Track:** `M22.2` (`#97`), `M22.4` (`#99`), `M27.2` (`#123`), `M27.3` (`#124`), [Reference Application Suite](reference-application-suite.md)

## 1. Purpose

Eliminate per-renderer UI and styling duplication so microfrontends are authored **once** in pure Dart and compiled via code generation into both:

1. **Flutter Material 3 hosts/modules** (`mfe_ui_flutter` + `mfe_core` + `mfe_tokens_flutter`)
2. **Jaspr SSR/HTML/CSS hosts/modules** (`mfe_ui_jaspr` + `mfe_jaspr` + `mfe_tokens_jaspr`)

with identical graph descriptors, capability policies, intent/event bus flows, semantic design tokens, and MFE isolation invariants (`INV-01..INV-07`).

## 2. Architecture Layers

| Layer / Package | Purpose | Flutter Dependency |
| :--- | :--- | :--- |
| `packages/mfe_tokens_core` | Pure-Dart W3C DTCG `.tokens.json` IR and semantic roles (`MfeSurfaceRole`, `MfeSpacingRole`, `MfeRadiusRole`, `MfeTypographyRole`, `MfeElevationRole`, `MfeMotionRole`) | None (`INV-02`) |
| `packages/mfe_tokens_flutter` | Material 3 `ThemeExtension<MfeDesignTokens>` and `FlutterTokenEmitter` generated from shared DTCG tokens & IR | Flutter (`ThemeExtension`) |
| `packages/mfe_tokens_jaspr` | Pure-Dart `CssTokenEmitter`, `MfeCssDesignTokens`, `--mfe-*` CSS custom properties, and Jaspr theme helpers | None (`INV-02`) |
| `packages/mfe_ui` | Pure-Dart declarative `MfeNode` AST (`MfeScaffold`, `MfeCenteredContainer`, `MfeColumn`, `MfeRow`, `MfeCard`, `MfeText`, `MfeTextField`, `MfeButton`, `MfeListTile`, `MfeBadge`, `MfeDivider`, `MfeSpacer`, `MfeCustomSlot`), `MfeViewController<TState>`, `MfeViewContext`, `MfeNavigator` | None (`INV-02`) |
| `packages/mfe_ui_flutter` | Material 3 Flutter renderer (`renderMfeNodeToFlutter`, `MfeFlutterViewHost`, token mapping) | Flutter |
| `packages/mfe_ui_jaspr` | Jaspr DOM/CSS renderer (`renderMfeNodeToJaspr`, `MfeJasprViewHost`, `MfeJasprThemeProvider`, `mfeUiStylesheet()`, inline SVG `MfeIcon`s) | None (`INV-02`) |
| `packages/mfe_codegen` & `packages/mfe_jaspr_codegen` | Shared `MfeModuleReader`, `@MicroRoute.requiredCaps` descriptor emission (`M22.2`), `@MicroFrontendTarget(FeatureClass)`, `MfeFlutterViewHost`/`MfeJasprViewHost` generation for `MfeViewController` routes, `grantController`/`revocationStrategy` forwarding | None (`INV-02`) |

## 3. Single-Source Pattern (`@MicroFrontendTarget`)

A logical MFE author writes one pure-Dart `*_feature` package:

1. Declare `@MicroFrontend(id: ..., requires: ...)` on the pure-Dart feature class.
2. Put bus registration in `static void onRegister(MicroContractBus bus, MicroScope scope)`.
3. Return `MfeViewController<TState>` from `@MicroRoute(...)` methods taking `MfeViewContext` (plus `@PathParam` / `@QueryParam` arguments).
4. Expose target packages:
   - `features/<name>_flutter_mfe`: `@MicroFrontendTarget(FeatureClass)` + `dev_dependencies: mfe_codegen` → generates `.mfe.g.dart`, `.descriptor.g.dart`, `.sandbox.g.dart`.
   - `features/<name>_jaspr_mfe`: `@MicroFrontendTarget(FeatureClass)` + `dev_dependencies: mfe_jaspr_codegen` → generates `.jaspr.g.dart`, `.descriptor.g.dart` with zero Flutter imports (`INV-02`).

> Do **not** declare both `mfe_codegen` and `mfe_jaspr_codegen` as `dev_dependencies` of the same package, because both register a `.descriptor.g.dart` builder.

## 4. Visual Parity & Escape Hatches

- `mfe_tokens_jaspr` compiles `default.tokens.json` using `mfe_tokens_core` IR into W3C DTCG `--mfe-*` CSS custom properties (`:root`, `[data-mfe-theme="dark"]`, `@media (prefers-color-scheme: dark)`), while `mfe_tokens_flutter` compiles the exact same IR into `ThemeExtension<MfeDesignTokens>`.
- `mfeUiStylesheet()` binds every `MfeNode` CSS rule (`.mfe-scaffold`, `.mfe-app-bar`, `.mfe-card`, `.mfe-field-*`, `.mfe-btn-*`, `.mfe-list-tile`, `.mfe-badge`, `.mfe-type-*`, `.mfe-elevation-*`) solely to `--mfe-*` variables matching Flutter's `ThemeExtension` measurements.
- For custom native widgets or hybrid islands that fall outside standard primitives, place an `MfeCustomSlot(slotId: ..., props: ..., fallback: ...)` node in the shared tree and bind renderer-specific overrides via `MfeFlutterViewHost.customSlots` or `MfeJasprViewHost.customSlots`.

## 5. Launchpad Vertical Proof

`packages/launchpad_tasks_feature` drives both:

- `features/launchpad_tasks_flutter_mfe` + `apps/launchpad_flutter` (`@MicroHost` → `app.host.g.dart`)
- `features/launchpad_tasks_jaspr_mfe` + `apps/launchpad_jaspr` (`@MicroHost` → `app.jaspr_host.g.dart`, SSR `Document`)

Both hosts pass identical behavioral, deferred chunk-loading, child-scope remount preservation, two-session isolation, and contract/descriptor parity suites without duplicating application state or screen layout code.
