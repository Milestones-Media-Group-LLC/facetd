# M18: Navigation Graph Extensions & Ecosystem Completion

*   **Author:** Josh Lambright
*   **Status:** Proposed
*   **Date:** 2026-11-14

--------------------------------------------------------------------------------

## Overview

M18 completes the M17 pure-Dart navigation graph (`mfe_annotations`, `mfe_core`, `mfe_codegen`, `mfe_lints`) so Flutter teams can run federated microfrontends (MFEs) end-to-end on a single compiled graph without dual regex routing, flat-stack shell resets, order-sensitive matching, static-only authorization, sequential deep-link chunk waterfalls, or opaque runtime loading states. This design covers six sequenced delivery slices (`M18.1`–`M18.6`) spanning runtime dispatch, persistent navigation shells, route precedence and disambiguation, reactive capability gates, concurrent and proximity chunk preloading, and ecosystem developer/operator tooling.

## The Problem

M17 introduced `MfeGraphDescriptor`, pure-Dart `match()`/`locate()`/`validate()`, and build-time host composition, yet critical runtime and authoring paths still depend on M16's legacy string-regex router or leave composition primitives incomplete:

1. **Broken non-root mounts and dual-router drift (`M18.1`):** `MicroRouterDelegate` still routes MFE pages through regex `buildPage` and `handleRoute` methods backed by `MfeManifest`, ignoring the resolved `NodeKey` and matched parameters. When an MFE is mounted under a prefix (for example `/shop/checkout/:cartId` instead of `/checkout/:cartId`), compiled regexes reject the mounted path with a 404. Meanwhile, raw string `uri.queryParameters` and path parameters collide/fail type casts in `$ClassFederation.builders`, static `builders` maps lack `this.scope` needed for `MicroBoundary` fault isolation (`INV-05`), and host routes bypass static `evaluate()` checks, `RedirectTo` resolution, and `PageNodeSpec.transition`.
2. **Flat navigation stack destroys persistent shells and recursive back stacks (`M18.2`, `M18.6`):** `MatchedChain` stores flat `NodeKey` lists with a single shared `params` map, while `MicroRouterDelegate` reconciles one flat `Navigator` by full location string. Adding persistent app chrome (bottom tabs, navigation rails, master-detail wrappers) either gets rebuilt on every inner route transition or loses nested restoration buckets and back-button handling. Separately, consuming cycles (such as recursive category trees) hit an infinite expansion loop in `_staticSites()`, drop parameterized ancestor frames due to concrete-vs-symbolic `NodeKey.mountPath` mismatches, overwrite repeated `:id` parameters across hops, and cannot be authored via `@MicroRoute` annotations.
3. **Order-dependent matching and ambiguous multi-mounts (`M18.3`):** Route matching depends on node and descriptor declaration order, and composed host descriptors risk having MFE root routes bypass host wrappers under specificity sorting. Multi-mount `locate()` callers cannot target a specific non-canonical mount without guessing fragile positional `mount_<index>_...` IDs.
4. **Static-only capability checks and additive-only mount grants (`M18.4`):** Capability grants are evaluated only on route push, `MicroRouterDelegate` caches built `Page` instances indefinitely so mid-session revocations leave unauthorized UI rendered, host nodes skip `evaluate()`, and mount edges lack a mechanism to restrict or deny inherited capabilities along guest/restricted subtrees.
5. **Sequential loading waterfalls, backoff stalls, and missing production observability (`M18.5`, `M18.6`):** Deep links spanning multiple deferred MFEs fetch chunks sequentially inside route widgets instead of concurrently up front; nearby next-step routes cannot be warmed cleanly without eagerly loading at startup or bypassing ACL/guard zero-byte protections; sleeping retry backoffs block urgent user navigations; and operators lack a unified live bundle status/retry panel, structured navigation/load telemetry, and Mermaid graph export.

## Goals

*   **G1 — Single-Authority `NodeKey` Dispatch & Clean Core (`M18.1`):** Eliminate `MfeManifest`, `matchManifests`, `handleRoute`, `onGenerateRoute`, regex `buildPage`, and ignored `@PathParam.pattern` regex fields. Dispatch both loaded and deferred routes directly by `NodeKey`, coerce typed `@QueryParam`s safely without overwriting `@PathParam`s, isolate every node route in a `MicroBoundary(scope: scope.createChildScope())` enforced by an updated `MfeLinter` `INV-05` rule, follow `RedirectTo` chains, honor `PageNodeSpec.transition` on host routes, and migrate `.sandbox.g.dart` generation plus all existing test suites cleanly.
*   **G2 — Cycle-Safe Graph Indexing & Per-Frame Parameters (`M18.1` Foundation):** Eliminate `_staticSites()` stack overflow on consuming cycles, align `NodeKey.mountPath` lookup semantics between matching and static site resolution, capture per-frame concrete locations and parameters on `MatchedChain` (`MatchedFrame`), eliminate quadratic per-step cloning in `_MatchSearch`, and report exact owning MFE IDs even when separate descriptors share a `nodeId`.
*   **G3 — Persistent Nested Navigation Chrome (`M18.2`):** Introduce pure-Dart `ShellNodeSpec` (`INV-02`, `INV-07`) with `MicroShellBuilder`, preserve shell widgets and `RestorationBucket`s across child navigation, dispatch hardware Back / `pop()` to inner shell navigators before outer routes, and keep all pushes synchronized through root `MicroRouterDelegate` URL state.
*   **G4 — Deterministic Specificity & Explicit `locate(via:)` (`M18.3`):** Isolate composed top-level entry roots behind host composition, evaluate sibling precedence deterministically (`LiteralSegment > {ParamType.integer, ParamType.uuid} > ParamType.string`) across zero-segment wrappers, keep `_shadows()` warnings consistent with matching precedence, and support explicit `locate(addressId, via:)` with stable host-generated mount identifiers.
*   **G5 — Reactive Mid-Session Authorization & Subtree Restriction (`M18.4`):** Keep `CapabilityGrants` pure Dart (`INV-02`) backed by a single reactive grant store in `mfe_core`, re-evaluate cached stack entries immediately when grants change without breaking unaffected `Page` identity or leaving `Navigator.pages` empty, enforce `evaluate()` on host pages, and support mount-edge restriction/denial (`deniedCaps`) enforced monotonically before chunk downloads.
*   **G6 — Concurrent & Proximity Preloading (`M18.5`):** Parallelize deep-link chunk downloads for ACL- and sync-guard-verified frames via `FrameSource`/`PendingChunk`, warm permitted 1-hop targets via pure-Dart `nearbyMfeIds` planning (`prefetchNear`), cap speculative background prefetches to single attempts, and allow urgent `onDemand` requests or operator retries to preempt armed retry backoff timers.
*   **G7 — Operator Tooling, Recursive Catalog & Telemetry (`M18.6`):** Ship structured navigation and load-lifecycle telemetry (including composed `NodeKey`/`shellId` fault context), add a live MFE Bundles panel (idle + active states, policy, latency/reason telemetry, immediate retry) to `apps/host_shell`, support recursive `/catalog/category/:id/...` routing in `features/catalog_mfe` (`catalog_contract` `1.2.0` lock update), provide sanitized Mermaid graph export (`toMermaid`), and synchronize `AGENTS.md`, `CLAUDE.md`, `.context/kanban/board.yaml`, and `@MicroRoute` documentation.

## Non-Goals

*   **Play Store Android Dynamic-Feature Gradle/SDK Builds in Workspace CI:** No unverified Android multi-module dynamic-feature Gradle projects, Play Core SDK platform channels, or user-confirmation split-download UI will be coupled into `mfe_core` or `apps/host_shell` (downstream hosts plug in custom split installers via the pure-Dart/async `MfeChunkInstaller` seam or per-MFE `loaders` overrides).
*   **Arbitrary Runtime `RegExp` `ParamType` Validation:** `ParamSegment` retains the closed `enum ParamType { string, integer, uuid }` so descriptors remain `const` for AST scanning (`INV-07`) and `ShadowedNode` containment remains decidable.
*   **Unprofiled Matcher `maxDepth` Configuration Knobs:** `_MatchSearch` is iterative and bounded by URL segment count under `NonConsumingCycle`; artificial depth caps are deferred unless profiling demonstrates frame-budget pressure at the Flutter `Navigator` layer.
*   **Contract Bus Handler ACL Revocation:** Mid-session grant updates govern navigation UI visibility and chunk fetching; already-registered `MicroContractBus` intent handlers are not automatically unregistered on UI grant revocation (Dart deferred libraries cannot be unloaded at runtime).
*   **Deferred Byte-Budget Compilation on Every `integration` Topic PR:** Heavy `flutter build web --dump-info` byte-budget verification runs only on merges/pushes into `main` rather than slowing topic-branch CI against `integration`.

## Open Questions

None. All open architectural questions raised during brainstorming were resolved with the author (Decisions 1–7 below) and folded into the **Technical Plan**.

