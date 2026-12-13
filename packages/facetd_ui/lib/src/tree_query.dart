import 'nodes.dart';

/// Walks [root] in pre-order and collects every node of type [T].
List<T> findFacetdNodes<T extends FacetdNode>(FacetdNode root) {
  final results = <T>[];
  void visit(FacetdNode node) {
    if (node is T) {
      results.add(node);
    }
    switch (node) {
      case FacetdScaffold(:final actions, :final body):
        for (final action in actions) {
          visit(action);
        }
        visit(body);
      case FacetdCenteredContainer(:final child):
        visit(child);
      case FacetdColumn(:final children):
        for (final child in children) {
          visit(child);
        }
      case FacetdRow(:final children):
        for (final child in children) {
          visit(child);
        }
      case FacetdCard(:final child):
        visit(child);
      case FacetdListTile(:final trailing):
        if (trailing != null) visit(trailing);
      case FacetdCustomSlot(:final fallback):
        if (fallback != null) visit(fallback);
      case FacetdText():
      case FacetdTextField():
      case FacetdButton():
      case FacetdBadge():
      case FacetdDivider():
      case FacetdSpacer():
        break;
    }
  }

  visit(root);
  return results;
}
