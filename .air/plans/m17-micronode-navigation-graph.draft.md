# M17 (DRAFT, pre-review): MicroNode navigation graph + deferred loading framework

Status: **draft for architecture review** — not yet an epic; no task issues exist.
Prereq: the M13–M16 PR stack (#33–#44) merges to `integration` first.

---

## 1. Goal

Replace the registry's implicit routing metadata (`MfeManifest.routePrefixes`, hand-written
`hostStackFor`, hand-maintained `intents:` lists) with a single recursive, composable,
analyzable structure — a navigation graph of `MicroNode`s — and build the per-MFE deferred
loading framework on top of it. One structure answers: what matches this URL, what back
stack does a deep link open with, which gates apply, which MFE owns this subtree, and
which chunks must be (pre)fetched to render it.

## 2. Problems with the current implementation (post-M16 stack)

- `MfeManifest.routePrefixes` is prefix string matching: two MFEs can silently overlap;
  "most specific wins" does not exist; the host repeats route knowledge the MFE already has.
- `MfeManifest.intents` is hand-maintained; if an MFE adds a handler but the host list is
  not updated, lazy-load-on-dispatch silently stops working for that intent.
- `hostStackFor` hard-codes ancestry (dashboard → catalog → product) in the host; every
  new deep-linkable node needs another special case.
- Guards, contract checks (INV-06), MicroBoundary wrapping, telemetry and restoration ids
  are separate mechanisms wired in different places (registry, emitter, boundary).
- No nested navigation (shells/tabs), no recursive routes (category trees), no load
  policies (prefetch/priority), no retry on failed chunk downloads, no load metrics,
  no bundle-size budgets.

## 3. Core design

### 3.1 MicroNode = resolver

A node consumes a prefix of the remaining location and resolves the rest, usually by
delegating to children. Async because gates and deferred loading are async.

```dart
abstract interface class MicroNode {
  FutureOr<NodeOutcome> resolve(RouteCursor cursor, RouteContext context);
}

sealed class NodeOutcome {}
final class Matched  extends NodeOutcome { final List<RouteFrame> chain; } // pages root→leaf
final class NoMatch  extends NodeOutcome {}                                // sibling may try
final class Redirect extends NodeOutcome { final Uri to; }
final class Rejected extends NodeOutcome { final Object reason; final WidgetBuilder page; }
```

- `RouteCursor`: remaining path segments, query, params bound so far; `advance()` is the
  only way to consume input.
- `RouteContext`: scope, current stack, registry/loader, recursion depth, telemetry.
- Recursion: a node resolves its own segment, calls `child.resolve(cursor.advance(), ctx)`,
  prepends its own `RouteFrame` to the child's chain. `Matched.chain` *is* the deep-link
  back stack — `hostStackFor` is deleted.

### 3.2 Combinators (sealed core set)

| Combinator | Strategy |
|---|---|
| `path('catalog', child)` / `param<T>('productId', child)` | literal / typed segment (int, uuid, regex, enum) |
| `oneOf([...])` / `mostSpecific([...])` | ordered alternatives vs specificity ranking |
| `query({'tab': ...}, child)` | match on query parameters |
| `page(builder, transition:)` | produces a RouteFrame (transition-aware MicroPage) |
| `transparent(child)` | consumes a segment, adds no page (grouping/versioning) |
| `shell(frameBuilder, child)` | nested navigator/tabs; children render inside |
| `redirect(...)` / `alias(...)` | path rewriting, legacy URLs |
| `recursive(maxDepth:, (self) => ...)` | fixed-point; category → subcategory → … |
| `deferred(load:, graph:)` | loads a chunk, then resolves the subgraph inside it |
| `mfe(id, requires:, child)` | scope + MicroBoundary + contract gate + telemetry span |
| `custom(...)` | escape hatch; must declare static metadata for analysis |

The built-in set is **sealed** so a single visitor can statically walk any graph
(validation, prefetch planning, Mermaid export, INV-07 lint) without executing it.

### 3.3 Gates = node middleware

```dart
typedef NodeGate = MicroNode Function(MicroNode inner);
final authGate     = gate((ctx) => session.isSignedIn, onReject: signInPage);
final contractGate = requires({'checkout': '^1.0.0'});  // INV-06 as a gate
final traced       = trace();                            // M16 spans per resolution
```

Guards, contract compatibility, tracing, restoration, fault boundaries: all gates,
stackable on any node, inherited by the subtree. `CallbackRouteGuard` becomes an adapter.

### 3.4 DAG + bounded recursion

- Nodes are values; mounting the same checkout node under a product and under the
  dashboard = referencing it twice (ancestry DAG). The active parent is decided by the
  path being resolved.
- `recursive(maxDepth:)` carries its own bound; the resolver additionally rejects any
  recursion step that did not consume input → infinite loops impossible by construction.
- Cycles in ancestry outside declared recursion are a composition-time error.

### 3.5 Bidirectional + cross-MFE addresses

- Every core node can also *build* a location: `graph.locate(address, params) → Uri`.
  Parse and print derive from one definition → round-trip guaranteed, type-safe links.
