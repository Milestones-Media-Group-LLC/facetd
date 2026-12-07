import 'nodes.dart';

/// Walks [root] in pre-order and collects every node of type [T].
List<T> findMfeNodes<T extends MfeNode>(MfeNode root) {
  final results = <T>[];
  void visit(MfeNode node) {
    if (node is T) {
      results.add(node);
    }
    switch (node) {
      case MfeScaffold(:final actions, :final body):
        for (final action in actions) {
          visit(action);
        }
        visit(body);
      case MfeCenteredContainer(:final child):
        visit(child);
      case MfeColumn(:final children):
        for (final child in children) {
          visit(child);
        }
      case MfeRow(:final children):
        for (final child in children) {
          visit(child);
        }
      case MfeCard(:final child):
        visit(child);
      case MfeListTile(:final trailing):
        if (trailing != null) visit(trailing);
      case MfeCustomSlot(:final fallback):
        if (fallback != null) visit(fallback);
      case MfeText():
      case MfeTextField():
      case MfeButton():
      case MfeBadge():
      case MfeDivider():
      case MfeSpacer():
        break;
    }
  }

  visit(root);
  return results;
}
