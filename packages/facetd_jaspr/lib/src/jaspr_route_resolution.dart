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

  final concrete = formatLocationUri(uri);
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
  return collectDagScopeNodes(
    chain: chain,
    descriptors: composition.descriptors,
    shellScopes: composition.shellScopes,
    mountScopes: composition.mountScopes,
  );
}
