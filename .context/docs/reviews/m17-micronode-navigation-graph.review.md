# Architecture review of m17-micronode-navigation-graph.draft.md

Reviewer: feature-architect agent, 2026-11-09, against branch `jlambright/feature/m16-3-goldens`
(tip of the unmerged M13–M16 stack). Verdict: **sound-with-changes**.

## 1. VERDICT: sound-with-changes

The graph model is the right destination, but the draft as written is ~2 milestones of work
with three design claims that contradict the code it sits on. The decisions that matter most:

1. **Split resolution into sync `match` + async `commit`.** `FutureOr<NodeOutcome> resolve()`
   as the single entry point is incompatible with how the delegate actually works:
   `MicroRouterDelegate.build()` constructs `Navigator.pages` synchronously
   (`micro_router.dart:210`), `currentConfiguration` is read synchronously, and the parser
   already returns a `SynchronousFuture` (`micro_router.dart:59`). Async effects (gates,
   `loadLibrary`) must stay *inside* the mounted page, exactly as `_DeferredMfeRoute` does
   today. The draft's own open question answers itself: yes, two phases.
2. **The eager descriptor is load-bearing, not an optimization.** Deep-link chain building
   (`Matched.chain` replacing `hostStackFor`) must work *before any chunk downloads* (and
   again at state restoration). Therefore matching must run against descriptors alone; the
   loaded subgraph only supplies builders. This resolves the drift question (derive both
   from one codegen pass + runtime consistency assert) but constrains the design more than
   the draft acknowledges.
3. **Page/entry reconciliation is the hard problem, and the draft doesn't mention it.**
   The delegate caches one `Page` per `_StackEntry` (`entry.page ??= _buildPage(entry)`,
   `micro_router.dart:210`) and removal matching uses `identical(e.page, page)`
   (`micro_router.dart:212–214`). `buildPage`'s own doc says "The page type for a given key
   must stay stable while the page is on the stack" (`micro_federation_registry.dart:413–414`).
   If `Matched.chain` rebuilds frames per resolution, naive adoption remounts every route
   and destroys MFE state. A diff-by-location reconciler is a first-class deliverable.
4. **Limit the "bidirectional guarantee" to canonical mounts.** For DAG nodes it is not
   achievable in general (section 4 below).
5. **Cut shells, `recursive`, bundle budgets and the dashboard panel to M18.** None has a
   consumer in the current app, and shells alone force the chain-as-tree redesign.

## 2. Design soundness vs the Flutter Router contract

- **Sync parsing.** Agreed with the code: `MicroRouteInformationParser` is effectively sync
  and should stay so. The `MicroRouteConfiguration` should remain the Router's `T`; graph
  resolution belongs in the delegate, with structure (chain of frames, bound params,
  applicable gates, deferred boundaries crossed) computed synchronously from descriptors,
  and effects deferred into each frame's widget (the `_DeferredMfeRoute`/`FutureBuilder`
  pattern, `micro_federation_registry.dart:551–611`). Note the registry already does this
  split implicitly: `_evaluateGuardsSync` fast-paths synchronous guard answers
  (`micro_federation_registry.dart:492–502`) and falls back to an async in-page path
  otherwise. The graph should formalize, not discard, that fast path — a `Rejected` with a
  sync gate must produce the rejection page without a loading flash, matching the "guard
  blocks without loading" tests.
- **Restoration.** Two ids are in play: the page `restorationId` is `'micro-page-$location'`
  (`micro_router.dart:226`) and `MicroRestorableState.restorationId` derives from
  `ModalRoute.of(context)?.settings.name` (`micro_restoration.dart:32–36`). Both are
  location-keyed, which is why `restartAndRestore` works: the URL restores,
  `setNewRoutePath` → `stackBuilder` deterministically rebuilds the stack, and state
  rebinds by location. The graph preserves this **iff** (a) resolution is deterministic and
  descriptor-only at restore time (chunks are not loaded after process death), and (b)
  every frame's `Page.name` remains the full location. If `mfe(...)`/gate wrapper nodes
  start minting their own settings or frame names, `MicroRestorableState` silently changes
  ids and state is lost with no test failure except the existing `restartAndRestore` test —
  keep that test as the gate. Shells break this scheme outright (see section 3).
