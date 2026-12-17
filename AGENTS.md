# AGENTS.md — `facetd` (formerly `flutter_mfe`) Universal Agent Entrypoint

> [!CONTEXT-HINT]
> This repository follows the **Clean Domain-Driven `.context/` Architecture** (shared across Milestones Media Group repositories).
> Canonical guidance lives in [`.context/`](.context/README.md) · Master index: [`.context/index.md`](.context/index.md) · Knowledge graph: [`.context/graph/knowledge_graph.yaml`](.context/graph/knowledge_graph.yaml) · Contract registry: [`.context/contracts/registry.yaml`](.context/contracts/registry.yaml) · Milestone board: [`.context/kanban/board.yaml`](.context/kanban/board.yaml)

Keep shared instructions, architecture specs, and milestone evidence inside `.context/`. Do not duplicate rules in root shims.

## Core Architectural Invariants (Summary — Canonical Spec: [`.context/standards/invariants.md`](.context/standards/invariants.md))

- **INV-01 (MFE Isolation):** `features/*_mfe` never imports another `features/*_mfe`; cross-MFE communication goes strictly through `contracts/*_contract` over `MicroContractBus`.
- **INV-02 (Pure Dart Contracts):** `packages/facetd_core`, `packages/facetd_runtime`, `packages/facetd_tokens_core`, `packages/facetd_tokens_jaspr`, `packages/facetd_ui`, `packages/facetd_jaspr`, `packages/facetd_ui_jaspr`, and `contracts/*_contract` must not import `package:flutter` or `dart:ui`.
- **INV-03 (Sealed Unions):** `MicroIntent`, `MicroResult`, `MicroNodeAddress`, `MicroResolution<R>`, and generated semantic tokens use Dart 3 `sealed class` hierarchies with `final` leaves; address leaves are `const` with `static const String nodeId`.
- **INV-04 (Zero Raw Literals):** Feature MFEs (including tests and `*.sandbox.g.dart`) never hardcode `Color(0x...)` or `Colors.*`; resolve styling via `context.tokens.resolve*(...)`.
- **INV-05 (Crash Containment):** Every mounted MFE route wraps its subtree in `MicroBoundary` with a per-route child `MicroScope` disposed on pop.
- **INV-06 (Contract Versioning):** Contracts declare `@MicroContract(name, version:)` and commit `contract.lock.json`; hosts reject MFEs with unsatisfied `@MicroFrontend(requires:)` constraints.
- **INV-07 (Descriptor & Deferred Imports):** `*.descriptor.g.dart` is scanner-literal importing only `facetd_core` and `*_contract`; UI MFEs are imported `deferred as` outside their package (except `*.descriptor.g.dart`, tests, and sandboxes). All route mounting uses `buildPage` and generated host composition.
- **INV-08 (Separated UI Libraries):** Flutter packages, features, and hosts must import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart` instead of legacy `package:flutter/material.dart` or `package:flutter/cupertino.dart`.

## Standard Verification Gate (Details: [`.context/system/verification.md`](.context/system/verification.md))

```bash
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run lint:invariants
dart run melos run codegen:check
actionlint .github/workflows/*.yml # also run `task audit:ci` and `task lint:tooling` from the parent monorepo
```

## Context Navigation

| Need | Canonical Source |
| --- | --- |
| Master routing table | [`.context/index.md`](.context/index.md) |
| Architecture & package DAG | [`.context/system/architecture.md`](.context/system/architecture.md) |
| Domain & contract traceability | [`.context/system/domain-matrix.md`](.context/system/domain-matrix.md) |
| Commands, codegen order & gates | [`.context/system/verification.md`](.context/system/verification.md) |
| Testing gotchas | [`.context/system/testing-gotchas.md`](.context/system/testing-gotchas.md) |
| Invariants `INV-01..INV-08` & coding rules | [`.context/standards/invariants.md`](.context/standards/invariants.md) · [`.context/standards/coding-standards.md`](.context/standards/coding-standards.md) |
| GitHub Issues workflow, branches & PRs | [`.context/orchestration/workflow.md`](.context/orchestration/workflow.md) |
| SME roles, Kanban lifecycle & handoffs | [`.context/orchestration/agent-matrix.md`](.context/orchestration/agent-matrix.md) · [`.context/orchestration/kanban-lifecycle.md`](.context/orchestration/kanban-lifecycle.md) · [`.context/orchestration/handoff-template.md`](.context/orchestration/handoff-template.md) |
| Milestone board & verification notes | [`.context/kanban/board.yaml`](.context/kanban/board.yaml) |
| Plans, reviews & M18 design spec | [`.context/docs/designs/`](.context/docs/designs/) · [`.context/docs/plans/`](.context/docs/plans/) · [`.context/docs/reviews/`](.context/docs/reviews/) |

Place temporary scripts or reproduction snippets in `.scratch/`, never in the repo root or package trees.

## EGM Context & Task Engineering Loop

EGM artifact directory: `.agents/egm-artifacts`

- **Workspace Plugin:** [`.agents/plugins/flutter-mfe-egm/`](.agents/plugins/flutter-mfe-egm/README.md) (`mfe-elephant`, `mfe-context-loop`, `mfe-task-loop`, `mfe-goldfish-loop`, `mfe-resolve`, `mfe-compact`; Goldfish subagents `mfe-review-synthesizer`, `mfe-context-scout`, `mfe-invariant-auditor`, `mfe-runtime-test-auditor`, `mfe-plan-auditor`, `mfe-drift-auditor`).
- **JIT Resolver, Spawn Planner & Harness Guards:** `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py [<pkg>... | --diff origin/integration | --validate | --plan-spawn]`, `run_workflow` DAGs (`workflows/goldfish_review.py`, `workflows/peanuts_bootstrap.py`), and [`hooks.json`](.agents/plugins/flutter-mfe-egm/hooks.json).
- **Design Registry:** [`docs/designs/SITEMAP.md`](docs/designs/SITEMAP.md).
