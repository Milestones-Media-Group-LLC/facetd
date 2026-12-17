# Design Documents Sitemap

Registry of architecture specifications, concept briefs, and milestone plans for Facetd.

## Stage 1 -> Stage 2 Convention (EGM)

For large features, breaking `INV-06` contract evolutions, or unsliced epics (`Tier L`):
1. **Stage 1 (Design PR):** Author or brainstorm a specification under `docs/designs/<slug>.md` or `.context/docs/designs/<slug>.md` (e.g., via `/egm:egm-brainstorm` -> `/egm:egm-draft` -> `/egm:egm-review`) and register it in this sitemap before writing production code.
2. **Stage 2 (Implementation PRs):** Slice the approved design into `type:task` GitHub issues (`Mxx.y`) and execute each slice via `mfe-task-loop` (`.agents/plugins/flutter-mfe-egm/`).

---

## Registered Specifications & Historical Plans

| Design / Plan | Scope | Author / Context | Status |
| :--- | :--- | :--- | :--- |
| [Reference Application Suite](reference-application-suite.md) | Launchpad starter, FieldDesk renderer parity, Studio hybrid island; preserve legacy regression coverage | Dual-renderer adopter track (#105, #124, #120, #125) | Stage 1 proposal |
| [M27 Unified UI & Token Codegen](m27-unified-ui-codegen.md) | Pure-Dart DTCG token IR, `facetd_ui` declarative AST/controller, `@MicroFrontendTarget` dual Flutter/Jaspr generation | M22/M27 (`#97`, `#99`, `#123`, `#124`) | Implemented (Launchpad proof) |
| [M18 Navigation Graph Extensions](../../.context/docs/designs/m18-navigation-graph-extensions.md) ([brief](../../.context/docs/designs/m18-navigation-graph-extensions.brief.md)) | Nested shells, `locate(via:)`, `prefetchNear`, deny-override ACLs, `RegexParam`, Mermaid | M18 extensions (`#47`) | Completed (`0.1.0`) |
| [Product Viability & Roadmap (`M22`–`M27`)](product-roadmap-m22-m27.md) | `v0.2.0` → `v1.1.0` UX, DX, AX, Platform & Jaspr SSR federation milestones (`#95`–`#125`) | Product Team Swarm (`M22`–`M27`) | Planned (`M22` Ready) |
| M19 Post-0.1.0 Hardening (`#88`, PR `#93`) | `MfeManifest` removal, `FacetdChunkInstaller`, CI web byte budgets, `maxStates` guard | M19 (`#88`, `#89`–`#92`) | Completed (`087a21ea`) |
| M20 Graph Engine, Runtime Dispatch & Showcase Completion | Parent-linked DAG matcher, `MatchedFrame`, direct `NodeKey` dispatch, reactive ACLs, persistent `ShellNavigator`, cancellable loader, live panels | M20 (PR `#94`, `71c17a5`) | Completed (PR `#94`) |
| [M21 DAG-Scoped Dependency Injection](m21-dag-scoped-di.md) | `CompositeMicroScope`, ref-counted `DagScopePool`/`DagScopeLease`, `mountScopes`/`shellScopes`, scoped `onRegister(bus, scope)` | M21 (`facetd_flutter`, `facetd_codegen`, `catalog_mfe`, PR `#94`) | Completed (PR `#94`) |
| [M8–M12 Federation & Runtime Hardening](../../.context/docs/plans/m8-m12-mfe-development-phases.plan.md) | `mfe_core`, `mfe_tokens_flutter`, `mfe_codegen`, `mfe_lints`, `catalog_mfe`, `receipt_mfe`, `host_shell` | M8–M12 phases | Completed |
| [M13–M16 CI, Versioning, Router & Observability](../../.context/docs/plans/m13-m16-mfe-development-phases.plan.md) | CI drift gates, `INV-06` locks, Router API, restoration, telemetry, fault reporter, goldens & a11y | M13–M16 phases (Epics #5–#8) | Completed |
| [M17–M18 Typed Navigation Graph](../../.context/docs/plans/m17-m18-navigation-graph.plan.md) | `MicroNodeSpec`, `match`/`locate`/`validate`, `@MicroHost`, `MfeLoader`, M18 extensions | M17–M18 phases (Epics #46, #47) | Completed |
| [M17 Navigation Graph Review (R1)](../../.context/docs/reviews/m17-micronode-navigation-graph.review.md) | Architecture review & amendments for M17 | M17 design review | Archived |
| [M17 Navigation Graph Review (R2)](../../.context/docs/reviews/m17-micronode-navigation-graph.review2.md) | Second-pass review & package split adjustments | M17 design review | Archived |
| [M17 Navigation Graph Review (R3)](../../.context/docs/reviews/m17-micronode-navigation-graph.review3.md) | Third-pass review (`GroupNodeSpec` & graph invariants) | M17 design review | Archived |
