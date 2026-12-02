import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_runtime/mfe_runtime.dart';

import 'jaspr_micro_app.dart';
import 'jaspr_micro_boundary.dart';
import 'jaspr_micro_module.dart';
import 'jaspr_micro_scope.dart';
import 'jaspr_route_resolution.dart';

/// In-memory location the router reads and [JasprMicroRouter.go] writes.
class JasprLocationController {
  JasprLocationController(this._location);

  String _location;
  final List<void Function()> _listeners = <void Function()>[];

  String get location => _location;

  void addListener(void Function() listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void go(String location) {
    if (location == _location) return;
    _location = location;
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }
}

/// Renders one composed location.
///
/// Matching and ACL run synchronously. A denied chain renders
/// [deniedBuilder] and does not call [JasprMicroApp.chunks]. Granted MFE
/// routes pass guards, then the hydration chunk loader, then the module's
/// node builder. Host pages are wrapped in a [JasprMicroBoundary] whose scope
/// is a child of the registry root and is disposed when the location changes.
class JasprMicroRouter extends StatefulComponent {
  final JasprMicroApp app;
  final String initialLocation;
  final JasprLocationController? location;
  final Component Function(BuildContext context, String location)?
  notFoundBuilder;
  final Component Function(BuildContext context, JasprRouteDenied denied)?
  deniedBuilder;
  final Component Function(BuildContext context, String mfeId)? loadingBuilder;

  const JasprMicroRouter({
    super.key,
    required this.app,
    this.initialLocation = '/',
    this.location,
    this.notFoundBuilder,
    this.deniedBuilder,
    this.loadingBuilder,
  });

  @override
  State<JasprMicroRouter> createState() => _JasprMicroRouterState();
}

enum _Phase { ready, loading, rejected, denied, missing, failed }

class _JasprMicroRouterState extends State<JasprMicroRouter> {
  late String _location;
  late final DagScopePool _pool;
  JasprRouteResolution? _resolution;
  _Phase _phase = _Phase.missing;
  JasprRouteGuard? _rejector;
  Object? _loadError;
  int _generation = 0;
  List<NodeKey> _heldKeys = const [];
  List<MicroScope> _dagScopes = const [];
  MicroScope? _hostScope;
  Component? _cachedPage;
  int _cachedGeneration = -1;

  @override
  void initState() {
    super.initState();
    _pool = DagScopePool(rootScope: component.app.registry.rootScope);
    _location = component.location?.location ?? component.initialLocation;
    component.location?.addListener(_onLocation);
    _apply(
      resolveJasprRoute(component.app, Uri.parse(_normalize(_location))),
      notify: false,
    );
  }

  @override
  void didUpdateComponent(JasprMicroRouter oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(oldComponent.location, component.location)) {
      oldComponent.location?.removeListener(_onLocation);
      component.location?.addListener(_onLocation);
      final next = component.location?.location ?? _location;
      if (next != _location) {
        _location = next;
        _apply(
          resolveJasprRoute(component.app, Uri.parse(_normalize(_location))),
          notify: true,
        );
      }
    }
  }

  @override
  void dispose() {
    component.location?.removeListener(_onLocation);
    _releaseDag();
    unawaited(_pool.dispose());
    final hostScope = _hostScope;
    _hostScope = null;
    if (hostScope != null) unawaited(hostScope.dispose());
    super.dispose();
  }

  void go(String location) {
    final controller = component.location;
    if (controller != null) {
      controller.go(location);
      return;
    }
    if (location == _location) return;
    _location = location;
    _apply(
      resolveJasprRoute(component.app, Uri.parse(_normalize(location))),
      notify: true,
    );
  }

  void _onLocation() {
    final next = component.location?.location;
    if (next == null || next == _location) return;
    _location = next;
    _apply(
      resolveJasprRoute(component.app, Uri.parse(_normalize(next))),
      notify: true,
    );
  }

  void _apply(JasprRouteResolution resolution, {required bool notify}) {
    _generation++;
    final generation = _generation;
    _resolution = resolution;
    _rejector = null;
    _loadError = null;
    _cachedPage = null;
    _cachedGeneration = -1;
    _syncDag(resolution);
    if (resolution is JasprRouteDenied) {
      _phase = _Phase.denied;
      _dropHostScope();
    } else if (resolution is JasprRouteNotFound) {
      _phase = _Phase.missing;
      _dropHostScope();
    } else if (resolution is JasprRouteMatched && resolution.mfeId == null) {
      _phase = _Phase.ready;
      _hostScope = component.app.registry.rootScope.createChildScope();
    } else if (resolution is JasprRouteMatched) {
      _phase = _Phase.loading;
      _dropHostScope();
      unawaited(_activate(resolution, generation));
    }
    if (notify && mounted) setState(() {});
  }

