// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// JasprMicroHostGenerator
// **************************************************************************

// Generated Jaspr host composition for HybridStorefrontHost.
// validate() ran at build time; errors fail this build.
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:storefront_catalog_jaspr_mfe/storefront_catalog_module.dart'
    deferred as storefront_catalog_jaspr_mfe;
import 'package:storefront_catalog_jaspr_mfe/storefront_catalog_module.descriptor.g.dart';

class $HybridStorefrontHostJasprMicroApp {
  $HybridStorefrontHostJasprMicroApp({
    required MicroContractBus bus,
    required JasprRouteBuilder homeBuilder,
    required JasprRouteBuilder checkout_islandBuilder,
    List<JasprRouteGuard> storefront_catalogGuards = const [],
    Map<String, String> providedContracts = const {},
    Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},
    Map<NodeKey, MicroScopeConfigurator> shellScopes = const {},
    MicroScope? rootScope,
    String initialLocation = '/',
    RuntimeCapabilityGrantController? grantController,
    CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),
  }) : app = JasprMicroApp(
         bus: bus,
         host: _hostDescriptor,
         modules: [storefront_catalogDescriptor],
         addressBindings: const {'catalog.page': 'storefront_catalog'},
         canonicalMounts: <NodeKey>{},
         mountGrants: <NodeKey, Set<String>>{},
         mountScopes: mountScopes,
         shellScopes: shellScopes,
         rootGrants: const <String>{},
         hostBuilders: {
           'home': homeBuilder,
           'checkout_island': checkout_islandBuilder,
         },
         guards: {'storefront_catalog': storefront_catalogGuards},
         loaders: {
           'storefront_catalog': storefront_catalog_jaspr_mfe.loadLibrary,
         },
         moduleBuilders: {
           'storefront_catalog': (scope) => storefront_catalog_jaspr_mfe
               .$StorefrontCatalogModuleFederation(scope),
         },
         loadedRequires: {
           'storefront_catalog': () => storefront_catalog_jaspr_mfe
               .$StorefrontCatalogModuleFederation
               .contractRequirements,
         },
         providedContracts: providedContracts,
         rootScope: rootScope,
         initialLocation: initialLocation,
         grantController: grantController,
         revocationStrategy: revocationStrategy,
       );

  final JasprMicroApp app;

  JasprFederationRegistry get registry => app.registry;
}

const FacetdGraphDescriptor _hostDescriptor = FacetdGraphDescriptor(
  mfeId: 'host',
  moduleUri: 'package:hybrid_storefront_jaspr/app.dart',
  nodes: [
    PageNodeSpec(
      id: 'home',
      segments: const [],
      transition: MicroTransition.native,
    ),
    PageNodeSpec(
      id: 'checkout_island',
      requiredCaps: {'checkout.access'},
      segments: [LiteralSegment('checkout'), ParamSegment('cartId')],
      transition: MicroTransition.native,
    ),
    MountNodeSpec(
      id: 'mount_0_catalog_page',
      parent: 'home',
      addressId: 'catalog.page',
    ),
  ],
);

Future<void> warmUpJasprFederatedLibraries() async {
  await storefront_catalog_jaspr_mfe.loadLibrary();
}
