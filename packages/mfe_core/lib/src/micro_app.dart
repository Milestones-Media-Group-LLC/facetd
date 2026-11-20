import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_annotations/mfe_annotations.dart' as graph;

import 'micro_contract_bus.dart';
import 'micro_federation_registry.dart';
import 'mfe_loader.dart';
import 'micro_scope.dart';

/// Hand-written or generated host composition.
///
/// [descriptors] lists the host descriptor first so [graph.match] prefers the
/// composed chain over a mounted MFE's own roots. The debug assert calls the
/// same [graph.validate] the host generator runs at build time.
///
/// Static ACL ([evaluate]): effective grants are [rootGrants], plus a
/// [graph.CapabilityGrants] on the registry root scope, plus [mountGrants]
/// of mount keys the match visited. The mounted MFE's module scope is never
/// read — that would be a self-grant, and the check has to be decidable
/// before the chunk is downloaded. Grants are read at resolution time only;
/// mutating them does not re-evaluate the current stack (M18).
class MicroApp implements MicroComposition {
  MicroApp({
    required MicroContractBus bus,
    required this.host,
    required List<MfeGraphDescriptor> modules,
    required this.addressBindings,
    required this.hostBuilders,
    this.mountGrants = const {},
    this.canonicalMounts = const {},
    this.rootGrants = const {},
    Map<String, List<MicroRouteGuard>> guards = const {},
    required Map<String, MfeLibraryLoader> loaders,
    required Map<String, MfeModuleBuilder> moduleBuilders,
    Map<String, Map<String, String> Function()> loadedRequires = const {},
    Map<String, String> providedContracts = const {},
    this.addressParams = const {},
    this.initialLocation = '/',
    MicroScope? rootScope,
  }) : modules = List<MfeGraphDescriptor>.unmodifiable(modules) {
    final validation = graph.validate(
      descriptors,
      addressBindings: addressBindings,
      canonicalMounts: canonicalMounts,
      addressParams: addressParams,
    );
    assert(
      validation.isClean,
      'MicroApp composition is unsound: ${validation.errors.join(', ')}',
    );
    registry = MicroFederationRegistry(
      bus: bus,
      rootScope: rootScope,
      providedContracts: providedContracts,
    );
    for (final module in this.modules) {
      final libraryLoader = loaders[module.mfeId];
      final builder = moduleBuilders[module.mfeId];
      if (libraryLoader == null || builder == null) {
        throw StateError(
          'MicroApp is missing a loader or builder for "${module.mfeId}".',
        );
      }
      registry.registerManifest(
        MfeManifest(
          id: module.mfeId,
          routePrefixes: _prefixesFor(module),
          loadLibrary: libraryLoader,
          builder: builder,
          guards: guards[module.mfeId] ?? const <MicroRouteGuard>[],
          intents: module.intents,
          requires: module.requires,
          loadedRequires: loadedRequires[module.mfeId],
        ),
      );
    }
    registry.composition = this;
    mfeLoader = MfeLoader(ensureLoaded: registry.ensureLoaded);
    registry.loader = mfeLoader;
    for (final module in this.modules) {
      if (module.defaultPolicy == MfeLoadPolicy.onDemand) continue;
      mfeLoader.load(module.mfeId, policy: module.defaultPolicy).ignore();
    }
  }

  final MfeGraphDescriptor host;
  final List<MfeGraphDescriptor> modules;
  @override
  final Map<String, String> addressBindings;
  @override
  final Map<String, MicroRouteBuilder> hostBuilders;
  final Map<NodeKey, Set<String>> mountGrants;
  final Set<NodeKey> canonicalMounts;
  final Set<String> rootGrants;
  final Map<String, Set<String>> addressParams;
  final String initialLocation;
  late final MicroFederationRegistry registry;
  late final MfeLoader mfeLoader;

  /// Host descriptor first, then mounted MFEs.
  @override
  List<MfeGraphDescriptor> get descriptors => <MfeGraphDescriptor>[
    host,
    ...modules,
  ];

