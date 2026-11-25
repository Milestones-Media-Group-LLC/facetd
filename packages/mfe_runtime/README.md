# mfe_runtime

Pure Dart primitives for renderer-independent microfrontend federation. This
initial M27.1 slice provides the typed contract bus, scoped DI, reference-counted
DAG scope pool and telemetry/fault contracts. Existing Flutter consumers retain
their imports through `mfe_core`; there is one implementation and type identity.

Create one bus, root scope and DAG pool for each host/session. Never share
user-specific scope instances across SSR requests. The host owns disposal.
The capability rules and generic loader are shared; Flutter retains its existing ValueNotifier adapters and module types. Renderer-specific widgets stay outside the runtime.

From the workspace root: `bash tool/test_pure_runtime.sh`. This verifies the
package outside the Flutter workspace with plain Dart dependency resolution.

Internal preview only; publication and full M27.1 compatibility gates remain open.
