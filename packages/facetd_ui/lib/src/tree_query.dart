import 'nodes.dart';
import 'viewport.dart';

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
      case FacetdLink(:final child):
        visit(child);
      case FacetdForm(:final children):
        for (final child in children) {
          visit(child);
        }
      case FacetdWrap(:final children):
        for (final child in children) {
          visit(child);
        }
      case FacetdVideo(:final fallback):
        if (fallback != null) visit(fallback);
      case FacetdAudio(:final fallback):
        if (fallback != null) visit(fallback);
      case FacetdViewportNode(
        :final wideSlot,
        :final desktopSlot,
        :final tabletSlot,
        :final phoneSlot,
        :final watchSlot,
        :final fallback,
      ):
        _visitViewportSlot(wideSlot, visit);
        _visitViewportSlot(desktopSlot, visit);
        _visitViewportSlot(tabletSlot, visit);
        _visitViewportSlot(phoneSlot, visit);
        _visitViewportSlot(watchSlot, visit);
        if (fallback != null) visit(fallback());
      case FacetdText():
      case FacetdTextField():
      case FacetdButton():
      case FacetdBadge():
      case FacetdDivider():
      case FacetdSpacer():
      case FacetdChip():
      case FacetdSegmentedControl():
      case FacetdSelect():
      case FacetdSwitch():
      case FacetdImage():
        break;
    }
  }

  visit(root);
  return results;
}

void _visitViewportSlot(
  FacetdViewportSlot<FacetdNode>? slot,
  void Function(FacetdNode) visit,
) {
  if (slot == null) return;
  switch (slot) {
    case UnifiedViewportSlot<FacetdNode>(:final builder):
      visit(builder());
    case OrientedViewportSlot<FacetdNode>(:final portrait, :final landscape):
      if (portrait != null) visit(portrait());
      if (landscape != null) visit(landscape());
  }
}