- **Page identity/caching.** As above: the delegate must keep `_StackEntry`-per-location,
  diff the newly resolved chain against existing entries (reuse pages for the common prefix
  by location), and only instantiate pages for new frames. Also preserve the page-*type*
  stability rule: today a deferred first mount is a `MaterialPage` wrapping
  `_DeferredMfeRoute` and is never rebuilt into a `MicroPage` after load because the entry
  caches it. A graph that re-resolves and swaps in the loaded module's transition-aware
  page for the same key violates the documented constraint. (Side effect the tests codify:
  "Deep-linked pages are deferred on cold start, so they use the platform's default
  MaterialPageRoute transition" — `federation_integration_test.dart:412–414`. Fixing that
  is a *behavior change*, not a refactor; don't do it silently in step 2.)
- **Browser-back truncation.** `setNewRoutePath` truncates to an existing entry so "its MFE
  state survives" (`micro_router.dart:173–187`). The graph equivalent: resolve the chain
  for the incoming location, then if it is a prefix of the current entry list (by
  location), truncate; otherwise replace with common-prefix reuse. Spell this out in M17.2;
  it's easy to lose and only the deep-link back test catches it.
- **Pageless legacy `pushNamed`.** `Navigator.onGenerateRoute: registry.onGenerateRoute`
  (`micro_router.dart:218`) is synchronous `Route<dynamic>?` by Flutter contract — another
  reason matching must be sync. It is still exercised by tests
  (`federation_integration_test.dart:263`, the `useRouter: false` test at line 522) and by
  `MicroNavigation`'s fallback. The adapter must keep this entry point for the full
  back-compat window; it cannot be "implemented over the graph" if the graph is async.

## 3. Shells: list vs tree

A flat `List<RouteFrame>` cannot express shells. A shell owns a nested `Navigator` whose
pages are a *separate* list; the root Navigator sees one page. You need either a tree
(`RouteFrame` with child frames) or a scope-tagged flattening, which is a tree in disguise.
Consequences:

- Restoration: each nested Navigator needs its own `restorationScopeId` (today there is
  exactly one, `micro_router.dart:208`), derived from a stable node id, and
  `MicroRestorableState`'s `ModalRoute` lookup now finds the *inner* route — its
  `settings.name` must still be the full location or ids collide across tabs.
- URL round-tripping becomes lossy: a URL encodes one active leaf path, not the parallel
  stacks of inactive tabs. `currentConfiguration` must pick the active leaf; inactive-tab
  state survives only in memory/restoration buckets, not in the URL.
- Back-button routing needs `ChildBackButtonDispatcher` plumbing the delegate doesn't have.

**Recommendation:** keep `Matched.chain` a list in M17 and move `shell(...)` to M18
wholesale. Designing the sealed `NodeOutcome` so `Matched` can later carry a tree (e.g.,
keep `chain` but make `RouteFrame` capable of children) is cheap insurance; implementing
shells now is not.

## 4. The DAG claim and `locate()`

Parsing direction is fine: nodes-as-values under two parents resolve unambiguously because
the *path being consumed* selects the parent. Printing is where the claim breaks. If the
checkout node is mounted under `/dashboard/checkout` and `/catalog/product/:id/checkout`,
`locate(CheckoutNodes.cart(...))` has two valid answers — and the second needs a
`productId` the address doesn't carry. So:

- The "bidirectional guarantee" (`resolve(locate(a, p)) == a` **and** `locate` total) is
  achievable only for nodes with a unique root path, i.e. tree nodes. For DAG nodes,
  `locate` is either partial, ambiguous, or parameter-incomplete.
- Fix: require the host composition to mark exactly one mount per address **canonical**
  (others are aliases/secondary mounts); `locate` returns the canonical URI and must fail
  at composition time if the canonical mount's path requires params absent from the address
  schema. Optionally `locate(address, via: parentAddress)` for explicit secondary paths.
  The INV-07/validation layer should flag an address with >1 mount and no canonical
  designation.
- Weaken the acceptance criterion: `locate` round-trips with `resolve` *for canonical
  mounts*; `resolve(aliasUri)` reaching the same node is tested separately. Also note
  `redirect`/`alias` nodes already break strict `locate(resolve(uri)) == uri`, so the
  guarantee should be stated in the `resolve ∘ locate` direction only.

## 5. Contract node addresses: concrete syntactic form

Reality check against the extractor: `ContractSurface` captures only (a) `static const
String` fields keyed `Class.field` (`contract_surface.dart:128–135`), (b)
unnamed-constructor params of `final` non-abstract classes (`:122–124`), (c) sealed roots
and their subclasses. Today's `CheckoutRoutes.cart(String cartId) => '$prefix/$cartId'` is
a **static method and is invisible to the lock** — only `CheckoutRoutes.prefix` is
captured. So "addresses join the INV-06 surface" requires a form the extractor already
understands, or new extraction code. The form that needs *zero* new extraction:

```dart
// in contracts/checkout_contract (pure Dart; marker lives in mfe_annotations)
sealed class CheckoutNode implements MicroNodeAddress {}

final class CheckoutCartNode extends CheckoutNode {
  static const String nodeId = 'checkout.cart';   // lands in `routes` map
  final String cartId;                             // lands in `leaves` params
  const CheckoutCartNode({required this.cartId});
}
```

- INV-02 holds: pure Dart, `MicroNodeAddress` is a marker interface in `mfe_annotations`
  (like `MicroIntent`).
- INV-06 holds *for free*: the `nodeId` string is a `static const String` → already diffed
  as a route constant (removal/value change = breaking, `contract_surface.dart:311–318`);
  constructor params are already diffed (renamed/removed param = breaking, new required
  param = breaking, `:343–368`). Renaming a param is a breaking change, exactly as the
  draft wants.
- INV-03: extend `_isContractMarker` (`lint_rules.dart:302–303`) to include
  `MicroNodeAddress` so the sealed/final discipline applies to address hierarchies too.
- The host binds `nodeId` → node in composition; `locate` takes the typed address instance.
  Do **not** put path templates in the contract — the URI shape is host composition's
  business (and keeping it out is what makes aliasing/remounting possible without a
  contract major bump).

Judgment: making addresses INV-06 surface is coherent and nearly free with this encoding.
A plain `static const String` path-template (the alternative) is *not* sufficient because
typed params wouldn't be diffed.

## 6. Deferred loading framework

- **Build on `ensureLoaded`, don't beside it.** The single-flight map
  (`micro_federation_registry.dart:287–309`), pre-load `requires` check (`:300–304`) and
  post-`loadLibrary` `loadedRequires` check (`:314–317`) plus exactly-once `registerOnBus`
  are correct and tested (`registerOnBusCount == 1` assertions). Policies/prefetch must
  funnel through this choke point or you reintroduce double-registration. Preserve the
  ordering guarantee: gate/contract rejection **before** `loadLibrary` (the guard tests
  assert `isLoaded == false` after rejection — `federation_integration_test.dart:243, 453`),
  `loadedRequires` after.
- **Retry:** note `ensureLoaded` already *permits* retry — a failed load clears
  `_pendingLoads` via `whenComplete` and never populates `_modules`, so the next call
  re-invokes `loadLibrary`. Retry/backoff therefore belongs inside the `MfeLoader` wrapping
  `manifest.loadLibrary`, not in the registry. One trap: a concurrency-limited prefetch
  queue must never delay an on-demand navigation load behind queued prefetches (priority
  inversion) — on-demand bypasses or preempts the queue.
- **fake-async gotcha:** the "first `loadLibrary` only" problem (`main.dart:100–103`,
  CLAUDE.md gotchas) means any new async layer with `Future.delayed` backoff needs an
  injectable clock and the proposed fake loader. The loader abstraction is the right
  mitigation and should be the *first* loader task, not an afterthought — otherwise every
  M17.5 test fights the fake clock. `loadLibrary` is already an injected field on the
  manifest, so the seam exists.
- **Descriptor drift:** acceptable. Both artifacts come from one codegen pass over the same
  annotations; drift is only possible via stale `.g.dart`, which the M13 `codegen:check`
  gate already fails. Add the proposed load-time assert (compare descriptor skeleton
  against `graph()` in debug mode) and a unit test per MFE; that closes it.
- **CI budgets:** deferred parts emit separate `.part.js` files so a size check is
  mechanically easy, but the "leaked eager import" check is better done as a cheap lint
  first: on the unresolved AST, an `ImportDirective` of a `*_mfe` package from `apps/*`
  without `deferredKeyword` is detectable today with ~20 lines in `lint_rules.dart`. Ship
  that in M17; ship byte budgets in M18.
- **Telemetry:** load spans don't fit `MicroTraceSpan` (intent-shaped: `intentType`,
  `ownerMfe`, dispatch outcome). Either generalize the span type (breaking for
  `InMemoryTelemetrySink` consumers/dashboard) or add a parallel `MfeLoadReport` stream.
  Prefer the latter for M17; dashboard panel in M18.

