# Delta re-review of m17-micronode-navigation-graph.draft.md (v2)

Reviewer: feature-architect agent, 2026-11-09, verified against branch
`jlambright/feature/m16-3-goldens`. Prior review (v1): `m17-micronode-navigation-graph.review.md`.

## 1. VERDICT: approve-with-changes

v2 correctly absorbs everything v1 forced (sync-match/async-commit §2.4,
descriptor-as-authority §2.2, reconciliation/truncation/restoration §8, canonical mounts §4,
v1 §5 address encoding verbatim, loader-on-`ensureLoaded` §3). The sealed-spec table is a
better core than the combinator AST. It is **ready to promote to a plan + epic after** the
changes below are folded in; none is structural. The blocking ones: (a) move the spec types
out of `mfe_core`, (b) intents as `Set<Type>` not `Set<String>`, (c) restore the sync-gate
fast path the ACL section currently regresses, (d) three missing composition-time
validations (mount-under-redirect, duplicate sibling mounts, redirect cycles) and
mount-instance node identity, (e) de-overclaim the scanner lint's reach into host
composition.

## 2. Does the const-table deliver the v1 demands? Mostly yes — with a prescribed emission shape

**Analyzability from the unresolved AST is feasible but NOT with `ContractSurface`-grade
machinery.** `ContractSurface.fromSources` only ever evaluates `SimpleStringLiteral`
(`contract_surface.dart:244–245`) and harvests `static const String` fields — it cannot
read `const MfeGraphDescriptor(...)`. A new extractor is required, and three unresolved-AST
facts constrain it:

1. **Implicit-const constructor calls parse as `MethodInvocation`, not
   `InstanceCreationExpression`.** The codebase already knows this — the INV-04 rule
   carries the comment "unresolved AST, no `new`/`const`" (`lint_rules.dart:272–276`).
   The extractor must match constructor calls by name token, same trick.
2. **Enum references from another package do NOT break parsing.** `MicroTransition.fade` /
   `ParamType.integer` are just `PrefixedIdentifier` tokens; the scanner maps lexemes. No
   resolution needed. (`MicroTransition` is in pure-Dart `mfe_annotations`,
   `annotations.dart:4` — good.)
3. **What DOES break it: any identifier that needs constant evaluation** —
   `segments: _shared`, `CatalogRoutes.catalog` as a literal value, string interpolation,
   adjacent strings. Unresolved AST cannot evaluate them.

**Prescription (add to §6 as a hard requirement — "scanner-literal form"):** the emitter
inlines everything at generation time (it has the resolved AST, as
`mfe_module_generator.dart` already does for paths/transitions) and the emitted descriptor
is exactly one top-level `const MfeGraphDescriptor <name> = MfeGraphDescriptor(...)` where
every argument is a simple string literal, int/bool literal, list/set literal, dotted enum
name, or a nested spec constructor call of the same form — zero references to other
declarations. Ship a `GraphDescriptorSurface.fromSources` in `mfe_lints` (~100–150 lines,
`ContractSurface` sibling) plus a unit test that round-trips the emitter output through it.
Two mechanical notes: `ContractSurface.extract` skips `*.g.dart`
(`contract_surface.dart:63`), so the descriptor pass must explicitly opt
`*.descriptor.g.dart` **in**; and the "no sidecar JSON" claim then holds — the const is
the artifact.

Sync matching, no drift (single pass + builder-id assert), and matching-before-download
all hold as drafted.

## 3. Mount splicing: termination sound, three validation holes

Termination argument is correct as far as it goes: pages/redirects consume ≥1 segment,
mounts consume 0 but traverse the address-binding graph, which `AddressCycle` makes a
DAG — a finite descriptor set then bounds mount chains.
**Mount-whose-target-root-is-a-mount** is therefore fine automatically, *provided*
`AddressCycle` is computed on the binding graph (descriptor→descriptor), not per-node.
State that explicitly.

Holes:

- **Two mounts of the same descriptor under one parent.** Since mounts consume no
  segments, both splices match identical remaining paths — the second is permanently dead
  (or ambiguous, depending on `oneOf` wording). This also breaks node identity: the same
  `nodeId` now appears twice in the composed graph, which the drafted `IdClash` would
  either false-positive on or miss. Fix: (a) add a `DuplicateSiblingMount` error — reject
  at composition; (b) define composed-graph identity as **(mount-instance path, nodeId)**,
  not bare nodeId — `RouteFrame.location` already disambiguates pages, but `locate()`,
  canonical marking and grant attachment need mount-instance identity. `IdClash` stays a
  per-descriptor + sibling-address check.
