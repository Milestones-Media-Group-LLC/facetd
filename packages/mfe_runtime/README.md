# mfe_runtime

Pure Dart primitives for renderer-independent microfrontend federation. This
M27.1 slice provides the typed contract bus, scoped DI, reference-counted
DAG scope pool, telemetry/fault contracts, capability rules and generic loader.
Existing Flutter consumers retain their imports through `mfe_core`; there is one
implementation and type identity (re-exports preserve the v1 surface).

Create one bus, root scope and DAG pool for each host/session. Never share
user-specific scope instances across SSR requests. The host owns disposal.
Renderer-specific widgets stay outside the runtime.

From the workspace root: `bash tool/test_pure_runtime.sh`. This verifies the
package outside the Flutter workspace with plain Dart dependency resolution,
analyze, test, and `dart pub publish --dry-run` (after temporarily lifting
`publish_to: none` for the check). INV-02 enforces no Flutter/`dart:ui` imports.

Internal preview only; full public packaging and M22 compatibility gates remain
open. Do not close #122 until CI confirms the pure-Dart isolation + dry-run.
