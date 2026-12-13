// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// JasprMicroHostGenerator
// **************************************************************************

// Generated Jaspr host composition for LaunchpadJasprHost.
// validate() ran at build time; errors fail this build.
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:launchpad_tasks_jaspr_mfe/tasks_module.dart'
    deferred as launchpad_tasks_jaspr_mfe;
import 'package:launchpad_tasks_jaspr_mfe/tasks_module.descriptor.g.dart';

class $LaunchpadJasprHostJasprMicroApp {
  $LaunchpadJasprHostJasprMicroApp({
    required MicroContractBus bus,
    required JasprRouteBuilder homeBuilder,
    List<JasprRouteGuard> launchpad_tasksGuards = const [],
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
         modules: [launchpad_tasksDescriptor],
         addressBindings: const {'launchpad.tasks': 'launchpad_tasks'},
         canonicalMounts: <NodeKey>{},
         mountGrants: <NodeKey, Set<String>>{},
         mountScopes: mountScopes,
         shellScopes: shellScopes,
         rootGrants: const <String>{},
         hostBuilders: {'home': homeBuilder},
         guards: {'launchpad_tasks': launchpad_tasksGuards},
         loaders: {'launchpad_tasks': launchpad_tasks_jaspr_mfe.loadLibrary},
         moduleBuilders: {
           'launchpad_tasks': (scope) =>
               launchpad_tasks_jaspr_mfe.$LaunchpadTasksModuleFederation(scope),
         },
         loadedRequires: {
           'launchpad_tasks': () => launchpad_tasks_jaspr_mfe
               .$LaunchpadTasksModuleFederation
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
  moduleUri: 'package:launchpad_jaspr/app.dart',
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

Future<void> warmUpJasprFederatedLibraries() async {
  await launchpad_tasks_jaspr_mfe.loadLibrary();
}
