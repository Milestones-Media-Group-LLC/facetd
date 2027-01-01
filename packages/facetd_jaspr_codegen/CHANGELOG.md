## 0.4.0 - 2026-12-25

## 0.4.1

- Publish pub.dev pana readiness improvements (formatting, Dartdoc coverage, and `build` compatibility range).

### Code Refactoring

 - **codegen**: extract shared codegen infrastructure into facetd_codegen_core. ([5437fb00](https://github.com/Milestones-Media-Group-LLC/facetd/commit/5437fb004bf605000abdc53c3fc2fddf435b1d1d))
 - **codegen**: share host preparation, serialization, coercion, and module generator helpers. ([f1733cde](https://github.com/Milestones-Media-Group-LLC/facetd/commit/f1733cde44c95dca38877e52d287587c32681666))

### Documentation

 - bump package README install snippets and board.yaml to 0.3.0. ([ccc652e8](https://github.com/Milestones-Media-Group-LLC/facetd/commit/ccc652e8141f3dcf3497ee90faef4a89a3f3a199))

## 0.3.0 - 2026-12-22

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 0.3.0-dev.0 - 2026-12-22

 - Bump version to keep all packages in the workspace in lockstep.

## 0.2.0

- Lockstep 0.2.0 release aligned with Milestone M23.

## 0.1.0

- Initial release under the Facetd namespace: emit Jaspr `JasprMicroModule` route builders and `JasprMicroApp` host composition from the same `@MicroFrontend` / `@MicroRoute` / `@MicroHost` annotations and `*.descriptor.g.dart` descriptors as `facetd_codegen`.
