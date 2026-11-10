# Architectural invariants INV-01..INV-06 (operational statement)

Normative origin: [`/AGENTS.md`](../../AGENTS.md) §Invariants (the historical spec).
This file is the maintained, operational form — the one agents enforce on every
change and the one `mfe_lint` implements. If the two ever disagree, surface the
conflict; do not silently edit either.

- **INV-01** `features/*_mfe` never imports another `features/*_mfe`; cross-MFE communication goes through `contracts/*` over `MicroContractBus`.
- **INV-02** `mfe_annotations` and `contracts/*` must not depend on `flutter` or `dart:ui`.
- **INV-03** Intents, results, `MicroResolution<R>`, and generated semantic tokens are `sealed` hierarchies so switches are exhaustive; contract leaf classes are `final`.
- **INV-04** Feature MFEs (including their tests and generated sandboxes) never use `Color(0x...)` / `Colors.*`; resolve visuals via `context.tokens.resolve*(...)`.
- **INV-05** Every mounted MFE route is wrapped in `MicroBoundary` (generated `handleRoute` / `onGenerateRoute`), and its child `MicroScope` is disposed on route pop while the module scope survives.
- **INV-06** Each `contracts/*` library carries `@MicroContract(name, version:)` (mirrored by a `*ContractVersion` const) and a committed `contract.lock.json`. Breaking surface changes (removed/renamed leaf, changed or new required constructor param, new sealed case, removed/changed route constant) need a major bump; additive ones need a minor bump (warning). MFEs declare `@MicroFrontend(requires: {'checkout': '^1.0.0'})`; `MicroFederationRegistry(providedContracts:)` refuses to load an MFE whose `MfeManifest.requires` / `loadedRequires` (the generated `contractRequirements`) are unsatisfied and shows an incompatibility page instead.