## Critical User Journeys (CUJs)

### CUJ 1: Host App Mounts an MFE Under a Custom Prefix Without Code Changes to the MFE (`M18.1`)

*   **Given**: `checkout_mfe` declares `@MicroRoute('/checkout/:cartId')` with an optional `@QueryParam('fault') bool fault = false`, compiles a pure-Dart descriptor (`checkout_module.descriptor.g.dart`), and exposes zero regex routing methods. `host_shell` mounts `checkout.cart` under `/shop` (`requiredCaps: {'authenticated'}`), with `authenticated` granted.
*   **When**: A user or deep link navigates to `/shop/checkout/cart-42?fault=true`.
*   **Then**: `graph.match()` resolves host `home` → `MountNodeSpec` → `CheckoutModule.checkoutPage` with path parameter `cartId = 'cart-42'` and typed query parameter `fault = true` (without allowing `?cartId=...` to override the path segment); `MicroRouterDelegate` loads the deferred chunk through `_DeferredMfeRoute` inside `MicroBoundary(scope: scope.createChildScope())`, renders the fault card contained inside `MicroBoundary` without crashing the host shell, and disposes the child scope on pop.

### CUJ 2: Deep Link Inside a Persistent Shell With Tab Navigation and Back Unwinding (`M18.2`)

*   **Given**: `host_shell` defines a `ShellNodeSpec` (`MicroShellBuilder`) wrapping nested child mounts (`/catalog` and its child `/catalog/product/:productId`), while `/checkout/:cartId` sits outside the shell as a full-screen route on the root `Navigator`.
*   **When**: The user opens a deep link to `/catalog/product/p-2`, switches shell routes, pushes `/checkout/c-1`, pops back into the shell, and presses the system Back button.
*   **Then**: On deep link entry, the shell `Page` wraps a nested `Navigator` holding `[catalog, product(p-2)]` without reconstructing the shell widget or losing its `RestorationBucket` across inner transitions; pushing `/checkout/c-1` renders full-screen over the shell on the root `Navigator`; pressing system Back pops `/catalog/product/p-2` inside the shell back to `/catalog` rather than closing the app or unmounting the shell.

### CUJ 3: Route Precedence Independence & Disambiguated Multi-Mount `locate(via:)` (`M18.3`)

*   **Given**: `catalog` declares `:productId` ahead of literal `/catalog/featured`, and `host_shell` mounts `checkout.cart` under both a guest root mount and a member mount (one marked canonical, both with stable IDs).
*   **When**: Users navigate to `/catalog/featured` and code calls `locate(CheckoutCartAddress.nodeId, via: guestMountKey, params: {'cartId': 'c-9'})`.
*   **Then**: `/catalog/featured` matches the literal route regardless of declaration order, composed host wrappers remain unbypassed by raw MFE roots, and `locate(via:)` returns the exact URI for the guest mount (failing loudly with a typed graph error if `via:` is incompatible or lacks required parameters).

### CUJ 4: Mid-Session Capability Revocation & Guest Subtree Restriction (`M18.4`)

*   **Given**: A signed-in user holds `authenticated` and `vip` grants and has navigated onto a `vip`-gated route (alongside an ancestor/sibling frame), while a guest mount uses `maskCaps` to strip inherited privileges and another mount uses `deniedCaps` to block suspended capabilities.
*   **When**: An auth state listener revokes `vip` mid-session via the reactive grant controller in `mfe_core`, or the user navigates through a masked or denied mount.
*   **Then**: Cached pages whose `AclDecision` flipped are invalidated and reconciled according to the configured `CapabilityRevocationStrategy` without rebuilding unaffected `Page`s or emptying `Navigator.pages`; attempting to navigate to restricted guest or explicitly denied subtrees is rejected statically before fetching any deferred chunk (`isLoaded == false`), and telemetry records missing vs. explicitly denied capabilities.

### CUJ 5: Multi-Chunk Deep Link Parallel Load, 1-Hop Proximity Prefetch, & Preemptible Backoff (`M18.5`)

*   **Given**: A deep link traverses two unloaded, ACL-permitted deferred MFEs (`MfeA` → `MfeB`) whose sync guards pass, while a third restricted neighbor `MfeDenied` fails ACLs and an active screen connects 1 hop away to `MfeC` (`prefetchNear`).
*   **When**: The app opens the deep link, settles on `MfeA`, and later the user explicitly navigates (`onDemand`) or clicks "Retry" in the Dashboard while a background prefetch failure timer is armed.
*   **Then**: `MfeA.loadLibrary()` and `MfeB.loadLibrary()` both begin concurrently on entry without a sequential spinner waterfall; once settled, permitted 1-hop `MfeC` enqueues at idle priority capped at 1 attempt while `MfeDenied` remains `isLoaded == false`; pressing `onDemand` or manual Retry preempts any sleeping prefetch backoff timer immediately.

### CUJ 6: Operator MFE Bundles Panel, Recursive Category Browsing, & Mermaid Export (`M18.6`)

*   **Given**: `apps/host_shell` embeds a live Dashboard Bundles panel and `catalog_mfe` defines recursive nested categories (`/catalog/category/:id/...`) declared against `catalog_contract` `1.2.0`.
*   **When**: The operator inspects the Dashboard Bundles panel, opens `/catalog/category/electronics/category/audio/product/p-2`, or exports the composed graph via `toMermaid(...)`.
*   **Then**: Every registered MFE (starting from `MfeIdle`, across `MfeLoading`, `MfeLoaded`, and `MfeLoadFailed`) renders live state, active load policy, latency/trigger provenance, and an operational retry control; the recursive deep link constructs three distinct frames (`electronics` → `audio` → `p-2`) with non-collapsing ancestor params and `validate()` completes with zero errors; and `toMermaid(...)` produces valid Mermaid syntax connecting host shells, mounts, redirects, and cycles.

--------------------------------------------------------------------------------

## Technical Plan (Architecture)

M18 evolves the M17 pure-Dart navigation graph and Flutter runtime in six ordered slices (`M18.1` → `M18.2` → `{M18.3, M18.4}` → `M18.5` → `M18.6`) while preserving all workspace invariants (`INV-01`..`INV-07`).

### Resolved Architectural Decisions (Decisions 1–7)

| ID | Area | Resolved Decision |
|---|---|---|
| D1 | `ShellNodeSpec` Navigation (`M18.2`) | Dual-mode `ShellNodeSpec`: single shared nested `Navigator` (`branches: const []`) by default, plus optional stateful lazy per-branch `IndexedStack` slots when branches are declared. |
| D2 | Mount Negative ACLs (`M18.4`) | Dual explicit sets: `maskCaps` subtracts inherited subtree grants along the mount; `deniedCaps` rejects subjects holding a banned capability across root, scope, or mount grants. |
| D3 | Mid-Session Revocation (`M18.4`) | Configurable `CapabilityRevocationStrategy` strategy pattern (`truncateToAllowed`, `truncateWithDenialPage`, `preserveInPlace`) chosen per host authorization model. |
| D4 | `MicroAppModule` Dispatch (`M18.1`) | Instance `Map<String, MicroRouteBuilder> get builders => const {};` on abstract `MicroAppModule`, wrapping widgets in `MicroBoundary` with typed `@QueryParam` coercion and page/route caching. |
| D5 | Precedence Activation (`M18.3`) | Configurable `MatchStrategy` enum (`mostSpecific` vs `declarationOrder`) carried uniformly across `@MicroHost`, compile-time `validate()`, `match()`, and runtime `MicroApp`. |
| D6 | Android / Chunk Loading (`M18.5`) | Strategy/factory `MfeChunkInstaller` seam (`DartDeferredChunkInstaller`, factory callback adapter, custom Play Core installers) alongside optional per-MFE `loaders` overrides on `MicroApp` and `$HostMicroApp`. |
| D7 | Legacy §10 Byte Budgets (`M18.6`) | Include compiled deferred-chunk byte-budget verification script in `M18.6`, executed in CI specifically when merging/pushing from `integration` into `main` so branch iteration stays fast. |

### High-Level Data Flow

```mermaid
flowchart LR
    URI["Uri / RouteInformation"] --> MATCH["match(..., strategy, rootDescriptors)"]
    MATCH -->|NoMatch / RedirectTo cap| TELEM["MicroTelemetry + MicroFaultReporter"]
    MATCH -->|MatchedChain + MatchedFrame list| ACL["evaluateAcl (grants + maskCaps + deniedCaps)"]
    ACL -->|Denied / ExplicitlyDenied| DENY["CapabilityDeniedPage (zero bytes loaded)"]
    ACL -->|Granted| TREE["MicroRouterDelegate Tree Reconciler (ShellSlots + Inner/Root Stacks)"]
    TREE -->|CapabilityGrantController notifies| STRAT["CapabilityRevocationStrategy"]
    TREE -->|PendingChunk / FrameSource| PREFETCH["ACL + Sync Guard Filter -> MfeLoader"]
    PREFETCH -->|1-hop nearbyMfeIds| LOADER["MfeLoader (Preemptible Backoff + MfeChunkInstaller)"]
    LOADER -->|Loaded MicroAppModule| CACHE["Cached MicroPage / _DeferredMfeRouteState"]
    CACHE -->|builders nodeId + path/query args| BOUND["MicroBoundary (child MicroScope -> INV-05)"]
```

