# mfe_jaspr

Jaspr renderer adapters for the microfrontend runtime. Flutter widgets stay in
`mfe_core`. This package depends only on `mfe_runtime`, `mfe_annotations`, and
Jaspr, so the same graph descriptors, contract bus, DAG scope pool, and loader
drive an SSR/hydration shell.

`JasprMicroRouter` decides a route with `match`, `locate`, and `evaluateAcl`
before any deferred library is fetched. A `Denied` chain renders a fallback
and does not call `JasprHydrationChunkLoader`. `JasprMicroBoundary` isolates
route-builder failures, reports them through `MicroFaultReporter`, and
disposes its route `MicroScope` on unmount.

Create one bus, root scope, and `JasprMicroApp` per host session. Do not share
user-specific scopes across SSR requests.

CSS / Jaspr design-token emission is M27.2 and is not imported here.
