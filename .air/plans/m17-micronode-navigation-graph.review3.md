# Final pre-promotion review (v4) of m17-micronode-navigation-graph.draft.md

Reviewer: feature-architect agent, 2026-11-09. Scope: §5 delta (generated host composition)
+ the maintainer's granularity/flexibility thesis + promotion verdict. v1/v2 settlements
re-checked only where §5 touches them. Prior reviews: `…review.md` (v1), `…review2.md` (v2).

Verdict: **GO — promote with amendments** (all local edits, no structural change). The
amendments were applied to the draft (v5) on 2026-11-09.

## A. The v4 delta (§5, generated host composition): sound, with four concrete fixes

**A.1 Const-annotation feasibility — YES, verified, with one provenance prescription.**
- `@MicroHost(mounts: [Mount(catalogDescriptor, ...)])` is legal: descriptors are top-level
  consts in eagerly-importable `*.descriptor.g.dart`, const values cross package boundaries
  in annotations, and every type involved (`MicroHost`, `Mount`, the spec types) lives in
  pure-Dart `mfe_annotations` per the v2 split. `Set<Type>` intents inside the nested
  descriptor are const type literals — fine in a const context.
- Reading it: source_gen hands a `DartObject`; nested reading of sealed subtypes means
  switching on `object.type` names via `getField` — tedious but routine (the codegen
  package is on `analyzer: ^8.4.1`, `source_gen: ^4.2.4`,
  `packages/mfe_codegen/pubspec.yaml:9-11`; precedent for annotation-driven generation is
  `MicroSandboxGenerator`, a `GeneratorForAnnotation` already doing `ConstantReader` reads).