## 7. Migration order and back-compat

Steps 1–3 and 5–7 are ordered correctly. Step 2's "no behavior change; all current tests
stay green" is achievable **only** under these constraints, which the draft should state
as hard requirements:

- **Matching precedence:** `manifestForRoute` is first-registered-wins over prefix matching
  (`micro_federation_registry.dart:240–245`), and `'/'` is a documented match-everything
  prefix (`:75`). The synthesized adapter graph must be `oneOf` in registration order with
  prefix semantics — switching to `mostSpecific`/trie in step 2 silently changes which MFE
  claims overlapping routes. The specificity flip belongs in step 4 with explicit tests.
- **Not-found precedence:** a route a manifest *claims* but the loaded module doesn't match
  falls to `registry.buildNotFound`, never to `hostPageBuilder` (`micro_router.dart:227–241`,
  `micro_federation_registry.dart:454–459`). Easy to invert in a graph where the MFE
  subtree returns `NoMatch` and a sibling host node then matches.
- **Deferred transition behavior:** keep "first deferred mount = MaterialPage + in-page
  loading"; resolving-then-building after load changes observed transitions and the
  comment-documented behavior at `federation_integration_test.dart:412–414`.
- **`stackBuilder`:** `hostStackFor` and its unit test (`federation_integration_test.dart:353–366`)
  must survive until step 4; the graph chain must not take over stack expansion in step 2.
