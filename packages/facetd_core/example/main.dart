import 'package:facetd_core/facetd_core.dart';

sealed class NotesIntent implements MicroIntent {
  const NotesIntent();
}

final class CreateNoteIntent extends NotesIntent {
  const CreateNoteIntent({required this.title});

  final String title;
}

sealed class NotesResult implements MicroResult {
  const NotesResult();
}

final class NoteCreatedResult extends NotesResult {
  const NoteCreatedResult({required this.noteId});

  final String noteId;
}

sealed class NotesAddress implements MicroNodeAddress {
  const NotesAddress();
}

final class NotesListAddress extends NotesAddress {
  static const String nodeId = 'notes.list';

  const NotesListAddress();
}

void main() {
  const notesDescriptor = FacetdGraphDescriptor(
    mfeId: 'notes',
    moduleUri: 'package:notes_mfe/notes_module.dart',
    intents: <Type>{CreateNoteIntent},
    nodes: <MicroNodeSpec>[
      PageNodeSpec(
        id: NotesListAddress.nodeId,
        segments: <PathSegment>[LiteralSegment('notes')],
      ),
    ],
  );

  const hostDescriptor = FacetdGraphDescriptor(
    mfeId: 'host',
    moduleUri: 'package:host_app/app.dart',
    nodes: <MicroNodeSpec>[
      PageNodeSpec(id: 'home', segments: <PathSegment>[]),
      MountNodeSpec(
        id: 'mount_notes',
        parent: 'home',
        addressId: NotesListAddress.nodeId,
      ),
    ],
  );

  const bindings = <String, String>{NotesListAddress.nodeId: 'notes'};
  final validation = validate(const <FacetdGraphDescriptor>[
    hostDescriptor,
    notesDescriptor,
  ], addressBindings: bindings);
  assert(validation.isClean);

  final result = match(
    const <FacetdGraphDescriptor>[hostDescriptor, notesDescriptor],
    Uri.parse('/notes'),
    addressBindings: bindings,
  );
  assert(result is MatchedChain);

  final mermaid = toMermaid(const <FacetdGraphDescriptor>[
    hostDescriptor,
    notesDescriptor,
  ]);
  assert(mermaid.contains('flowchart TD'));

  const MicroResolution<NotesResult> completed = MicroCompleted<NotesResult>(
    NoteCreatedResult(noteId: 'n1'),
  );
  assert(completed is MicroCompleted<NotesResult>);
}
