import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

import 'jaspr_micro_module.dart';

/// A route the host can render without fetching a deferred library.
sealed class JasprRouteResolution {
  const JasprRouteResolution();

  String get location;
}

/// ACL granted. [mfeId] is null for a host-owned page.
final class JasprRouteMatched extends JasprRouteResolution {
  @override
  final String location;
  final MatchedChain chain;
  final String? mfeId;
  final NodeKey leaf;
  final Map<String, Object?> params;

  const JasprRouteMatched({
    required this.location,
    required this.chain,
    required this.mfeId,
    required this.leaf,
    required this.params,
  });
}

/// Static capability denial. The chunk must not be fetched.
final class JasprRouteDenied extends JasprRouteResolution {
  @override
  final String location;
  final MatchedChain chain;
  final Denied decision;
  final String? mfeId;

  const JasprRouteDenied({
    required this.location,
    required this.chain,
    required this.decision,
    required this.mfeId,
  });
}

/// No graph node claimed [location].
final class JasprRouteNotFound extends JasprRouteResolution {
  @override
  final String location;

  const JasprRouteNotFound({required this.location});
}

/// Follows redirects (at most eight hops) then evaluates the ACL.
///
/// A [Denied] result is final: callers must not load [JasprRouteDenied.mfeId].
JasprRouteResolution resolveJasprRoute(
  JasprMicroComposition composition,
  Uri location,
) {
  var uri = location;
  MatchResult result = const NoMatch();
  for (var hop = 0; hop < 8; hop++) {
    result = match(
      composition.descriptors,
      uri,
      addressBindings: composition.addressBindings,
      rootDescriptors: <FacetdGraphDescriptor>[composition.host],
    );
    if (result is! RedirectTo) break;
    uri = result.location;
  }

  final concrete = _locationString(uri);
  if (result is! MatchedChain || result.frames.isEmpty) {
    return JasprRouteNotFound(location: concrete);
  }

  final leaf = result.frames.last;
  final frame = result.resolvedFrames.isNotEmpty
      ? result.resolvedFrames.last
      : null;
  final decision = composition.evaluate(result);
  final mfeId = composition.mfeIdOf(leaf);
  final rendered = frame?.concreteLocation ?? concrete;
  if (decision is Denied) {
    return JasprRouteDenied(
      location: rendered,
      chain: result,
      decision: decision,
      mfeId: mfeId,
    );
  }
  final pathParams = frame?.pathParams ?? result.params;
  return JasprRouteMatched(
    location: rendered,
    chain: result,
    mfeId: mfeId,
    leaf: leaf,
    params: <String, Object?>{...uri.queryParameters, ...pathParams},
  );
}

/// Outermost → innermost shell and configured mount nodes along [chain].
///
/// Denied chains do not acquire scopes; call this only for [JasprRouteMatched].
List<DagScopeNode> dagScopeNodesFor(
  MatchedChain chain,
  JasprMicroComposition composition,
) {
  final nodes = <DagScopeNode>[];
  final seen = <NodeKey>{};
  for (final key in chain.visited) {
    if (!seen.add(key)) continue;
    final spec = _findNodeSpec(key, composition);
    if (spec is ShellNodeSpec) {
      nodes.add(
        DagScopeNode(key: key, configurator: composition.shellScopes[key]),
      );
    } else if (spec is MountNodeSpec &&
        composition.mountScopes.containsKey(key)) {
      nodes.add(
        DagScopeNode(key: key, configurator: composition.mountScopes[key]),
      );
    }
  }
  return nodes;
}

MicroNodeSpec? _findNodeSpec(NodeKey key, JasprMicroComposition composition) {
  final descriptors = composition.descriptors;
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

String _locationString(Uri uri) {
  final rawPath = uri.path;
  final path = rawPath.isEmpty
      ? '/'
      : (rawPath.startsWith('/') ? rawPath : '/$rawPath');
  if (!uri.hasQuery) return path;
  return '$path?${uri.query}';
}