  @override
  List<String> stackFor(Uri location) {
    var uri = location;
    graph.MatchResult result = const graph.NoMatch();
    for (var hop = 0; hop < 8; hop++) {
      result = graph.match(descriptors, uri, addressBindings: addressBindings);
      if (result is! graph.RedirectTo) break;
      uri = result.location;
    }
    if (result is! graph.MatchedChain || result.frames.isEmpty) {
      final target = _locationString(uri);
      if (target == initialLocation) return <String>[initialLocation];
      return <String>[initialLocation, target];
    }
    final chain = result;
    final locations = <String>[];
    for (var i = 0; i < chain.frames.length; i++) {
      final isLeaf = i == chain.frames.length - 1;
      final rendered = isLeaf
          ? _locationString(uri)
          : graph.pathFor(
              descriptors,
              chain.frames[i],
              params: chain.params,
              addressBindings: addressBindings,
            );
      if (rendered == null) continue;
      if (locations.isNotEmpty && locations.last == rendered) continue;
      locations.add(rendered);
    }
    if (locations.isEmpty) return <String>[initialLocation];
    return locations;
  }

  @override
  graph.AclDecision evaluate(graph.MatchedChain chain) {
    final granted = <String>{...rootGrants};
    final denied = <String>{};
    final scoped = registry.rootScope.maybeGet<graph.CapabilityGrants>();
    if (scoped != null) {
      granted.addAll(scoped.caps);
      denied.addAll(scoped.denied);
    }
    for (final key in chain.visited) {
      final edge = mountGrants[key];
      if (edge != null) granted.addAll(edge);
    }
    // Deny-override: explicit denies remove the capability even if granted.
    granted.removeAll(denied);
    final missing = chain.requiredCaps.difference(granted);
    if (missing.isEmpty) return const graph.Granted();
    return graph.Denied(missing);
  }

  @override
  String? mfeIdOf(NodeKey node) {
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

  /// Canonical mount, else the single param-satisfiable mount.
  NodeKey locate(String addressId, {Map<String, Object?> params = const {}}) {
    return graph.locate(
      descriptors,
      addressId,
      params: params,
      addressBindings: addressBindings,
      canonicalMounts: canonicalMounts,
    );
  }

  List<String> _prefixesFor(MfeGraphDescriptor module) {
    final prefixes = <String>[];
    for (final node in host.nodes) {
      if (node is! MountNodeSpec) continue;
      if (addressBindings[node.addressId] != module.mfeId) continue;
      final base = _ancestorLiterals(node);
      for (final root in module.nodes) {
        if (root.parent != null) continue;
        final segments = switch (root) {
          PageNodeSpec(:final segments) => segments,
          GroupNodeSpec(:final segments) => segments,
          _ => const <PathSegment>[],
        };
        final parts = <String>[...base];
        for (final segment in segments) {
          if (segment is! LiteralSegment) break;
          parts.add(segment.value);
        }
        if (parts.isEmpty) continue;
        final prefix = '/${parts.join('/')}';
        if (!prefixes.contains(prefix)) prefixes.add(prefix);
      }
    }
    return prefixes;
  }

  List<String> _ancestorLiterals(MountNodeSpec mount) {
    final chain = <MicroNodeSpec>[];
    var parentId = mount.parent;
    final guard = <String>{mount.id};
    while (parentId != null && guard.add(parentId)) {
      final parent = _find(host, parentId);
      if (parent == null) break;
      chain.add(parent);
      parentId = parent.parent;
    }
    final parts = <String>[];
    for (final node in chain.reversed) {
      final segments = switch (node) {
        PageNodeSpec(:final segments) => segments,
        GroupNodeSpec(:final segments) => segments,
        RedirectNodeSpec(:final segments) => segments,
        ShellNodeSpec(:final segments) => segments,
        MountNodeSpec() => const <PathSegment>[],
      };
      for (final segment in segments) {
        if (segment is! LiteralSegment) return parts;
        parts.add(segment.value);
      }
    }
    return parts;
  }

  static MicroNodeSpec? _find(MfeGraphDescriptor descriptor, String id) {
    for (final node in descriptor.nodes) {
      if (node.id == id) return node;
    }
    return null;
  }

  static String _locationString(Uri uri) {
    final rawPath = uri.path;
    final path = rawPath.isEmpty
        ? '/'
        : (rawPath.startsWith('/') ? rawPath : '/$rawPath');
    if (!uri.hasQuery) return path;
    return '$path?${uri.query}';
  }
}