- **Pageless path:** `onGenerateRoute` must remain a sync adapter through the whole window.

Two ordering notes: (1) delete the `useRouter: false` legacy navigator first — its own
comment says "removed after M15" (`main.dart:145–146`) yet it's still tested
(`federation_integration_test.dart:522`); removing it shrinks the adapter surface you must
keep green. (2) Step 8 (`MfeManifest` removal) should be explicitly M18 — step 4 already
deletes the host's *use* of manifests, which is enough payoff for M17.

The adapter-over-manifests claim is realistic with those constraints; budget real time for
the reconciliation work in step 2 since it's where state-survival regressions will surface.

One more correction: "INV-07 static graph lint" as drafted cannot work the way INV-01..05
do. `mfe_lints` runs on the **unresolved AST** (`lint_rules.dart:32–34`); the composed
graph exists only at runtime in host code built by a DSL — syntactically opaque. The
workable shape is the `contract.lock.json` pattern: codegen emits a machine-readable
descriptor sidecar (e.g. `*.graph.json`) per MFE, `MfeWorkspaceScanner` cross-checks the
set (id clashes, overlap, dangling addresses) plus a runtime `graph.validate()` in debug
mode and a host test. Non-consuming recursion is a *resolver* invariant (reject any step
that consumed no input), not a lint.

