// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

part of 'tasks_module.dart';

// **************************************************************************
// MicroModuleGenerator
// **************************************************************************

class $LaunchpadTasksModuleFederation implements MicroAppModule {
  /// Module-level scope shared by every route of this MFE; each mounted
  /// route receives `scope.createChildScope()` so popping a route only
  /// disposes route-level resources (INV-05).
  final MicroScope scope;
  $LaunchpadTasksModuleFederation(this.scope) {
    assert(() {
      const expected = <String>['tasks'];
      for (final id in expected) {
        if (!builders.containsKey(id)) {
          throw StateError('builders map is missing node "$id".');
        }
      }
      return true;
    }());
  }

  static const String mfeId = 'launchpad_tasks';
  static const Map<String, String> contractRequirements = {
    'launchpad_tasks': '^0.1.0',
  };
  static const List<String> routePatterns = ['/tasks'];
  static const Map<String, MicroTransition> routeTransitions = {
    '/tasks': MicroTransition.native,
  };
  static const Set<String> nodeIds = {'tasks'};
  static final RegExp _routeRegex0 = RegExp(r'^/tasks/?$');

  @override
  late final Map<String, MicroRouteBuilder> builders = {
    'tasks': (context, params) {
      return MicroBoundary(
        scope: scope.createChildScope(),
        mfeId: mfeId,
        routeName: '/tasks',
        fallbackBuilder: scope
            .maybeGet<MicroBoundaryDefaults>()
            ?.fallbackBuilder,
        localeOverride: scope.maybeGet<MicroBoundaryDefaults>()?.localeOverride,
        child: FacetdFlutterViewHost(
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

  @override
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    final name = settings.name;
    if (name == null) return null;
    final uri = Uri.parse(name);
    final normalizedPath = uri.path;

    final match0 = _routeRegex0.firstMatch(normalizedPath);
    if (match0 != null) {
      return MicroPage<Object?>(
        key: key,
        name: name,
        arguments: settings.arguments,
        restorationId: restorationId ?? 'launchpad_tasks:$name',
        transition: MicroTransition.native,
        child: MicroBoundary(
          scope: scope.createChildScope(),
          mfeId: mfeId,
          routeName: '/tasks',
          fallbackBuilder: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.fallbackBuilder,
          localeOverride: scope
              .maybeGet<MicroBoundaryDefaults>()
              ?.localeOverride,
          child: FacetdFlutterViewHost(
            params: uri.queryParameters,
            controllerFactory: (viewContext) =>
                LaunchpadTasksFeature.tasksPage(viewContext),
          ),
        ),
      );
    }
    return null;
  }
}
