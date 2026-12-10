# mfe_runtime

Renderer-independent runtime primitives for [flutter_mfe](https://github.com/Milestones-Media-Group-LLC/flutter_mfe) microfrontends, in pure Dart.

Flutter hosts use these types through `mfe_core`, which re-exports them, and Jaspr hosts use them through `mfe_jaspr`. Depend on `mfe_runtime` directly when you write renderer-neutral feature logic or a server-side host.

## What it provides

- `MicroContractBus`: typed intent dispatch, broadcast events, and interceptors.
- `MicroScope`, `DefaultMicroScope`, and `CompositeMicroScope`: hierarchical dependency injection with ordered async disposal.
- `DagScopePool`: reference-counted scopes shared by every route under the same shell or mount.
- Capability grants, fault reports, and tracing contracts shared by both renderers.
- `RuntimeMfeLoader`: the deferred-loading state machine with retry and prefetch policies.

## Installation

```yaml
dependencies:
  mfe_runtime: ^0.1.0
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
