import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:test/test.dart';

void main() {
  test('facetd_jaspr re-exports facetd_core annotations and graph specs', () {
    const mfe = MicroFrontend('notes');
    const host = MicroHost(
      host: [PageNodeSpec(id: 'home', segments: [])],
    );
    const descriptor = FacetdGraphDescriptor(
      mfeId: 'notes',
      moduleUri: 'package:notes_mfe/notes_module.dart',
      nodes: [
        PageNodeSpec(id: 'list', segments: [LiteralSegment('notes')]),
      ],
    );

    expect(mfe.id, 'notes');
    expect(host.host, hasLength(1));
    expect(descriptor.nodes.single.id, 'list');
  });
}
