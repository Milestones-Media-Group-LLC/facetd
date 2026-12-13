# SME Roles, Model Tiers & Package Ownership

Roles describe domain expertise; one agent may cover multiple roles when authorized, while parallel multi-agent tasks assign disjoint file ownership to avoid merge conflicts. Consult [the knowledge graph](../graph/knowledge_graph.yaml) and [the contract registry](../contracts/registry.yaml) before editing shared boundaries.

| Role | Tier | Primary Scope & Owned Paths | Verification Focus |
| --- | --- | --- | --- |
| **Lead / Feature Architect** | Heavy Reasoning (Pro / Opus) | Design specs (`.context/docs/designs/`), contract arbitration, DAG slicing, PR & milestone sign-off | Cross-package review, Standard Gate |
| **Core & Graph Engine SME** | Tier 1 (Pro / Sonnet) | `packages/facetd_core/**`, `packages/facetd_runtime/**`, `packages/facetd_flutter/**` (bus, scopes, `MicroBoundary`, graph specs, matcher, `validate()`, `locate()`, ACLs, telemetry) | `packages/facetd_core/test/**`, `packages/facetd_runtime/test/**`, `packages/facetd_flutter/test/**` |
| **Router & Shell State SME** | Tier 1 (Pro / Sonnet) | `packages/facetd_flutter/lib/src/micro_router.dart`, `micro_page.dart`, `micro_restoration.dart`, nested shell & URL reconciliation | `packages/facetd_flutter/test/micro_router_test.dart`, `micro_app_test.dart` |
| **Codegen & Builders SME** | Tier 1 (Pro / Sonnet) | `packages/facetd_codegen/**`, `packages/facetd_jaspr_codegen/**` (module, descriptor, host, sandbox readers/emitters/generators) | `packages/facetd_codegen/test/**`, `packages/facetd_jaspr_codegen/test/**` + `codegen:check` |
| **Design Tokens SME** | Tier 2 (Fast / Flash) | `packages/facetd_tokens_{core,flutter,jaspr}/**` (`default.tokens.json`, `W3cDesignTokenBuilder`, `W3cCssTokenBuilder`, `FacetdDesignTokens`, `testing.dart`) | `packages/facetd_tokens_{core,flutter,jaspr}/test/**`, golden token suites |
| **Concurrency & Loader SME** | Tier 1 (Pro / Sonnet) | `packages/facetd_concurrency/**`, `packages/facetd_flutter/lib/src/facetd_loader.dart` | `facetd_concurrency_test.dart`, `facetd_loader_test.dart` |
| **Lints & Invariants SME** | Tier 2 (Fast / Haiku / Flash) | `packages/facetd_lints/**` (`INV-01..INV-08` AST rules, `ContractSurface`, `GraphDescriptorSurface`, `facetd_lint` CLI) | `packages/facetd_lints/test/**` + `lint:invariants` |
| **Feature & Host App SME** | Tier 1 / Tier 2 | `contracts/*_contract/**`, `features/*_mfe/**`, `apps/host_shell/**` | Contract lock checks, module/host widget & integration tests |
| **QA & Golden Verification SME** | Tier 1 / Tier 2 | End-to-end integration tests, fake-async harnesses, accessibility tests, macOS pixel goldens | `test:changed`, `test:goldens`, `flutter build web` |

## Delegation & Isolation Guardrails

- Delegate or spawn subagents only when explicitly requested or authorized by active user/environment instructions.
- Assign disjoint package ownership and explicit acceptance criteria + verification commands using [the handoff template](handoff-template.md).
- Workers stop and escalate to the Lead Architect on any contract conflict or plan deviation rather than silently altering shared contracts (`INV-06`, `INV-07`).
- Never hand-edit `*.g.dart` outputs; regenerate via `dart run melos run codegen`.