---

### Slice 1 (`M18.1`): Graph Foundation Fixes, Direct `NodeKey` Dispatch & Legacy Removal

1. **Cycle-Safe Indexing & Per-Frame Parameters (`packages/mfe_annotations`):**
   - **Per-frame match trace (`MatchedFrame`):** Extend `MatchedChain` with `final List<MatchedFrame> resolvedFrames` where each `MatchedFrame` holds `(NodeKey key, String concreteLocation, Map<String, Object?> pathParams, MicroNodeSpec spec, String? ownerMfeId)`. Keep `List<NodeKey> get frames` intact as a derived getter/view so existing assertions remain type-safe, while providing every consumer exact non-collapsing ancestor URLs, `PageNodeSpec.transition`, and originating MFE IDs (fixing `MicroApp.mfeIdOf(NodeKey)` misattribution when two descriptors share a `nodeId`).
   - **Fix `_staticSites()` `StackOverflowError`:** Replace unbounded `mountPath`-string cycle keys in `graph_engine.dart` `_staticSites()` with bounded visitation keyed by `(mfeId, node.id, activeMountEdgeSet)` (tracking symbolic template paths separately from runtime concrete paths so `validate()`, `locate()`, and `pathFor()` terminate on consuming cycles).
   - **Fix `_MatchSearch` allocation cost:** Replace eager copies of 5 collections per search step with parent-linked chain nodes materialized once upon match, plus failed-state memoization keyed by `(mountKey, nodeId, remainingIndex)`.
   - **Typed query safety boundary:** Keep `MatchedChain.params` restricted strictly to validated `ParamSegment` bindings; never mix raw `uri.queryParameters` into `MatchedChain.params` inside `graph_engine.dart`.
2. **Instance `builders` & `@QueryParam` Coercion (`packages/mfe_core`, `packages/mfe_codegen`, `packages/mfe_lints`):**
   - **Remove legacy surface:** Delete `MfeManifest`, `ManifestMatch`, `descriptorsFromManifests`, `matchManifests` (`micro_graph_adapter.dart` and `mfe_core.dart` export), and remove `handleRoute`, `onGenerateRoute`, and regex `buildPage` from `MicroAppModule` and `MfeFederationEmitter`. Deprecate `@PathParam.pattern` in `annotations.dart` and update `MfeModuleReader`/`MfeDescriptorEmitter` to reject `pattern`, `:name?`, and `*rest` with `InvalidGenerationSourceError`.
   - **Instance `builders` on `MicroAppModule`:** Add `Map<String, MicroRouteBuilder> get builders => const {};` on `abstract class MicroAppModule` (`HeadlessMicroModule` inherits `const {}`). Update `MfeFederationEmitter` to generate `@override late final Map<String, MicroRouteBuilder> builders = ...` capturing `this.scope` so every entry returns `MicroBoundary(scope: scope.createChildScope(), mfeId: ..., route: ..., nodeKey: ..., child: ...)` and expose `static const Set<String> nodeIds` on `$ClassFederation` for static key inspection.
   - **Precedence & query coercion inside generated `builders`:** `MicroRouterDelegate` / `_DeferredMfeRoute` invokes the builder with `{...uri.queryParameters, ...matchedFrame.pathParams}` so validated path segments always win over colliding query parameter names. Inside each generated node closure, emit null-safe string parsing (`int.tryParse`, `double.tryParse`, `== 'true'`, declared default fallback for missing optional query params) before invoking the user's `@MicroRoute` method.
   - **Scope-leak prevention & INV-05 lint parity:** Cache resolved `Page`s in `MicroRouterDelegate` (`entry.page ??= ...`) and cache the built `MicroBoundary` widget inside `_DeferredMfeRouteState` once loaded so Flutter rebuilds never allocate duplicate child `MicroScope`s. Update `MfeLinter` (`lint_rules.dart`) `INV-05` to inspect instance `builders` on generated `$*Federation` / `MicroAppModule` classes instead of deleted `handleRoute`/`onGenerateRoute`.
3. **Registry & Direct Router Composition (`packages/mfe_core`, `packages/mfe_codegen` tests & sandboxes):**
   - Replace `MfeManifest` inside `MicroFederationRegistry` with `MfeBundleRegistration` (`id`, `MfeGraphDescriptor descriptor`, `MfeLibraryLoader loadLibrary`, `MfeModuleBuilder builder`, `List<MicroRouteGuard> guards`, `Map<String, String> Function()? loadedRequires`). `MicroTraceInterceptor` / `ownerOfIntent` reads `registration.descriptor.intents`.
   - Update `MicroRouterDelegate._buildComposedPage` and `push()` to resolve `RedirectTo` hops (up to 8 hops), run `composition.evaluate(prefixChain)` uniformly across **both** host and MFE pages, render `MicroPage(transition: frame.spec.transition)` for both host and MFE pages, and dispatch directly to `module.builders[frame.key.nodeId]`.
   - Migrate `MicroNavigation.push` (removing `pushNamed` fallback) and `MicroSandboxGenerator` (routing standalone `.sandbox.g.dart` via `match([descriptor], uri)` + `MicroApp` / `MicroRouterDelegate` + instance `builders`). Migrate all 8 affected test suites atomically in `M18.1`.

---

### Slice 2 (`M18.2`): Dual-Mode `ShellNodeSpec` & Nested Navigation Chrome

1. **Pure-Dart Model & Validation (`packages/mfe_annotations`, `packages/mfe_lints`):**
   - Add `ShellNodeSpec` to sealed `MicroNodeSpec` (`id`, `parent`, `requiredCaps`, `List<PathSegment> segments = const []`, `List<ShellBranchSpec> branches = const []`, `String? restorationPrefix`). `ShellBranchSpec` (`final class`) names `(String id, String entryNodeId, {List<PathSegment> segments = const []})`.
   - Include empty-segment `ShellNodeSpec` inside `_nonConsumingCycles` (`graph_engine.dart`), emit `ChildlessShell` warning in `validate()`, and add literal AST decoding for `ShellNodeSpec` / `ShellBranchSpec` in `GraphDescriptorSurface` (`INV-07`).
   - Support `ShellNodeSpec` in `@MicroHost(host: [...])` (`MfeHostGenerator`, `MfeHostEmitter`), emitting required typed shell builders (`${node.id}Builder`) on `$HostMicroApp`.
2. **Shell Slot Builder & Tree Reconciliation (`packages/mfe_core`):**
   - Define `MicroShellContext` (`NodeKey nodeKey`, `String resolvedPrefix`, `String? activeBranchId`, `int activeBranchIndex`, `String activeLocation`, `Map<String, Object?> params`) and `typedef MicroShellBuilder = Widget Function(BuildContext context, MicroShellContext shell, Widget child);`.
   - Replace `MicroRouterDelegate`'s flat `_entries` list with a hierarchical slot tree (`_ShellSlot` containing child `List<_StackEntry>` for single-outlet shells, or `Map<String, List<_StackEntry>>` for multi-branch `IndexedStack` shells where unvisited branches remain uninstantiated and unfetched). Key outer shell `Page`s by `ValueKey('shell:${key.mountPath}:${key.nodeId}:$prefix')` and derive each inner `Navigator.restorationScopeId` from `'${restorationPrefix ?? key.nodeId}:$prefix:${branchId ?? 'main'}'` so shell chrome widgets and `RestorationBucket`s persist across child transitions.
   - Wrap host `MicroShellBuilder` rendering inside fault isolation routed to `MicroFaultReporter` with `nodeKey` and `shellNodeId`.
   - **Navigation & Back Dispatch:** Wire `ChildBackButtonDispatcher` onto each active shell `Navigator` and override `MicroRouterDelegate.popRoute()` / `pop()` to unwind innermost active shell `Navigator` stacks first before popping outer frames. Keep `MicroNavigation.of(context).push(location)` routing through the root `MicroRouterDelegate` (single URL authority): matching targets inside the active shell update the shell slot's active branch/stack, while matching routes outside the shell push onto the enclosing/root `Navigator`.

---

### Slice 3 (`M18.3`): Configurable Specificity (`MatchStrategy`) & `locate(via:)`

