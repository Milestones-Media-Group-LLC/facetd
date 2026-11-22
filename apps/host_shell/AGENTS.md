# Host Shell Layer — Context Delta (`host-application`)

Inherits from root [`AGENTS.md`](../../AGENTS.md) and `flutter-runtime` ([`.context/graph/knowledge_graph.yaml`](../../.context/graph/knowledge_graph.yaml)).

## Layer Rules
- **INV-06 (Contract Gate):** Host rejects MFEs whose `@MicroFrontend(requires:)` constraints are unsatisfied.
- **INV-07 (Deferred Loading):** Import UI MFEs `deferred as` (only `*.descriptor.g.dart` is imported eagerly). Never hand-edit `app.host.g.dart`; regenerate via `dart run melos run codegen`.
- **Web Build Check:** Validate deferred split compilation from `apps/host_shell` with `flutter build web`.

## Canonical References
- Architecture & verification: [`.context/system/architecture.md`](../../.context/system/architecture.md) · [`.context/system/verification.md`](../../.context/system/verification.md)
