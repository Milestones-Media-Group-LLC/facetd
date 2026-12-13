### Work Item
- **Task ID:** `M__.__`
- **Agent ID:** `{user}-{provider}-{model}-{compute}`
- **Base:** `integration` (work branches) · `main` only for `integration` / `{user}/promote/*` / `{user}/hotfix/*`

Closes #
Part of #

GitHub only links a PR when the closing keyword is its own line. `**Closes:** #N` and a bullet do not count. `Closes #N` links the task. `Part of #E` cross-references the epic and does not close it. The task issue is already a sub-issue of that epic.

---

### Invariant Checklist
- [ ] **INV-01** No `features/*_mfe` imports another feature MFE; cross-MFE traffic goes through `contracts/*` over `MicroContractBus`.
- [ ] **INV-02** `facetd_annotations`, `facetd`, `facetd_tokens_core`, `facetd_tokens_jaspr`, `facetd_ui`, `facetd_jaspr`, `facetd_ui_jaspr`, and `contracts/*` stay pure Dart (no `flutter` / `dart:ui`).
- [ ] **INV-03** Intents, results, `MicroResolution` and generated tokens are `sealed`; contract leaves are `final`.
- [ ] **INV-04** No `Color(0x...)` / `Colors.*` in feature MFEs, their tests or sandboxes.
- [ ] **INV-05** Every mounted MFE route is wrapped in `MicroBoundary`; child scopes dispose on pop.
- [ ] **INV-06** Contract surface changes bump `@MicroContract` (major = breaking, minor = additive) and `contract.lock.json` is regenerated.
- [ ] **INV-07** `*.descriptor.g.dart` stays scanner-literal (`facetd_annotations` + `*_contract` imports only) and UI MFEs are imported `deferred as` outside their package (except descriptors, tests, and sandboxes).
- [ ] Generated files (`*.mfe.g.dart`, `*.sandbox.g.dart`, `*.descriptor.g.dart`, `*.host.g.dart`, `*.tokens.g.dart`) regenerated, never hand-edited.
- [ ] `.context/kanban/board.yaml` mirror updated if a milestone changed state.

---

### Verification Output
```bash
# dart analyze --fatal-infos
# dart run melos run test:changed
# dart run melos run lint:invariants
```
