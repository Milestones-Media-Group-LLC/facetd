import 'package:facetd_annotations/facetd_annotations.dart';

/// Pure-Dart Mermaid exporter for composed navigation descriptors.
///
/// Walks the node specs and emits a `flowchart` diagram. Nodes, mounts,
/// redirects and groups appear as labeled nodes; parent edges and mount
/// edges are drawn. No matching or loading behavior is changed.
String toMermaid(List<FacetdGraphDescriptor> descriptors) {
  final buffer = StringBuffer('flowchart TD\n');
  final seen = <String>{};

  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      final id = _safe(node.id);
      if (!seen.add(id)) continue;
      final label = _label(node);
      buffer.writeln('  $id["$label"]');
    }
  }

  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      final id = _safe(node.id);
      final parent = node.parent;
      if (parent != null) {
        buffer.writeln('  ${_safe(parent)} --> $id');
      }
      if (node is MountNodeSpec) {
        buffer.writeln('  $id -.-> ${_safe(node.addressId)}');
      }
      if (node is RedirectNodeSpec) {
        buffer.writeln('  $id --> ${_safe(node.toNodeId)}');
      }
    }
  }

  return buffer.toString();
}

String _safe(String raw) => raw.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');

String _label(MicroNodeSpec node) => switch (node) {
  PageNodeSpec() => '${node.id} (page)',
  GroupNodeSpec() => '${node.id} (group)',
  MountNodeSpec() => '${node.id} → ${node.addressId}',
  RedirectNodeSpec() => '${node.id} ⤳ ${node.toNodeId}',
  ShellNodeSpec() => '${node.id} (shell)',
};
