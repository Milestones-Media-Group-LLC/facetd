import 'package:jaspr/jaspr.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

/// Exposes the [MicroScope] owning a mounted MFE subtree to its descendants.
///
/// [JasprMicroBoundary] installs one automatically, so route builders can reach
/// their scope (and therefore the contract bus) via
/// `JasprMicroScopeProvider.of(context)`.
class JasprMicroScopeProvider extends InheritedComponent {
  final MicroScope scope;

  const JasprMicroScopeProvider({
    super.key,
    required this.scope,
    required super.child,
  });

  /// Returns the nearest [MicroScope], or `null` when none is mounted above
  /// [context].
  static MicroScope? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<JasprMicroScopeProvider>()
        ?.scope;
  }

  /// Returns the nearest [MicroScope], throwing a [StateError] when the
  /// component is not mounted beneath a [JasprMicroBoundary] or provider.
  static MicroScope of(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null) {
      throw StateError(
        'No JasprMicroScopeProvider found above this component. Mount MFE '
        'routes inside a JasprMicroBoundary or wrap them with '
        'JasprMicroScopeProvider.',
      );
    }
    return scope;
  }

  @override
  bool updateShouldNotify(JasprMicroScopeProvider oldComponent) =>
      !identical(oldComponent.scope, scope);
}

/// Exposes active DAG ancestor [MicroScope]s (innermost-first) so a route
/// boundary can layer those overrides ahead of its owning module scope.
class JasprMicroDagScopeProvider extends InheritedComponent {
  final List<MicroScope> scopes;

  const JasprMicroDagScopeProvider({
    super.key,
    required this.scopes,
    required super.child,
  });

  /// Returns the nearest DAG ancestor scope list, or `null` if none is mounted.
  static List<MicroScope>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<JasprMicroDagScopeProvider>()
        ?.scopes;
  }

  @override
  bool updateShouldNotify(JasprMicroDagScopeProvider oldComponent) =>
      !sameMicroScopeList(oldComponent.scopes, scopes);
}