  Future<void> _activate(JasprRouteMatched resolution, int generation) async {
    final mfeId = resolution.mfeId;
    if (mfeId == null) return;
    final bundle = component.app.registry.bundleById(mfeId);
    if (bundle != null) {
      final guard = await component.app.registry.firstRejectingGuard(
        bundle,
        resolution.location,
      );
      if (!mounted || generation != _generation) return;
      if (guard != null) {
        setState(() {
          _phase = _Phase.rejected;
          _rejector = guard;
        });
        return;
      }
    }
    try {
      await component.app.chunks.load(mfeId);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _phase = _Phase.failed;
        _loadError = error;
      });
      return;
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _phase = _Phase.ready;
    });
  }

  void _syncDag(JasprRouteResolution resolution) {
    _releaseDag();
    if (resolution is! JasprRouteMatched) return;
    final nodes = dagScopeNodesFor(resolution.chain, component.app);
    if (nodes.isEmpty) return;
    _dagScopes = _pool.acquire(nodes);
    _heldKeys = <NodeKey>[for (final node in nodes) node.key];
  }

  void _releaseDag() {
    if (_heldKeys.isEmpty) {
      _dagScopes = const [];
      return;
    }
    _pool.release(_heldKeys);
    _heldKeys = const [];
    _dagScopes = const [];
  }

  void _dropHostScope() {
    final scope = _hostScope;
    _hostScope = null;
    if (scope != null) unawaited(scope.dispose());
  }

  String _normalize(String location) {
    if (location.isEmpty) return '/';
    return location.startsWith('/') ? location : '/$location';
  }

  @override
  Component build(BuildContext context) {
    final resolution = _resolution;
    final Component page;
    if (resolution is JasprRouteDenied || _phase == _Phase.denied) {
      final denied = resolution is JasprRouteDenied ? resolution : null;
      page = denied == null
          ? div(const [Component.text('Access denied')])
          : (component.deniedBuilder?.call(context, denied) ??
                _defaultDenied(denied));
    } else if (resolution is JasprRouteNotFound || _phase == _Phase.missing) {
      page =
          component.notFoundBuilder?.call(context, _location) ??
          div(
            [Component.text('Not found: $_location')],
            attributes: const {'role': 'alert'},
          );
    } else if (_phase == _Phase.loading && resolution is JasprRouteMatched) {
      final mfeId = resolution.mfeId ?? '';
      page =
          component.loadingBuilder?.call(context, mfeId) ??
          div(
            [Component.text('Loading $mfeId')],
            attributes: const {'data-mfe-loading': 'true'},
          );
    } else if (_phase == _Phase.rejected && resolution is JasprRouteMatched) {
      final guard = _rejector;
      page = guard == null
          ? div(const [Component.text('Route blocked')])
          : guard.buildRejected(context, resolution.location);
    } else if (_phase == _Phase.failed) {
      page = div(
        [Component.text('Failed to load MFE: ${_loadError ?? 'unknown'}')],
        attributes: const {'role': 'alert'},
      );
    } else if (resolution is JasprRouteMatched) {
      page = _ready(context, resolution);
    } else {
      page = div(const [Component.text('Not found')]);
    }

    final scoped = _dagScopes.isEmpty
        ? page
        : JasprMicroDagScopeProvider(scopes: _dagScopes, child: page);
    return JasprMicroScopeProvider(
      scope: component.app.registry.rootScope,
      child: scoped,
    );
  }

  Component _ready(BuildContext context, JasprRouteMatched resolution) {
    if (_cachedPage != null && _cachedGeneration == _generation) {
      return _cachedPage!;
    }
    final mfeId = resolution.mfeId;
    final Component built;
    if (mfeId == null) {
      final builder = component.app.hostBuilders[resolution.leaf.nodeId];
      final scope = _hostScope;
      if (builder == null || scope == null) {
        built = div([Component.text('Not found: ${resolution.location}')]);
      } else {
        built = JasprMicroBoundary(
          key: ValueKey<String>('host:${resolution.location}:$_generation'),
          scope: scope,
          routeName: resolution.leaf.nodeId,
          location: resolution.location,
          builder: (context) => builder(context, resolution.params),
        );
      }
    } else {
      final module = component.app.registry.moduleFor(mfeId);
      final builder = module?.builders[resolution.leaf.nodeId];
      if (module == null || builder == null) {
        built = div(
          [Component.text('Not found: ${resolution.location}')],
          attributes: const {'role': 'alert'},
        );
      } else {
        built = builder(context, resolution.params);
      }
    }
    _cachedGeneration = _generation;
    _cachedPage = built;
    return built;
  }

  Component _defaultDenied(JasprRouteDenied denied) {
    final missing = denied.decision.missing.toList()..sort();
    final explicit = denied.decision.explicitlyDenied.toList()..sort();
    return div(
      [
        const Component.text('Access denied'),
        if (missing.isNotEmpty)
          Component.text('Missing capability: ${missing.join(', ')}'),
        if (explicit.isNotEmpty)
          Component.text('Denied capability: ${explicit.join(', ')}'),
      ],
      classes: 'mfe-capability-denied',
      attributes: const {'role': 'alert', 'data-mfe-denied': 'true'},
    );
  }
}
