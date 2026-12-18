// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// MicroHostGenerator
// **************************************************************************

// Generated host composition for LaunchpadHost.
// validate() ran at build time; errors fail this build.
import 'package:material_ui/material_ui.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:launchpad_tasks_flutter_mfe/tasks_module.dart'
    deferred as launchpad_tasks_flutter_mfe;
import 'package:launchpad_tasks_flutter_mfe/tasks_module.descriptor.g.dart';

class $LaunchpadHostMicroApp {
  $LaunchpadHostMicroApp({
    required MicroContractBus bus,
    required MicroRouteBuilder homeBuilder,
    List<MicroRouteGuard> launchpad_tasksGuards = const [],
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
         modules: [launchpad_tasksDescriptor],
         addressBindings: const {'launchpad.tasks': 'launchpad_tasks'},
         canonicalMounts: <NodeKey>{},
         mountGrants: <NodeKey, Set<String>>{},
         mountScopes: mountScopes,
         shellScopes: shellScopes,
         rootGrants: const <String>{},
         hostBuilders: {'home': homeBuilder},
         guards: {'launchpad_tasks': launchpad_tasksGuards},
         loaders: {'launchpad_tasks': launchpad_tasks_flutter_mfe.loadLibrary},
         moduleBuilders: {
           'launchpad_tasks': (scope) => launchpad_tasks_flutter_mfe
               .$LaunchpadTasksModuleFederation(scope),
         },
         loadedRequires: {
           'launchpad_tasks': () => launchpad_tasks_flutter_mfe
               .$LaunchpadTasksModuleFederation
               .contractRequirements,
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
  moduleUri: 'package:launchpad_flutter/app.dart',
  nodes: [
    PageNodeSpec(
      id: 'home',
      segments: const [],
      transition: MicroTransition.native,
    ),
    MountNodeSpec(
      id: 'mount_0_launchpad_tasks',
      parent: 'home',
      addressId: 'launchpad.tasks',
    ),
  ],
);

Future<void> warmUpFederatedLibraries() async {
  await launchpad_tasks_flutter_mfe.loadLibrary();
}
