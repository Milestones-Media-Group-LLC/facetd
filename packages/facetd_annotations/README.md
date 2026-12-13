# facetd_annotations

Pure-Dart annotations, sealed contract types, and the typed navigation graph engine for **[Facetd](https://github.com/Milestones-Media-Group-LLC/flutter_mfe)** (*Many facets. One experience.*).

This package has no Flutter dependency, so contract packages and server-side (Jaspr) hosts can depend on it.

## What it provides

- Annotations read by [`facetd_codegen`](https://pub.dev/packages/facetd_codegen) and [`facetd_jaspr_codegen`](https://pub.dev/packages/facetd_jaspr_codegen): `@MicroFrontend`, `@MicroFrontendTarget`, `@MicroRoute`, `@PathParam`, `@QueryParam`, `@MicroHost`, `Mount`, and `@MicroContract`.
- Marker interfaces for contract types: `MicroIntent`, `MicroResult`, `MicroEvent`, and `MicroNodeAddress`.
- The sealed `MicroResolution<R>` returned by intent dispatch: `MicroCompleted`, `MicroCancelled`, and `MicroFaulted`.
- Graph specs (`FacetdGraphDescriptor`, `PageNodeSpec`, `ShellNodeSpec`, `MountNodeSpec`, `RedirectNodeSpec`, typed `ParamSegment`s) and the matcher behind deep links: `match`, `locate`, `pathFor`, `validate`, and `evaluateAcl` for capability checks.
- `toMermaid` for exporting a composed graph as a Mermaid diagram.

## Installation

```yaml
dependencies:
  facetd_annotations: ^0.1.0
```

## Example

A contract package declares its name and version, plus sealed intents and results:

```dart
@MicroContract('notes', version: '1.0.0')
library;

import 'package:facetd_annotations/facetd_annotations.dart';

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
```

See the [Facetd README](https://github.com/Milestones-Media-Group-LLC/flutter_mfe#quick-start) for the full contract, feature, and host walkthrough.

## License

MIT. See [LICENSE](LICENSE).
