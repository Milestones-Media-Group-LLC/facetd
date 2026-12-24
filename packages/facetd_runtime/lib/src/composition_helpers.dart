import 'package:facetd_core/facetd_core.dart';

import 'capability_grants.dart';
import 'dag_scope_pool.dart';
import 'micro_scope.dart';

/// Linear node lookup across [descriptors] by [nodeId].
///
/// Preserves the descriptor-order scan used during static ACL evaluation.
MicroNodeSpec? findNodeSpecById(
  List<FacetdGraphDescriptor> descriptors,
  String nodeId,
) {
  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      if (node.id == nodeId) return node;
    }
  }
  return null;
}

/// Mount-path-aware node lookup across [descriptors] for [key].
///
/// Searches `descriptors.first` when `key.mountPath.isEmpty` and
/// `descriptors.skip(1)` otherwise before falling back to all [descriptors].
MicroNodeSpec? findNodeSpecByKey(
  List<FacetdGraphDescriptor> descriptors,
  NodeKey key,
) {
  if (descriptors.isEmpty) return null;
  if (key.mountPath.isEmpty) {
    for (final node in descriptors.first.nodes) {
      if (node.id == key.nodeId) return node;
    }
  } else {
    for (final descriptor in descriptors.skip(1)) {
      for (final node in descriptor.nodes) {
        if (node.id == key.nodeId) return node;
      }
    }
  }
  for (final descriptor in descriptors) {
    for (final node in descriptor.nodes) {
      if (node.id == key.nodeId) return node;
    }
  }
  return null;
}

/// Evaluates static ACLs for [chain] using composition-level grants and mount
/// capability overrides.
///
/// Merges any [CapabilityGrants] registered on [rootScope] with the snapshot
/// from [grantSource], collects [MountNodeSpec.maskCaps] and
/// [MountNodeSpec.deniedCaps] along `chain.visited`, and delegates to
/// [evaluateAcl].
AclDecision evaluateCompositionAcl({
  required MatchedChain chain,
  required List<FacetdGraphDescriptor> descriptors,
  required MicroScope rootScope,
  CapabilityGrantSource? grantSource,
  Set<String> rootGrants = const {},
  Map<NodeKey, Set<String>> mountGrants = const {},
  Map<NodeKey, Set<String>> mountMaskCaps = const {},
  Map<NodeKey, Set<String>> mountDeniedCaps = const {},
}) {
  final scopedFromScope = rootScope.maybeGet<CapabilityGrants>();
  final scopedFromController = grantSource?.value;
  final CapabilityGrants? scopedGrants;
  if (scopedFromController != null && scopedFromScope != null) {
    scopedGrants = CapabilityGrants(
      <String>{...scopedFromController.caps, ...scopedFromScope.caps},
      denied: <String>{
        ...scopedFromController.denied,
        ...scopedFromScope.denied,
      },
    );
  } else {
    scopedGrants = scopedFromController ?? scopedFromScope;
  }

  var effectiveMasks = mountMaskCaps;
  var effectiveDenies = mountDeniedCaps;
  for (final key in chain.visited) {
    final spec = findNodeSpecById(descriptors, key.nodeId);
    if (spec is MountNodeSpec) {
      if (spec.maskCaps.isNotEmpty) {
        if (identical(effectiveMasks, mountMaskCaps)) {
          effectiveMasks = <NodeKey, Set<String>>{...mountMaskCaps};
        }
        effectiveMasks[key] = <String>{
          ...?effectiveMasks[key],
          ...spec.maskCaps,
        };
      }
      if (spec.deniedCaps.isNotEmpty) {
        if (identical(effectiveDenies, mountDeniedCaps)) {
          effectiveDenies = <NodeKey, Set<String>>{...mountDeniedCaps};
        }
        effectiveDenies[key] = <String>{
          ...?effectiveDenies[key],
          ...spec.deniedCaps,
        };
      }
    }
  }

  return evaluateAcl(
    chain: chain,
    rootGrants: rootGrants,
    scopedGrants: scopedGrants,
    mountGrants: mountGrants,
    mountMaskCaps: effectiveMasks,
    mountDeniedCaps: effectiveDenies,
  );
}

/// Collects deduplicated outermost-to-innermost [DagScopeNode] entries for
/// [ShellNodeSpec] and configured [MountNodeSpec] nodes along `chain.visited`.
List<DagScopeNode> collectDagScopeNodes({
  required MatchedChain chain,
  required List<FacetdGraphDescriptor> descriptors,
  Map<NodeKey, MicroScopeConfigurator> shellScopes = const {},
  Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},
}) {
  final nodes = <DagScopeNode>[];
  final seen = <NodeKey>{};
  for (final key in chain.visited) {
    if (!seen.add(key)) continue;
    final spec = findNodeSpecByKey(descriptors, key);
    if (spec is ShellNodeSpec) {
      nodes.add(DagScopeNode(key: key, configurator: shellScopes[key]));
    } else if (spec is MountNodeSpec && mountScopes.containsKey(key)) {
      nodes.add(DagScopeNode(key: key, configurator: mountScopes[key]));
    }
  }
  return nodes;
}

/// Resolves the owning MFE id for [node], or `null` when [node] belongs to
/// [host] or is not present in [modules].
String? resolveMfeIdOf({
  required FacetdGraphDescriptor host,
  required Iterable<FacetdGraphDescriptor> modules,
  required NodeKey node,
}) {
  if (host.nodes.any((candidate) => candidate.id == node.nodeId)) {
    return null;
  }
  for (final module in modules) {
    if (module.nodes.any((candidate) => candidate.id == node.nodeId)) {
      return module.mfeId;
    }
  }
  return null;
}

/// Formats [uri] into a normalized location string (`path` or `path?query`)
/// with a guaranteed leading `/`.
String formatLocationUri(Uri uri) {
  final rawPath = uri.path;
  final path = rawPath.isEmpty
      ? '/'
      : (rawPath.startsWith('/') ? rawPath : '/$rawPath');
  if (!uri.hasQuery) return path;
  return '$path?${uri.query}';
}
