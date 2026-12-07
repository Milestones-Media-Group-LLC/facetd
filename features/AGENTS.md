# Feature MFE Layer — Context Delta (`headless-feature-mfe` / `ui-feature-mfe`)

Inherits from root [`AGENTS.md`](../AGENTS.md) and `flutter-runtime` ([`.context/graph/knowledge_graph.yaml`](../.context/graph/knowledge_graph.yaml)).

## Layer Rules
- **INV-01 (Isolation):** Never import another `features/*_mfe`; communicate strictly via `contracts/*_contract` over `MicroContractBus`.
- **INV-04 (Zero Raw Literals, UI MFEs):** Never use `Color(0x...)` or `Colors.*` in UI MFEs, tests, or sandboxes; resolve visuals via `context.tokens.resolve*(...)`.
- **INV-05 (Crash Containment):** Wrap every mounted route subtree in `MicroBoundary` with a per-route child `MicroScope`.
- **INV-07 (Generated Code):** Never hand-edit `*.mfe.g.dart`, `*.jaspr.g.dart`, `*.descriptor.g.dart`, or `*.sandbox.g.dart`. Regenerate with `dart run melos run codegen`. Reference-application outputs stay committed; other generated implementation files are build artifacts ([coding standards](../.context/standards/coding-standards.md)).

## Layer References & Verification
- Coding patterns & test gotchas: [`.context/standards/coding-standards.md`](../.context/standards/coding-standards.md) · [`.context/system/testing-gotchas.md`](../.context/system/testing-gotchas.md)
- Run `dart run melos run lint:invariants` and `dart run melos run test:goldens` (for UI MFEs on macOS).
