# Contracts Layer — Context Delta (`domain-contract`)

Inherits from root [`AGENTS.md`](../AGENTS.md) and `pure-dart-foundation` ([`.context/graph/knowledge_graph.yaml`](../.context/graph/knowledge_graph.yaml)).

## Layer Rules
- **INV-02 (Pure Dart):** Never import `package:flutter` or `dart:ui` in `contracts/*_contract`.
- **INV-03 (Sealed Unions):** `MicroIntent`, `MicroResult`, and `MicroNodeAddress` hierarchies must be `sealed` with `final` leaves; address leaves must be `const` with `static const String nodeId`.
- **INV-06 (Contract Versioning):** Bump `@MicroContract(version:)` (major for breaking, minor for additive) and regenerate `contract.lock.json` whenever a contract surface changes:
  ```bash
  dart run packages/facetd_lints/bin/facetd_lint.dart --update-contract-locks
  ```

## Canonical References
- Domain & contract traceability: [`.context/system/domain-matrix.md`](../.context/system/domain-matrix.md)
- Contract registry: [`.context/contracts/registry.yaml`](../.context/contracts/registry.yaml)
