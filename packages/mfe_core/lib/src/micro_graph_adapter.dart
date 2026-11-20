import 'package:mfe_annotations/mfe_annotations.dart';

import 'micro_federation_registry.dart';

/// One graph resolution of a location against synthesized manifest specs.
final class ManifestMatch {
  /// [MatchedChain] when a manifest prefix owns [manifest]; [NoMatch]
  /// otherwise. Adapter specs do not redirect.
  final MatchResult result;

  /// The owning manifest when [result] is a [MatchedChain].
  final MfeManifest? manifest;

  const ManifestMatch(this.result, [this.manifest]);
}

/// Projects [manifests] into descriptors the pure matcher can resolve.
///
/// Registration order is preserved. Each route prefix becomes one root
/// [PageNodeSpec] of literal segments with empty `requiredCaps` — guards
/// stay in [MicroFederationRegistry.buildPage], not on the spec. [moduleUri]
/// is a synthetic `manifest://` id until generated descriptors replace it.
List<MfeGraphDescriptor> descriptorsFromManifests(
  Iterable<MfeManifest> manifests,
) {
  return [
    for (final manifest in manifests)
      MfeGraphDescriptor(
        mfeId: manifest.id,
        moduleUri: 'manifest://${manifest.id}',
        requires: manifest.requires,
        intents: manifest.intents,
        nodes: [
          for (var i = 0; i < manifest.routePrefixes.length; i++)
            PageNodeSpec(
              id: '${manifest.id}#$i',
              segments: _segmentsForPrefix(manifest.routePrefixes[i]),
            ),
        ],
      ),
  ];
}

/// First manifest, in registration order, whose prefix page [match]es.
///
/// Ownership is the prefix rule [MfeManifest.matchesRoute] already uses
/// (`/shop` owns `/shop/item`, not `/shopping`). [match] confirms the
/// synthesized page actually accepts that prefix; a later, longer prefix
/// does not outrank an earlier manifest.
ManifestMatch matchManifests(Iterable<MfeManifest> manifests, Uri location) {
  final path = location.path;
  final list = manifests.toList(growable: false);
  final descriptors = descriptorsFromManifests(list);
  for (var i = 0; i < list.length; i++) {
    final manifest = list[i];
    final descriptor = descriptors[i];
    for (var p = 0; p < manifest.routePrefixes.length; p++) {
      final prefix = manifest.routePrefixes[p];
      if (!_isPrefix(prefix, path)) continue;
      final result = match(<MfeGraphDescriptor>[
        descriptor,
      ], _prefixUri(prefix));
      if (result is RedirectTo) return ManifestMatch(result, manifest);
      if (result is MatchedChain &&
          result.frames.any(
            (frame) =>
                frame.nodeId == '${manifest.id}#$p' && frame.mountPath.isEmpty,
          )) {
        return ManifestMatch(result, manifest);
      }
    }
  }
  return const ManifestMatch(NoMatch());
}

/// Same boundary rule as [MfeManifest.matchesRoute].
bool _isPrefix(String prefix, String path) {
  if (prefix == '/' || path == prefix) return true;
  final normalized = prefix.endsWith('/') ? prefix : '$prefix/';
  return path.startsWith(normalized);
}

List<PathSegment> _segmentsForPrefix(String prefix) {
  if (prefix == '/' || prefix.isEmpty) return const <PathSegment>[];
  final segments = Uri.parse(prefix).pathSegments;
  return <PathSegment>[
    for (final segment in segments)
      if (segment.isNotEmpty) LiteralSegment(segment),
  ];
}

Uri _prefixUri(String prefix) {
  if (prefix == '/' || prefix.isEmpty) return Uri(path: '/');
  final path = Uri.parse(prefix).path;
  if (path.isEmpty || path == '/') return Uri(path: '/');
  return Uri(path: path);
}