1. **`MatchStrategy` Enum & Host-Root Authority (`packages/mfe_annotations`, `packages/mfe_core`, `packages/mfe_codegen`):**
   - Add `enum MatchStrategy { mostSpecific, declarationOrder }`. Add `matchStrategy` parameter (`default: MatchStrategy.mostSpecific`) on `@MicroHost`, `validate()`, `match()`, and `MicroApp`. `@MicroHost` codegen passes the identical `MatchStrategy` to both compile-time `validate()` and `$HostMicroApp`.
   - Separate top-level entry descriptors from mounted descriptors in `match(..., rootDescriptors: ...)` when composed (`MicroApp` passes `[host]` as `rootDescriptors` and `[host, ...modules]` as target descriptors), preventing unmounted MFE literal roots from bypassing host mounts, shells, and `Mount` grants/masks.
   - Under `MatchStrategy.mostSpecific`, pre-compute expanded leading segment specificity vectors across zero-consumption wrappers (`GroupNodeSpec([])`, `ShellNodeSpec([])`, `MountNodeSpec`), ranking sibling matches left-to-right (`LiteralSegment` = 3, `{ParamType.integer, ParamType.uuid}` = 2, `ParamType.string` = 1; declaration order on exact ties). Align `_shadows()` in `validate()` with the active `MatchStrategy` so earlier `:param` siblings do not emit false `ShadowedNode` warnings against later literal siblings under `mostSpecific`.
2. **Explicit `Mount.id` & `locate(via:)` (`packages/mfe_annotations`, `packages/mfe_codegen`, `packages/mfe_core`):**
   - Add optional `String? id` to `@MicroHost`'s `Mount` (`host.dart`). `emitHostLibrary` uses `mount.id` (falling back to positional `mount_${index}_$sanitized`) and generates stable `static const NodeKey` mount constants on `$HostMicroApp` (`$ShowcaseAppMounts`).
   - Add `{NodeKey? via}` to `graph_engine.locate(...)` and `MicroApp.locate(...)`. When `via != null`: override `canonicalMounts`, verify `via` resolves to a `MountNodeSpec` binding `addressId` (else throw `DanglingAddress`), verify required params are present (else throw `ParamMismatch`), and normalize concrete vs symbolic `mountPath` keys before comparison.

---

### Slice 4 (`M18.4`): Pure-Dart Reactive Grants, Dual `maskCaps`/`deniedCaps` & Strategy Revocation

1. **Pure-Dart Evaluation & Dual Negative ACLs (`packages/mfe_annotations`, `packages/mfe_lints`, `packages/mfe_codegen`):**
   - Keep `const CapabilityGrants` pure Dart (`INV-02`). Add `Set<String> maskCaps = const {}` and `Set<String> deniedCaps = const {}` to `Mount`, `MountNodeSpec`, `HostMount`, `GraphDescriptorSurface._nodeArgs` (`INV-07`), and `MicroApp` (`mountMaskCaps`, `mountDeniedCaps`).
   - Extend `AclDecision` with explicit denial reporting (`Denied({Set<String> missing = const {}, Set<String> explicitlyDenied = const {}})` — updating `CapabilityDeniedPage` and tests exhaustively to display missing vs explicitly denied capabilities accurately).
   - Move `evaluateAcl(...)` into `packages/mfe_annotations/lib/src/graph_engine.dart`:
     1. Compute held capabilities along `chain.visited`: `held = rootGrants ∪ scopeGrants ∪ (∪ visitedMountGrants)`.
     2. Compute banned hold check: `blocked = held ∩ (∪ visitedDeniedCaps)`. If `blocked.isNotEmpty`, fail immediately (`explicitlyDenied: blocked`).
     3. Compute masked subtree grants monotonically: `effective = held \ (∪ visitedMaskCaps)` (applied after all unions so child mounts cannot re-grant masked capabilities).
     4. Check `missing = chain.requiredCaps \ effective`; if non-empty, return denied with `missing`; otherwise `Granted()`.
2. **Canonical Reactive Controller & Strategy Pattern (`packages/mfe_core`):**
   - Add `CapabilityGrantController extends ValueNotifier<CapabilityGrants>` (in `mfe_core`) surfaced as a canonical controller on `MicroApp` / `MicroFederationRegistry` (while subscribing lazily/automatically to root-scope grant registrations to prevent construction-order races like `host_shell/lib/main.dart`), and disposed cleanly in `MicroRouterDelegate.dispose()`.
   - Add `sealed class CapabilityRevocationStrategy` (with named constructors / `final` variants `TruncateToAllowed`, `TruncateWithDenialPage`, and `PreserveInPlace`) configurable on `MicroApp` / `MicroRouterDelegate`:
     - **`TruncateToAllowed`**: finds earliest denied entry `i`, pops `[i..end]` (completing their `push` futures with `null`, disposing child `MicroBoundary` scopes), keeping `[0..i-1]` `identical`. If `i == 0`, swaps entry `0`'s `Page` in-place to `CapabilityDeniedPage` (`Navigator.pages` stays non-empty).
     - **`TruncateWithDenialPage`**: pops `[i+1..end]` and replaces entry `i`'s `Page` with `CapabilityDeniedPage` under a `'denied:...'` `LocalKey` (disposing its child scope); pressing Back returns to `i - 1`, and if capabilities are restored while `i` sits visible, swaps `'live:...'` back in-place.
     - **`PreserveInPlace`**: keeps full URL stack intact, clears `entry.page = null` **only** where `AclDecision` status flipped (preserving `identical` `Page`s elsewhere), swaps between `'live:...'` and `'denied:...'` `Page` keys immediately on revocation and re-grant.

---

### Slice 5 (`M18.5`): Parallel Deep-Link Prefetch, `prefetchNear` & Preemptible `MfeLoader`

1. **Frame Source Modeling & Zero-Byte Parallel Prefetch (`packages/mfe_core`):**
   - Add `sealed class FrameSource` (`ReadyBuilder`, `PendingChunk`) for route frame resolution. Before deep-link pages mount, evaluate each frame's prefix `evaluateAcl` + contract compatibility (`requires`) + synchronous `MicroRouteGuard`s; for all permitted unloaded `PendingChunk`s along the deep link (across both outer and shell inner stacks), dispatch `mfeLoader.load(mfeId, policy: MfeLoadPolicy.eager).ignore()` concurrently under guard-cleared chunks while never downloading chunks for denied or sync-guard-rejected frames (`isLoaded == false`).
2. **Graph-Decoupled `nearbyMfeIds`, Policy Propagation & Preemptible `MfeLoader` (`packages/mfe_annotations`, `packages/mfe_codegen`, `packages/mfe_core`):**
   - Add `Set<String> nearbyMfeIds(List<MfeGraphDescriptor> descriptors, Map<String, String> addressBindings, NodeKey activeNode, {int hops = 1})` to `graph_engine.dart`, traversing 1-hop outbound `MountNodeSpec` targets through `GroupNodeSpec` / `ShellNodeSpec` intermediaries.
   - Add optional `MfeLoadPolicy defaultPolicy` on `@MicroFrontend` (`MfeDescriptorEmitter` emits it; `MicroHostGenerator.decodeDescriptor` decodes it) plus optional `MfeLoadPolicy? loadPolicy` override on `@MicroHost` `Mount`.
   - Fix `MicroApp` startup loop and `MfeLoader.load` so `MfeLoadPolicy.prefetchNear` **never** loads eagerly at startup or calls `_beginImmediate`. Instead, when a route settles in `MicroRouterDelegate`, compute `nearbyMfeIds`, keep targets matching policy `prefetchNear` that pass static `evaluateAcl` and sync guards, and enqueue them in `MfeLoader` with background attempt cap `1` (no automatic exponential backoff retry loop on speculative prefetches).
   - Add cancellable backoff timer handles (`FakeMfeClock`-compatible) and `Future<void> retryNow(String mfeId)` on `MfeLoader` so urgent `onDemand` navigations or Dashboard retries immediately preempt sleeping `_armed` backoff waits.
3. **Strategy/Factory `MfeChunkInstaller` Seam (`packages/mfe_core`, `packages/mfe_codegen`):**
   - Define `abstract interface class MfeChunkInstaller` with `DartDeferredChunkInstaller` default (`loadLibrary()`), `MfeChunkInstaller.from(...)` factory/closure adapter, and custom implementation support, alongside optional per-MFE `loaders` overrides on `MicroApp` and `$HostMicroApp`. `MicroFederationRegistry._load` invokes `chunkInstaller.install(mfeId, registration.loadLibrary)` **after** `requires` semver validation and inside `MfeLoader`'s single-flight gate.

---

### Slice 6 (`M18.6`): Telemetry, Dashboard Bundles Panel, Recursive Catalog, `toMermaid`, Docs & Byte Budgets

1. **Observability & SRE Telemetry (`packages/mfe_core`):**
   - Emit structured navigation events (`MicroNavigationEvent`: resolved `NodeKey` chain, `MatchStrategy` winner, `RedirectTo` hop / 8-hop cap warning, `NoMatch`, missing builder, `AclDecision` missing/denied/revoked flips) into `MicroTelemetrySink` and `DeveloperTimelineSink` (reporting missing builders and redirect-cap overflows to `MicroFaultReporter`).
   - Add `Duration? duration`, `MfeLoadTrigger` (`startup`, `prefetchNear`, `deepLink`, `onDemand`, `manualRetry`), and `NodeKey? sourceNode` to `MfeLoadReport`; add `NodeKey? nodeKey` and `String? shellNodeId` to `MicroFaultReport`.
