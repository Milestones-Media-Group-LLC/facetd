## 0.4.0 - 2026-12-25

## 0.4.1

- Publish pub.dev pana readiness improvements (formatting, Dartdoc coverage, and `build` compatibility range).

### Code Refactoring

 - **codegen**: extract shared codegen infrastructure into facetd_codegen_core. ([5437fb00](https://github.com/Milestones-Media-Group-LLC/facetd/commit/5437fb004bf605000abdc53c3fc2fddf435b1d1d))

### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

## 0.3.0 - 2026-12-22

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 0.3.0-dev.0 - 2026-12-22

> Note: This release has breaking changes.

### Code Refactoring

 - **BREAKING** **facetd**: trim dead APIs, simplify codegen, and document trade-offs. ([f41a2e53](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f41a2e53646ae64917827660529903a0b0192c14))

    - facetd_flutter: remove zero-caller MicroBoundary.scopeFactory and drop
      the deprecated FakeFacetdClock production re-export from facetd_loader.
    - facetd_codegen: stop emitting redundant fallbackBuilder/localeOverride
      lookups in MicroBoundary (already resolved from scope at runtime) and
      follow same-library helper calls when collecting owned intents in
      onRegister (fixing the silent helper-extraction footgun).
    - Regenerate affected *.mfe.g.dart outputs and clean stale lint comment.
    - docs/comparisons.md: add Objective Criticisms and Limitations section.


## 0.2.0

- Include config-driven INV-07 discovery and lockstep 0.2.0 release backing `facetd_cli`.

## 0.1.0

- Initial release under the Facetd namespace: `facetd_lint` CLI and library checks (`FacetdLinter`, `FacetdWorkspaceScanner`, `ContractSurface`) for INV-01 through INV-08.
