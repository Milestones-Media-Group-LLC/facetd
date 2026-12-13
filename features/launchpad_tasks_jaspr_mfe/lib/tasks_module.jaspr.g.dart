// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

part of 'tasks_module.dart';

// **************************************************************************
// JasprMicroModuleGenerator
// **************************************************************************

// Generated Jaspr federation for LaunchpadTasksModule.
class $LaunchpadTasksModuleFederation implements JasprMicroModule {
  /// Module-level scope shared by every route of this MFE.
  /// Each mounted route receives `scope.createChildScope()`
  /// so popping a route only disposes route-level resources.
  final MicroScope scope;
  $LaunchpadTasksModuleFederation(this.scope);

  static const String mfeId = 'launchpad_tasks';
  static const Map<String, String> contractRequirements = {
    'launchpad_tasks': '^0.1.0',
  };
  static const List<String> routePatterns = ['/tasks'];
  static const Set<String> nodeIds = {'tasks'};

  @override
  late final Map<String, JasprRouteBuilder> builders = {
    'tasks': (context, params) {
      return JasprMicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/tasks',
        builder: (context) => FacetdJasprViewHost(
          params: params,
          controllerFactory: (viewContext) =>
              LaunchpadTasksFeature.tasksPage(viewContext),
        ),
      );
    },
  };

  @override
  void registerOnBus(MicroContractBus bus) {
    LaunchpadTasksFeature.onRegister(bus, scope);
  }
}