- **Mount (or any child) under a `RedirectNodeSpec`.** A redirect never emits a frame and
  yields `RedirectTo`; everything parented under it is unreachable. The spec's `parent`
  field permits it. Add `UnreachableChild` to `MicroGraphError`.
- **Redirect chains.** `RedirectTo` re-enters resolution with a new location; `toNodeId`
  graphs can cycle (`a→b→a`) and `AddressCycle` doesn't cover them. Add a `RedirectCycle`
  composition check (or a resolver hop bound; prefer the static check — it's const data).

## 4. ACL delta

**Monotonicity:** holds by construction — `requiredCaps` is unioned along the chain and
nothing can subtract; a child mount genuinely cannot widen access. Fine.

**Which scopes exist at match time — be precise, the draft isn't.** Match is sync and runs
in the delegate, pre-page, pre-load. At that moment the only scopes that exist are:
`registry.rootScope` and module scopes of *already-loaded* MFEs (created inside `_load`,
`micro_federation_registry.dart:318`) — and the matcher has no `BuildContext`, so it can't
walk `MicroScopeProvider` anyway. Per-route child scopes (created per page by the
generated `MicroBoundary`, `mfe_federation_emitter.dart:252–259`) never exist at match
time. Therefore: **static-eval grants may come only from (a)
`rootScope.maybeGet<CapabilityGrants>()` and (b) grants declared as data on mount edges in
the host composition** (which should be plain composition data, not scope registrations —
evaluable with zero scopes). An MFE's own module scope must never contribute grants to its
own static check — the check must be decidable before download by definition. The draft's
"resolved through the existing MicroScope parent chain" is only true for *commit-time
dynamic gates* running inside the frame (where `MicroScopeProvider.of(context)` works).
Rewrite §3's ACL comment to say exactly this.

**Reactivity gap (new, must be stated):** `CapabilityGrants` mutating in the root scope
does not notify the delegate — the current stack is not re-evaluated on grant change. M17
policy: grants are read at resolution time only (navigation/deep link/restore); reactive
re-evaluation is M18. Say so, or someone will file it as a bug.

**Adapter phase (M17.2):** no interaction, by design — synthesized specs have empty
`requiredCaps`, and guards must stay exactly where they are: `_evaluateGuardsSync` in
`buildPage` (`micro_federation_registry.dart:439–447, 492–502`) and the async path in
`_DeferredMfeRoute._resolve` (guard before `ensureLoaded`, `:569–577`, preserving
`isLoaded == false`). M17.2 must not move guard evaluation into the matcher.

**Regression in the drafted wording:** "dynamic checks stay commit-time in-page gates" is
a behavior change the v1 review explicitly forbade. Today a `CallbackRouteGuard` that
answers **synchronously false** produces the rejection page directly from `buildPage` with
no frame, no loading flash, no load (`micro_federation_registry.dart:439–444`). If every
dynamic gate becomes in-frame, a sync rejection acquires a loading-widget frame (a
`FutureBuilder` resolves one frame later). Fix: dynamic gates keep `FutureOr`; the
delegate attempts sync evaluation pre-page (formalizing `_evaluateGuardsSync`) and only
genuinely-async gates defer into the frame. The `isLoaded == false` property survives
either way (gate-before-`ensureLoaded` in-frame), but the no-flash property needs the sync
fast path. Amend §3's ACL block and the M17.4 task.

## 5. Eager descriptor library: feasible, but the types must move

- **Builder shape: confirmed feasible, with in-repo precedent.** `.mfe.g.dart` is a
  `PartBuilder` part (`mfe_codegen.dart:10–11`, `part of 'checkout_module.dart'` in
  `checkout_module.mfe.g.dart:4`) — a part of the deferred library, unreachable eagerly;
  that is exactly why `MfeManifest` exists, as the draft says. But `mfe_sandbox_builder`
  is **already** a `LibraryBuilder` emitting a standalone library with its own imports,
  `build_to: source` (`mfe_codegen.dart:13–14`, `build.yaml`). A third builder,
  `LibraryBuilder(..., generatedExtension: '.descriptor.g.dart')`, is routine. Note
  `LibraryBuilder` takes one generator per extension, so it's a new builder entry, not a
  tack-on to `mfe_module_builder`.
- **Deferred-split integrity:** Dart defers per import, not per package. The host
  importing `package:checkout_mfe/checkout_module.descriptor.g.dart` eagerly while
  `checkout_module.dart` stays `deferred as` (`main.dart:13`) keeps the module in its
  deferred partition **iff the descriptor library's import closure never reaches the
  module library**. Anything imported by both eager and deferred code lands in the main
  partition — which is fine for spec types (tiny) and fatal for the module. Enforce with
  the M17.6 lint: `*.descriptor.g.dart` may import only `mfe_annotations` + `contracts/*`.
- **The purity bug in the draft: `MicroNodeSpec` must NOT live in `mfe_core`.** `mfe_core`
  is a Flutter package (`pubspec.yaml:9–10`) and the draft's own §3 header says "mfe_core
  (runtime)" while §6 claims the descriptor library has "no Flutter imports" —
  contradiction. For the *host* bundle Flutter is eager anyway, so the real costs are:
  INV-02-style purity (headless tooling — Mermaid export, a pure-Dart `validate()` CLI —
  can't import descriptors through Flutter), and the lint above becomes unenforceable if
  descriptors must import `mfe_core`. **Prescribed split:** `MicroNodeSpec`+subtypes,
  `PathSegment`+`ParamType`, `MfeGraphDescriptor`, `MfeLoadPolicy` → `mfe_annotations`
  (pure, `MicroTransition` already lives there, `annotations.dart:4`; deps are `meta`
  only). Runtime types stay in `mfe_core`: `MatchResult`/`RouteFrame`/`FrameSource` (holds
  widget builders), matcher, `locate()`, `validate()` can stay in `mfe_core` too since
  only the *emitted descriptors* need purity — but if the pure-Dart CLI validator is
  wanted, put the matcher/validator in `mfe_annotations` as well (they're pure functions
  over pure data; nothing in them needs Flutter).
- **One more import the descriptor needs: contracts.** See §6 below — intents force it,
  and it's safe (contracts are pure Dart and already eagerly imported by the host,
  `main.dart:9–10`).

## 6. Risks: one v1 risk re-materialized, four new

**Re-materialized:** the sync-guard fast path / no-loading-flash regression (§4 above) — a
cousin of v1 risk 1 and the "guard blocks without loading" constraint. Fix is wording +
one task bullet. Risks 2–8 are all correctly carried (reconciliation §8, precedence §8,
drift §6, fake-async M17.5-first, restoration contract test, canonical locate, cut list
§10).

**New, unique to v2:**

1. **`intents: Set<String>` breaks lazy-load-on-dispatch — the worst v2 bug.** The entire
   dispatch pipeline keys on `Type`: `_intentHandlers = <Type, Function>{}` and
   `hasHandler` (`micro_contract_bus.dart:52, 85`), `LazyHandlerResolver = Function(Type)`
   (`:48`), `resolveIntentOwner(Type)` → `manifestForIntent` → `handlesIntent(Type)`
   (`micro_federation_registry.dart:214–220, 252–257, 123`). Matching a runtime `Type`
   against descriptor *name strings* requires `intentType.toString()` — which dart2js
   minifies in release web builds, the one platform where deferred loading is the headline
   feature. Lazy loading would silently die exactly in production. **Fix:** descriptors
   carry `Set<Type>` of const type literals (`const {StartCheckoutIntent,
   OneClickBuyIntent}` — type literals are const), importing the contract packages.
   Contracts are pure Dart and eager in the host already, so this costs nothing in purity
   or bundle, and the scanner still sees the identifiers as text. Change §3's
   `final Set<String> intents` and §6 accordingly.
2. **Scanner lint overclaim.** §11 says each `MicroGraphError` "fail[s] the scanner lint" —
   but `MultiMountWithoutCanonical` and `ParamMismatch` depend on host composition
   (`MicroApp(...)` in `main.dart`), which is runtime host code the unresolved-AST scanner
   cannot see (v1 §7 said exactly this about composed graphs). Scanner can check:
   per-descriptor `IdClash`, descriptor-vs-contract `DanglingAddress`, scanner-literal
   form, descriptor-import whitelist. Canonical/ParamMismatch are `validate()` + host test
   only. Reword §11.
3. **Const-table expressiveness is a one-way door for codegen'd nodes** — scanner-literal
   form forbids shared const fragments and computed values in descriptors. Acceptable
   (codegen writes them), but document it in the emitter so a future hand-edit doesn't
   break the lint silently; the `GraphDescriptorSurface` round-trip test is the guard.
4. **The non-deferred `*_mfe` import lint will fire on the new eager descriptor import.**
   The v1-proposed lint (apps importing `*_mfe` without `deferredKeyword`) must whitelist
   `*.descriptor.g.dart` — otherwise M17.6 breaks M17.4's host. Small, but it's a
   cross-task trap worth a sentence.

(Builders-map type safety is a non-risk: both descriptor and builder are emitted from the
same resolved method signature, so a param-type mismatch is unconstructible; missing-key
is the single drift mode and is already covered.)

## 7. Task cadence: keep six, rebalance three

Cadence survives the AST removal; the matcher/splicer work replaces the combinator work
roughly 1:1. Adjustments:

- **M17.1** — add: spec/descriptor types land in `mfe_annotations` (not `mfe_core`), and
  the three new validations (`DuplicateSiblingMount`, `UnreachableChild`, `RedirectCycle`)
  plus mount-instance node identity are in scope here.
- **M17.2** — unchanged (and correctly re-states "guards untouched"); one sentence to add:
  synthesized specs carry empty `requiredCaps` and guards stay in `buildPage`.
- **M17.3** — add: third `LibraryBuilder` (`.descriptor.g.dart`), scanner-literal emission
  form, `Set<Type>` intents, and the `GraphDescriptorSurface` round-trip test (this pulls
  a sliver of M17.6 forward, where it belongs — the extractor is the emitter's test
  oracle).
- **M17.4** — add: sync-gate fast path preserved pre-page; grants-read-at-resolution-only
  policy documented.
- **M17.5** — unchanged.
- **M17.6** — `GraphDescriptorSurface`-based workspace checks (minus the two runtime-only
  errors), descriptor-import whitelist in the non-deferred lint.

## 8. Section 12 answers

1. **Mount splicing sync + terminating?** Sync yes; terminating yes *once* `AddressCycle`
   is specified on the descriptor-binding graph (which auto-handles
   mount-root-is-a-mount). Not sufficient alone: add `DuplicateSiblingMount`,
   `UnreachableChild` (mount/page under a redirect), `RedirectCycle`, and
   mount-instance-qualified composed node identity (§3 above).
2. **Static caps vs adapter-phase guards?** Yes, cleanly — they don't meet: adapter specs
   have empty `requiredCaps`; `CallbackRouteGuard`s remain in
   `buildPage`/`_DeferredMfeRoute` untouched through M17.2–M17.3. The only correction is
   at M17.4: the gate adapter must keep the `_evaluateGuardsSync` pre-page fast path
   (`micro_federation_registry.dart:492–502`) or sync rejections gain a loading flash.
3. **`ParamType` enum vs sealed?** Enum is fine. It never enters the INV-06 surface —
   segments live in descriptors, not contracts; INV-06 diffs address constructor params as
   Dart-type text (`contract_surface.dart:204–242`), untouched by `ParamType`.
   Descriptor-format evolution is codegen-internal. Converting enum→sealed for regex in
   M18 breaks switches compiler-visibly — exactly the SDD mechanism the draft wants.
4. **v1 risks reintroduced / new?** One partial reintroduction (sync-guard fast path, via
   the ACL wording) and four new: String-named intents vs Type-keyed bus (fix: const
   `Set<Type>`), scanner-lint overclaim on composition-dependent errors,
   scanner-literal-form fragility, descriptor-import leak into the eager bundle (+ lint
   false-positive). All in §6; all have cheap fixes.
5. **Cadence?** Keep M17.1–M17.6; don't merge. M17.1 didn't shrink as much as feared
   (splicer + 3 new validations + identity model), M17.3 grows (new builder + extractor
   oracle), M17.6 shrinks correspondingly. Per-task deltas in §7.
