## 0.2.1 - 2026-12-22

 - Bump version to keep all packages in the workspace in lockstep.

## 0.2.0

- Forward `fallbackBuilder`, `deniedBuilder`, and `localeOverride` through `MicroApp` and generated host/federation emitters.

## 0.1.0

- Initial release under the Facetd namespace: federation, graph descriptor, host composition, and sandbox generators (`*.mfe.g.dart`, `*.descriptor.g.dart`, `*.host.g.dart`, `*.sandbox.g.dart`).
- The sandbox falls back to plain Material color schemes when the package cannot resolve its `tokensImport` library.