## 8. Scope: cut list and task breakdown

**Cut from M17 (move to M18):** `shell(...)` and chain-as-tree; `recursive(maxDepth:)` (no
category tree exists anywhere in the app today); `mostSpecific` as default (ship `oneOf`,
add `mostSpecific` as opt-in); `prefetchNear(k)` and parallel deep-link prefetch; Android
deferred components; Mermaid export; dashboard "MFE bundles" panel; CI byte budgets (keep
only the eager-import lint); `MfeManifest` removal; DAG *multi-mount* `locate` semantics
(DAG resolution falls out of nodes-as-values and costs nothing; secondary-mount
`locate(via:)` can wait).

**Keep in M17:** sync-match/async-commit core + combinators
(path/param/oneOf/query/page/transparent/redirect/mfe); gates; generated subgraph + eager
descriptor + consistency check; host composition replacing manifests and `hostStackFor`;
contract node addresses + canonical `locate`; loader with retry/backoff, load states, load
reports, fake-loader harness; validation (runtime + scanner) + the two small lints.

**Proposed tasks (M13–M16 cadence of ~5):**
- **M17.1** `micro_node.dart` core: sync match / async commit, cursor, sealed
  outcomes/combinators (no shell/recursive), gates, depth + non-consuming-step guard; pure
  unit tests.
- **M17.2** Delegate integration: manifest-synthesized adapter graph (ordered prefix
  semantics), entry/page reconciliation by location, truncation preserved; delete
  `useRouter: false`; all existing tests green.
- **M17.3** Codegen: `graph()` + eager descriptor + `*.graph.json` sidecar +
  descriptor/graph consistency assert; emitter unit tests.
- **M17.4** Host composition DSL + contract node addresses + canonical `locate()`; delete
  `hostStackFor` and host manifests; port deep-link/restoration/guard tests.
- **M17.5** `MfeLoader`: retry/backoff with injectable clock, load-state stream, load
  reports to telemetry, fake-loader test harness; policies = `onDemand`/`eager`/
  `prefetchWhenIdle` only.
- **M17.6** Enforcement: `MicroNodeAddress` in INV-03/INV-06 surface, workspace graph
  validation (id clash/overlap/dangling), non-deferred-import lint; docs +
  CLAUDE.md/AGENTS.md; deprecation annotations on the three legacy federation methods.

## 9. Risks, ranked

1. **Async resolution breaks the Router contract** (sync parse, sync `pages`, sync
   `onGenerateRoute`). *Mitigation:* two-phase design in M17.1. *Test:* an already-loaded
   route resolves to the correct stack in a single `pump()` with zero timer turns.
2. **Page identity churn destroys MFE state** on re-resolution. *Mitigation:* reconcile
   entries by location; never rebuild a cached page. *Tests:* existing `restartAndRestore`
   quantity test, plus a new test asserting `identical` `Page` instances across a
   `notifyListeners` cycle and across `setNewRoutePath` truncation.
3. **Silent matching-precedence change** during the adapter phase (prefix order →
   specificity). *Mitigation:* `oneOf`-in-registration-order adapter; flip in M18.
   *Test:* two overlapping synthetic manifests, assert first-registered wins through the
   adapter.
4. **Descriptor/real-graph drift.** *Mitigation:* single codegen pass, debug-mode load
   assert, `codegen:check` gate. *Test:* per-MFE unit test diffing descriptor skeleton vs
   `graph()`.
