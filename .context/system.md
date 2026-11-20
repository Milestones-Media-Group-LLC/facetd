# System context

GitHub issues are the work state. `AGENTS.md` and `CLAUDE.md` are the architecture. When they disagree with the code, trust the code.

Invariants INV-01 through INV-07 are enforced by `packages/mfe_lints` (`dart run melos run lint:invariants`). INV-03 covers `MicroIntent`, `MicroResult`, and `MicroNodeAddress` (sealed root, `final` `const` leaf, `static const String nodeId`). INV-06 diffs that `nodeId` through `contract.lock.json` with no separate extractor. INV-07 reads `*.descriptor.g.dart` with `GraphDescriptorSurface` and fails the scan on a non-literal descriptor, an import outside `mfe_annotations` / `*_contract`, `IdClash`, `DanglingAddress`, or a non-deferred import of a UI MFE. `*.descriptor.g.dart` is imported eagerly. Tests and `*.sandbox.g.dart` may import the module. Headless MFEs with no descriptor stay eager.

`MicroAppModule.handleRoute` and `onGenerateRoute` are deprecated pageless adapters, removed in M18. Pages are built with `buildPage`.
