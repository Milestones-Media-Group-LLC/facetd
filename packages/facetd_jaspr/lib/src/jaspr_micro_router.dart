import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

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

/// Imperative navigation handle exposed via [JasprMicroNavigation].
abstract interface class JasprNavigator {
  String get currentLocation;
  bool get canPop;
  void push(String location);
  void go(String location);
  void pop();
}

/// Exposes the enclosing [JasprNavigator] to descendants of
/// [JasprMicroRouter].
class JasprMicroNavigation extends InheritedComponent {
  final JasprNavigator navigator;

  const JasprMicroNavigation({
    super.key,
    required this.navigator,
    required super.child,
  });

  /// Returns the nearest [JasprNavigator], or `null` when none is mounted.
  static JasprNavigator? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<JasprMicroNavigation>()
        ?.navigator;
  }

  /// Returns the nearest [JasprNavigator], throwing a [StateError] when none
  /// is mounted above [context].
  static JasprNavigator of(BuildContext context) {
    final navigator = maybeOf(context);
    if (navigator == null) {
      throw StateError(
        'No JasprMicroNavigation found above this component. Mount routes '
        'inside a JasprMicroRouter or wrap them with JasprMicroNavigation.',
      );
    }
    return navigator;
  }

  @override
  bool updateShouldNotify(JasprMicroNavigation oldComponent) =>
      !identical(oldComponent.navigator, navigator);
}

class _RouterJasprNavigator implements JasprNavigator {
  const _RouterJasprNavigator(this._state);

  final _JasprMicroRouterState _state;

  @override
  String get currentLocation => _state._location;

  @override
  bool get canPop => _state.canPop;

  @override
  void push(String location) => _state.push(location);

  @override
  void go(String location) => _state.go(location);

  @override
  void pop() => _state.pop();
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
  final String? initialLocation;
  final JasprLocationController? location;
  final Component Function(BuildContext context, String location)?
  notFoundBuilder;
  final Component Function(BuildContext context, JasprRouteDenied denied)?
  deniedBuilder;
  final Component Function(BuildContext context, String mfeId)? loadingBuilder;

