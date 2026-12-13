# Facetd

![Facetd — Many facets. One experience.](docs/branding/hero.svg)

**Independent by design. Unified by contract.**

Facetd is a contract-driven microfrontend framework for **Dart, Flutter and Jaspr**. Build independently owned features, compose them through explicit contracts, and enforce the boundaries that keep a growing application maintainable.

![MIT license](https://img.shields.io/badge/license-MIT-67E8F9?style=flat-square) ![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?style=flat-square) ![Architecture](https://img.shields.io/badge/federation-compile--time-6366F1?style=flat-square)

[Quick start](#quick-start) · [Packages](#packages) · [Examples](#examples) · [Architecture rules](#architecture-rules) · [Brand assets](docs/branding/README.md)

> **Development status:** Facetd is the new project identity. The current implementation still uses the `mfe_*` package names shown below. Repository and package renaming and public package release are separate steps; the examples use the current workspace.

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

## Packages

| Package | What it does |
| --- | --- |
| [`mfe_annotations`](packages/mfe_annotations) | Pure-Dart annotations (`@MicroFrontend`, `@MicroRoute`, `@MicroHost`, `@MicroContract`), sealed intent/result types, and the navigation graph engine. |
| [`mfe_runtime`](packages/mfe_runtime) | Renderer-independent contract bus, scoped DI, DAG scope pool, and loader. |
| [`mfe_core`](packages/mfe_core) | Flutter host runtime: `MicroBoundary`, the graph router, `MicroApp`, and deferred loading. |
| [`mfe_codegen`](packages/mfe_codegen) | `build_runner` generators for module federation, graph descriptors, host composition, and sandbox harnesses. |
| [`mfe_concurrency`](packages/mfe_concurrency) | Isolate offloading, transferable payloads, and headless background modules. |
| [`mfe_lints`](packages/mfe_lints) | `mfe_lint` CLI that enforces the architecture rules below. |
| [`mfe_ui`](packages/mfe_ui), [`mfe_ui_flutter`](packages/mfe_ui_flutter), [`mfe_ui_jaspr`](packages/mfe_ui_jaspr) | Write a feature's UI once in pure Dart and render it with Material 3 or as Jaspr HTML/CSS. |
| [`mfe_jaspr`](packages/mfe_jaspr), [`mfe_jaspr_codegen`](packages/mfe_jaspr_codegen) | Jaspr SSR/hydration host runtime and its generators. |
| [`mfe_tokens_core`](packages/mfe_tokens_core), [`mfe_tokens_flutter`](packages/mfe_tokens_flutter), [`mfe_tokens_jaspr`](packages/mfe_tokens_jaspr) | W3C DTCG design tokens compiled to a Flutter `ThemeExtension` and CSS custom properties for Jaspr. |

## Quick start

A minimal app has three packages: a contract, a feature MFE, and a host.

**1. The contract** is pure Dart and depends only on `mfe_annotations`. It holds everything two MFEs may share.

```dart
@MicroContract('notes', version: '1.0.0')
library;

import 'package:mfe_annotations/mfe_annotations.dart';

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

**2. The feature MFE** depends on `mfe_core`, `mfe_annotations`, and the contract, with `mfe_codegen` and `build_runner` as dev dependencies. It owns its intent handlers and routes.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';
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
import 'package:mfe_annotations/mfe_annotations.dart';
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

`mfe_lint` (from `mfe_lints`) checks these in CI:

- Feature MFEs never import other feature MFEs; they communicate through contracts.
- Contracts and `mfe_annotations` stay pure Dart, with no Flutter or `dart:ui` imports.
- Intents, results, and addresses are sealed hierarchies.
- Feature MFEs style through design tokens, not raw color literals.
- Every mounted route runs inside a `MicroBoundary` with its own child scope.
- Contracts are versioned and lock their public surface in `contract.lock.json`.
- Hosts import UI MFEs only `deferred as`, except their generated descriptors.

- Flutter feature and host code uses the separated `material_ui` and `cupertino_ui` libraries as applicable.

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

See [`.context/system/verification.md`](.context/system/verification.md) for the full gate and [`AGENTS.md`](AGENTS.md) for contributor guidance.

## License

MIT. See [LICENSE](LICENSE).

Facetd is a Milestones Media Group project. See the [brand and launch kit](docs/branding/README.md) for messaging and reusable assets.
