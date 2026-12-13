import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

import 'jaspr_micro_scope.dart';

/// Invoked while the boundary is building. Throws here are trapped, reported,
/// and replaced with the fallback. Descendant component builds are isolated by
/// Jaspr's element rebuild (the host keeps running) but are not re-parented
/// into this fallback — put route entrypoints in [builder].
typedef JasprBoundaryBuilder = Component Function(BuildContext context);

/// A fault-isolating boundary that wraps a Jaspr MicroFrontend route.
///
/// The [builder] runs inside this component's build. A throw is trapped, the
/// host shell keeps rendering, and a fallback with a Retry button remounts the
/// builder. The [scope] is disposed when the boundary is unmounted.
///
/// Every trapped fault is reported once to the [MicroFaultReporter] resolved
/// from [scope] (if any) as a [MicroFaultReport] tagged with [mfeId],
/// [routeName], [location] and the number of retries so far.
class JasprMicroBoundary extends StatefulComponent {
  final MicroScope scope;
  final JasprBoundaryBuilder builder;
  final Component Function(BuildContext context, Object error)? fallbackBuilder;
  final void Function()? onMount;
  final void Function()? onUnmount;

  /// Id of the MFE this boundary isolates (set by generated routes).
  final String? mfeId;

  /// Route pattern this boundary mounts, e.g. `/catalog/product/:productId`.
  final String? routeName;

  /// Concrete location, when the router knows it.
  final String? location;

  const JasprMicroBoundary({
    super.key,
    required this.scope,
    required this.builder,
    this.fallbackBuilder,
    this.onMount,
    this.onUnmount,
    this.mfeId,
    this.routeName,
    this.location,
  });

  @override
  State<JasprMicroBoundary> createState() => _JasprMicroBoundaryState();
}

class _JasprMicroBoundaryState extends State<JasprMicroBoundary> {
  bool _hasError = false;
  Object? _error;
  int _retryGeneration = 0;
  List<MicroScope> _lastDagScopes = const [];
  MicroScope? _effectiveScope;

  MicroScope _syncEffectiveScope(BuildContext context) {
    final dagScopes =
        JasprMicroDagScopeProvider.maybeOf(context) ?? const <MicroScope>[];
    if (_effectiveScope == null ||
        !sameMicroScopeList(_lastDagScopes, dagScopes)) {
      _lastDagScopes = dagScopes;
      _effectiveScope = dagScopes.isEmpty
          ? component.scope
          : CompositeMicroScope(local: component.scope, overrides: dagScopes);
    }
    return _effectiveScope!;
  }

  @override
  void initState() {
    super.initState();
    component.onMount?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncEffectiveScope(context);
  }

  @override
  void didUpdateComponent(JasprMicroBoundary oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(oldComponent.scope, component.scope)) {
      _effectiveScope = null;
    }
  }

  @override
  void dispose() {
    component.onUnmount?.call();
    unawaited(component.scope.dispose());
    super.dispose();
  }

  void _report(Object error, StackTrace stackTrace) {
    final reporter = (_effectiveScope ?? component.scope)
        .maybeGet<MicroFaultReporter>();
    final report = MicroFaultReport(
      mfeId: component.mfeId,
      route: component.routeName,
      location: component.location,
      error: error,
      stackTrace: stackTrace,
      retryCount: _retryGeneration,
      timestamp: DateTime.now(),
    );
    scheduleMicrotask(() {
      reporter?.report(report);
    });
  }

  void _capture(Object error, StackTrace stackTrace) {
    _hasError = true;
    _error = error;
    _report(error, stackTrace);
  }

  void _retry() {
    if (!mounted) return;
    setState(() {
      _hasError = false;
      _error = null;
      _retryGeneration++;
    });
  }

  Component _fallback(BuildContext context, Object error) {
    final custom = component.fallbackBuilder;
    if (custom != null) return custom(context, error);
    return div(
      [
        const div([Component.text('This section stopped working')]),
        const div([
          Component.text('Retry it, or keep using the rest of the app.'),
        ]),
        // Exception text helps developers, not end users.
        if (kDebugMode) div([Component.text(error.toString())]),
        button(
          const [Component.text('Retry')],
          type: ButtonType.button,
          onClick: _retry,
          attributes: const {'data-facetd-retry': 'true'},
        ),
      ],
      classes: 'facetd-boundary-fallback',
      attributes: const {'role': 'alert'},
    );
  }

  @override
  Component build(BuildContext context) {
    final activeScope = _syncEffectiveScope(context);
    if (_hasError) {
      return _fallback(context, _error ?? StateError('Unknown MFE fault'));
    }
    try {
      final built = component.builder(context);
      return JasprMicroScopeProvider(scope: activeScope, child: built);
    } catch (error, stackTrace) {
      _capture(error, stackTrace);
      return _fallback(context, error);
    }
  }
}
