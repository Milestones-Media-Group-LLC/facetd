import 'package:facetd_core/facetd_core.dart' as graph;
import 'package:facetd_runtime/facetd_runtime.dart';

import 'jaspr_chunk_loader.dart';
import 'jaspr_federation_registry.dart';
import 'jaspr_micro_module.dart';

/// Hand-written or generated Jaspr host composition.
///
/// [descriptors] lists the host descriptor first so [graph.match] prefers the
/// composed chain over a mounted MFE's own roots. The debug assert calls the
/// same [graph.validate] the host generator runs at build time.
///
/// Static ACL ([evaluate]): effective grants are [rootGrants], plus a
/// [graph.CapabilityGrants] on the registry root scope, plus [mountGrants]
/// of mount keys the match visited. The mounted MFE's module scope is never
/// read — that would be a self-grant, and the check has to be decidable
/// before the chunk is downloaded.
class JasprMicroApp implements JasprMicroComposition {
  JasprMicroApp({
    required MicroContractBus bus,
    required this.host,
    required List<graph.FacetdGraphDescriptor> modules,
    required this.addressBindings,
    required this.hostBuilders,
    this.mountGrants = const {},
    this.mountMaskCaps = const {},
    this.mountDeniedCaps = const {},
    this.mountScopes = const {},
    this.shellScopes = const {},
    this.canonicalMounts = const {},
    this.rootGrants = const {},
    Map<String, List<JasprRouteGuard>> guards = const {},
    required Map<String, JasprLibraryLoader> loaders,
    required Map<String, JasprModuleBuilder> moduleBuilders,
    Map<String, Map<String, String> Function()> loadedRequires = const {},
    Map<String, String> providedContracts = const {},
    this.addressParams = const {},
    this.initialLocation = '/',
    this.grantController,
    this.revocationStrategy = const PreserveInPlace(),
    MicroScope? rootScope,
  }) : modules = List<graph.FacetdGraphDescriptor>.unmodifiable(modules) {
    final validation = graph.validate(
      descriptors,
      addressBindings: addressBindings,
      canonicalMounts: canonicalMounts,
      addressParams: addressParams,
    );
    assert(
      validation.isClean,
      'JasprMicroApp composition is unsound: ${validation.errors.join(', ')}',
    );
    registry = JasprFederationRegistry(
      bus: bus,
      rootScope: rootScope,
      providedContracts: providedContracts,
    );
    for (final module in this.modules) {
      final libraryLoader = loaders[module.mfeId];
      final builder = moduleBuilders[module.mfeId];
      if (libraryLoader == null || builder == null) {
        throw StateError(
          'JasprMicroApp is missing a loader or builder for "${module.mfeId}".',
        );
      }
      registry.registerBundle(
        JasprBundleRegistration(
          id: module.mfeId,
          loadLibrary: libraryLoader,
          builder: builder,
          guards: guards[module.mfeId] ?? const <JasprRouteGuard>[],
          intents: module.intents,
          requires: module.requires,
          loadedRequires: loadedRequires[module.mfeId],
        ),
      );
    }
    registry.composition = this;
    mfeLoader = RuntimeFacetdLoader<JasprMicroModule>(
      ensureLoaded: registry.ensureLoaded,
    );
    registry.loader = mfeLoader;
    chunks = JasprHydrationChunkLoader(loader: mfeLoader);
    for (final module in this.modules) {
      if (module.defaultPolicy == graph.FacetdLoadPolicy.onDemand) continue;
      chunks.load(module.mfeId, policy: module.defaultPolicy).ignore();
    }
  }

  @override
  final graph.FacetdGraphDescriptor host;
  final List<graph.FacetdGraphDescriptor> modules;
  @override
  final Map<String, String> addressBindings;
  @override
  final Map<String, JasprRouteBuilder> hostBuilders;
  final Map<graph.NodeKey, Set<String>> mountGrants;
  final Map<graph.NodeKey, Set<String>> mountMaskCaps;
  final Map<graph.NodeKey, Set<String>> mountDeniedCaps;
  @override
  final Map<graph.NodeKey, MicroScopeConfigurator> mountScopes;
  @override
  final Map<graph.NodeKey, MicroScopeConfigurator> shellScopes;
  final Set<graph.NodeKey> canonicalMounts;
  final Set<String> rootGrants;
  final Map<String, Set<String>> addressParams;
  final String initialLocation;
  final RuntimeCapabilityGrantController? grantController;
  final CapabilityRevocationStrategy revocationStrategy;
  late final JasprFederationRegistry registry;
  late final RuntimeFacetdLoader<JasprMicroModule> mfeLoader;
  late final JasprHydrationChunkLoader chunks;

  @override
  List<graph.FacetdGraphDescriptor> get descriptors =>
      <graph.FacetdGraphDescriptor>[host, ...modules];

  @override
  graph.AclDecision evaluate(graph.MatchedChain chain) {
    return evaluateCompositionAcl(
      chain: chain,
      descriptors: descriptors,
      rootScope: registry.rootScope,
      grantSource: grantController,
      rootGrants: rootGrants,
      mountGrants: mountGrants,
      mountMaskCaps: mountMaskCaps,
      mountDeniedCaps: mountDeniedCaps,
    );
  }

  @override
  String? mfeIdOf(graph.NodeKey node) {
    return resolveMfeIdOf(host: host, modules: modules, node: node);
  }

  @override
  graph.NodeKey locate(
    String addressId, {
    Map<String, Object?> params = const {},
  }) {
    return graph.locate(
      descriptors,
      addressId,
      params: params,
      addressBindings: addressBindings,
      canonicalMounts: canonicalMounts,
    );
  }
}
