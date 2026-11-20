# Changelog

## Unreleased

### Changed
- Melos auto-versioning enabled.
  - Each package has its own `version` and `CHANGELOG.md`.
  - `dart run melos version` bumps only the packages that changed (from conventional commits).
  - The root changelog records the set of compatible package versions that ship together as a repo release.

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
