# Change Log

## 0.4.1

- Publish pub.dev pana readiness improvements (formatting, Dartdoc coverage, and `build` compatibility range).

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

## 2026-12-25

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`facetd_cli` - `v0.4.0`](#facetd_cli---v040)
 - [`facetd_codegen` - `v0.4.0`](#facetd_codegen---v040)
 - [`facetd_codegen_core` - `v0.4.0`](#facetd_codegen_core---v040)
 - [`facetd_core` - `v0.4.0`](#facetd_core---v040)
 - [`facetd_flutter` - `v0.4.0`](#facetd_flutter---v040)
 - [`facetd_jaspr` - `v0.4.0`](#facetd_jaspr---v040)
 - [`facetd_jaspr_codegen` - `v0.4.0`](#facetd_jaspr_codegen---v040)
 - [`facetd_lints` - `v0.4.0`](#facetd_lints---v040)
 - [`facetd_runtime` - `v0.4.0`](#facetd_runtime---v040)
 - [`facetd_test` - `v0.4.0`](#facetd_test---v040)
 - [`facetd_tokens_core` - `v0.4.0`](#facetd_tokens_core---v040)
 - [`facetd_tokens_flutter` - `v0.4.0`](#facetd_tokens_flutter---v040)
 - [`facetd_tokens_jaspr` - `v0.4.0`](#facetd_tokens_jaspr---v040)
 - [`facetd_ui` - `v0.4.0`](#facetd_ui---v040)
 - [`facetd_ui_flutter` - `v0.4.0`](#facetd_ui_flutter---v040)
 - [`facetd_ui_jaspr` - `v0.4.0`](#facetd_ui_jaspr---v040)

Packages versioned in lockstep only:

> Packages listed below have no changes of their own. Their versions have been bumped to keep all packages in this workspace in lockstep.

 - `facetd_concurrency` - `v0.4.0`

---

#### `facetd_cli` - `v0.4.0`

##### Bug Fixes

 - **facetd_cli**: include facetd_codegen_core in local SDK dependency overrides. ([aedeff7c](https://github.com/Milestones-Media-Group-LLC/facetd/commit/aedeff7cdc75a4a7e2ba2c7c4b2af090f6946604))

#### `facetd_codegen` - `v0.4.0`

##### Code Refactoring

 - **codegen**: extract shared codegen infrastructure into facetd_codegen_core. ([5437fb00](https://github.com/Milestones-Media-Group-LLC/facetd/commit/5437fb004bf605000abdc53c3fc2fddf435b1d1d))
 - remove deprecated fallbackBuilder and migrate host codegen to errorBuilder. ([67938daa](https://github.com/Milestones-Media-Group-LLC/facetd/commit/67938daa1f1f8f21bc2f773de3e9ca1f87301bfd))
 - **codegen**: share host preparation, serialization, coercion, and module generator helpers. ([f1733cde](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f1733cde44c95dca38877e52d287587c32681666))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_codegen_core` - `v0.4.0`

##### Code Refactoring

 - **codegen**: extract shared codegen infrastructure into facetd_codegen_core. ([5437fb00](https://github.com/Milestones-Media-Group-LLC/facetd/commit/5437fb004bf605000abdc53c3fc2fddf435b1d1d))

#### `facetd_core` - `v0.4.0`

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_flutter` - `v0.4.0`

##### Bug Fixes

 - **a11y**: render clickable tiles as native buttons and restore shared focus styles. ([acac785a](https://github.com/Milestones-Media-Group-LLC/facetd/commit/acac785a3aea2f29c80d8de3b683de92540ed692))

##### Code Refactoring

 - remove deprecated fallbackBuilder and migrate host codegen to errorBuilder. ([67938daa](https://github.com/Milestones-Media-Group-LLC/facetd/commit/67938daa1f1f8f21bc2f773de3e9ca1f87301bfd))
 - **facetd_runtime**: extract shared pure-Dart composition helpers. ([d72ea240](https://github.com/Milestones-Media-Group-LLC/facetd/commit/d72ea24089bea4062a3e79cd39c7f3a32a6c4ab5))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_jaspr` - `v0.4.0`

##### Features

 - **a11y**: upgrade shared renderers, router fallbacks, and web shells for WCAG 2.2. ([9897926c](https://github.com/Milestones-Media-Group-LLC/facetd/commit/9897926c92b159eb41bd157888c6e8186ca9b655))

##### Code Refactoring

 - **facetd_runtime**: extract shared pure-Dart composition helpers. ([d72ea240](https://github.com/Milestones-Media-Group-LLC/facetd/commit/d72ea24089bea4062a3e79cd39c7f3a32a6c4ab5))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_jaspr_codegen` - `v0.4.0`

##### Code Refactoring

 - **codegen**: extract shared codegen infrastructure into facetd_codegen_core. ([5437fb00](https://github.com/Milestones-Media-Group-LLC/facetd/commit/5437fb004bf605000abdc53c3fc2fddf435b1d1d))
 - **codegen**: share host preparation, serialization, coercion, and module generator helpers. ([f1733cde](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f1733cde44c95dca38877e52d287587c32681666))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_lints` - `v0.4.0`

##### Code Refactoring

 - **codegen**: extract shared codegen infrastructure into facetd_codegen_core. ([5437fb00](https://github.com/Milestones-Media-Group-LLC/facetd/commit/5437fb004bf605000abdc53c3fc2fddf435b1d1d))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_runtime` - `v0.4.0`

##### Code Refactoring

 - **facetd_runtime**: extract shared pure-Dart composition helpers. ([d72ea240](https://github.com/Milestones-Media-Group-LLC/facetd/commit/d72ea24089bea4062a3e79cd39c7f3a32a6c4ab5))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_test` - `v0.4.0`

##### Code Refactoring

 - remove deprecated fallbackBuilder and migrate host codegen to errorBuilder. ([67938daa](https://github.com/Milestones-Media-Group-LLC/facetd/commit/67938daa1f1f8f21bc2f773de3e9ca1f87301bfd))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_tokens_core` - `v0.4.0`

##### Bug Fixes

 - **tokens**: meet WCAG 2.2 AA contrast defaults, underline links, and add contrast validator tests. ([71f67237](https://github.com/Milestones-Media-Group-LLC/facetd/commit/71f67237ea5b43f3c8648f5f672b9e75a9f138d7))
 - **tokens**: validate DTCG font fields and neutralize inline style breakouts. ([87b164f3](https://github.com/Milestones-Media-Group-LLC/facetd/commit/87b164f3578140b3cb91055d0cd5a0d442de0a2c))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_tokens_flutter` - `v0.4.0`

##### Bug Fixes

 - **tokens**: meet WCAG 2.2 AA contrast defaults, underline links, and add contrast validator tests. ([71f67237](https://github.com/Milestones-Media-Group-LLC/facetd/commit/71f67237ea5b43f3c8648f5f672b9e75a9f138d7))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_tokens_jaspr` - `v0.4.0`

##### Features

 - **facetd_ui**: add typed FacetdSegmentedControl, FacetdSelect, and FacetdSwitch nodes. ([fce02e36](https://github.com/Milestones-Media-Group-LLC/facetd/commit/fce02e363b240e9b476d3ddd8be02d80f2e407fc))
 - **a11y**: upgrade shared renderers, router fallbacks, and web shells for WCAG 2.2. ([9897926c](https://github.com/Milestones-Media-Group-LLC/facetd/commit/9897926c92b159eb41bd157888c6e8186ca9b655))

##### Bug Fixes

 - **tokens**: meet WCAG 2.2 AA contrast defaults, underline links, and add contrast validator tests. ([71f67237](https://github.com/Milestones-Media-Group-LLC/facetd/commit/71f67237ea5b43f3c8648f5f672b9e75a9f138d7))
 - **a11y**: render clickable tiles as native buttons and restore shared focus styles. ([acac785a](https://github.com/Milestones-Media-Group-LLC/facetd/commit/acac785a3aea2f29c80d8de3b683de92540ed692))
 - **tokens**: validate DTCG font fields and neutralize inline style breakouts. ([87b164f3](https://github.com/Milestones-Media-Group-LLC/facetd/commit/87b164f3578140b3cb91055d0cd5a0d442de0a2c))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_ui` - `v0.4.0`

##### Features

 - **facetd_ui**: add typed FacetdSegmentedControl, FacetdSelect, and FacetdSwitch nodes. ([fce02e36](https://github.com/Milestones-Media-Group-LLC/facetd/commit/fce02e363b240e9b476d3ddd8be02d80f2e407fc))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_ui_flutter` - `v0.4.0`

##### Features

 - **facetd_ui**: add typed FacetdSegmentedControl, FacetdSelect, and FacetdSwitch nodes. ([fce02e36](https://github.com/Milestones-Media-Group-LLC/facetd/commit/fce02e363b240e9b476d3ddd8be02d80f2e407fc))
 - **a11y**: upgrade shared renderers, router fallbacks, and web shells for WCAG 2.2. ([9897926c](https://github.com/Milestones-Media-Group-LLC/facetd/commit/9897926c92b159eb41bd157888c6e8186ca9b655))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

#### `facetd_ui_jaspr` - `v0.4.0`

##### Features

 - **facetd_ui**: add typed FacetdSegmentedControl, FacetdSelect, and FacetdSwitch nodes. ([fce02e36](https://github.com/Milestones-Media-Group-LLC/facetd/commit/fce02e363b240e9b476d3ddd8be02d80f2e407fc))
 - **a11y**: upgrade shared renderers, router fallbacks, and web shells for WCAG 2.2. ([9897926c](https://github.com/Milestones-Media-Group-LLC/facetd/commit/9897926c92b159eb41bd157888c6e8186ca9b655))

##### Bug Fixes

 - **a11y**: render clickable tiles as native buttons and restore shared focus styles. ([acac785a](https://github.com/Milestones-Media-Group-LLC/facetd/commit/acac785a3aea2f29c80d8de3b683de92540ed692))

##### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))


## 2026-12-22

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`facetd_tokens_jaspr` - `v0.3.0`](#facetd_tokens_jaspr---v030)
 - [`facetd_ui` - `v0.3.0`](#facetd_ui---v030)
 - [`facetd_ui_flutter` - `v0.3.0`](#facetd_ui_flutter---v030)
 - [`facetd_ui_jaspr` - `v0.3.0`](#facetd_ui_jaspr---v030)

Packages graduated to a stable release (see pre-releases prior to the stable version for changelog entries):

 - `facetd_cli` - `v0.3.0`
 - `facetd_codegen` - `v0.3.0`
 - `facetd_concurrency` - `v0.3.0`
 - `facetd_core` - `v0.3.0`
 - `facetd_flutter` - `v0.3.0`
 - `facetd_jaspr` - `v0.3.0`
 - `facetd_jaspr_codegen` - `v0.3.0`
 - `facetd_lints` - `v0.3.0`
 - `facetd_runtime` - `v0.3.0`
 - `facetd_test` - `v0.3.0`
 - `facetd_tokens_core` - `v0.3.0`
 - `facetd_tokens_flutter` - `v0.3.0`

---

#### `facetd_tokens_jaspr` - `v0.3.0`

##### Features

 - **facetd_ui**: add 7-node core bundle with MicroScope media delegates. ([ccb30f1d](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccb30f1d6a2d4858c36ef5e933042e236433ede2))

#### `facetd_ui` - `v0.3.0`

##### Features

 - **facetd_ui**: add 7-node core bundle with MicroScope media delegates. ([ccb30f1d](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccb30f1d6a2d4858c36ef5e933042e236433ede2))

#### `facetd_ui_flutter` - `v0.3.0`

##### Features

 - **facetd_ui**: add 7-node core bundle with MicroScope media delegates. ([ccb30f1d](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccb30f1d6a2d4858c36ef5e933042e236433ede2))

#### `facetd_ui_jaspr` - `v0.3.0`

##### Features

 - **facetd_ui**: add 7-node core bundle with MicroScope media delegates. ([ccb30f1d](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccb30f1d6a2d4858c36ef5e933042e236433ede2))


## 2026-12-22

### Changes

---

Packages with breaking changes:

 - [`facetd_codegen` - `v0.3.0-dev.0`](#facetd_codegen---v030-dev0)
 - [`facetd_flutter` - `v0.3.0-dev.0`](#facetd_flutter---v030-dev0)
 - [`facetd_lints` - `v0.3.0-dev.0`](#facetd_lints---v030-dev0)
 - [`facetd_runtime` - `v0.3.0-dev.0`](#facetd_runtime---v030-dev0)
 - [`facetd_test` - `v0.3.0-dev.0`](#facetd_test---v030-dev0)

Packages with other changes:

 - There are no other changes in this release.

Packages versioned in lockstep only:

> Packages listed below have no changes of their own. Their versions have been bumped to keep all packages in this workspace in lockstep.

 - `facetd_cli` - `v0.3.0-dev.0`
 - `facetd_concurrency` - `v0.3.0-dev.0`
 - `facetd_core` - `v0.3.0-dev.0`
 - `facetd_jaspr` - `v0.3.0-dev.0`
 - `facetd_jaspr_codegen` - `v0.3.0-dev.0`
 - `facetd_tokens_core` - `v0.3.0-dev.0`
 - `facetd_tokens_flutter` - `v0.3.0-dev.0`
 - `facetd_tokens_jaspr` - `v0.3.0-dev.0`
 - `facetd_ui` - `v0.3.0-dev.0`
 - `facetd_ui_flutter` - `v0.3.0-dev.0`
 - `facetd_ui_jaspr` - `v0.3.0-dev.0`

---

#### `facetd_codegen` - `v0.3.0-dev.0`

##### Bug Fixes

 - **facetd_codegen**: resolve Dart SDK path under flutter_tester in test. ([340cac18](https://github.com/Milestones-Media-Group-LLC/facetd/commit/340cac18f02b2e8bbb4d3924dc823e2925503999))

##### Code Refactoring

 - **BREAKING** **facetd**: trim dead APIs, simplify codegen, and document trade-offs. ([f41a2e53](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f41a2e53646ae64917827660529903a0b0192c14))

    - facetd_flutter: remove zero-caller MicroBoundary.scopeFactory and drop
      the deprecated FakeFacetdClock production re-export from facetd_loader.
    - facetd_codegen: stop emitting redundant fallbackBuilder/localeOverride
      lookups in MicroBoundary (already resolved from scope at runtime) and
      follow same-library helper calls when collecting owned intents in
      onRegister (fixing the silent helper-extraction footgun).
    - Regenerate affected *.mfe.g.dart outputs and clean stale lint comment.
    - docs/comparisons.md: add Objective Criticisms and Limitations section.


#### `facetd_flutter` - `v0.3.0-dev.0`

##### Code Refactoring

 - **BREAKING** **facetd**: trim dead APIs, simplify codegen, and document trade-offs. ([f41a2e53](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f41a2e53646ae64917827660529903a0b0192c14))

    - facetd_flutter: remove zero-caller MicroBoundary.scopeFactory and drop
      the deprecated FakeFacetdClock production re-export from facetd_loader.
    - facetd_codegen: stop emitting redundant fallbackBuilder/localeOverride
      lookups in MicroBoundary (already resolved from scope at runtime) and
      follow same-library helper calls when collecting owned intents in
      onRegister (fixing the silent helper-extraction footgun).
    - Regenerate affected *.mfe.g.dart outputs and clean stale lint comment.
    - docs/comparisons.md: add Objective Criticisms and Limitations section.

 - **BREAKING** **facetd_flutter**: remove unused generics from MicroBoundary. ([fa9aba2f](https://github.com/Milestones-Media-Group-LLC/facetd/commit/fa9aba2f4fd92442df77016c4d8ef1203eee373a))

    MicroBoundary<I extends MicroIntent, R extends MicroResult> never used
    I or R internally, and production/host callers erased them to the base
    types. Contract typing belongs on MicroContractBus.registerIntentHandler
    and MicroContractBus.dispatch.
    
    - Drop <I, R> from MicroBoundary, _MicroBoundaryState, createState,
      and didUpdateWidget, and remove the unused facetd_core import.
    - Update all call sites in packages/facetd_flutter and features/*_mfe
      tests (zero sibling repos pass type arguments to MicroBoundary).
    - Document that MicroBusInterceptor callbacks are unguarded and must
      not throw.


##### Documentation

 - **media**: add WebP screenshots and animated clips for pub.dev and README. ([bf4bf3da](https://github.com/Milestones-Media-Group-LLC/facetd/commit/bf4bf3da17f29d6a3d7b3756a4ac4d26fc97118d))

#### `facetd_lints` - `v0.3.0-dev.0`

##### Code Refactoring

 - **BREAKING** **facetd**: trim dead APIs, simplify codegen, and document trade-offs. ([f41a2e53](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f41a2e53646ae64917827660529903a0b0192c14))

    - facetd_flutter: remove zero-caller MicroBoundary.scopeFactory and drop
      the deprecated FakeFacetdClock production re-export from facetd_loader.
    - facetd_codegen: stop emitting redundant fallbackBuilder/localeOverride
      lookups in MicroBoundary (already resolved from scope at runtime) and
      follow same-library helper calls when collecting owned intents in
      onRegister (fixing the silent helper-extraction footgun).
    - Regenerate affected *.mfe.g.dart outputs and clean stale lint comment.
    - docs/comparisons.md: add Objective Criticisms and Limitations section.


#### `facetd_runtime` - `v0.3.0-dev.0`

##### Code Refactoring

 - **BREAKING** **facetd_flutter**: remove unused generics from MicroBoundary. ([fa9aba2f](https://github.com/Milestones-Media-Group-LLC/facetd/commit/fa9aba2f4fd92442df77016c4d8ef1203eee373a))

    MicroBoundary<I extends MicroIntent, R extends MicroResult> never used
    I or R internally, and production/host callers erased them to the base
    types. Contract typing belongs on MicroContractBus.registerIntentHandler
    and MicroContractBus.dispatch.
    
    - Drop <I, R> from MicroBoundary, _MicroBoundaryState, createState,
      and didUpdateWidget, and remove the unused facetd_core import.
    - Update all call sites in packages/facetd_flutter and features/*_mfe
      tests (zero sibling repos pass type arguments to MicroBoundary).
    - Document that MicroBusInterceptor callbacks are unguarded and must
      not throw.


#### `facetd_test` - `v0.3.0-dev.0`

##### Bug Fixes

 - **docs**: implement MicroEvent interface in facetd_test example. ([145abe4b](https://github.com/Milestones-Media-Group-LLC/facetd/commit/145abe4bdc2869761dcdff1fc03a1bab141e3143))

##### Code Refactoring

 - **BREAKING** **facetd**: trim dead APIs, simplify codegen, and document trade-offs. ([f41a2e53](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f41a2e53646ae64917827660529903a0b0192c14))

    - facetd_flutter: remove zero-caller MicroBoundary.scopeFactory and drop
      the deprecated FakeFacetdClock production re-export from facetd_loader.
    - facetd_codegen: stop emitting redundant fallbackBuilder/localeOverride
      lookups in MicroBoundary (already resolved from scope at runtime) and
      follow same-library helper calls when collecting owned intents in
      onRegister (fixing the silent helper-extraction footgun).
    - Regenerate affected *.mfe.g.dart outputs and clean stale lint comment.
    - docs/comparisons.md: add Objective Criticisms and Limitations section.



## Unreleased

### Added
- **Facetd branding & namespace migration:** migrated the 14 publishable packages to `facetd_runtime`, `facetd_core`, `facetd_flutter`, `facetd_codegen`, `facetd_concurrency`, `facetd_lints` (`facetd_lint` CLI), `facetd_jaspr`, `facetd_jaspr_codegen`, `facetd_ui`, `facetd_ui_flutter`, `facetd_ui_jaspr`, `facetd_tokens_core`, `facetd_tokens_flutter`, and `facetd_tokens_jaspr`, renamed `Mfe*` API symbols to `Facetd*` (preserving `Micro*` primitives), updated `--facetd-*` / `.facetd-*` / `data-facetd-*` CSS hooks and `$extensions.facetd` DTCG parsing (with `$extensions.mfe` fallback), and integrated the Facetd brand/launch kit in `docs/branding/`.
- pub.dev and GitHub release readiness: MIT `LICENSE` files, public READMEs, `repository`/`issue_tracker`/`topics` metadata, and hosted `^0.1.0` constraints for the 14 framework packages, plus a root `README.md` with a quick start. Every framework package passes `dart pub publish --dry-run`.
- M21 DAG-scoped dependency injection (`docs/designs/m21-dag-scoped-di.md`): added `MicroScope.isDisposed` / `maybeGetLocal`, `CompositeMicroScope` (`route > innerMount > outerMount > shell > module > root`), ref-counted `DagScopePool` + `DagScopeLease`, `MicroDagScopeProvider` + `MicroBoundary` syncing, `mountScopes` / `shellScopes` / `rootScope` forwarding on `MicroApp` and `$HostMicroApp`, and optional 2-arg `static void onRegister(MicroContractBus bus, MicroScope scope)` codegen (adopted by `CatalogModule.onRegister`).
- M20 graph engine optimizations & helpers: cycle-safe `_staticSites()`, parent-linked `_MatchSearch` with polynomial diamond-DAG memoization (cutting `depth=500` cycle p95 from `27.981 ms` to `1.015 ms` and 12-layer diamond DAG `mostSpecific: true` p95 from `31.823 ms` to `0.152 ms`), `MatchedFrame`/`MatchedChain.resolvedFrames`, segment-kind `mostSpecific` ranking, `rootDescriptors`, `nearbyMfeIds()`, and `Mount`/`MountNodeSpec` `maskCaps`/`deniedCaps` + pure-Dart `evaluateAcl()` (`Denied.explicitlyDenied`).
- Direct `NodeKey` dispatch via instance `MicroAppModule.builders` (wrapped in `MicroBoundary` with safe `@QueryParam` coercion, fixing non-root mount 404s), `RedirectTo` + host transitions/ACLs, `CapabilityGrantController` + `CapabilityRevocationStrategy` (`TruncateToAllowed`, `TruncateWithDenialPage`, `PreserveInPlace`) + `CapabilityBusInterceptor`, persistent `ShellNavigator` grouping with inner-first back unwinding, and cancellable `FacetdLoader.retryNow()` + automatic deep-link parallel loading and 1-hop `prefetchNear`.
- Live `FacetdBundlesPanel` (seeded idle state + retry) and Mermaid topology card in `apps/host_shell`, `chunkInstaller` support on `$HostMicroApp`, `context` job in `.github/workflows/ci.yaml`, and `budget:check` in `.github/workflows/hardening.yml`.
- `FacetdChunkInstaller` seam (`NoOpChunkInstaller`, `AndroidDeferredComponentInstaller`, `wrapWithChunkInstaller`) integrated into `MicroApp` and exported from `package:facetd_flutter/facetd_flutter.dart` (M19.2).
- CI web JS bundle & deferred chunk byte budgets (`tool/check_byte_budgets.dart`, `tool/byte_budgets.yaml`, `dart run melos run budget:check`, wired into `.github/workflows/ci.yaml`) (M19.3).
- Graph matcher profiling benchmark (`packages/facetd_core/tool/benchmark_graph_matcher.dart`) and profiling-backed `maxStates` guard returning sealed `MatchBudgetExceeded` (handled as fallback in `MicroApp` and `MicroRouterDelegate`) (M19.4).

### Changed
- Renamed `mfe_*` packages to the `facetd_runtime` namespace (`facetd_runtime`, `facetd_flutter`, `facetd_core`, `facetd_codegen`, `facetd_concurrency`, `facetd_lints`, `facetd_jaspr`, `facetd_jaspr_codegen`, `facetd_ui`, `facetd_ui_flutter`, `facetd_ui_jaspr`, `facetd_tokens_core`, `facetd_tokens_flutter`, `facetd_tokens_jaspr`). `@MicroFrontend.tokensImport` now defaults to `package:facetd_tokens_flutter/tokens/default.tokens.g.dart`.
- `facetd_core` is versioned `0.1.0` (was `1.0.0`) to match its changelog and the workspace release; `facetd_flutter` depends on it through a hosted constraint instead of a path.
- Default fault screens (`MicroBoundary`, `JasprMicroBoundary`, deferred load failure, `FacetdRetryPage`, incompatible contract) use theme colors and plain copy, and show exception text only in debug builds.
- `facetd_codegen` sandboxes no longer import `package:facetd_tokens_flutter` when the package cannot resolve it, and generated sandboxes ignore `deprecated_member_use`.
- `facetd_tokens_flutter/testing.dart` finds its bundled golden fonts through `package_config.json`, so it works outside this workspace.
- Melos lockstep auto-versioning configured (`mode: fixed`, `workspaceTag: true`):
  - Conventional Commits drive synchronized bumps, inter-package constraints, per-package changelogs, and the root workspace changelog under a single `vX.Y.Z` tag.
  - `tool/sync_version.dart` keeps root `VERSION` aligned with the publishable packages via Melos `preCommit` and release/publish workflow gates.
- `MicroFederationRegistry` now uses `FacetdBundleRegistration` and `buildPage`-only dispatch; `INV-05` AST rule inspects `buildPage` in `features/*_mfe`.

### Removed
- Removed legacy `MfeManifest`, `MicroAppModule.handleRoute`, `MicroAppModule.onGenerateRoute`, `MicroFederationRegistry.onGenerateRoute`, `manifestForRoute`, and `micro_graph_adapter.dart` (`matchManifests` / `descriptorsFromManifests`) (M19.1).

## [0.1.0] - 2026-11-18

### Added
- Typed navigation graph (M17): sealed `MicroNodeSpec`, pure matcher, `locate` / `pathFor`, host composition.
- Shell nodes (M18.1): `ShellNodeSpec` + `ShellNavigator` with per-shell restoration scope.
- Deny-override ACL (M18.4): `CapabilityGrants.denied` takes precedence; `reevaluateGrants()`.
- Sealed `ParamType` + `RegexParam` (M18.5) with catalog category-tree demo.
- Mermaid exporter (`toMermaid`) and `MfeBundlesPanel` (M18.6).

### Changed
- Deprecated pageless route methods (`handleRoute`, `onGenerateRoute` on `MicroAppModule`) removed in favor of `buildPage` and generated host composition.
- `MfeManifest` remains for the non-composition path; prefer generated graph descriptors for new code.

### Next
- Finish `MfeManifest` removal once all call sites are on composition.
- Candidates for the next epic: Android deferred components, CI byte budgets, depth/resource guards (see epic #47 notes).