2. **Dashboard "MFE Bundles" Panel (`apps/host_shell`, `packages/mfe_core`):**
   - Expose `Iterable<MfeGraphDescriptor> get modules` and `MfeLoadPolicy policyOf(String mfeId)` on `MicroComposition` / `MicroFederationRegistry`, and seed `MfeLoader` states for all registered modules (`MfeIdle`) at `MicroApp` creation.
   - Render live bundle cards in `ShowcaseDashboard` displaying `mfeId`, `MfeLoadPolicy`, `MfeLoadState`, last load duration/trigger/error, and an explicit Retry control invoking `mfeLoader.retryNow(id).ignore()`.
3. **Recursive Category Tree (`contracts/catalog_contract`, `features/catalog_mfe`, `packages/mfe_codegen`):**
   - Bump `catalog_contract` to `1.2.0` (`CatalogCategoryAddress` + updated `contract.lock.json` via `mfe_lint --update-contract-locks`).
   - Extend `@MicroRoute` (`relative: true` / cyclic `parent:`) and `@MicroHost` (`addressBindings`, targeted `MountNodeSpec.entryNodeId` / sub-descriptor support) so recursive `/catalog/category/:categoryId/...` builds in `MfeModuleReader` / `MfeDescriptorEmitter` without stripping self segments to `[]`, and preserves distinct ancestor `:categoryId` parameters in `stackFor` via `MatchedChain.resolvedFrames`.
4. **Pure-Dart Mermaid Graph Exporter (`packages/mfe_annotations`):**
   - Add `String toMermaid(List<MfeGraphDescriptor> descriptors, {Map<String, String> addressBindings = const {}, Set<NodeKey> canonicalMounts = const {}, Map<String, Set<String>> mountGrants = const {}, Map<String, Set<String>> mountMaskCaps = const {}, Map<String, Set<String>> mountDeniedCaps = const {}})` in `graph_engine.dart`, sanitizing Mermaid IDs (`mfe__nodeId`), escaping labels, exhaustively rendering `PageNodeSpec`, `GroupNodeSpec`, `ShellNodeSpec`, `RedirectNodeSpec`, and `MountNodeSpec` edges, and emitting cycles as edges without infinite expansion.
5. **Docs Parity & Main-Merge Byte Budgets (`AGENTS.md`, `CLAUDE.md`, `.context/kanban/board.yaml`, `.github/workflows/ci.yaml`):**
   - Synchronize `AGENTS.md`, `CLAUDE.md` (`INV-01..INV-07`, replace `buildPage` instructions with instance `builders`), `.context/kanban/board.yaml`, and annotation docs.
   - Add `tool/check_byte_budgets.dart` + `byte_budgets.json` measuring deferred split byte outputs from `flutter build web --dump-info` and wire a conditional CI check in `.github/workflows/ci.yaml` triggered on merges/pushes to `main`.

--------------------------------------------------------------------------------

## Alternatives Considered

### Alternative A: Retain `MfeManifest`, `handleRoute`, `onGenerateRoute`, and Regex `buildPage` Alongside Graph Dispatch

*   **Pros**: Avoids migrating 8 test files, `MicroSandboxGenerator`, `MfeLinter` `INV-05` inspections, and `_DeferredMfeRouteState` in `M18.1`.
*   **Cons**: Preserves dual route declarations, perpetuates non-root DAG mount 404 failures whenever regexes ignore host mount prefixes, and leaves deprecated legacy paths drifting out of sync with `MfeGraphDescriptor`.
*   **Reason for Rejection**: Rejected by author (confirmed retiring deprecated federation methods and migrating manifest-only tests to `MfeGraphDescriptor` for `M18`).

### Alternative B: Cut M18 Down to `M18.1` + Bundles UI Only (Omitting `M18.2`–`M18.5`, `toMermaid`, and Recursive Category Demo)

*   **Pros**: Minimizes code surface added to `mfe_annotations`, `mfe_core`, `mfe_codegen`, and `mfe_lints`.
*   **Cons**: Leaves Flutter teams without persistent nested shells (`ShellNodeSpec`), order-independent route matching, mid-session capability eviction/restoration, parallel deep-link loading, proximity warming, or pure-Dart topology inspection.
*   **Reason for Rejection**: Rejected by author (scoped full M18 ecosystem completion across `M18.1`–`M18.6` so Flutter developers have production routing, shell, ACL, loading, and operator primitives).

### Alternative C: Dedicated `buildNode` Method or `sealed MicroNodeSurface` Wrapper on `MicroAppModule`

*   **Pros**: `buildNode(nodeId, context, pathParams, {queryParams})` enforces path/query separation in the signature; `sealed MicroNodeSurface` distinguishes headless vs. routed modules at the type level.
*   **Cons**: Breaks M17 tests and codegen consumers expecting `.builders[nodeId]` directly on `$ClassFederation`.
*   **Reason for Rejection**: Rejected by author (selected instance `Map<String, MicroRouteBuilder> get builders => const {};` on `abstract class MicroAppModule` in Decision 4, pairing it with path-precedence merging, generated query coercion, and `Page`/`_DeferredMfeRouteState` caching to prevent child-scope leaks).

### Alternative D: Single-Mode `ShellNodeSpec` (Only Single Nested `Navigator` or Only Multi-Branch `IndexedStack`)

*   **Pros**: Smaller state-reconciliation surface inside `MicroRouterDelegate` (only one shell nesting strategy to test and maintain).
*   **Cons**: Single-outlet-only drops inactive tab widget/scroll state when switching tabs; multi-branch-only forces simple wrapper chrome to declare branch specs and retain offscreen `Navigator`s.
*   **Reason for Rejection**: Rejected by author (selected Dual-mode `ShellNodeSpec` in Decision 1 so single-navigator wrapper chrome and stateful multi-branch `IndexedStack` tabs are both supported cleanly).

### Alternative E: Always-On Specificity Ranking Without `MatchStrategy` Configuration

*   **Pros**: Single matching comparator everywhere with zero risk of mismatch between `validate()` and `MicroApp`.
*   **Cons**: Offers no opt-out when migrating existing declaration-order specs that rely on leading generic patterns matching first.
*   **Reason for Rejection**: Rejected by author (selected configurable `MatchStrategy` enum in Decision 5, emitted identically from `@MicroHost` into both compile-time `validate()` and runtime `MicroApp` to eliminate drift).

### Alternative F: Overloading Single `deniedCaps` Field for Both Grant Masking and Negative Role Blocking

*   **Pros**: One fewer field on `Mount`, `MountNodeSpec`, and `GraphDescriptorSurface`.
*   **Cons**: Creates contradictory authorization rules where masking `'saved-cards'` on a guest mount rejects authenticated users carrying `'saved-cards'`, or blocks suspended subjects only by forcing positive routes to avoid negative role overlap.
*   **Reason for Rejection**: Rejected by author (selected dual `maskCaps` and `deniedCaps` fields in Decision 2 so subtree privilege stripping and banned-capability denial are explicit).

### Alternative G: Hardcoding One Fixed Stack Reconciliation Rule for Mid-Session Capability Revocation

*   **Pros**: Removes strategy branching from `MicroRouterDelegate` and `MicroApp`.
*   **Cons**: Different Flutter app domains make incompatible demands on mid-session revocation: strict sign-out apps require evicting dead routes immediately, audit/commerce apps prefer showing one `CapabilityDeniedPage` at the denied boundary, and apps facing brief token refreshes need in-place stack recovery.
*   **Reason for Rejection**: Rejected by author (selected Strategy pattern `CapabilityRevocationStrategy` in Decision 3).

### Alternative H: Subclassing `ChangeNotifier` Directly on `CapabilityGrants` Inside `mfe_annotations`

*   **Pros**: Reuses one type name directly across annotations and Flutter widgets.
*   **Cons**: Violates `INV-02` (forcing `package:flutter/foundation.dart` into pure-Dart `mfe_annotations` and breaking `const CapabilityGrants(...)` constructors).
*   **Reason for Rejection**: Excluded during brainstorm/design due to `INV-02`; replaced with immutable `CapabilityGrants` in `mfe_annotations` plus `CapabilityGrantController` in `mfe_core`.

### Alternative I: Coupling Play Store Android Dynamic-Feature Gradle Projects Into `mfe_core` OR Closure-Only `MfeLibraryLoader` Reuse

*   **Pros**: Direct Gradle integration targets Android `.aab` directly; closure-only reuse avoids adding `MfeChunkInstaller`.
*   **Cons**: Native Play Core builds fail cross-platform CI (`macOS`/`Web`/`VM`), while closure-only `loaders` reuse prevents Play Feature Delivery apps from using generated `$HostMicroApp` wiring without rebuilding `loaders` maps manually.
*   **Reason for Rejection**: Excluded/Rejected by author (selected dual strategy/factory `MfeChunkInstaller` seam alongside optional per-MFE `loaders` overrides in Decision 6).

