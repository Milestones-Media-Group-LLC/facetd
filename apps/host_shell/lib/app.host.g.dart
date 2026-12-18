// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroHostGenerator
// **************************************************************************

// Generated host composition for ShowcaseApp.
// validate() ran at build time; errors fail this build.
import 'package:material_ui/material_ui.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:catalog_mfe/catalog_module.dart' deferred as catalog_mfe;
import 'package:checkout_mfe/checkout_module.dart' deferred as checkout_mfe;
import 'package:catalog_mfe/catalog_module.descriptor.g.dart';
import 'package:checkout_mfe/checkout_module.descriptor.g.dart';

class $ShowcaseAppMicroApp {
  $ShowcaseAppMicroApp({
    required MicroContractBus bus,
    required MicroRouteBuilder homeBuilder,
    List<MicroRouteGuard> catalogGuards = const [],
    List<MicroRouteGuard> checkoutGuards = const [],
    Map<String, String> providedContracts = const {},
    Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},
    Map<NodeKey, MicroScopeConfigurator> shellScopes = const {},
    MicroScope? rootScope,
    FacetdChunkInstaller? chunkInstaller,
    String initialLocation = '/',
    CapabilityGrantController? grantController,
    CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),
    WidgetBuilder? fallbackBuilder,
    MicroCapabilityDeniedBuilder? deniedBuilder,
    Locale? localeOverride,
  }) : app = MicroApp(
         bus: bus,
         host: _hostDescriptor,
         modules: [catalogDescriptor, checkoutDescriptor],
         addressBindings: const {
           'catalog.page': 'catalog',
           'checkout.cart': 'checkout',
         },
         canonicalMounts: <NodeKey>{NodeKey('', 'mount_1_checkout_cart')},
         mountGrants: <NodeKey, Set<String>>{},
         mountScopes: mountScopes,
         shellScopes: shellScopes,
         rootGrants: const <String>{},
         hostBuilders: {'home': homeBuilder},
         guards: {'catalog': catalogGuards, 'checkout': checkoutGuards},
         loaders: {
           'catalog': catalog_mfe.loadLibrary,
           'checkout': checkout_mfe.loadLibrary,
         },
         moduleBuilders: {
           'catalog': (scope) => catalog_mfe.$CatalogModuleFederation(scope),
           'checkout': (scope) => checkout_mfe.$CheckoutModuleFederation(scope),
         },
         loadedRequires: {
           'catalog': () =>
               catalog_mfe.$CatalogModuleFederation.contractRequirements,
           'checkout': () =>
               checkout_mfe.$CheckoutModuleFederation.contractRequirements,
         },
         providedContracts: providedContracts,
         rootScope: rootScope,
         chunkInstaller: chunkInstaller,
         initialLocation: initialLocation,
         grantController: grantController,
         revocationStrategy: revocationStrategy,
         fallbackBuilder: fallbackBuilder,
         deniedBuilder: deniedBuilder,
         localeOverride: localeOverride,
       );

  final MicroApp app;

  MicroFederationRegistry get registry => app.registry;

  List<MicroRouteConfiguration> stackFor(Uri uri) => [
    for (final location in app.stackFor(uri))
      MicroRouteConfiguration.parse(location),
  ];
}

const FacetdGraphDescriptor _hostDescriptor = FacetdGraphDescriptor(
  mfeId: 'host',
  moduleUri: 'package:host_shell/app.dart',
  nodes: [
    PageNodeSpec(
      id: 'home',
      segments: const [],
      transition: MicroTransition.native,
    ),
    MountNodeSpec(
      id: 'mount_0_catalog_page',
      parent: 'home',
      addressId: 'catalog.page',
    ),
    MountNodeSpec(
      id: 'mount_1_checkout_cart',
      parent: 'home',
      addressId: 'checkout.cart',
    ),
  ],
);

Future<void> warmUpFederatedLibraries() async {
  await catalog_mfe.loadLibrary();
  await checkout_mfe.loadLibrary();
}
