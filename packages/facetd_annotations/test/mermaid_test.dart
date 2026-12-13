import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:test/test.dart';

void main() {
  test('toMermaid emits nodes and edges', () {
    final text = toMermaid([
      const FacetdGraphDescriptor(
        mfeId: 'host',
        moduleUri: 'package:host/app.dart',
        nodes: [
          PageNodeSpec(id: 'home', segments: [LiteralSegment('home')]),
          MountNodeSpec(id: 'shop_mount', parent: 'home', addressId: 'shop'),
          RedirectNodeSpec(
            id: 'old',
            segments: [LiteralSegment('old')],
            toNodeId: 'home',
          ),
        ],
      ),
    ]);
    expect(text, startsWith('flowchart TD'));
    expect(text, contains('home["home (page)"]'));
    expect(text, contains('shop_mount["shop_mount → shop"]'));
    expect(text, contains('home --> shop_mount'));
    expect(text, contains('shop_mount -.-> shop'));
    expect(text, contains('old --> home'));
  });
}
