# M21: DAG-Scoped Dependency Injection (`MicroScope` Along the Navigation Graph)

*   **Status:** Proposed / Implemented (local)
*   **Date:** 2026-11-23

--------------------------------------------------------------------------------

## 1. Problem Statement

Before M21, `flutter_mfe` organized `MicroScope` instances as a strict 3-tier tree:

```text
rootScope                (1 per MicroApp / MicroFederationRegistry; app lifetime)
 ├── moduleScope(mfeId)  (1 per loaded deferred MFE via rootScope.createChildScope())
 │    └── routeScope     (1 per mounted MicroBoundary; disposed LIFO on pop — INV-05)
```

While this preserves `INV-05` route teardown, it ignores the composed navigation graph (`MatchedChain` / `NodeKey`):

1. **No mount-edge or shell-edge overrides:** Mounting the same MFE twice (for example `/guest/checkout` and `/member/checkout`) shares a single `moduleScope('checkout')` parented directly under `rootScope`, preventing mount-specific overrides.
2. **No ancestor inheritance across MFE boundaries:** A nested mount `Host -> Shell -> Mount1 -> MFE A -> Mount2 -> MFE B` skips `Shell`, `Mount1`, and `Mount2` scopes because `moduleScope(B)` parents directly to `rootScope`.
3. **Host pages and `ShellNavigator` lack ambient scopes:** Host routes and persistent `ShellNavigator` wrappers do not automatically expose `rootScope` or shell-lifetime scopes via `MicroScopeProvider`.
4. **Bus handlers lack `MicroScope` access:** `MicroAppModule.registerOnBus(MicroContractBus bus)` does not receive the module's `MicroScope`, forcing intent handlers to bypass DI (for example hardcoding `CatalogRepository.demo`).

---

## 2. Unfolded DAG Scope Topology

A navigation graph is a compile-time DAG (`MfeGraphDescriptor`), whereas dependency lookup requires an unambiguous runtime parent chain and deterministic teardown. When `graph.match()` resolves a URL, it unfolds the DAG into a linear chain of visited `NodeKey(mountPath, nodeId)` entries (`root -> shell -> mount -> ... -> leaf`).

M21 models scopes along that unfolded active path while keeping each loaded MFE bundle's `moduleScope(mfeId)` isolated:

```text
rootScope                          (app lifetime — host singletons)
 ├── shellScope(shellNodeKey)      (ref-counted lifetime while ShellNavigator / subtree active)
 │    └── mountScope(mountNodeKey) (ref-counted lifetime while mount subtree active)
 │         └── routeScope(frame)   (MicroBoundary lifetime; disposed LIFO on pop — INV-05)
 └── moduleScope(mfeId)            (bundle lifetime; module internals & bus handlers)
```

---

## 3. Lookup Precedence & `CompositeMicroScope`

A mounted MFE route sits at the intersection of its DAG position (`dagScopes`: `[innerMount, ..., outerMount, innerShell, ..., outerShell]`) and its bundle identity (`moduleScope(mfeId) -> rootScope`).

`CompositeMicroScope(local: routeScope, overrides: dagScopes)` resolves dependencies `get<T>()` / `maybeGet<T>()` in strict innermost-to-outermost order:

1. `routeScope` (`local.maybeGetLocal<T>()`) — route-local registrations
2. `mountScopes` (innermost -> outermost via `override.maybeGetLocal<T>()`) — per-mount overrides
3. `shellScopes` (innermost -> outermost via `override.maybeGetLocal<T>()`) — per-shell singletons/state
4. `moduleScope(mfeId)` (`local` parent local bindings) — MFE-private defaults
5. `rootScope` (`local` ancestor chain) — host app-wide singletons

Using `maybeGetLocal<T>()` on each `overrides` scope ensures a shell or mount scope never short-circuits to `rootScope` ahead of `moduleScope(mfeId)`. Writes (`register*`, `onDispose`, `dispose`) on `CompositeMicroScope` target `local` only, so popping a route never disposes shared shell, mount, or module scopes.

---

## 4. Ref-Counted `DagScopePool` & `DagScopeLease` Lifecycle

Navigator exit transitions overlap incoming and outgoing routes, and multiple routes can share the same ancestor `ShellNodeSpec` or `MountNodeSpec`. Therefore `MicroRouterDelegate` manages active DAG scopes through a ref-counted `DagScopePool` paired with `DagScopeLease` (`StatefulWidget`):

- **`DagScopeLease.initState`:** Acquires missing scopes along the ordered chain `nodes` (outermost -> innermost, setting each child scope's parent to the preceding acquired scope or `rootScope`) and invokes each node's `MicroScopeConfigurator` once when created.
- **Swap / update preservation (`didUpdateWidget`):** Acquires the new chain **before** releasing the previous keys, so shared prefix `shellScope` / `mountScope` instances retain `refCount >= 1` and survive inner navigation seamlessly.
- **`DagScopeLease.dispose`:** Releases keys in reverse order (innermost -> outermost). When a scope's `refCount` reaches `0`, it is removed from `DagScopePool` and disposed in LIFO order.
- **Failure rollback & ACL containment:**
  - If a `MicroScopeConfigurator` throws during `acquire`, the partial scope and any newly created scopes in that acquisition are disposed and rolled back immediately without leaking entries into the pool.
  - ACL-denied routes (`Denied` from `evaluateAcl`) render `CapabilityDeniedPage` **without** a `DagScopeLease` and **without** invoking any `mountScopes` or `shellScopes` configurator.
  - Mid-session revocation under `TruncateToAllowed` / `TruncateWithDenialPage` / `PreserveInPlace` replaces or removes the live page's `DagScopeLease`, triggering disposal when unmounted.

---

## 5. Architectural Invariants Preserved

- **`INV-01` (MFE Isolation):** Cross-MFE types injected across a `mountScopes` or `shellScopes` edge belong in `contracts/*_contract` interfaces, never concrete classes from another `features/*_mfe`.
- **`INV-02` & `INV-07` (Pure-Dart Descriptors):** `*.descriptor.g.dart` remains pure `const` data with zero closures or DI types. Scope configurators (`Map<NodeKey, MicroScopeConfigurator> mountScopes` and `shellScopes`) attach externally on `MicroApp` and generated `$HostMicroApp`.
- **`INV-05` (Crash Containment):** `MicroBoundary` syncs `MicroDagScopeProvider.maybeOf(context)` into `_effectiveScope`, exposes it via `MicroScopeProvider`, resolves `MicroFaultReporter` through it, and disposes **only** its own `widget.scope` on unmount.

---

## 6. Scoped Bus Registration (`onRegister`)

`@MicroFrontend` classes may declare either:
- `static void onRegister(MicroContractBus bus)` (existing 1-arg signature), or
- `static void onRegister(MicroContractBus bus, MicroScope scope)` (2-arg signature).

`MfeModuleReader` validates the optional second positional parameter as `MicroScope`, and `MfeFederationEmitter` emits `$ClassName.onRegister(bus, scope);` so intent handlers can resolve `moduleScope -> rootScope` dependencies (e.g., `CatalogModule.onRegister` resolving `CatalogRepository` from `scope`).