5. **fake-async vs new async layers** (backoff timers, load states). *Mitigation:*
   injectable clock + fake loader in M17.5 before any policy work. *Test:* retry sequence
   fully driven by `FakeAsync.elapse`.
6. **Restoration id scheme silently changes** if frames stop carrying the full location as
   `settings.name`. *Mitigation:* contract-test that every emitted frame's page `name`
   equals the full location. *Test:* existing restoration test + a unit test on frame
   naming.
7. **`locate()` ambiguity on multi-mounted nodes.** *Mitigation:* canonical-mount
   requirement enforced at composition time; validation flags unmarked multi-mounts.
   *Test:* round-trip `resolve(locate(a,p))` for every generated address, scoped to
   canonical mounts.
8. **Scope creep** — the draft is two milestones. *Mitigation:* section 8 cut list; make
   M18 an explicit epic now so shelled items have a home.

## 10. Answers to the draft's open questions (section 6)

1. **`FutureOr` resolve?** No — split match → commit. Matching (structure, params, chain,
   which gates/deferred boundaries apply) must be synchronous against descriptors; gates
   and loads execute inside the mounted frame, preserving the existing sync-guard fast path
   and the sync `onGenerateRoute`/`SynchronousFuture` contracts.
2. **Sealed vs `custom`.** Sealed core is right. `custom` must declare, as *data*:
   consumed-segment pattern(s) (or "consumes nothing"), whether it emits a frame, child
   references, and its contribution to `locate` (a print function or "not locatable").
   Anything it can't declare statically makes it invisible to validation/prefetch —
   document that `custom` nodes are excluded from the overlap lint and from prefetch
   planning, and are a composition-time warning.
3. **`oneOf` vs `mostSpecific`.** `oneOf` (ordered, first-match, deterministic by
   construction) as the default and the only one in M17 — it's what the current registry
   does (`manifestForRoute` registration order). `mostSpecific` needs a specified total
   order (literal > typed param > wildcard, longer consumption wins, declaration order as
   tiebreak) and is an opt-in M18 feature with its own tests.
4. **Where do addresses live?** As `final` leaf classes with const unnamed constructors
   plus a `static const String nodeId`, under a `sealed` root implementing a pure-Dart
   `MicroNodeAddress` marker in `mfe_annotations` (section 5). This reuses the existing
   lock extraction verbatim and keeps INV-02; no path templates in contracts.
5. **Does `Matched.chain` need to be a tree?** For shells, yes — which is the argument for
   deferring shells to M18. Keep the list in M17; shape `RouteFrame` so it can grow
   children without breaking the sealed outcome API.
6. **Does the descriptor duplicate the graph?** It duplicates the *skeleton*, unavoidably —
   and must, because matching/chain-building/restoration all have to run before any chunk
   loads, so the descriptor is the matching authority, not a cache. Drift is controlled by
   emitting both from one codegen pass, the debug-mode load assert, and the existing
   `codegen:check` CI gate. Workable.
7. **Back-compat window.** `handleRoute`/`onGenerateRoute`/`buildPage` on `MicroAppModule`:
   deprecated in M17, removed in M18. `MfeManifest` + registry routing surface: host stops
   using them in M17.4, removal is M18. The registry's pageless `onGenerateRoute` (sync
   `Route?`) survives the entire window because `MicroNavigation`'s non-router fallback and
   legacy `pushNamed` depend on it. Delete `useRouter: false` at the start of M17, not the
   end.
8. **fake-async risk.** Real, and concentrated in the loader, not the resolver (the
   resolver is sync after the two-phase split — that's half the mitigation). The other
   half: injectable clock + fake `MfeLoader` as the first M17.5 deliverable, and keep
   `warmUpFederatedLibraries`-style warm-up in the generated test harness for tests that
   want real bundles.