### Alternative J: Arbitrary Runtime `RegExp` `ParamType` and Unprofiled Matcher `maxDepth` Knobs

*   **Pros**: Supports inline regular expressions directly on `ParamSegment` and adds an explicit recursion depth cap.
*   **Cons**: `RegExp` is non-`const`, breaking `INV-07` scanner-literal extraction (`GraphDescriptorSurface`) and making `ShadowedNode` containment undecidable; unprofiled `maxDepth` knobs duplicate termination bounds already enforced by iterative `_MatchSearch` + `NonConsumingCycle`.
*   **Reason for Rejection**: Excluded in brainstorm/non-goals; `@PathParam.pattern` is deprecated/rejected at codegen time while `_staticSites()` cycle overflow and quadratic cloning are fixed at the source.

### Alternative K: Running Compiled Deferred-Chunk Byte Budgets on Every `integration` PR vs. Dropping Completely

*   **Pros**: Every-PR checks catch bundle bloat immediately; dropping completely avoids all `flutter build web --dump-info` execution.
*   **Cons**: Running compiled size budgets on every topic PR slows `integration` feedback and churns on SDK minor changes, whereas omitting them altogether leaves split-bundle growth unchecked statically.
*   **Reason for Rejection**: Rejected by author (selected gating compiled CI byte-budget checks onto merges/pushes to `main` in Decision 7).

--------------------------------------------------------------------------------

## Non-Functional Requirements

*   **Security & Capability Containment:** Static ACL (`evaluateAcl`: `maskCaps` + `deniedCaps` + `requiredCaps`), `requires` contract semver checks, and synchronous `MicroRouteGuard` checks must complete **before** invoking `loadLibrary()` or `MfeChunkInstaller.install`, preserving `isLoaded == false` on all unauthorized initial loads, deep-link frames, and `prefetchNear` targets. Revoking capabilities mid-session under `TruncateToAllowed` or `TruncateWithDenialPage` disposes child `MicroScope`s immediately upon unmount (noting loaded Dart deferred libraries and registered `MicroContractBus` handlers remain resident in the Dart isolate).
*   **Performance & Allocation Bounds:** `_MatchSearch` uses parent-linked frame chains and failed-state memoization (eliminating quadratic per-step cloning). Multi-branch `ShellNodeSpec` tabs instantiate child `Navigator`s lazily on first branch visit rather than eagerly downloading inactive tab chunks at shell mount. Speculative `prefetchNear` requests cap retries at `1` to prevent offline cellular timer/bandwidth amplification.
*   **Invariants & CI Velocity (`INV-01`..`INV-07`):** `mfe_annotations` and `contracts/*` keep zero Flutter dependencies (`INV-02`); `ShellNodeSpec`, `ShellBranchSpec`, `MatchStrategy`, `AclDecision`, `FrameSource`, and `CapabilityRevocationStrategy` enforce exhaustive switches (`INV-03`); heavy compiled byte-budget builds run on `main` merges/pushes so `integration` PRs stay fast.
*   **Backward Compatibility & Migration:** Removing `MfeManifest`, `handleRoute`, `onGenerateRoute`, regex `buildPage`, and `@PathParam.pattern` completes atomically inside `M18.1` alongside `MicroSandboxGenerator`, `MfeLinter` (`INV-05`), and all 8 affected test suites so every slice `M18.1`–`M18.6` leaves `integration` green.

--------------------------------------------------------------------------------

### Additional Resources

*   Prior M17/M18 planning baseline: [m17-m18-navigation-graph.plan.md](../plans/m17-m18-navigation-graph.plan.md)
*   Repository invariants & agent guidelines: [AGENTS.md](../../../AGENTS.md), [CLAUDE.md](../../../CLAUDE.md), [workflow.md](../../orchestration/workflow.md)
*   Workspace tracker & CI workflow: [board.yaml](../../kanban/board.yaml), [ci.yaml](../../../.github/workflows/ci.yaml)

### Future Improvements

*   **Bus Handler Capability Gating:** Extend `MicroContractBus` interceptors to enforce active `CapabilityGrantController` capabilities on intent dispatch in addition to UI route visibility.
*   **Downstream Play Core Split Installer Reference:** Provide an optional reference `PlayStoreChunkInstaller` example in a standalone Android dynamic-feature sample repo outside workspace CI.

--------------------------------------------------------------------------------

## Detailed Implementation Plan

All changes execute sequentially (`M18.1` → `M18.2` → `M18.3` → `M18.4` → `M18.5` → `M18.6`), keeping every verification gate passing at the end of each slice.

### Target Files to Create/Modify/Delete

#### 1. `packages/mfe_annotations/lib/src/graph.dart` (Modify — `M18.1`–`M18.6`)
*   **Type / Scope:** Pure-Dart Graph Spec Model (`INV-02`, `INV-03`).
*   **Proposed Changes:**
    *   Add `MatchedFrame` (`key`, `concreteLocation`, `pathParams`, `spec`, `ownerMfeId`) and `final List<MatchedFrame> resolvedFrames` on `MatchedChain` while keeping `List<NodeKey> get frames` intact for caller compatibility (`M18.1`).
    *   Add `final class ShellNodeSpec extends MicroNodeSpec` (`id`, `parent`, `requiredCaps`, `segments`, `branches`, `restorationPrefix`) and `final class ShellBranchSpec` (`id`, `entryNodeId`, `segments`) (`M18.2`).
    *   Add `enum MatchStrategy { mostSpecific, declarationOrder }` (`M18.3`).
    *   Add optional `Set<String> maskCaps = const {}` and `Set<String> deniedCaps = const {}` on `MountNodeSpec` (or keep host edge exclusion maps symmetric), and extend `Denied` / `AclDecision` with `missing` and `explicitlyDenied` capability sets (`M18.4`).
    *   Add `MfeLoadPolicy.prefetchNear`, `ChildlessShell` warning (`MicroGraphWarning`), and optional `entryNodeId` on `MountNodeSpec` (`M18.5`–`M18.6`).

#### 2. `packages/mfe_annotations/lib/src/graph_engine.dart` (Modify — `M18.1`–`M18.6`)
*   **Type / Scope:** Pure-Dart Matcher, Validator, Locator, ACL Evaluator & Exporter (`INV-02`).
*   **Proposed Changes:**
    *   Fix `_staticSites()` infinite recursion on consuming cycles by tracking bounded `(mfeId, nodeId, activeMountEdgeKey)` visit sets (`M18.1`).
    *   Replace per-step copies in `_MatchSearch` with parent-linked chain frames, failed-state memoization `(mountInstance, nodeId, remainingIndex)`, and populated `MatchedFrame` outputs (`M18.1`).
    *   Support `ShellNodeSpec` segments, `_nonConsumingCycles` inclusion for empty-segment shells, and `ChildlessShell` warnings (`M18.2`).
    *   Add `MatchStrategy strategy = MatchStrategy.mostSpecific` and optional `List<MfeGraphDescriptor>? rootDescriptors` to `match()` / `validate()`; rank siblings deterministically under `MatchStrategy.mostSpecific` across zero-segment wrappers (`LiteralSegment` > `{integer, uuid}` > `string`), align `_shadows()` with active `strategy`, and add `{NodeKey? via}` to `locate()` (`M18.3`).
    *   Implement pure `evaluateAcl(MatchedChain, CapabilityGrants, {mountGrants, mountMaskCaps, mountDeniedCaps})` in `graph_engine.dart` applying `deniedCaps` held-cap check and monotonic post-union `maskCaps` subtraction (`M18.4`).
    *   Implement `nearbyMfeIds(descriptors, addressBindings, activeNode, {hops = 1})` and `toMermaid(...)` (with sanitized `mfe__nodeId` identifiers, quoted labels, cycle edges, and ACL/mount metadata) (`M18.5`–`M18.6`).

#### 3. `packages/mfe_annotations/lib/src/annotations.dart` & `packages/mfe_annotations/lib/src/host.dart` (Modify — `M18.1`–`M18.6`)
*   **Type / Scope:** Pure-Dart Annotations (`INV-02`).
*   **Proposed Changes:**
    *   Deprecate `@PathParam.pattern` and update `@MicroRoute` doc comments to reflect closed `ParamType` (`{string, integer, uuid}`) and support `bool relative = false` on `@MicroRoute` for intra-MFE recursive paths (`M18.1`, `M18.6`).
    *   Add optional `MfeLoadPolicy defaultPolicy = MfeLoadPolicy.onDemand` to `@MicroFrontend` (`M18.5`).
    *   Add optional `String? id`, `Set<String> maskCaps = const {}`, `Set<String> deniedCaps = const {}`, and `MfeLoadPolicy? loadPolicy` to `Mount` in `host.dart`, plus `MatchStrategy matchStrategy = MatchStrategy.mostSpecific` and `Map<String, String> addressBindings = const {}` (for internal recursive mounts) to `@MicroHost` (`M18.3`–`M18.6`).

