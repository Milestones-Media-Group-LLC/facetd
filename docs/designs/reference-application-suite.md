# Reference Application Suite — Flutter, Jaspr and Hybrid Federation

**Status:** Stage 1 design proposal; implementation follows review.  
**Decision:** Build purpose-built examples from scratch; keep the current catalog/checkout/receipt showcase as a regression fixture, not as the basis of the new product examples.  
**Drivers:** SHAmen SHM-019, M23.4 (#105), M26.4 (#120), M27.3 (#124), M27.4 (#125).

## 1. Goals and non-goals

- Make the first successful MFE integration understandable without reading a large showcase or learning the entire framework.
- Prove the same contracts, graph, scope rules, capability policy and state-driven workflow in Flutter mobile/desktop and Jaspr DOM/SSR. Renderers are peers, not ports of each other.
- Exercise real federation, not mock widgets or screenshots: independently loadable feature packages, generated host composition, actual intent dispatch, event subscriptions, capability changes and resource disposal.
- Demonstrate a hybrid web host without requiring the Flutter engine on the initial SEO-friendly route.
- Preserve existing CI, golden baselines and byte budgets while the new suite grows. No retirement until a coverage migration is reviewed and verified.
- Avoid building a backend product, copying SHAmen/RIVET code, importing production secrets, introducing real payment flows, or making examples a prerequisite dependency of runtime packages.

## 2. Three reference products

| Reference | Purpose | First working increment | Expanded proof |
| --- | --- | --- | --- |
| Launchpad | Minimal adoption starter (#105) | Flutter host, one task-list MFE, typed add-task intent/result, task-added event, one route, one token, deterministic in-memory data, generated host | Corresponding Jaspr host after #124, same contract and navigation descriptor, independent fresh-checkout onboarding |
| FieldDesk | Realistic team operations reference (#124, #120) | Incident queue and incident detail/review as independent feature modules, one shared command/event service, Flutter and Jaspr hosts | Assignments, timeline, admin capabilities, mount-specific DI, nested shell, retry, headless notifications, mobile/desktop/web parity, optional Riverpod adapter |
| Studio | Hybrid SSR + deferred Flutter island (#125) | Jaspr project gallery with indexable HTML; on-demand Flutter interactive layout editor | Typed configuration intents/results/events across the island bridge, capability changes, independent fault recovery and byte budgets |

Names are working names; no branding or trademark claims. Use original fixture data and accessible semantic design tokens.

### Launchpad: one concept at a time

A tiny task list is sufficient. The shell navigates to the feature via a shared address; it dispatches an AddTask intent to the registered handler; a second shell surface updates from TaskAdded. The feature owns a child scope and releases its subscription on unmount. No auth infrastructure, telemetry dashboard, custom navigation layer or third-party state package in the default starter. The tutorial explains the generated descriptor and host, the contract lock, and a single test. The app is usable on a phone from the beginning.

### FieldDesk: production-shaped without production complexity

An incident is an object of importance. Its authoritative fixture service accepts commands and emits immutable, versioned snapshots/events; clients do not infer success from button clicks. Initial lifecycle: Open -> Assigned -> Resolved, with an explicit rejected transition. The same deterministic service adapter and scripted scenario inputs run for every renderer. It may use a local fixture service initially, not a public backend or a false claim of real-time networking.

- Queue MFE: filter incidents, list priority, deep link using exported typed address.
- Incident MFE: details, assign/resolve actions, comment/review, state-based controls, recoverable error UI.
- Activity MFE: event timeline, no direct import of Queue/Incident MFEs.
- Admin MFE (later): change capabilities for the demo personas; deny beats allow, denied routes do not load or allocate route scopes.
- Headless notifications (later): consume typed events independently from rendering.
- Host personas: responder, coordinator, observer; adaptive Flutter phone/tablet/desktop and Jaspr HTML layouts. Persona is not a substitute for backend authorization.

One incident can be mounted under both a team shell and an audit shell with distinct scoped dependencies; test the mount key, parent scope precedence, and last-lease disposal. Keep the fixture service, session, bus and essential projections eager. Deferred feature loading is an optimization and never the owner of authoritative state.

### Studio: hybrid island, not a second global runtime

Jaspr renders a gallery and project detail from data with no Flutter engine fetched on those routes. Explicit edit navigation activates a Flutter Web editor; export/preview state flows across a versioned bridge. The two compiled clients may inhabit distinct JS runtimes: do not assume a Dart object identity, singleton or Stream crosses the boundary. Define typed wire codecs over the shared contract, explicit message validation, request correlation, capability snapshot/revocation, and teardown. The host owns authorization; no trust in client role claims. If using an iframe, restrict and validate origins; if same-document embedding, use an explicit allowlisted bridge. Never serialize DI instances or secrets. Add an integration test with real browser network assertions before claiming the island loads on demand.

## 3. Workspace layout and boundaries

Keep conventional workspace paths so existing invariant scanning works; do not depend on the planned arbitrary-layout scanner (#107).

```text
apps/
  host_shell/                      # existing regression showcase, retained
  launchpad_flutter/
  launchpad_jaspr/                 # after Jaspr adapter
  fielddesk_flutter/
  fielddesk_jaspr/
  studio_jaspr/
  studio_flutter_island/
contracts/
  launchpad_tasks_contract/
  fielddesk_incident_contract/
  fielddesk_activity_contract/
  studio_editor_contract/
features/
  launchpad_tasks_flutter_mfe/
  launchpad_tasks_jaspr_mfe/
  fielddesk_queue_flutter_mfe/
  fielddesk_queue_jaspr_mfe/
  fielddesk_incident_flutter_mfe/
  fielddesk_incident_jaspr_mfe/
  ... renderer-specific feature packages
packages/
  fielddesk_fixture/                # pure Dart reference service and scenario fixtures
  studio_fixture/                  # pure Dart fixture data and bridge codecs
```

Illustrative target paths, not existing files. Register every added package in Pub Workspace and the context graph. Reuse descriptor authority across renderers: one canonical graph per logical feature with identical node IDs, parameter shapes, mount addresses and required capabilities. The Jaspr generator must consume the same descriptor authority without importing Flutter UI libraries. Establish this in #124 rather than hand-writing duplicate descriptors or overriding scanner purity. Contracts remain dependency-light and renderer-neutral. Feature packages may depend on their contracts and reference service abstractions, but never another feature MFE. Use generated outputs, never hand-edit them. Keep reference-specific services out of the framework API.

## 4. Verification matrix

| Assertion | Launchpad | FieldDesk | Studio |
| --- | --- | --- | --- |
| Fresh dependency resolution, analyzer, invariant scan and codegen drift | Required | Required | Required |
| Typed intent/result/event through actual bus | Required | Required | Required, including island bridge |
| Deep link and invalid parameter handling | Required | Required | Required |
| Session isolation and scope disposal | Required | Required incl. multiple mounts | Required incl. island teardown |
| ACL deny before code load and scope creation; revocation while active | Later | Required | Required |
| Single-flight, retries, fault boundary recovery | Later | Required | Required |
| Same scenario outcome across renderers | After Jaspr lands | Required | Bridge-specific |
| Phone, tablet, desktop accessibility and navigation | Required for Flutter | Required for both hosts | Responsive gallery + editor |
| Actual browser SSR/hydration and deep links | Jaspr | Jaspr | Jaspr + Flutter island |
| Native launch, lifecycle/background-resume, Android back | Flutter | Flutter | Not applicable to web island |
| Initial and deferred byte/network budgets | Baseline | Required | Required |

Use deterministic scenario fixtures (initial state, command sequence, expected sealed outcomes, ordered event trace and final snapshot) with adapter-level tests and real renderer integration tests. No mocks of the graph, bus, loader or authorization policy in federation integration tests. Isolate per SSR request and browser session; run a concurrent two-user leakage test. Test fresh checkout and generation as well as committed outputs. Test accessibility, error and empty states, non-happy paths, and navigation restoration. Distinguish widget/golden tests, compiled builds, actual browser smoke tests, and device/emulator tests in CI evidence.

### CI evolution

Keep current host_shell web build, Goldens, budget and workspace gates intact. Add independently named example gates as each target becomes runnable; do not replace existing required status check names. Run browser integration on a compiled app and real HTTP SSR endpoint, validate initial HTML before JS, then drive hydration and navigation. Measure baseline first, then set per-target thresholds in the multi-target budget work (#112); no invented performance numbers. On Flutter mobile, use an Android emulator smoke lane and document local iOS/macOS verification where available. Report failures with renderer, scenario, expected and actual traces. A green build alone is not a passing behavioral parity gate.

## 5. Delivery order (existing milestones)

1. Stage 1 design PR: review reference products, boundaries and coverage; retain legacy fixtures.
2. Implement Launchpad Flutter under #105 as a small independently runnable starter slice; preserve the remaining CLI acceptance criteria.
3. Finish M27.1 (#122), #97 ACL security fix and #99 token IR / #123 token emission; publication/distribution remains #96. Launchpad Jaspr consumes #124 only after adapter and codegen compile.
4. Build FieldDesk's queue/detail vertical slice as the #124 reference integration. Prove both renderers from the same pure Dart scenario fixtures and descriptor authority. Expand production-shaped behavior and mobile/web adoption gates under #120; do not close #120 based on this example alone.
5. Implement Studio under #125 after #124 and #112. Do not claim hybrid support until real browser bridge/SSR/network tests pass.
6. Retire or rename legacy showcase only in a separate review with a coverage map proving equivalent or stronger regression coverage. Keep existing user-facing examples runnable until replacements are verified.

SHAmen may start its own client SDK work in parallel but should pin a tested framework revision. The examples are framework validation products, not a SHAmen-specific dependency.

## Implementation status

Single-source Launchpad vertical slice is implemented via pure-Dart [`launchpad_tasks_feature`](../../packages/launchpad_tasks_feature/README.md) (`LaunchpadTasksFeature` + `facetd_ui` + `facetd_tokens_core`), compiling via `@MicroFrontendTarget` and `@MicroHost` codegen into both Flutter ([`launchpad_flutter`](../../apps/launchpad_flutter/README.md)) and Jaspr ([`launchpad_jaspr`](../../apps/launchpad_jaspr/README.md)), plus [M27 Unified UI & Token Codegen](m27-unified-ui-codegen.md). Native mobile runner scaffolding, FieldDesk (`#124`/`#120`), and Studio hybrid islands (`#125`) remain next.

## 6. Review checklist

- [ ] Agree on product scopes and first increment.
- [ ] Confirm descriptor authority and codegen reuse without duplicate route definitions.
- [ ] Confirm legacy regression preservation and CI naming.
- [ ] Confirm no new dependency on Flutter in pure Dart/Jaspr packages.
- [ ] Slice into existing issue IDs; keep original acceptance criteria and release gates.
- [ ] Produce verified runnable examples before advertising support.

Related: [Product roadmap](product-roadmap-m22-m27.md), [Architecture](../../.context/system/architecture.md), [Invariants](../../.context/standards/invariants.md), [Verification](../../.context/system/verification.md), [Design sitemap](SITEMAP.md).
