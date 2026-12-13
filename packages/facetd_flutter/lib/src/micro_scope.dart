import 'package:flutter/widgets.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show
        MicroScopeConfigurator,
        MicroScope,
        DefaultMicroScope,
        CompositeMicroScope,
        sameMicroScopeList;

/// Exposes the [MicroScope] owning a mounted MFE subtree to its descendants.
///
/// [MicroBoundary] installs one automatically, so route builders can reach
/// their scope (and therefore the [MicroContractBus]) via
/// `MicroScopeProvider.of(context)` without importing host internals.
class MicroScopeProvider extends InheritedWidget {
  final MicroScope scope;

  const MicroScopeProvider({
    super.key,
    required this.scope,
    required super.child,
  });

  /// Returns the nearest [MicroScope], or `null` when none is mounted above
  /// [context].
  static MicroScope? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MicroScopeProvider>()
        ?.scope;
  }

  /// Returns the nearest [MicroScope], throwing a [StateError] when the
  /// widget is not mounted beneath a [MicroBoundary] or [MicroScopeProvider].
  static MicroScope of(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null) {
      throw StateError(
        'No MicroScopeProvider found above this widget. Mount MFE routes '
        'inside a MicroBoundary or wrap them with MicroScopeProvider.',
      );
    }
    return scope;
  }

  @override
  bool updateShouldNotify(MicroScopeProvider oldWidget) =>
      !identical(oldWidget.scope, scope);
}

/// Exposes active DAG ancestor [MicroScope]s (innermost-first) to descendant
/// `MicroBoundary` widgets so route scopes layer DAG overrides ahead of their
/// owning module scope.
class MicroDagScopeProvider extends InheritedWidget {
  final List<MicroScope> scopes;

  const MicroDagScopeProvider({
    super.key,
    required this.scopes,
    required super.child,
  });

  /// Returns the nearest DAG ancestor scope list, or `null` if none is mounted.
  static List<MicroScope>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MicroDagScopeProvider>()
        ?.scopes;
  }

  @override
  bool updateShouldNotify(MicroDagScopeProvider oldWidget) =>
      !sameMicroScopeList(oldWidget.scopes, scopes);
}

/// Builds the widget for one navigation-graph node.
///
/// [params] holds the path parameters bound by the matcher, keyed by
/// parameter name. Generated federations also pass declared query
/// parameters through the same map.
typedef MicroRouteBuilder = Widget Function(
  BuildContext context,
  Map<String, Object?> params,
);

/// A module that initializes a specific MicroFrontend.
abstract class MicroAppModule {
  /// Registers the necessary intent handlers and dependencies for this module.
  void registerOnBus(MicroContractBus bus);

  /// Node-id keyed route builders for direct composed-graph dispatch.
  Map<String, MicroRouteBuilder> get builders => const {};

  /// Builds a transition-aware [Page] for [settings] (keyed by [key],
  /// restorable via [restorationId]) if matched by this module.
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) => null;
}
