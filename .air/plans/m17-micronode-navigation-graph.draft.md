# M17 (v6, FINAL): Typed navigation graph + deferred loading framework, generated end-to-end

Status: **v6 — FINAL.** v5 = architect GO-with-amendments (applied). v6 = maintainer
directive applied: structural bans replaced by the single provable **progress invariant**
(every cycle consumes ≥ 1 segment); recursion is M17-native; liveness findings are
warnings, not errors; no assumed depth limits. Ready to promote to `m17-m18-navigation-graph.plan.md` +
GitHub epics/tasks on maintainer go-ahead.
Reviews: `…review.md` (v1, sound-with-changes), `…review2.md` (v2 delta,
approve-with-changes), `…review3.md` (final, GO-with-amendments).
Prereq: the M13–M16 PR stack (#33–#44) merges to `integration` first.

---

## 1. Goal

One structure — a DAG of typed navigation node specs, composed recursively across MFEs —
answers: what matches this URL, what back stack a deep link opens with, which ACLs/gates
apply, which MFE owns this subtree, and which chunks must be (pre)fetched to render it.
The per-MFE deferred loading framework is built on it. It replaces `MfeManifest`
route/intent duplication and `hostStackFor`.

## 2. Design principles (State Driven Development)

1. **Algebraic data types everywhere.** Every node kind, match result, ACL decision, load
   state and validation error is a `sealed` union with `final` const-constructible leaves;
   every consumer is an exhaustive `switch` (INV-03 extended to graph types). Illegal
   states are unrepresentable.
2. **Structure is data, not closures.** Node specs are `const` values in an **eagerly
   imported** generated library (pure Dart). They are the *matching authority*: URL
   matching, chain building, `locate()`, restoration, validation, lints and prefetch
   planning run against specs alone, before any chunk downloads. Deferred chunks supply
   only widget builders, keyed by node id.
3. **Policy is environment.** Cross-cutting *runtime* behavior (dynamic gates, fault
   reporters, repositories, telemetry) is resolved through the existing `MicroScope`
   parent chain. Static ACL data lives on the specs and mount edges (see §3-ACL for the
   precise split — static evaluation must be decidable with no `BuildContext` and no
   loaded chunks).
4. **Mental model: the widget tree, applied to navigation itself.** The correspondence is
   near-exact and intentional — `MicroNodeSpec` : `Widget` (immutable const description,
   freely shared) :: `NodeKey`/stack entry : `Element` (mounted identity, reconciled by
   key, state-preserving) :: built `Page` + loaded chunk : `RenderObject` (the expensive
   artifact, attached late). The DAG is the widget/element split (one const spec mounted
   under two parents = two NodeKeys, exactly one widget with two elements); scope-chain
   policy is `InheritedWidget`; sync match / async commit is `build()` purity; deferred
   mounts are lazy builders; addresses are `GlobalKey`s; consuming-cycle recursion is a
   builder recursing over shrinking data. The deliberate inversion: Flutter's element
   tree exists only at runtime — ours is const data that exists *before* runtime, which
   is what buys build-time validation, lints, `locate()` and matching-before-download.
5. **Sync match / async commit** (v1 review §1.1). Matching, chain building and static ACL
   evaluation are synchronous pure functions over specs. Effects — chunk loads, genuinely
   async gates — run inside the mounted page (the `_DeferredMfeRoute` pattern). Gates that
   answer synchronously are fast-pathed **pre-page** (formalizing `_evaluateGuardsSync`) so
   a sync rejection never shows a loading flash (v2 review §4).

## 3. Core model (sealed unions)

**Package split (v2 review §5):** `MicroNodeSpec` + subtypes, `PathSegment`/`ParamType`,
`MfeGraphDescriptor`, `MfeLoadPolicy` — and the pure matcher/`locate()`/`validate()`
functions — live in **`mfe_annotations`** (pure Dart; `MicroTransition` already lives
there), so descriptors are importable by headless tooling and the import-whitelist lint is
enforceable. Runtime types that hold widgets/builders (`RouteFrame`, `FrameSource`, page
construction, delegate) live in `mfe_core`.

```dart
// ---- mfe_annotations (pure Dart); instances emitted as const data by codegen ----

/// One navigation node. Sealed: adding a variant (M18 Shell/Recursive) breaks
/// every switch that must handle it — compiler-driven extension.
sealed class MicroNodeSpec {
  final String id;                      // stable, e.g. 'catalog.product'
  final String? parent;                 // ancestry edge; null = subtree root.
  final Set<String> requiredCaps;       // static ACL: capabilities required from here down
}

/// Emits a RouteFrame (a page on the stack).
final class PageNodeSpec extends MicroNodeSpec {
  final List<PathSegment> segments;     // typed pattern, not a string
  final MicroTransition transition;
  final String? restorationPrefix;      // default: full location (keeps M15 behavior)
}

/// Cross-MFE edge: splices the subtree the bound address resolves to.
/// Consumes no segments itself; the target's root consumes next.
final class MountNodeSpec extends MicroNodeSpec {
  final String addressId;               // e.g. 'checkout.cart' (contract-exported)
}

/// Path rewrite (legacy URLs, aliases). Never emits a frame; may not have children.
final class RedirectNodeSpec extends MicroNodeSpec {
  final List<PathSegment> segments;
  final String toNodeId;                // target within the same descriptor
}

/// Frame-less grouping: consumes zero or more segments, binds params, unions
/// requiredCaps, emits NO RouteFrame — the back stack and restoration simply
/// skip it (both key on frame locations). This is what lets a node be defined
/// at any path segment: hang an ACL or a mount at '/catalog' level without a
/// page, group '/v2/...', or wrap children in caps with zero segments. A group
/// never terminates a match, so a childless group is statically dead — a
/// liveness WARNING (ChildlessGroup), not an error. Zero-consumption groups
/// participate in the progress invariant like mounts (§4).
final class GroupNodeSpec extends MicroNodeSpec {
  final List<PathSegment> segments;   // may be empty (pure caps/grouping wrapper)
}

sealed class PathSegment { const PathSegment(); }
final class LiteralSegment extends PathSegment { final String value; }
final class ParamSegment  extends PathSegment { final String name; final ParamType type; }
enum ParamType { string, integer, uuid }   // enum→sealed conversion (regex) is M18,
                                           // compiler-driven; never part of INV-06 surface

/// Per-MFE descriptor: const, pure Dart, eagerly imported by the host.
final class MfeGraphDescriptor {
  final String mfeId;
  /// Defining module library, e.g. 'package:catalog_mfe/catalog_module.dart',
  /// embedded as a plain string literal (scanner-literal safe). The host
  /// builder derives the `deferred as` import + loadLibrary tearoff from THIS,
  /// not from analyzer provenance APIs or filename conventions — the
  /// `foo.descriptor.g.dart → foo.dart` convention is only a consistency
  /// assert in the descriptor builder (review3 A.1).
  final String moduleUri;
  final Map<String, String> requires;   // contract name → semver (INV-06)
  /// Owned intents as CONST TYPE LITERALS, e.g. {StartCheckoutIntent, OneClickBuyIntent}.
  /// NOT strings: the bus and registry key on `Type` (micro_contract_bus.dart,
  /// resolveIntentOwner), and Type.toString() is minified by dart2js in release web
  /// builds — string names would silently kill lazy-load-on-dispatch in production
  /// (v2 review §6.1). Type literals are const; contracts are pure Dart and already
  /// eagerly imported by the host, so this costs nothing.
  final Set<Type> intents;
  final List<MicroNodeSpec> nodes;
  final MfeLoadPolicy defaultPolicy;
}
```

```dart
// ---- resolution: pure match in mfe_annotations; frames in mfe_core ----
sealed class MatchResult {}
final class MatchedChain extends MatchResult {
  final List<RouteFrame> frames;        // root → leaf; THE deep-link back stack
  final RouteParams params;             // typed, bound by ParamSegment
  final Set<String> requiredCaps;       // union along the chain (monotonic)
}
final class NoMatch extends MatchResult {}
final class RedirectTo extends MatchResult { final Uri location; }

final class RouteFrame {
  final NodeKey node;                   // composed identity, see below
  final String location;                // full location; Page.name + restoration key
  final MicroTransition transition;
  final FrameSource source;
}
/// Composed-graph node identity is (mount-instance path, nodeId), NOT bare nodeId:
/// the same descriptor mounted twice yields distinct NodeKeys for locate(),
/// canonical marking and grant attachment (v2 review §3).
final class NodeKey { final String mountPath; final String nodeId; }

sealed class FrameSource {}
final class ReadyBuilder extends FrameSource { final MicroRouteBuilder builder; }
final class PendingChunk extends FrameSource { final String mfeId; }
// Delegate switch: ReadyBuilder → transition-aware MicroPage;
// PendingChunk → MaterialPage wrapping the loading widget (documented M15 behavior,
// now a typed case instead of an accident).
```

```dart
// ---- ACL (capability grant model; monotonic restriction) ----
final class CapabilityGrants { final Set<String> caps; }
sealed class AclDecision {}
final class Granted extends AclDecision {}
final class Denied  extends AclDecision { final Set<String> missing; }

// STATIC evaluation (sync, pre-page, pre-load — no BuildContext, no loaded chunks):
//   effective grants = registry.rootScope.maybeGet<CapabilityGrants>()
//                    ∪ grants declared as plain DATA on mount edges in host composition.
//   An MFE's own module scope NEVER contributes grants to its own static check — the
//   check must be decidable before download by definition (v2 review §4).
//   chain.requiredCaps ⊆ effective grants, else rejection page with no loading flash
//   and zero bytes fetched (isLoaded stays false). Children can only ADD requirements.
// DYNAMIC gates (live session state): FutureOr. The delegate fast-paths synchronous
//   answers pre-page (formalized _evaluateGuardsSync — today's behavior at
//   micro_federation_registry.dart buildPage); only genuinely-async gates defer into
//   the frame (gate before ensureLoaded, preserving isLoaded == false). Resolved from
//   the scope chain at commit time via MicroScopeProvider.
// REACTIVITY (M17 policy, stated to avoid bug reports): grants are read at resolution
//   time only (navigation / deep link / restore). Mutating CapabilityGrants does not
//   re-evaluate the current stack; reactive re-evaluation is M18.
// CallbackRouteGuard → adapter over a dynamic gate (back-compat).
// Capability name constants may be exported by contracts as `static const String`
// → they join the INV-06 surface with zero new extraction (v1 review §5).
```

```dart
// ---- deferred loading ----
sealed class MfeLoadState {}
final class MfeIdle       extends MfeLoadState {}
final class MfeLoading    extends MfeLoadState { final int attempt; }
final class MfeLoaded     extends MfeLoadState { final MicroAppModule module; }
final class MfeLoadFailed extends MfeLoadState { final Object error; final DateTime nextRetryAt; }

enum MfeLoadPolicy { onDemand, eager, prefetchWhenIdle }   // M18: prefetchNear(k)

abstract interface class MfeLoader {        // wraps loadLibrary; injectable clock
  Future<void> load(String mfeId);          // retry/backoff lives HERE, not the registry
  ValueListenable<MfeLoadState> stateOf(String mfeId);
}
// Registry.ensureLoaded stays the single choke point (single-flight, requires-before-load,
// loadedRequires-after-load, exactly-once registerOnBus). Prefetch funnels through it.
// On-demand loads bypass/preempt the prefetch queue (no priority inversion).
// Load events → MfeLoadReport stream (parallel to MicroTraceSpan; dashboard panel M18).
```

```dart
// ---- validation (composition time; scanner checks a subset, see §7) ----
// Two severities, two sealed unions (SDD): ERRORS are soundness violations and
// fail the build / debug assert; WARNINGS are liveness findings (dead or
// shadowed structure) — reported, never fatal. Structural bans that the
// progress invariant makes unnecessary are deliberately ABSENT (no AddressCycle,
// no mandatory canonical, no maxDepth): a DAG traversal handles asymmetry and
// re-entry inherently; we only reject what provably cannot terminate or bind.
sealed class MicroGraphError {}                                    // fail build
final class IdClash           extends MicroGraphError {}           // per-descriptor + sibling addresses
final class DanglingAddress   extends MicroGraphError {}
final class NonConsumingCycle extends MicroGraphError {}           // THE progress invariant: a cycle
                                                                   // composed entirely of
                                                                   // zero-consumption nodes (mounts,
                                                                   // empty groups) can never reduce
                                                                   // the remaining path → unsound.
                                                                   // Cycles that consume ≥1 segment
                                                                   // are LEGAL — that is recursion.
final class RedirectCycle     extends MicroGraphError {}           // redirects RESET the measure (a
                                                                   // new location may be longer), so
                                                                   // consumption bounds nothing —
                                                                   // same reality as HTTP hop caps
final class ParamMismatch     extends MicroGraphError {}           // an EXPLICITLY canonical mount
                                                                   // whose path needs params the
                                                                   // address lacks

sealed class MicroGraphWarning {}                                  // reported, non-fatal
final class ShadowedNode     extends MicroGraphWarning {}          // first-match shadowing analysis:
                                                                   // a node no input can ever reach
                                                                   // (generalizes "duplicate sibling
                                                                   // mount" — two mounts of one
                                                                   // descriptor are fine when
                                                                   // distinguished by groups/segments)
final class UnreachableChild extends MicroGraphWarning {}          // parented under a redirect
final class ChildlessGroup   extends MicroGraphWarning {}          // group that can't terminate
final class AmbiguousLocate  extends MicroGraphWarning {}          // ≥2 param-satisfiable mounts, none
                                                                   // canonical: locate() at call time
                                                                   // throws a typed error for these
```

## 4. Composition, DAG and recursion

- **Within an MFE:** codegen builds the subtree from `@MicroRoute(parent:)` annotations.
- **Across MFEs:** `MountNodeSpec` references a contract **address id**; the host binds
  address → descriptor. Mount resolution is *recursive composition*: resolving
  `/catalog/product/p-2/checkout` walks catalog's specs, hits the mount, splices
  checkout's subtree, continues matching — synchronously over const data.
- **DAG:** the same address mounted under several parents. Parsing is unambiguous — the
  consumed path selects the parent; a DAG traversal handles that asymmetry inherently.
  Composed node identity is the mount-instance-qualified `NodeKey`. Printing is the only
  direction that needs a choice: `locate(address)` returns (1) the explicitly canonical
  mount if marked, else (2) the unique param-satisfiable mount, else (3) throws a typed
  `AmbiguousLocate` error at the call site (the validator pre-warns). `ParamMismatch` is
  an error only for an *explicitly* canonical mount that cannot bind. `locate(via:)` is
  M18. Guarantee direction: `resolve(locate(a, p))` reaches `a`; `resolve(aliasUri)`
  tested separately.
- **Progress & termination (proved, not assumed):** the one structural rule is the
  **progress invariant** — every cycle in the composed graph consumes ≥ 1 path segment
  (`NonConsumingCycle` otherwise, found by contracting zero-consumption nodes). Given
  that, the traversal state (NodeKey, remaining segments) strictly decreases across any
  cycle, so the *unrolled traversal is a DAG by theorem* even where the static graph has
  cycles — and a consuming cycle **is** recursion: category → subcategory, MFE
  re-entering MFE, all M17-native with no special node kind and no `maxDepth`. Depth is
  bounded by the URL's own segment count (real-world URLs cap near 2 KB); the matcher is
  specified iterative, so platform stack depth is not in play. Any depth *limit* is an
  unproven assumption — the plan carries a deep-recursion acceptance test instead, and a
  host-level guard may become an M18 policy knob only with profiling evidence. Redirects
  are the one true exception: `RedirectTo` resets the measure, so `RedirectCycle` stays a
  static error.
- **Definition-site flexibility:** every node is the same const spec data, so nodes may be
  defined per-route in MFE annotations (generated descriptors), inline in the host
  decision record, or in shared pure-Dart packages — all compose through the one matcher,
  `validate()` and `locate()`. `NodeKey` identity, canonical marking and grants are
  composition-time concepts, indifferent to where a spec was written. Guidance:
  multi-segment `PageNodeSpec` patterns remain the default; use `GroupNodeSpec` only to
  attach caps/mounts/grouping at a path level that must not appear in the back stack.
- **Anti-patterns (explicit):** (1) host policy — grants, canonical flags, mounts of
  *other* MFEs — never goes inside an MFE descriptor; mount edges own it. (2) Do not
  fragment one logical page into per-segment `PageNodeSpec`s: one frame per segment
  pollutes the deep-link stack and restoration keys. (3) `GroupNodeSpec` is not a shell —
  no nested-navigator semantics until M18's `ShellNodeSpec`.

## 5. Generated host composition (replaces buildHostRegistry, manifests and hostStackFor)

The host side is generated too. The hand-written artifact shrinks to a **decision record** —
a const `@MicroHost` annotation naming only what cannot be derived: mount edges, canonical
flags, grants, policy overrides and host-owned nodes. A host-side `LibraryBuilder` emits
`<app>.host.g.dart` containing everything mechanical:

```dart
// hand-written (main.dart) — decisions only; descriptors are const, so this is
// a legal const annotation. Loaders are NOT named here (deferred prefixes are
// not const); the generator derives them.
@MicroHost(
  host: [PageNodeSpec(id: 'home', segments: [], transition: MicroTransition.none)],
  mounts: [
    Mount(catalogDescriptor, under: 'home'),
    Mount(checkoutDescriptor, under: 'catalog.product', canonical: true),
    Mount(checkoutDescriptor, under: 'home', grants: {'guest-checkout'}),
  ],
  grants: {'authenticated'},
)
final class ShowcaseApp {}

// generated (<app>.host.g.dart):
//   - `deferred as` import per mounted MFE + eager import of each descriptor
//     (humans never write a deferred import again — the import-leak failure class
//     disappears at the source; the M17.6 lint remains as belt-and-braces)
//   - address → descriptor bindings resolved from MountNodeSpec address ids
//   - the composed MicroApp + registry/loader assembly (builders looked up by NodeKey)
//   - warmUpFederatedLibraries() for tests, fake-loader wiring hooks
//   - a const-evaluated composition: the generator RUNS validate() AT BUILD TIME,
//     fails codegen on any MicroGraphError (collect-all) and prints every
//     MicroGraphWarning — soundness fails the build; liveness informs
runApp(ShowcaseHostApp(app: $ShowcaseAppMicroApp));
```

Derivation notes (feasibility):
- Provenance: the deferred import + `loadLibrary` tearoff come from the descriptor's own
  `moduleUri` field (self-describing data; review3 A.1) — no reliance on analyzer
  provenance APIs or filename conventions (the latter is a consistency assert in the
  descriptor builder). Annotation values are read via source_gen's `ConstantReader`
  (precedent: `MicroSandboxGenerator`).
- `@MicroHost` lives in its **own small library** (`lib/app.dart` → `app.host.g.dart`;
  `main.dart` imports the generated library) so the generator's resolver never sees an
  input that imports its own output on a clean build (review3 A.2).
- **Host-node builder binding:** host `PageNodeSpec`s are pure data; their widgets cannot
  be annotation cargo. The generated composition exposes **one required named builder
  parameter per host page node** (e.g. `\$ShowcaseAppMicroApp(homeBuilder: ...)`) — a
  missing builder is a compile error, per SDD (review3 A.5).
- Build-time validation calls the **same** pure `validate()` the runtime debug assert
  uses (one implementation, no drift) and reports **collect-all** — the codegen failure
  enumerates every `MicroGraphError`; `MicroGraphWarning`s print without failing
  (review3 A.3 + v6 severity split).
- **Escape-hatch parity:** a test composes the same descriptors by hand via the public
  `MicroApp` API and asserts chain-equivalence with the generated composition over a
  fixture URL set; `.host.g.dart` may use only public `mfe_core`/`mfe_annotations` API
  (review3 A.4).
- Build ordering is safe: descriptors are `build_to: source` and committed, so the host
  builder reads them like any dependency source.
- The generated code targets the same public `MicroApp` API — hand-writing the composition
  (skipping `@MicroHost`) remains a supported escape hatch, where `validate()` runs as the
  debug assert + host test instead.
- The sandbox generator becomes a trivial client: a standalone app is a one-mount host.

**Validation upgrade:** with composition available at build time, the §7 scanner-vs-runtime
split improves — `NonConsumingCycle`, `RedirectCycle` and `ParamMismatch` fail the
**build** for `@MicroHost` apps, and every `MicroGraphWarning` is printed there. The runtime `validate()` path stays for hand-written compositions.

## 6. Codegen

- Per MFE, one pass emits BOTH artifacts (zero drift surface beyond a missing builder id,
  asserted in debug + one unit test per MFE):
  - `<module>.descriptor.g.dart` — a **new third builder**
    (`LibraryBuilder(..., generatedExtension: '.descriptor.g.dart')`, precedent:
    `mfe_sandbox_builder` is already a standalone `LibraryBuilder`): an eagerly
    importable library whose **import closure never reaches the module library** (Dart
    defers per import; shared imports land in the main partition — fine for tiny spec
    types, fatal for the module). Allowed imports: `mfe_annotations` + `contracts/*`
    ONLY — enforced by the M17.6 lint. This kills `MfeManifest` (routePrefixes, intents,
    loadedRequires): today those consts live *inside* the deferred library and are
    unreachable before load.
  - builders map in the deferred library: `Map<String, MicroRouteBuilder> builders`.
- **Scanner-literal form (hard requirement, v2 review §2):** the emitter inlines
  everything at generation time; the emitted descriptor is exactly one top-level
  `const MfeGraphDescriptor <name> = MfeGraphDescriptor(...)` where every argument is a
  simple string/int/bool literal, list/set literal, dotted enum or type identifier, or a
  nested spec constructor of the same form — zero references to other declarations, no
  interpolation, no adjacent strings. This is what makes the unresolved-AST scanner able
  to read it (implicit-const constructor calls parse as `MethodInvocation`; the extractor
  matches by name token, the INV-04 trick). Shared const fragments are forbidden in
  descriptors — documented in the emitter; the round-trip test is the guard.
- `GraphDescriptorSurface.fromSources` in `mfe_lints` (sibling of `ContractSurface`,
  ~100–150 lines) parses emitted descriptors; a unit test round-trips emitter output
  through it (the extractor is the emitter's test oracle). Note: the scanner's default
  `*.g.dart` skip must explicitly opt `*.descriptor.g.dart` **in**.
- Contract addresses (v1 review §5 encoding, unchanged): `final` leaf classes with const
  unnamed constructors + `static const String nodeId`, under a `sealed` root implementing
  the pure-Dart `MicroNodeAddress` marker in `mfe_annotations`. INV-02 holds; INV-06
  diffs nodeId and typed params with zero new extraction; `_isContractMarker` extended so
  INV-03 covers address hierarchies.
- Host builder: a fourth builder (`LibraryBuilder`, `.host.g.dart`) reads `@MicroHost`
  (annotation class in `mfe_annotations`), derives imports/loaders/bindings, runs
  `validate()` at build time (fails codegen on any `MicroGraphError`), and emits the
  composed `MicroApp` + test warm-up. Generated deferred imports make the import-leak
  class unrepresentable in generated hosts.
- Back-compat: `$Federation.handleRoute` / `onGenerateRoute` / `buildPage` kept for M17
  (deprecated), removed M18.

## 7. Exhaustiveness map (the SDD contract)

| Sealed union | Switch sites |
|---|---|
| `MicroNodeSpec` | matcher, `locate()`, validator, scanner extractor, (M18 Mermaid) |
| `PathSegment` | matcher, `locate()`, (M18 specificity ranking) |
| `MatchResult` | router delegate, legacy `onGenerateRoute` adapter |
| `FrameSource` | page construction in the delegate |
| `AclDecision` | pre-page sync check, commit gates, rejection page, telemetry |
| `MfeLoadState` | loading page, retry loop, load reports, (M18 dashboard) |
| `MicroGraphError` | `validate()` reporting, scanner lint subset, debug error UI |
| `MicroGraphWarning` | `validate()` reporting (non-fatal), build log, debug UI |
| `MicroNodeAddress` roots | host binding, `locate()` |

INV-03 extended: graph spec and address types must be sealed roots with `final` const
leaves; `mfe_lints` enforces it like contract markers.

**Static-check split (v2 review §6.2):** the workspace scanner (unresolved AST) checks
per-descriptor `IdClash`, descriptor-vs-contract `DanglingAddress`, scanner-literal form,
and the descriptor-import whitelist. `NonConsumingCycle` / `RedirectCycle` / `ParamMismatch` and every `MicroGraphWarning`
depend on host composition and are enforced by `validate()` — at **build time** for
`@MicroHost`-generated hosts (the generator fails codegen), at debug-assert + host-test
time for hand-written compositions. **Lint-coverage asymmetry (stated, not a gap):**
scanner-literal form and `GraphDescriptorSurface` apply only to `*.descriptor.g.dart`;
hand-written/host-inline specs are invisible to the workspace scanner but are fully
checked by `validate()` on evaluated constants (build-time or runtime), which needs no
literal form.

## 8. Hard constraints carried from reviews (v1 §8 + v2 deltas)

- Matching precedence in the adapter phase = **registration order, prefix semantics**;
  specificity ranking is M18 opt-in.
- Not-found precedence: a claimed-but-unmatched route falls to `buildNotFound`, never to a
  sibling host node.
- Page identity: delegate reconciles `_StackEntry`s **by location**; cached `Page`s are
  never rebuilt; page *type* stays stable per key — first deferred mount remains
  `MaterialPage` + in-page loading (typed as `PendingChunk`).
- Browser-back: incoming chain that is a prefix of current entries → truncate; else
  replace with common-prefix reuse.
- Restoration: every frame's `Page.name` = full location (contract test); resolution is
  deterministic over descriptors at restore time.
- Pageless legacy `pushNamed` → sync `onGenerateRoute` adapter survives the whole window.
- Delete `useRouter: false` at the **start** of M17.
- Gate/contract rejection before `loadLibrary` (tests assert `isLoaded == false`);
  `loadedRequires` checked after load, before `builder`.
- **Sync-gate fast path preserved** (v2 review §4): gates answering synchronously are
  evaluated pre-page; sync rejection never produces a loading-flash frame. Through
  M17.2–M17.3, guards stay exactly where they are today (`buildPage` /
  `_DeferredMfeRoute`); M17.2 does not move guard evaluation into the matcher.

## 9. Task breakdown

- **M17.1** Core model: sealed specs/segments/descriptor in `mfe_annotations` (pure) +
  frames/results in `mfe_core`; sync matcher with mount splicing, `NodeKey`
  mount-instance identity, iterative matcher, chain building, `locate()` (canonical →
  unique-satisfiable → typed `AmbiguousLocate`), `validate()` with the error/warning
  severity split (`NonConsumingCycle`, `RedirectCycle`, `ParamMismatch`; warnings:
  `ShadowedNode`, `UnreachableChild`, `ChildlessGroup`, `AmbiguousLocate`);
  `GroupNodeSpec` (frame-less, zero-or-more segments); pure unit tests (DAG two-parent
  resolution, consuming-cycle recursion incl. a 50-level deep URL, `NonConsumingCycle`
  rejection, group caps-union with no frame, single-`pump()` zero-timer resolution of a
  loaded route).
- **M17.2** Delegate integration: adapter synthesizes specs from existing manifests
  (ordered prefix semantics, empty `requiredCaps`), guards untouched in `buildPage`;
  entry/page reconciliation by location, truncation preserved; delete `useRouter: false`;
  **all existing tests stay green**.
- **M17.3** Codegen: third `LibraryBuilder` emitting `.descriptor.g.dart` in
  scanner-literal form with `Set<Type>` intents; builders map; consistency assert;
  `@MicroRoute(parent:)`; `moduleUri` emission + filename-convention assert;
  `GraphDescriptorSurface` round-trip test (extractor = emitter's oracle).
- **M17.4** Generated host composition: `@MicroHost` annotation (own library) + host
  `LibraryBuilder` (deferred imports/loaders/bindings derived from `moduleUri`,
  required-named builder param per host page node, build-time collect-all `validate()`,
  generated warm-up, escape-hatch parity test, public-API-only generated code); contract
  addresses + canonical `locate()`; delete `hostStackFor` and host
  manifests; static capability ACLs end-to-end (root ∪ mount-edge grants;
  nested-restriction test); sync-gate fast path preserved pre-page;
  grants-read-at-resolution-only documented; port deep-link/restoration/guard tests.
  Hand-written `MicroApp` stays a supported escape hatch.
- **M17.5** `MfeLoader`: fake-loader harness + injectable clock FIRST, then
  retry/backoff, `MfeLoadState` stream, `MfeLoadReport`s, policies
  `onDemand`/`eager`/`prefetchWhenIdle`, prefetch-queue preemption test.
- **M17.6** Enforcement + docs: `MicroNodeAddress` in INV-03/INV-06;
  `GraphDescriptorSurface` workspace checks (IdClash, DanglingAddress, literal form,
  import whitelist); non-deferred `*_mfe` import lint **whitelisting
  `*.descriptor.g.dart`**; deprecations; CLAUDE.md/AGENTS.md.

## 10. M18 backlog

`ShellNodeSpec` + chain-as-tree + nested restoration scopes; catalog category-tree demo
(recursion itself is M17-native via consuming cycles); optional depth/resource guard as a
policy knob **only if profiling proves the need**; `mostSpecific` matching; `prefetchNear(k)` + parallel
deep-link prefetch; `locate(via:)`; deny-override ACL evaluator + reactive grant
re-evaluation; regex `ParamType` (enum→sealed, compiler-driven); Android deferred
components; CI byte budgets; Mermaid export (pure-Dart over descriptors); dashboard "MFE
bundles" panel; removal of `MfeManifest` and the three deprecated federation methods.

## 11. Acceptance criteria

- All existing tests green through M17.2 (adapter phase, no behavior change).
- Deep link opens with the chain-derived stack; `hostStackFor` deleted (M17.4).
- DAG: same address mounted under two parents resolves correctly under both (distinct
  `NodeKey`s); `locate()` follows canonical → unique-satisfiable → typed
  `AmbiguousLocate`; `resolve(locate(a,p))` round-trips for every generated address.
- Static ACL: an ungranted capability renders the rejection page with **zero** chunk
  bytes fetched and `isLoaded == false`; a synchronously-rejecting gate shows no loading
  flash; granting at the root flips it; a child mount cannot widen access.
- Lazy-load-on-dispatch works in a **release web build** (Type-keyed intents; no
  dependence on `Type.toString()`).
- Loader: chunk failure → backoff retries driven entirely by `FakeAsync.elapse` → Retry
  UI; `MfeLoadState` transitions exhaustively tested; on-demand preempts prefetch.
- Page identity: `identical` `Page` instances across `notifyListeners` and
  `setNewRoutePath` truncation; `restartAndRestore` suite unchanged.
- Validation: every `MicroGraphError` and `MicroGraphWarning` variant produced by
  `validate()` in a targeted test; for an `@MicroHost` app each **error** fails the build
  and each **warning** is printed without failing (builder test); scanner lint fails on
  IdClash / DanglingAddress / non-literal descriptor / import-whitelist violation; the
  emitter→extractor round-trip test passes.
- Recursion: a consuming cycle (self-referential category graph) resolves a 50-level URL
  with no special casing, bounded only by the URL itself; a zero-consumption cycle fails
  composition (`NonConsumingCycle`).
- Host `main.dart` contains no hand-written `deferred as` import, manifest, or stack
  builder — only the `@MicroHost` decision record and `runApp`.
- `GroupNodeSpec`: resolves with no frame and correct caps union (including a
  zero-segment group); a childless group reports the `ChildlessGroup` warning; back stack
  and restoration keys are unchanged by groups.
- Escape-hatch parity test green; `.host.g.dart` restricted to public API.
- `dart analyze --fatal-infos`, `test:changed`, `lint:invariants`, `codegen:check` green.

## 12. Resolved questions (v2 §12 → v2 review §8)

1. Mount splicing is sync and terminating — settled in v2 via `AddressCycle`, superseded
   in v6 by the progress invariant (`NonConsumingCycle`; see item 6): consuming cycles
   are legal recursion. `NodeKey` identity unchanged.
2. Static caps and adapter-phase guards never meet (empty `requiredCaps` in adapter
   specs; guards stay in `buildPage` until M17.4, which must keep the sync fast path).
3. `ParamType` stays an enum; it never enters the INV-06 surface.
4. v2's four new risks (String intents, scanner overclaim, literal-form fragility,
   descriptor-import leak/lint false-positive) are fixed in this revision.
5. Cadence stays M17.1–M17.6 with the §9 rebalance.
6. (v6, maintainer directive) Structural bans were audited against "real vs assumed":
   `AddressCycle`, mandatory `maxDepth`, group `segments ≥ 1` and error-grade liveness
   checks were proof-convenience, not correctness — replaced by the single progress
   invariant (`NonConsumingCycle`), warning-grade liveness, call-time `AmbiguousLocate`,
   and a deep-recursion acceptance test. `RecursiveNodeSpec` dissolved: recursion is
   ordinary consuming-cycle structure, available in M17. `RedirectCycle` stays an error
   because redirects reset the termination measure.
