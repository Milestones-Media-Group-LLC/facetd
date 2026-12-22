# Facetd

![Facetd — Many facets. One experience.](docs/branding/hero.svg)

**Independent by design. Unified by contract.**

Facetd is a contract-driven microfrontend framework for **Dart, Flutter and Jaspr**. Build independently owned features, compose them through explicit contracts, and enforce the boundaries that keep a growing application maintainable.

![MIT license](https://img.shields.io/badge/license-MIT-67E8F9?style=flat-square) ![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?style=flat-square) ![Architecture](https://img.shields.io/badge/federation-compile--time-6366F1?style=flat-square)

[Quick start](#quick-start) · [Comparisons](#how-facetd-compares) · [Packages](#packages) · [Examples](#examples) · [Architecture rules](#architecture-rules) · [Brand assets](docs/branding/README.md)

## Why Facetd?

As applications grow, folder conventions alone cannot prevent unwanted coupling. Facetd provides explicit feature boundaries, typed communication, generated composition and architecture checks that can run in CI.

| Pillar | What Facetd provides |
| --- | --- |
| **Composition** | Generated host composition, typed route graphs, deep links and deferred imports. |
| **Contracts** | Pure-Dart, versioned interfaces for intents, results, events and addresses. |
| **Isolation** | Route-scoped dependencies and rendering error boundaries. |
| **Portability** | Renderer-independent runtime, with Flutter and Jaspr adapters and supported shared UI abstractions. |
| **Governance** | Architectural lints, contract surface locks and generated feature sandboxes. |

## How it fits together

![Conceptual architecture: independent features composed by a host, communicating through typed contracts on a shared runtime with Flutter and Jaspr integrations.](docs/branding/architecture.svg)

Each feature owns its implementation and routes. Hosts compose features from generated descriptors; sibling features communicate through contracts rather than implementation imports. A mounted route has its own dependency scope and rendering error boundary.

**Scope:** Facetd uses compile-time federation, not independently deployed remote modules. Deferred loading behavior depends on the target and build configuration. Rendering error boundaries are not process or security sandboxes. Shared UI is limited to the supported renderer-independent abstractions.

## In action

| Federated MFE navigation (`facetd_flutter`) | Light ↔ dark DTCG tokens (`facetd_tokens_flutter`) |
| --- | --- |
| ![Federated MFE navigation flow](docs/media/mfe_navigation_flow.webp) | ![DTCG design tokens light/dark transition](docs/media/tokens_theme_toggle.webp) |

## How Facetd compares

BLoC and Riverpod 3 focus on intra-feature state and DI; `go_router` focuses on URL routing; GetX bundles mutable reactive helpers with a global service locator. Facetd combines concise controllers, DAG-scoped DI, and fluent sealed-union viewport builders with compile-time microfrontend boundaries and dual Flutter + Jaspr SSR portability.

| Dimension | Facetd | BLoC (`flutter_bloc`) | Riverpod 3 | GetX | `go_router` |
| --- | --- | --- | --- | --- | --- |
| **State & controllers** | Pure-Dart `FacetdViewController<T>` or Flutter widgets | `Bloc<E, S>` / `Cubit<S>` | `@riverpod` `Notifier` / `AsyncNotifier` | `GetxController` + `.obs` | External |
| **Scoped DI & teardown** | `MicroScope` + `DagScopePool` (`route > mount > shell > module > root`) | Widget-tree `BlocProvider` / `RepositoryProvider` | `ProviderScope` overrides + `autoDispose` | Global `Get.put` / `Get.find` | External |
| **Cross-feature CI isolation & contract locks** | Built-in (`facetd_lint` `INV-01`, `contract.lock.json` `INV-06`) | Convention only | Convention only | Convention only | Convention only |
| **Routing, `deferred as` chunks & `MicroBoundary`** | Generated DAG router, pre-load `CapabilityGrants`, per-route fault boundary | External | External | `GetPage` (eager, no fault boundary) | `GoRouter` (manual deferred, no fault boundary) |
| **Responsive viewports** | Sealed `.wide()`..`.watch()` + `portrait`/`landscape` (box-aware Flutter + `@media` SSR CSS) | None | None | `GetResponsiveView` (window-global Flutter only) | None |
| **Flutter + Jaspr SSR** | Single-source pure-Dart runtime, tokens & `facetd_ui` | Pure-Dart core; Flutter-only UI | Pure-Dart core; Flutter-only UI | Flutter-only | Flutter-only |

**Replaces or wraps:** Build features end-to-end with `FacetdViewController` and `MicroScope`, or keep **Riverpod 3** / **BLoC** private inside an existing MFE while Facetd enforces cross-feature contracts, deferred chunking, and `MicroBoundary` containment.

See **[Side-by-side code comparisons (`docs/comparisons.md`)](docs/comparisons.md)** for full code examples across state, contracts, scoped DI, responsive viewports, routing, and brownfield adoption.

## Packages

### Start here (Flutter — 3 packages)

| Package | What it does |
| --- | --- |
| [`facetd_core`](packages/facetd_core) | Pure-Dart annotations (`@MicroFrontend`, `@MicroRoute`, `@MicroHost`, `@MicroContract`), sealed contract types, and the navigation graph engine. |
| [`facetd_flutter`](packages/facetd_flutter) | Flutter host runtime: `MicroBoundary`, graph router, `MicroApp`, `FacetdLoader`, and deferred loading (**re-exports `facetd_core` and `facetd_runtime`**). |
| [`facetd_codegen`](packages/facetd_codegen) | `build_runner` generators for module federation, graph descriptors, host composition, and sandbox harnesses. |

### Optional add-ons

| Package | What it does |
| --- | --- |
| [`facetd_cli`](packages/facetd_cli) | `facetd` CLI to scaffold workspaces (`facetd init`), add contract + MFE pairs (`facetd add`), verify invariants (`facetd check`), and inspect graphs (`facetd inspect`). |
| [`facetd_test`](packages/facetd_test) | Widget & unit test harness: `warmUpAndTest`, `pumpMicroApp`, `settleFacetd`, `MockMicroContractBus`, `TestMicroScope`, and `InlineIsolateManager`. |
| [`facetd_lints`](packages/facetd_lints) | `facetd_lint` CLI enforcing architecture boundaries (`--disable` and `--roots` supported for gradual adoption). |
| [`facetd_tokens_flutter`](packages/facetd_tokens_flutter) | W3C DTCG design tokens compiled to `FacetdDesignTokens` (`ThemeExtension`, re-exports `facetd_tokens_core`). |
| [`facetd_concurrency`](packages/facetd_concurrency) | Isolate offloading, transferable payloads, headless background modules, and `IsolateManager.inline()` for tests. |
| [`facetd_jaspr`](packages/facetd_jaspr), [`facetd_jaspr_codegen`](packages/facetd_jaspr_codegen), [`facetd_tokens_jaspr`](packages/facetd_tokens_jaspr) | Pure-Dart Jaspr SSR/hydration host runtime, generators, and `--facetd-*` CSS custom properties. |
| [`facetd_ui`](packages/facetd_ui), [`facetd_ui_flutter`](packages/facetd_ui_flutter), [`facetd_ui_jaspr`](packages/facetd_ui_jaspr) | Write a feature's UI once in pure Dart (`FacetdNode`, `FacetdViewController`) and render it with Material 3 or Jaspr HTML/CSS. |

### Shared foundation packages (re-exported automatically)

Flutter and Jaspr apps do not need to depend on these directly — `facetd_flutter`, `facetd_jaspr`, and `facetd_tokens_*` re-export them.

| Package | What it does |
| --- | --- |
| [`facetd_runtime`](packages/facetd_runtime) | Pure-Dart renderer-independent runtime: contract bus, scoped DI, DAG scope pool, and `RuntimeFacetdLoader`. |
| [`facetd_tokens_core`](packages/facetd_tokens_core) | Pure-Dart W3C DTCG parser, IR, and CSS/Flutter emitter primitives. |

## Quick start

Scaffold a working workspace in seconds with [`facetd_cli`](packages/facetd_cli):

```bash
dart pub global activate facetd_cli
facetd init my_app
cd my_app && facetd check .
```

Under the hood, a minimal app has three packages: a contract, a feature MFE, and a host.

**1. The contract** is pure Dart and depends only on `facetd_core`. It holds everything two MFEs may share.

```dart
@MicroContract('notes', version: '1.0.0')
library;

import 'package:facetd_core/facetd_core.dart';

const String notesContractVersion = '1.0.0';

sealed class NotesIntent implements MicroIntent {}

final class CreateNoteIntent extends NotesIntent {
  CreateNoteIntent({required this.title});
  final String title;
}

sealed class NotesResult implements MicroResult {}

final class NoteCreatedResult extends NotesResult {
  NoteCreatedResult({required this.noteId});
  final String noteId;
}

final class NoteCreated implements MicroEvent {
  NoteCreated({required this.noteId});
  final String noteId;
}

sealed class NotesAddress implements MicroNodeAddress {
  const NotesAddress();
}

final class NotesListAddress extends NotesAddress {
  static const String nodeId = 'notes.list';
  const NotesListAddress();
}
```

**2. The feature MFE** depends on `facetd_flutter` and the contract, with `facetd_codegen` and `build_runner` as dev dependencies (`facetd_flutter` re-exports `facetd_core`). It owns its intent handlers and routes.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:notes_contract/notes_contract.dart';

part 'notes_module.mfe.g.dart';

@MicroFrontend('notes', requires: {'notes': '^1.0.0'})
class NotesModule {
  static void onRegister(MicroContractBus bus, MicroScope scope) {
    bus.registerIntentHandler<CreateNoteIntent, NoteCreatedResult>((intent) async {
      if (intent.title.trim().isEmpty) return const MicroCancelled();
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      bus.fireEvent(NoteCreated(noteId: id));
      return MicroCompleted(NoteCreatedResult(noteId: id));
    });
  }

  @MicroRoute('/notes', id: 'list')
  static Widget list(BuildContext context) => const NotesPage();

  @MicroRoute('/notes/:noteId', id: 'detail', parent: 'list')
  static Widget detail(BuildContext context, @PathParam('noteId') String noteId) =>
      NoteDetailPage(noteId: noteId);
}
```

Run `dart run build_runner build` in the MFE package. It writes `notes_module.mfe.g.dart` (the federation), `notes_module.descriptor.g.dart` (a const graph descriptor hosts can import eagerly), and `notes_module.sandbox.g.dart` (a standalone harness: `flutter run -t lib/notes_module.sandbox.g.dart`).

**3. The host** declares where MFEs mount. Codegen turns this into `$NotesHostMicroApp` and imports the MFE `deferred as`, so supported builds can load its code on demand.

```dart
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:notes_contract/notes_contract.dart';
import 'package:notes_mfe/notes_module.descriptor.g.dart';

@MicroHost(
  host: [PageNodeSpec(id: 'home', segments: [])],
  mounts: [Mount(notesDescriptor, under: 'home', addressId: NotesListAddress.nodeId)],
)
class NotesHost {
  const NotesHost();
}
```

```dart
final bus = MicroContractBus();
final host = $NotesHostMicroApp(
  bus: bus,
  rootScope: DefaultMicroScope(bus: bus),
  providedContracts: const {'notes': notesContractVersion},
  homeBuilder: (context, params) => const HomePage(),
);

runApp(MaterialApp.router(routerConfig: MicroRouterConfig(registry: host.app.registry)));
```

From anywhere, `MicroNavigation.of(context).push('/notes')` opens the MFE, and `bus.on<NoteCreated>()` lets the host react without importing the feature. If a route throws while building, `MicroBoundary` contains it to that route and offers a retry; the rest of the app keeps working.

## Architecture rules

`facetd_lint` (from `facetd_lints`) checks these in CI:

- Feature MFEs never import other feature MFEs; they communicate through contracts.
- Contracts and `facetd_core` stay pure Dart, with no Flutter or `dart:ui` imports.
- Intents, results, and addresses are sealed hierarchies.
- Feature MFEs style through `FacetdDesignTokens`, not raw color literals.
- Every mounted route runs inside a `MicroBoundary` with its own child scope.
- Contracts are versioned and lock their public surface in `contract.lock.json`.
- Hosts import UI MFEs only `deferred as`, except their generated descriptors.
- Flutter feature and host code uses the separated `material_ui` and `cupertino_ui` libraries as applicable.
- Feature MFEs route through `MicroNavigation` / `MicroRouterDelegate` rather than calling `Navigator.pushNamed` directly.

Adopting Facetd incrementally in an existing workspace? Relax opinionated rules or scan custom directory roots with `--disable` and `--roots`:
`dart run facetd_lints:facetd_lint --disable=INV-04,INV-08 --roots=packages,apps`.

The full specification is in [`.context/standards/invariants.md`](.context/standards/invariants.md).

## Examples

- [`apps/launchpad_flutter`](apps/launchpad_flutter) and [`apps/launchpad_jaspr`](apps/launchpad_jaspr): one task-list feature written once in pure Dart and hosted by both Flutter and Jaspr.
- [`apps/host_shell`](apps/host_shell): a storefront with catalog, checkout, and a headless receipt service, plus telemetry and fault reporting.

## Development

This repository is a Dart pub workspace managed with Melos. The workspace currently declares Dart `^3.14.0`; use a compatible Flutter SDK.

```bash
flutter pub get
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run lint:invariants
dart run melos run codegen:check
```

See [CONTRIBUTING.md](CONTRIBUTING.md), [`.context/system/verification.md`](.context/system/verification.md), and [`AGENTS.md`](AGENTS.md) for contributor guidance and verification commands.

## Security & Community

- Report vulnerabilities privately via [SECURITY.md](SECURITY.md).
- Participation is governed by our [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## License

MIT. See [LICENSE](LICENSE).

Facetd is a Milestones Media Group project. See the [brand and launch kit](docs/branding/README.md) for messaging and reusable assets.
