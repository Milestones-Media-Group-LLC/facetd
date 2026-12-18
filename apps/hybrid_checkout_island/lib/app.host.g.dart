// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroHostGenerator
// **************************************************************************

// Generated host composition for HybridCheckoutIslandHost.
// validate() ran at build time; errors fail this build.
import 'package:material_ui/material_ui.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:checkout_mfe/checkout_module.dart' deferred as checkout_mfe;
import 'package:checkout_mfe/checkout_module.descriptor.g.dart';

class $HybridCheckoutIslandHostMicroApp {
  $HybridCheckoutIslandHostMicroApp({
    required MicroContractBus bus,
    required MicroRouteBuilder homeBuilder,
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
         modules: [checkoutDescriptor],
         addressBindings: const {'checkout.cart': 'checkout'},
         canonicalMounts: <NodeKey>{NodeKey('', 'mount_0_checkout_cart')},
         mountGrants: <NodeKey, Set<String>>{},
         mountScopes: mountScopes,
         shellScopes: shellScopes,
         rootGrants: const <String>{},
         hostBuilders: {'home': homeBuilder},
         guards: {'checkout': checkoutGuards},
         loaders: {'checkout': checkout_mfe.loadLibrary},
         moduleBuilders: {
           'checkout': (scope) => checkout_mfe.$CheckoutModuleFederation(scope),
         },
         loadedRequires: {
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
  moduleUri: 'package:hybrid_checkout_island/app.dart',
  nodes: [
    PageNodeSpec(
      id: 'home',
      segments: const [],
      transition: MicroTransition.native,
    ),
    GroupNodeSpec(
      id: 'island_gate',
      parent: 'home',
      requiredCaps: {'checkout.access'},
      segments: const [],
    ),
    MountNodeSpec(
      id: 'mount_0_checkout_cart',
      parent: 'island_gate',
      addressId: 'checkout.cart',
    ),
  ],
);

Future<void> warmUpFederatedLibraries() async {
  await checkout_mfe.loadLibrary();
}
