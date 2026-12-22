import 'package:material_ui/material_ui.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_core/facetd_core.dart' as graph;

import 'capability_grant_controller.dart';
import 'facetd_chunk_installer.dart';
import 'micro_boundary.dart';
import 'micro_contract_bus.dart';
import 'micro_federation_registry.dart';
import 'facetd_loader.dart';
import 'micro_router.dart';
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
    required List<FacetdGraphDescriptor> modules,
    required this.addressBindings,
    required this.hostBuilders,
    this.shellBuilders = const {},
    this.mountGrants = const {},
    this.mountMaskCaps = const {},
    this.mountDeniedCaps = const {},
    this.mountScopes = const {},
    this.shellScopes = const {},
    this.canonicalMounts = const {},
    this.rootGrants = const {},
    this.grantController,
    this.revocationStrategy = const PreserveInPlace(),
    Map<String, List<MicroRouteGuard>> guards = const {},
    required Map<String, FacetdLibraryLoader> loaders,
    required Map<String, FacetdModuleBuilder> moduleBuilders,
    Map<String, Map<String, String> Function()> loadedRequires = const {},
    Map<String, String> providedContracts = const {},
    this.addressParams = const {},
    this.initialLocation = '/',
    MicroScope? rootScope,
    FacetdChunkInstaller? chunkInstaller,
    @Deprecated('Use errorBuilder instead.') this.fallbackBuilder,
    this.errorBuilder,
    this.deniedBuilder,
    this.localeOverride,
    Duration? attemptTimeout,
    Duration graceDelay = Duration.zero,
    void Function(FacetdChunkInstallProgress progress)? onChunkProgress,
  }) : modules = List<FacetdGraphDescriptor>.unmodifiable(modules) {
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
      deniedBuilder: deniedBuilder,
    );
    if (fallbackBuilder != null ||
        errorBuilder != null ||
        localeOverride != null) {
      registry.rootScope.registerSingleton<MicroBoundaryDefaults>(
        MicroBoundaryDefaults(
          // ignore: deprecated_member_use_from_same_package
          fallbackBuilder: fallbackBuilder,
          errorBuilder: errorBuilder,
          localeOverride: localeOverride,
        ),
      );
    }
    for (final module in this.modules) {
      final libraryLoader = loaders[module.mfeId];
      final builder = moduleBuilders[module.mfeId];
      if (libraryLoader == null || builder == null) {
        throw StateError(
          'MicroApp is missing a loader or builder for "${module.mfeId}".',
        );
      }
      final effectiveLoader = chunkInstaller == null
          ? libraryLoader
          : wrapWithChunkInstaller(
              mfeId: module.mfeId,
              installer: chunkInstaller,
              loadLibrary: libraryLoader,
            );
      registry.registerBundle(
        FacetdBundleRegistration(
          id: module.mfeId,
          loadLibrary: effectiveLoader,
          builder: builder,
          guards: guards[module.mfeId] ?? const <MicroRouteGuard>[],
          intents: module.intents,
          requires: module.requires,
          loadedRequires: loadedRequires[module.mfeId],
        ),
      );
    }
    registry.composition = this;
    mfeLoader = FacetdLoader(
      ensureLoaded: registry.ensureLoaded,
      attemptTimeout: attemptTimeout,
      graceDelay: graceDelay,
      chunkInstaller: chunkInstaller,
      onChunkProgress: onChunkProgress,
    );
    registry.loader = mfeLoader;
    for (final module in this.modules) {
      if (module.defaultPolicy == FacetdLoadPolicy.onDemand) continue;
      mfeLoader.load(module.mfeId, policy: module.defaultPolicy).ignore();
    }
  }

  final FacetdGraphDescriptor host;
  final List<FacetdGraphDescriptor> modules;
  @override
  final Map<String, String> addressBindings;
  @override
  final Map<String, MicroRouteBuilder> hostBuilders;
  @override
  final Map<String, MicroShellBuilder> shellBuilders;
  final Map<NodeKey, Set<String>> mountGrants;
  final Map<NodeKey, Set<String>> mountMaskCaps;
  final Map<NodeKey, Set<String>> mountDeniedCaps;
  @override
  final Map<NodeKey, MicroScopeConfigurator> mountScopes;
  @override
  final Map<NodeKey, MicroScopeConfigurator> shellScopes;
  final Set<NodeKey> canonicalMounts;
  final Set<String> rootGrants;
  @override
  final CapabilityGrantController? grantController;
  @override
  final CapabilityRevocationStrategy revocationStrategy;
  final Map<String, Set<String>> addressParams;
  final String initialLocation;
  @Deprecated('Use errorBuilder instead.')
  final WidgetBuilder? fallbackBuilder;
  final MicroBoundaryErrorBuilder? errorBuilder;
  final MicroCapabilityDeniedBuilder? deniedBuilder;
  final Locale? localeOverride;
  late final MicroFederationRegistry registry;
  late final FacetdLoader mfeLoader;

  /// Host descriptor first, then mounted MFEs.
  @override
  List<FacetdGraphDescriptor> get descriptors => <FacetdGraphDescriptor>[
    host,
    ...modules,
  ];

  @override
  List<String> stackFor(Uri location) {
    var uri = location;
    graph.MatchResult result = const graph.NoMatch();
    for (var hop = 0; hop < 8; hop++) {
      result = graph.match(
        descriptors,
        uri,
        addressBindings: addressBindings,
        rootDescriptors: <FacetdGraphDescriptor>[host],
      );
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
          : (i < chain.resolvedFrames.length
                ? chain.resolvedFrames[i].concreteLocation
                : graph.pathFor(
                    descriptors,
                    chain.frames[i],
                    params: chain.params,
                    addressBindings: addressBindings,
                  ));
      if (rendered == null) continue;
      if (locations.isNotEmpty && locations.last == rendered) continue;
      locations.add(rendered);
    }
    if (locations.isEmpty) return <String>[initialLocation];
    return locations;
  }

  @override
  graph.AclDecision evaluate(graph.MatchedChain chain) {
    final scopedFromScope = registry.rootScope
        .maybeGet<graph.CapabilityGrants>();
    final scopedFromController = grantController?.value;
    final graph.CapabilityGrants? scopedGrants;
    if (scopedFromController != null && scopedFromScope != null) {
      scopedGrants = graph.CapabilityGrants(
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
      final spec = _findNodeSpec(key.nodeId);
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

    return graph.evaluateAcl(
      chain: chain,
      rootGrants: rootGrants,
      scopedGrants: scopedGrants,
      mountGrants: mountGrants,
      mountMaskCaps: effectiveMasks,
      mountDeniedCaps: effectiveDenies,
    );
  }

  MicroNodeSpec? _findNodeSpec(String nodeId) {
    for (final descriptor in descriptors) {
      for (final node in descriptor.nodes) {
        if (node.id == nodeId) return node;
      }
    }
    return null;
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

  static String _locationString(Uri uri) {
    final rawPath = uri.path;
    final path = rawPath.isEmpty
        ? '/'
        : (rawPath.startsWith('/') ? rawPath : '/$rawPath');
    if (!uri.hasQuery) return path;
    return '$path?${uri.query}';
  }
}