#### 4. `packages/mfe_annotations/test/graph_test.dart` (Modify — `M18.1`–`M18.6`)
*   **Type / Scope:** Pure-Dart Unit Tests.
*   **Proposed Changes:** Verify `MatchedFrame` concrete locations/params on cycles, `_staticSites()` termination in `validate()`/`locate()`/`pathFor()`, `ShellNodeSpec` validation/matching, `MatchStrategy` (`mostSpecific` vs `declarationOrder`) + `_shadows()`, `locate(via:)` + errors, `evaluateAcl` with `maskCaps` + `deniedCaps`, `nearbyMfeIds()`, and `toMermaid()` output.

#### 5. `packages/mfe_core/lib/src/micro_graph_adapter.dart` & `packages/mfe_core/lib/mfe_core.dart` (Delete / Modify — `M18.1`)
*   **Type / Scope:** Legacy Router Removal & Public Exports.
*   **Proposed Changes:** Delete `micro_graph_adapter.dart` (`MfeManifest` matcher adapter) and remove its export from `mfe_core.dart`. Export new M18 public symbols (`MfeBundleRegistration`, `MicroShellContext`, `MicroShellBuilder`, `CapabilityGrantController`, `CapabilityRevocationStrategy`, `FrameSource`, `ReadyBuilder`, `PendingChunk`, `MfeChunkInstaller`, `DartDeferredChunkInstaller`, `MicroNavigationEvent`).

#### 6. `packages/mfe_core/lib/src/micro_scope.dart` (Modify — `M18.1`, `M18.2`)
*   **Type / Scope:** Module Contract & Typedefs.
*   **Proposed Changes:** Remove `handleRoute`, `onGenerateRoute`, and `buildPage` from `abstract class MicroAppModule`; add `Map<String, MicroRouteBuilder> get builders => const {};`. Define `MicroShellContext` and `MicroShellBuilder`.

#### 7. `packages/mfe_core/lib/src/micro_federation_registry.dart` (Modify — `M18.1`, `M18.4`, `M18.5`, `M18.6`)
*   **Type / Scope:** Federation Lifecycle, Registry, Guards & Chunk Installer.
*   **Proposed Changes:**
    *   Remove `MfeManifest`, `onGenerateRoute`, `buildPage`, and manifest route prefix helpers; replace with `MfeBundleRegistration` (`id`, `descriptor`, `loadLibrary`, `builder`, `guards`, `loadedRequires`, `policy`).
    *   Update `MicroComposition` with `Iterable<MfeGraphDescriptor> get descriptors` / `modules`, `Map<String, MicroShellBuilder> get shellBuilders`, `MfeLoadPolicy policyOf(String mfeId)`, `locate(..., {NodeKey? via})`, and stack/slot query helpers.
    *   Define `abstract interface class MfeChunkInstaller`, `DartDeferredChunkInstaller`, and `MfeChunkInstaller.from(...)` factory adapter invoked inside `_load()` after contract `requires` validation (`M18.5`).
    *   Update `_DeferredMfeRoute` / `_DeferredMfeRouteState` to accept `MatchedFrame` + merged path/query parameters, invoke `module.builders[frame.key.nodeId]!(context, params)`, and cache the built `MicroBoundary` child in state so parent widget rebuilds do not allocate duplicate child `MicroScope`s (`INV-05`).
    *   Support `AclDecision.Denied(explicitlyDenied: ...)` accurately in guard/denial fallback widgets (`M18.4`).

#### 8. `packages/mfe_core/lib/src/micro_app.dart` (Modify — `M18.1`–`M18.6`)
*   **Type / Scope:** Composition Coordinator.
*   **Proposed Changes:**
    *   Configure `MicroApp` with `MfeBundleRegistration` entries (retaining `loaders` per-MFE overrides + optional `MfeChunkInstaller`, `MatchStrategy`, `mountMaskCaps`, `mountDeniedCaps`, `shellBuilders`, and `CapabilityRevocationStrategy`), pre-seeding `MfeLoader` with all registered module IDs (`MfeIdle`) and guarding startup `defaultPolicy` handling (`MfeLoadPolicy.prefetchNear` excluded from eager startup).
    *   Use `match(..., rootDescriptors: [host], strategy: matchStrategy)` cleanly, implement `mfeIdOf(NodeKey)` via `MatchedFrame.ownerMfeId` / frame provenance, fix `stackFor(Uri)` using `MatchedFrame.concreteLocation` directly, forward `via:` in `locate()`, and unify grant reads through `CapabilityGrantController` + `graph.evaluateAcl`.

#### 9. `packages/mfe_core/lib/src/micro_router.dart` (Modify — `M18.1`–`M18.6`)
*   **Type / Scope:** Declarative Router Delegate, Nested Shell Slots, Reactive ACLs & Prefetch Triggering.
*   **Proposed Changes:**
    *   Dispatch routes exclusively through `MatchedFrame` + `module.builders` + `MicroPage(transition:)`, follow `RedirectTo` hops cleanly, enforce `evaluate()` on both host and MFE pages, remove `Navigator.pushNamed` fallback in `MicroNavigation.push`, and cache `Page`s safely per entry (`M18.1`).
    *   Implement `ShellNodeSpec` slot tree reconciliation (`_ShellSlot` supporting single nested `Navigator` and lazy multi-branch `IndexedStack` slots), shell fault isolation, deterministic `(nodeKey, shellPrefix, branchId)` `Page` + `restorationScopeId` keys, `ChildBackButtonDispatcher` / innermost-first `popRoute()` & `pop()`, and URL-synchronized `MicroNavigation` pushes (`M18.2`).
    *   Subscribe to `CapabilityGrantController` (with automatic `rootScope` resolution and `dispose()` cleanup) executing configured `CapabilityRevocationStrategy` (`TruncateToAllowed`, `TruncateWithDenialPage`, `PreserveInPlace`) without emptying `Navigator.pages` or breaking unchanged `Page` identity (`M18.4`).
    *   Introduce `FrameSource` (`ReadyBuilder`, `PendingChunk`) and trigger ACL- + sync-guard-filtered parallel `Future.wait` deep-link chunk loads and settled 1-hop `nearbyMfeIds` `prefetchNear` warming (`M18.5`).

#### 10. `packages/mfe_core/lib/src/mfe_loader.dart` (Modify — `M18.5`, `M18.6`)
*   **Type / Scope:** Deferred Bundle Loader, Backoff Preemption & Reports.
*   **Proposed Changes:** Fix `MfeLoader.load()` enum switching so background `prefetchWhenIdle` / `prefetchNear` loads cap attempts at `1`; add cancellable backoff delay handles (`FakeMfeClock`-compatible) and `Future<void> retryNow(String mfeId)` preempting armed backoff timers; pre-seed idle states; add `duration`, `trigger` (`MfeLoadTrigger`), and `sourceNode` to `MfeLoadReport`.

#### 11. `packages/mfe_core/lib/src/micro_boundary.dart`, `micro_fault_reporter.dart`, & `micro_telemetry.dart` (Modify — `M18.1`, `M18.6`)
*   **Type / Scope:** Telemetry & Fault Attribution.
*   **Proposed Changes:** Add `NodeKey? nodeKey` and `String? shellNodeId` to `MicroBoundary` and `MicroFaultReport`; add `MicroNavigationEvent` stream/sink reporting (`Matched`, `Redirected`, `RedirectCapReached`, `NoMatch`, `MissingBuilder`, `AclDenied`, `AclRevoked`) wired through `MicroTelemetrySink` and `DeveloperTimelineSink`, plus `MicroFaultReporter` alerts on missing builders and redirect-cap exhaustion.

#### 12. `packages/mfe_core/test/` (`mfe_core_test.dart`, `mfe_loader_test.dart`, `micro_app_test.dart`, `micro_router_test.dart`, `micro_telemetry_test.dart`, delete `micro_graph_adapter_test.dart`) (Modify / Delete — `M18.1`–`M18.6`)
*   **Type / Scope:** Runtime Unit & Widget Tests.
*   **Proposed Changes:** Remove `micro_graph_adapter_test.dart`; migrate all `MfeManifest`, `handleRoute`, and `onGenerateRoute` test fixtures to `MfeBundleRegistration` + instance `builders`; add comprehensive widget/unit coverage for non-root mounts, typed `@QueryParam` coercion + path precedence, dual-mode `ShellNodeSpec` preservation + Back unwinding + restoration, `MatchStrategy` + `locate(via:)`, all three `CapabilityRevocationStrategy` modes + `maskCaps`/`deniedCaps`, concurrent `Completer`-gated deep-link loads, ACL-filtered `prefetchNear`, `MfeLoader.retryNow()` backoff preemption, `MfeChunkInstaller` factory/strategy execution, and `MicroNavigationEvent` telemetry.

