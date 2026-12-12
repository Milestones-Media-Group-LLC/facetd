# SME Roles, Model Tiers & Package Ownership

Roles describe domain expertise; one agent may cover multiple roles when authorized, while parallel multi-agent tasks assign disjoint file ownership to avoid merge conflicts. Consult [the knowledge graph](../graph/knowledge_graph.yaml) and [the contract registry](../contracts/registry.yaml) before editing shared boundaries.

| Role | Tier | Primary Scope & Owned Paths | Verification Focus |
| --- | --- | --- | --- |
| **Lead / Feature Architect** | Heavy Reasoning (Pro / Opus) | Design specs (`.context/docs/designs/`), contract arbitration, DAG slicing, PR & milestone sign-off | Cross-package review, Standard Gate |
| **Core & Graph Engine SME** | Tier 1 (Pro / Sonnet) | `packages/mfe_annotations/**`, `packages/mfe_core/**` (bus, scopes, `MicroBoundary`, graph specs, matcher, `validate()`, `locate()`, ACLs, telemetry) | `packages/mfe_annotations/test/**`, `packages/mfe_core/test/**` |
| **Router & Shell State SME** | Tier 1 (Pro / Sonnet) | `packages/mfe_core/lib/src/micro_router.dart`, `micro_page.dart`, `micro_restoration.dart`, nested shell & URL reconciliation | `packages/mfe_core/test/micro_router_test.dart`, `micro_app_test.dart` |
| **Codegen & Builders SME** | Tier 1 (Pro / Sonnet) | `packages/mfe_codegen/**` (module, descriptor, host, sandbox readers/emitters/generators) | `packages/mfe_codegen/test/**` + `codegen:check` |
| **Design Tokens SME** | Tier 2 (Fast / Flash) | `packages/mfe_tokens_{core,flutter,jaspr}/**` (`default.tokens.json`, `W3cDesignTokenBuilder`, `W3cCssTokenBuilder`, `MfeDesignTokens`, `testing.dart`) | `packages/mfe_tokens_{core,flutter,jaspr}/test/**`, golden token suites |
| **Concurrency & Loader SME** | Tier 1 (Pro / Sonnet) | `packages/mfe_concurrency/**`, `packages/mfe_core/lib/src/mfe_loader.dart` | `mfe_concurrency_test.dart`, `mfe_loader_test.dart` |
| **Lints & Invariants SME** | Tier 2 (Fast / Haiku / Flash) | `packages/mfe_lints/**` (`INV-01..INV-07` AST rules, `ContractSurface`, `GraphDescriptorSurface`, `mfe_lint` CLI) | `packages/mfe_lints/test/**` + `lint:invariants` |
| **Feature & Host App SME** | Tier 1 / Tier 2 | `contracts/*_contract/**`, `features/*_mfe/**`, `apps/host_shell/**` | Contract lock checks, module/host widget & integration tests |
| **QA & Golden Verification SME** | Tier 1 / Tier 2 | End-to-end integration tests, fake-async harnesses, accessibility tests, macOS pixel goldens | `test:changed`, `test:goldens`, `flutter build web` |

## Delegation & Isolation Guardrails

- Delegate or spawn subagents only when explicitly requested or authorized by active user/environment instructions.
- Assign disjoint package ownership and explicit acceptance criteria + verification commands using [the handoff template](handoff-template.md).
- Workers stop and escalate to the Lead Architect on any contract conflict or plan deviation rather than silently altering shared contracts (`INV-06`, `INV-07`).
- Never hand-edit `*.g.dart` outputs; regenerate via `dart run melos run codegen`.