- Contracts export **node addresses** (pure Dart: stable id + typed param schema, e.g.
  `CheckoutNodes.cart(cartId:)`). MFEs reference addresses, never foreign nodes (INV-01).
  The host binds addresses to real (deferred) nodes. Addresses join the INV-06 contract
  surface: renaming a param is a breaking change.

### 3.6 Generated route handling

- `@MicroRoute` annotations (plus new `parent:` / `owns:` metadata) generate each MFE's
  subgraph: `$CatalogModuleFederation.graph()`.
- Codegen also emits a tiny **eager descriptor** per MFE (pure data: node ids/skeleton,
  route patterns, owned intent types, contractRequirements) that ships in the main bundle,
  so the host knows the full graph shape *before* any chunk downloads.
- Generated subgraphs are always wrapped in `mfe(...)` → INV-05 holds by construction.
- Back-compat: `$Federation.handleRoute` / `onGenerateRoute` / `buildPage` remain for one
  milestone, implemented over the graph.

### 3.7 Deferred loading framework (built on the graph)

- `deferred(...)` nodes wrap `loadLibrary`; an MFE's subtree exists only after its chunk
  loads. `MfeManifest` + manual host wiring are replaced by generated descriptors + a
  host composition DSL.
- **Policies** per deferred node: `onDemand` (default), `prefetchWhenIdle`,
  `prefetchNear(k)` (children within k steps of current location), `eager`; with priority
  and a global concurrency limit.
- **Resilience**: retry with backoff on chunk-download failure (web reality), Retry UI on
  the loading page, optional timeout → rejection page.
- **Observability**: per-MFE load-state stream (`idle→loading→loaded/failed`), load spans
  into the M16 telemetry sinks, dashboard "MFE bundles" panel.
- **Parallel deep links**: resolving `/catalog/product/p-watch/checkout` prefetches every
  deferred node on the matched path simultaneously.
- **Platform**: `MfeLoader` abstraction over `loadLibrary` (real code-split on web;
  Android deferred components later; iOS no-op).
- **CI budgets**: per-MFE web chunk size budget; fail if exceeded or if MFE code leaks
  into the main bundle via an accidental eager import.
- Test harness: generated warm-up + fake loader (kills the "first loadLibrary only"
  fake-async gotcha).

## 4. Migration (incremental, behind the existing API)

1. `micro_node.dart` in mfe_core: interface, outcomes, cursor/context, core combinators,
   gates, resolver with chain building + depth guard. Pure unit tests.
2. `MicroRouterDelegate` gains a graph-backed resolution path; `registry.buildPage` and
   `onGenerateRoute` reimplemented as adapters over a graph synthesized from existing
   manifests (no behavior change; all current tests must stay green).
3. Codegen emits `graph()` + eager descriptor; emitter unit tests.
4. Host composition DSL replaces `buildHostRegistry` manifests + `hostStackFor`;
   deep-link/restoration/guard tests ported.
5. Loader: policies, retry, load states, telemetry, parallel path prefetch.
6. Contract node addresses + INV-06 surface extension; INV-07 static graph lint
   (id clashes, overlap, dangling addresses, non-consuming recursion, unreachable nodes).
7. CI: bundle budget job; docs (CLAUDE.md/AGENTS.md); Mermaid export.
8. Remove deprecated `MfeManifest` surface (major-ish internal change, M18 or end of M17).

## 5. Acceptance criteria (sketch)

- All existing mfe_core/host/feature tests pass unchanged through step 2.
- Deep link opens with the graph-derived chain; `hostStackFor` deleted.
- Same node mounted under two parents resolves correctly under both (DAG test).
- `recursive` route matches to maxDepth and rejects beyond; non-consuming recursion is a
  resolver error with a clear message.
- `locate(address, params)` round-trips with `resolve` for every generated node.
- Guarded/contract-gated deferred node: rejection before any chunk download.
- Chunk failure → retry/backoff → Retry UI; load spans visible in dashboard.
- INV-07 lint catches: overlapping matchers, dangling address, non-consuming recursion.
- `flutter build web` splits per MFE within budgets; budget job red on violation.

## 6. Open questions for review

- Is `FutureOr<NodeOutcome>` the right resolution signature, or should sync matching and
  async effects (gates/loads) be split into two phases (match → commit) to keep URL
  parsing synchronous for `RouteInformationParser`?
- Sealed combinator set vs `custom(...)`: right boundary? What metadata must custom
  declare to stay analyzable?
- `oneOf` vs `mostSpecific` as default; determinism guarantees.
- Where do node addresses live syntactically in contracts so INV-02 (pure Dart) and
  INV-06 lock extraction (unresolved AST!) both keep working?
- Interaction with Navigator pages API: shell nodes need nested Navigators + restoration
  scopes; does `Matched.chain` need to be a tree rather than a list to express shells?
- Does the eager descriptor duplicate the deferred graph (drift risk), or can the
  skeleton be derived/checked against the real graph at load time?
- Back-compat window for `MfeManifest` and the three legacy federation methods.
- Risk: fake-async + deferred loadLibrary (known gotcha) across new async resolution.