#### 13. `packages/mfe_codegen/lib/src/mfe_module_reader.dart` & `mfe_descriptor_emitter.dart` (Modify — `M18.1`, `M18.5`, `M18.6`)
*   **Type / Scope:** Source Reader & Pure-Dart Descriptor Builder.
*   **Proposed Changes:** Emit `defaultPolicy` from `@MicroFrontend`; reject `@PathParam.pattern`, `:name?`, and `*rest` with `InvalidGenerationSourceError`; fix `double`/`bool` `@PathParam` validation consistency; support `@MicroRoute(relative: true)` and intra-MFE cyclic `parent:` declarations without emitting empty `NonConsumingCycle` segments.

#### 14. `packages/mfe_codegen/lib/src/mfe_federation_emitter.dart` & `mfe_sandbox_generator.dart` (Modify — `M18.1`)
*   **Type / Scope:** Federation & Sandbox Builders (`INV-05`).
*   **Proposed Changes:** Stop generating `handleRoute`, `onGenerateRoute`, and regex `buildPage`; emit instance `@override late final Map<String, MicroRouteBuilder> builders = ...` wrapping each node widget in `MicroBoundary(scope: scope.createChildScope(), ...)` with generated `@QueryParam` string coercion (`int`/`double`/`bool`/defaults) and `static const Set<String> nodeIds`; update `MicroSandboxGenerator` to render sandbox harnesses using `match([descriptor], uri)` + `MicroRouterDelegate` / instance `builders`.

#### 15. `packages/mfe_codegen/lib/src/mfe_host_generator.dart` & `mfe_host_emitter.dart` (Modify — `M18.2`–`M18.6`)
*   **Type / Scope:** Host Composition Builder (`@MicroHost`).
*   **Proposed Changes:** Decode `defaultPolicy`, `ShellNodeSpec`, `ShellBranchSpec`, `maskCaps`, `deniedCaps`, explicit `Mount.id`, `Mount.loadPolicy`, `MatchStrategy`, and `@MicroHost.addressBindings`; pass `matchStrategy` to compile-time `validate()` and `$HostMicroApp`; emit typed shell builders (`${shell.id}Builder`), `$*Mounts` `NodeKey` constants, optional `MfeChunkInstaller` + `loaders` overrides + `CapabilityRevocationStrategy` parameters on `$HostMicroApp`.

#### 16. `packages/mfe_codegen/test/` (`mfe_codegen_test.dart`, `mfe_descriptor_test.dart`, `mfe_host_test.dart`) (Modify — `M18.1`–`M18.6`)
*   **Type / Scope:** Codegen Unit Tests.
*   **Proposed Changes:** Update federation, descriptor, sandbox, and host tests to assert instance `builders` with `MicroBoundary` wrapping (`INV-05`), `@QueryParam` parsing codegen, rejection of `@PathParam.pattern`/`:name?`/`*rest`, `ShellNodeSpec` builders, `Mount.id`/`maskCaps`/`deniedCaps`/`MatchStrategy`/`MfeChunkInstaller` emission, and `@MicroRoute(relative: true)` cycles.

#### 17. `packages/mfe_lints/lib/src/graph_descriptor_surface.dart`, `lint_rules.dart`, & `test/` (`mfe_lints_test.dart`, `graph_descriptor_surface_test.dart`) (Modify — `M18.1`–`M18.4`)
*   **Type / Scope:** Static Architecture Invariant Lints (`INV-01`..`INV-07`).
*   **Proposed Changes:** Update `MfeLinter` `INV-05` AST rule to enforce `MicroBoundary` instantiation inside `builders` getters on federated module classes; extend `GraphDescriptorSurface` literal parser for `ShellNodeSpec`, `ShellBranchSpec`, `maskCaps`, `deniedCaps`, `entryNodeId`, and `MfeLoadPolicy.prefetchNear`; update corresponding lint unit tests.

#### 18. `contracts/catalog_contract/` (`lib/catalog_contract.dart`, `pubspec.yaml`, `contract.lock.json`, `test/catalog_contract_test.dart`) (Modify — `M18.6`)
*   **Type / Scope:** Pure-Dart Contract (`INV-02`, `INV-06`).
*   **Proposed Changes:** Bump contract version `1.1.0` → `1.2.0`; add sealed `CatalogCategoryAddress(categoryId)` with `static const nodeId = 'catalog.category'`; regenerate `contract.lock.json` via `mfe_lint --update-contract-locks`; update contract tests.

#### 19. `features/catalog_mfe/` (`lib/catalog_module.dart`, `lib/*.descriptor.g.dart`, `*.mfe.g.dart`, `*.sandbox.g.dart`, `test/catalog_module_test.dart`, `test/accessibility_test.dart`) (Modify / Regenerate — `M18.1`, `M18.6`)
*   **Type / Scope:** Catalog Feature MFE.
*   **Proposed Changes:** Update `catalog_module.dart` to expose recursive `/catalog/category/:categoryId` node hierarchy with multi-level demo categories; regenerate `.descriptor.g.dart`, `.mfe.g.dart`, and `.sandbox.g.dart`; update `catalog_module_test.dart` to exercise `builders` + recursive deep links.

#### 20. `features/checkout_mfe/` (`lib/checkout_module.dart`, `lib/*.descriptor.g.dart`, `*.mfe.g.dart`, `*.sandbox.g.dart`, `test/checkout_module_test.dart`, `test/accessibility_test.dart`) (Modify / Regenerate — `M18.1`)
*   **Type / Scope:** Checkout Feature MFE.
*   **Proposed Changes:** Regenerate `.mfe.g.dart`, `.descriptor.g.dart`, and `.sandbox.g.dart` via updated M18.1 builders; migrate `checkout_module_test.dart` from `handleRoute` / `onGenerateRoute` to instance `builders` and `@QueryParam` `'fault'` parsing checks (`?fault=true`).

#### 21. `apps/host_shell/` (`lib/app.dart`, `lib/app.host.g.dart`, `lib/main.dart`, `test/host_shell_test.dart`, `test/federation_integration_test.dart`, `test/accessibility_test.dart`) (Modify / Regenerate — `M18.1`–`M18.6`)
*   **Type / Scope:** Host Composition Application & Tests.
*   **Proposed Changes:** Configure `@MicroHost` (`app.dart`) with `ShellNodeSpec`, recursive category mount/bindings, `MatchStrategy`, explicit `Mount.id`, and sample capability mask/deny demo mounts; regenerate `app.host.g.dart`; update `ShowcaseDashboard` in `main.dart` with the live "MFE Bundles" panel (`MfeLoadState`, policy, duration/trigger telemetry, immediate Retry button) and reactive capability toggle demo; expand `host_shell_test.dart` and `federation_integration_test.dart` covering CUJ 1–CUJ 6 (using bounded `tester.pump()` rather than `pumpAndSettle()`).

#### 22. `tool/check_byte_budgets.dart`, `byte_budgets.json`, `pubspec.yaml`, & `.github/workflows/ci.yaml` (Create / Modify — `M18.6`)
*   **Type / Scope:** Release Split Byte-Budget Enforcement (`main` Merge Gate).
*   **Proposed Changes:** Create `tool/check_byte_budgets.dart` + committed `byte_budgets.json` reading `apps/host_shell/build/web/main.dart.js` and `main.dart.js_*.part.js` sizes against baseline + deferred part budgets; add `check:byte_budgets` Melos script in `pubspec.yaml`; update `.github/workflows/ci.yaml` to run `check:byte_budgets` conditionally when `github.base_ref == 'main' || github.ref == 'refs/heads/main'`.

#### 23. `AGENTS.md`, `CLAUDE.md`, & `.context/kanban/board.yaml` (Modify — `M18.1`, `M18.6`)
*   **Type / Scope:** Workspace Documentation & Kanban State.
*   **Proposed Changes:** Align `INV-01..INV-07` references, replace deprecated `handleRoute`/`onGenerateRoute`/`buildPage` guidance with instance `builders`, document M18 architecture in `AGENTS.md`/`CLAUDE.md`, and track slice completions in `.context/kanban/board.yaml`.

### Verification Plan

*   **Codegen Drift Gate:** `dart run melos run codegen && dart run melos run codegen:check`
*   **Static Analysis & Architecture Invariants:** `dart analyze --fatal-infos && dart run melos run lint:invariants`
*   **Unit & Widget Tests (Per Slice & Full Workspace):** `dart run melos run test:changed` (plus targeted package suites `dart test` / `flutter test` across `mfe_annotations`, `mfe_core`, `mfe_codegen`, `mfe_lints`, `catalog_contract`, `catalog_mfe`, `checkout_mfe`, and `host_shell`)
*   **Visual / Golden Regression Check (macOS CI):** `dart run melos run test:goldens`
*   **Deferred Split Byte Budget Check (Run on `integration` → `main` Merge/Push & Local Validation):** `cd apps/host_shell && flutter build web --dump-info && cd ../.. && dart run tool/check_byte_budgets.dart`

--------------------------------------------------------------------------------

<!-- Provenance: Indicates initial structural drafting via EGM. -->

*Drafted with EGM*