- **The real catch the draft glossed: recovering which library DEFINED
  `catalogDescriptor`.** The evaluated constant is a value; deriving the deferred import
  needs the descriptor's defining library URI. Two mechanisms exist — `DartObject.variable`
  (`analyzer/lib/dart/constant/value.dart:69-70`) gives the const variable element and
  thence `library.source.uri`; or walking the resolved annotation AST. Both work, both are
  analyzer-API-churn-sensitive. **Prescription: the per-MFE descriptor builder embeds
  `final String moduleUri;` (e.g. `'package:catalog_mfe/catalog_module.dart'`) as a plain
  string literal in `MfeGraphDescriptor`.** The descriptor becomes self-describing; the
  `foo.descriptor.g.dart → foo.dart` filename convention demotes from derivation mechanism
  to a consistency assert in the descriptor builder. This also survives barrel re-exports
  and keeps scanner-literal form intact (it's a string literal).

**A.2 Derived `deferred as` emission and build ordering — YES, with one cycle note.**
- A `LibraryBuilder` emitting its own `deferred as` imports is ordinary generated Dart;
  `build_to: source` with both builder entries matches the existing `build.yaml` shape
  exactly (`packages/mfe_codegen/build.yaml:17-22` — `mfe_sandbox_builder` is the
  standalone-`LibraryBuilder` precedent, confirmed at `mfe_codegen.dart:13-14`).
- Cross-package ordering is safe as claimed: descriptors are committed `build_to: source`
  outputs, so the host build resolves them as ordinary dependency sources; staleness is
  already the `codegen:check` gate's job.
- **One pitfall the draft missed: the input/output import cycle.** If `@MicroHost` sits in
  `main.dart` and `main.dart` imports `main.host.g.dart`, the generator's resolver sees an
  unresolved import on a clean build. It works (resolution errors on a missing generated
  file don't abort source_gen; auto_route ships this exact pattern), but the clean
  prescription is: put `@MicroHost` in its own small library (`lib/app.dart` →
  `app.host.g.dart`), `main.dart` imports the generated library.

**A.3 Build-time `validate()` failing codegen — right call.** `throw
InvalidGenerationSourceError` surfaces in `build_runner` and the `codegen:check` CI gate
with element context; composition mistakes as compile-stage failures is strictly better
than debug asserts for generated hosts, and the runtime path remains for the escape hatch.
Two requirements to state explicitly: (1) **one implementation** — the builder calls the
same pure `validate()` from `mfe_annotations` that the debug assert calls; no second
validator to drift; (2) **collect-all, not fail-fast** — the build error enumerates every
`MicroGraphError`, or fixing compositions becomes whack-a-mole.

**A.4 Dual path (generated + escape hatch) — acceptable divergence risk, needs one
guard.** Both paths target the public `MicroApp` API, which is the right shape. Risks: the
generated path gets all the test traffic; the escape hatch rots; and generated code
quietly starts using internals the hand-written path can't. Guard: (a) an **escape-hatch
parity test** — one hand-written composition of the same descriptors asserted equivalent
(same resolved chains for a fixture URL set) to the generated one; (b) acceptance
criterion that `.host.g.dart` imports only public `mfe_core`/`mfe_annotations` API. The
sandbox-as-one-mount-client claim checks out and is actually an upgrade: today's sandbox
imports the module **eagerly** (`import '$sourceFileName';`,
`mfe_sandbox_generator.dart:~73`), so rebasing it on the host builder makes every sandbox
exercise the real deferred-load path.

**A.5 Contradictions with v1/v2 — one, and it's a gap, not a conflict.** All v2
constraints survive: descriptor import whitelist and the `*.descriptor.g.dart` lint
whitelist are kept (§9 M17.6); scanner-vs-validate split is correctly *upgraded* not
contradicted (build-time validate sees the composition the unresolved-AST scanner can't —
consistent with v1 §7); guards/sync-fast-path untouched. **The gap: host-owned node
builders.** `PageNodeSpec(id: 'home', ...)` in the annotation is pure data — the dashboard
widget can't be const annotation cargo, and §5's
`runApp(ShowcaseHostApp(app: $ShowcaseAppMicroApp))` never said where `_buildDashboard`
(today `main.dart:210-218`, with its theme-notifier coupling) plugs in. Prescription:
**the generated composition exposes one required named builder parameter per host
`PageNodeSpec`** (e.g. `$ShowcaseAppMicroApp(homeBuilder: ...)`) — missing builder =
compile error, consistent with SDD; a `Map<String, MicroRouteBuilder>` fallback is weaker
(runtime check) and shouldn't be the primary.

## B. The granularity/flexibility thesis

**B.1 Definition-site orthogonality — true for correctness, asymmetric for lint
coverage.** Since every node is const spec data, the three definition sites (generated
per-route descriptors, host-inline `host:` list, shared pure-Dart packages) genuinely
compose through one matcher, one `validate()`, one `locate()`. Verified non-couplings:
`NodeKey` mount-instance identity is computed at composition, indifferent to where the
spec was written; canonical/grants live on `Mount` edges (host-owned), never in
descriptors — so host-local and shared specs can't smuggle policy. Two real footnotes:
(a) host-inline pages need the builder binding from A.5 — without it the "define it in
main.dart" story doesn't actually run; (b) **lint-coverage asymmetry**: scanner-literal
form and `GraphDescriptorSurface` apply only to `*.descriptor.g.dart` (the extractor opts
those in; everything else keeps the `.g.dart`-skip at `contract_surface.dart:63`).
Hand-written specs are invisible to the workspace scanner — but for `@MicroHost` apps,
build-time `validate()` works on *evaluated constants* and needs no literal form, so
nothing breaks; they're just checked at a different stage. State this asymmetry in §7 so
nobody expects IdClash lints on hand-written specs.

**B.2 GroupNodeSpec — ADD IN M17.** The gap is real: to hang `requiredCaps` or a mount at
`/catalog`-level without a page, or to group `/v2/...`, the v4 table forced a
`PageNodeSpec` parent — which injects an unwanted frame into every deep-link back stack.
That was the one hole in the maintainer's "node at each segment" thesis, and it is
genuinely cheap. Exact semantics:
- `final class GroupNodeSpec extends MicroNodeSpec { final List<PathSegment> segments; }`
  with **segments non-empty** (a zero-segment group is just caps-on-child or a mount-edge
  grant; keeping ≥1 preserves the §4 termination argument without new reasoning) and
  **children required** — a group can never terminate a match (it emits no frame), so a
  childless group is statically dead: add `MicroGraphError.ChildlessGroup`.
- Matcher: consume segments, bind params, union `requiredCaps`, recurse; contribute **no
  `RouteFrame`**. `locate()`: prepend segments on the canonical print. Validator:
  `UnreachableChild` unchanged (redirect-parent only).
- Restoration/back-stack: confirmed no impact — reconciliation, truncation, `Page.name`
  and `MicroRestorableState` all key on **frame locations** (`micro_router.dart`, v1 §2),
  and a group adds segments to locations but no frame; the chain simply skips it. No new
  restoration naming, no truncation change.
- Guidance: *multi-segment `PageNodeSpec` patterns remain the default; use `GroupNodeSpec`
  only to attach caps/mounts/grouping at a path level that must not appear in the back
  stack.*

**B.3 Anti-patterns to state in §4:** (1) host policy (grants, canonical flags, mounts of
*other* MFEs) never goes inside an MFE descriptor — mount edges own it (extends v1 §5's
"no path templates in contracts"); (2) do not fragment one logical page into per-segment
`PageNodeSpec`s — one frame per segment pollutes the deep-link stack and restoration keys;
(3) `GroupNodeSpec` is not a shell — no nested navigator semantics until M18's
`ShellNodeSpec`.

## C. Verdict: GO — promote with the following amendments

1. **§3:** add `GroupNodeSpec` (segments ≥1, children required, no frame) and
   `ChildlessGroup` to `MicroGraphError`; add `moduleUri` field to `MfeGraphDescriptor`.
2. **§4:** GroupNodeSpec semantics + guidance line + the three-item anti-pattern block.
3. **§5:** (a) builder-binding paragraph — required named builder param per host
   `PageNodeSpec`; (b) `moduleUri` is the derivation source, filename convention is a
   builder assert; (c) `@MicroHost` lives in its own library to avoid the clean-build
   import cycle; (d) build-time validate = same `validate()` function, collect-all error
   reporting; (e) escape-hatch parity test + public-API-only constraint on generated code.
4. **§7:** add the lint-coverage asymmetry sentence; GroupNodeSpec joins the spec union.
5. **§9 tasks — cadence holds at six:** M17.1 adds GroupNodeSpec + `ChildlessGroup`
   (small); M17.3 adds `moduleUri` emission + filename assert; **M17.4** (already carrying
   host generation — correct home) adds builder-param binding, parity test,
   separate-library annotation note, collect-all build errors; M17.5/M17.6 unchanged
   (M17.6's whitelist already covers the new imports). M17.4 is now the heaviest task but
   still one coherent deliverable; do not split.
6. **§11:** add acceptance criteria — group node resolves with no frame and correct caps
   union; `ChildlessGroup` fails the build; parity test green; `.host.g.dart` restricted
   to public API.

Everything else in v4 — including the §5 claims about `LibraryBuilder` precedent,
`build_to: source` ordering, and the scanner opt-in — checked out against the cited code.
