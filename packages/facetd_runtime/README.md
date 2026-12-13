# facetd_runtime

Pure-Dart runtime primitives for **[Facetd](https://github.com/Milestones-Media-Group-LLC/flutter_mfe)** (*Many facets. One experience.*) — contract-driven microfrontends for Dart, Flutter, and Jaspr.

Flutter hosts use these types through [`facetd_flutter`](https://pub.dev/packages/facetd_flutter), which re-exports them, and Jaspr hosts use them through [`facetd_jaspr`](https://pub.dev/packages/facetd_jaspr). Depend on `facetd_runtime` directly when you write renderer-neutral feature logic or a server-side host.

## What it provides

- `MicroContractBus`: typed intent dispatch, broadcast events, and interceptors.
- `MicroScope`, `DefaultMicroScope`, and `CompositeMicroScope`: hierarchical dependency injection with ordered async disposal.
- `DagScopePool`: reference-counted scopes shared by every route under the same shell or mount.
- Capability grants, fault reports, and tracing contracts shared by both renderers.
- `RuntimeFacetdLoader`: the deferred-loading state machine with retry and prefetch policies.

## Facetd package suite

- [`facetd_core`](https://pub.dev/packages/facetd_core): Annotations, sealed contract types, and typed navigation graph engine.
- [`facetd_runtime`](https://pub.dev/packages/facetd_runtime): Pure-Dart runtime (this package).
- [`facetd_flutter`](https://pub.dev/packages/facetd_flutter) & [`facetd_codegen`](https://pub.dev/packages/facetd_codegen): Flutter host runtime and `build_runner` generators.
- [`facetd_jaspr`](https://pub.dev/packages/facetd_jaspr) & [`facetd_jaspr_codegen`](https://pub.dev/packages/facetd_jaspr_codegen): Jaspr SSR/hydration host runtime and generators.
- [`facetd_ui`](https://pub.dev/packages/facetd_ui), [`facetd_ui_flutter`](https://pub.dev/packages/facetd_ui_flutter), [`facetd_ui_jaspr`](https://pub.dev/packages/facetd_ui_jaspr): Portable declarative UI primitives and view controllers.
- [`facetd_tokens_core`](https://pub.dev/packages/facetd_tokens_core), [`facetd_tokens_flutter`](https://pub.dev/packages/facetd_tokens_flutter), [`facetd_tokens_jaspr`](https://pub.dev/packages/facetd_tokens_jaspr): W3C DTCG design tokens.
- [`facetd_concurrency`](https://pub.dev/packages/facetd_concurrency): Isolate offloading and headless background modules.
- [`facetd_lints`](https://pub.dev/packages/facetd_lints): `facetd_lint` CLI and static architecture checks.

## Installation

```yaml
dependencies:
  facetd_runtime: ^0.1.0
```

## Usage

Create one bus, root scope, and scope pool per host session, and dispose them with the session. On a server, never share a user's scope across requests.

```dart
final bus = MicroContractBus();
final root = DefaultMicroScope(bus: bus);

bus.registerIntentHandler<CreateNoteIntent, NoteCreatedResult>((intent) async {
  return MicroCompleted(NoteCreatedResult(noteId: 'n1'));
});

final resolution = await bus.dispatch<CreateNoteIntent, NoteCreatedResult>(
  CreateNoteIntent(title: 'Hello'),
);
switch (resolution) {
  case MicroCompleted(:final result):
    print(result.noteId);
  case MicroCancelled():
  case MicroFaulted():
}

await root.dispose();
bus.dispose();
```

## License

MIT. See [LICENSE](LICENSE).