  const JasprMicroRouter({
    super.key,
    required this.app,
    this.initialLocation,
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
  late List<String> _history;
  late final JasprNavigator _navigator = _RouterJasprNavigator(this);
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

  bool get canPop => _history.length > 1;

  @override
  void initState() {
    super.initState();
    _pool = DagScopePool(rootScope: component.app.registry.rootScope);
    final rawInitial =
        component.location?.location ??
        component.initialLocation ??
        component.app.initialLocation;
    _location = _normalize(rawInitial);
    _history = <String>[_location];
    component.location?.addListener(_onLocation);
    component.app.grantController?.addListener(_onGrantsChanged);
    _apply(
      resolveJasprRoute(component.app, Uri.parse(_location)),
      notify: false,
    );
  }

  @override
  void didUpdateComponent(JasprMicroRouter oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (!identical(oldComponent.app, component.app)) {
      oldComponent.app.grantController?.removeListener(_onGrantsChanged);
      component.app.grantController?.addListener(_onGrantsChanged);
    }
    if (!identical(oldComponent.location, component.location)) {
      oldComponent.location?.removeListener(_onLocation);
      component.location?.addListener(_onLocation);
      final nextRaw = component.location?.location;
      if (nextRaw != null) {
        final next = _normalize(nextRaw);
        if (next != _location) {
          _location = next;
          _history = <String>[next];
          _apply(
            resolveJasprRoute(component.app, Uri.parse(_location)),
            notify: true,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    component.location?.removeListener(_onLocation);
    component.app.grantController?.removeListener(_onGrantsChanged);
    _releaseDag();
    unawaited(_pool.dispose());
    final hostScope = _hostScope;
    _hostScope = null;
    if (hostScope != null) unawaited(hostScope.dispose());
    super.dispose();
  }

  void push(String location) {
    final target = _normalize(location);
    if (target == _location) return;
    _history = <String>[..._history, target];
    _location = target;
    component.location?.go(target);
    _apply(resolveJasprRoute(component.app, Uri.parse(target)), notify: true);
  }

  void go(String location) {
    final target = _normalize(location);
    final changed = target != _location || _history.length != 1;
    if (!changed) return;
    _history = <String>[target];
    _location = target;
    component.location?.go(target);
    _apply(resolveJasprRoute(component.app, Uri.parse(target)), notify: true);
  }

  void pop() {
    if (_history.length <= 1) return;
    final popped = _history.sublist(0, _history.length - 1);
    final target = popped.last;
    _history = popped;
    _location = target;
    component.location?.go(target);
    _apply(resolveJasprRoute(component.app, Uri.parse(target)), notify: true);
  }

  void _onLocation() {
    final raw = component.location?.location;
    if (raw == null) return;
    final next = _normalize(raw);
    if (next == _location) return;
    _location = next;
    _history = <String>[next];
    _apply(resolveJasprRoute(component.app, Uri.parse(next)), notify: true);
  }

  void _onGrantsChanged() {
    final resolutions = <JasprRouteResolution>[
      for (final loc in _history)
        resolveJasprRoute(component.app, Uri.parse(_normalize(loc))),
    ];
    var firstDenied = -1;
    for (var i = 0; i < resolutions.length; i++) {
      if (resolutions[i] is JasprRouteDenied) {
        firstDenied = i;
        break;
      }
    }
    switch (component.app.revocationStrategy) {
      case PreserveInPlace():
        final latest = resolutions.last;
        final wasDenied =
            _resolution is JasprRouteDenied || _phase == _Phase.denied;
        final isDenied = latest is JasprRouteDenied;
        if (wasDenied != isDenied || isDenied) {
          _apply(latest, notify: true);
        }
      case TruncateToAllowed():
        if (firstDenied == -1) {
          if (_resolution is JasprRouteDenied || _phase == _Phase.denied) {
            _apply(resolutions.last, notify: true);
          }
          return;
        }
        if (firstDenied > 0) {
          final allowedHistory = _history.sublist(0, firstDenied);
          final target = allowedHistory.last;
          _history = allowedHistory;
          _location = target;
          component.location?.go(target);
          _apply(resolutions[firstDenied - 1], notify: true);
          return;
        }
        final fallback = _normalize(
          component.initialLocation ?? component.app.initialLocation,
        );
        _history = <String>[fallback];
        _location = fallback;
        component.location?.go(fallback);
        _apply(
          resolveJasprRoute(component.app, Uri.parse(fallback)),
          notify: true,
        );
      case TruncateWithDenialPage():
        if (firstDenied == -1) {
          if (_resolution is JasprRouteDenied || _phase == _Phase.denied) {
            _apply(resolutions.last, notify: true);
          }
          return;
        }
        final truncated = _history.sublist(0, firstDenied + 1);
        final target = truncated.last;
        _history = truncated;
        _location = target;
        component.location?.go(target);
        _apply(resolutions[firstDenied], notify: true);
    }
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
      _dropHostScope();
      final mfeId = resolution.mfeId!;
      final bundle = component.app.registry.bundleById(mfeId);
      if (component.app.registry.isLoaded(mfeId) &&
          (bundle == null || bundle.guards.isEmpty)) {
        _phase = _Phase.ready;
      } else {
        _phase = _Phase.loading;
        unawaited(_activate(resolution, generation));
      }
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
    final content = Builder(
      builder: (innerContext) {
        final resolution = _resolution;
        if (resolution is JasprRouteDenied || _phase == _Phase.denied) {
          final denied = resolution is JasprRouteDenied ? resolution : null;
          return denied == null
              ? const div(
                  [Component.text('Access denied')],
                  attributes: {'role': 'alert'},
                )
              : (component.deniedBuilder?.call(innerContext, denied) ??
                    _defaultDenied(denied));
        } else if (resolution is JasprRouteNotFound ||
            _phase == _Phase.missing) {
          return component.notFoundBuilder?.call(innerContext, _location) ??
              div(
                [Component.text('Not found: $_location')],
                attributes: const {'role': 'alert'},
              );
        } else if (_phase == _Phase.loading &&
            resolution is JasprRouteMatched) {
          final mfeId = resolution.mfeId ?? '';
          return component.loadingBuilder?.call(innerContext, mfeId) ??
              div(
                [Component.text('Loading $mfeId')],
                attributes: const {
                  'data-facetd-loading': 'true',
                  'role': 'status',
                  'aria-live': 'polite',
                },
              );
        } else if (_phase == _Phase.rejected &&
            resolution is JasprRouteMatched) {
          final guard = _rejector;
          return guard == null
              ? const div(
                  [Component.text('Route blocked')],
                  attributes: {'role': 'alert'},
                )
              : guard.buildRejected(innerContext, resolution.location);
        } else if (_phase == _Phase.failed) {
          return div(
            [Component.text('Failed to load MFE: ${_loadError ?? 'unknown'}')],
            attributes: const {'role': 'alert'},
          );
        } else if (resolution is JasprRouteMatched) {
          return _ready(innerContext, resolution);
        } else {
          return const div(
            [Component.text('Not found')],
            attributes: {'role': 'alert'},
          );
        }
      },
    );

    final scoped = _dagScopes.isEmpty
        ? content
        : JasprMicroDagScopeProvider(scopes: _dagScopes, child: content);
    return JasprMicroNavigation(
      navigator: _navigator,
      child: JasprMicroScopeProvider(
        scope: component.app.registry.rootScope,
        child: scoped,
      ),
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
        built = div(
          [Component.text('Not found: ${resolution.location}')],
          attributes: const {'role': 'alert'},
        );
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
      classes: 'facetd-capability-denied',
      attributes: const {'role': 'alert', 'data-facetd-denied': 'true'},
    );
  }
}
