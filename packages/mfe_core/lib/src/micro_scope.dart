import 'dart:async';
import 'package:flutter/widgets.dart';
import 'micro_contract_bus.dart';

/// Defines the execution scope for a MicroFrontend.
/// It holds a reference to the [MicroContractBus], provides scoped dependency
/// injection, and manages LIFO resource disposal.
abstract class MicroScope {
  /// The global contract bus for cross-MFE communication.
  MicroContractBus get bus;

  /// Registers an eager singleton [instance] of type [T] in this scope.
  /// If [dispose] is provided, it will be invoked when this scope is disposed.
  void registerSingleton<T extends Object>(
    T instance, {
    FutureOr<void> Function(T instance)? dispose,
  });

  /// Registers a lazy singleton [factory] for type [T] in this scope.
  /// The instance is created on first [get] or [maybeGet] lookup.
  /// If [dispose] is provided, it will be invoked on scope disposal if the
  /// singleton was instantiated.
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    FutureOr<void> Function(T instance)? dispose,
  });

  /// Registers a transient [factory] for type [T] that creates a new instance
  /// on every [get] or [maybeGet] lookup.
  void registerFactory<T extends Object>(T Function() factory);

  /// Resolves a dependency of type [T] from this scope or an ancestor scope.
  /// Throws a [StateError] if no binding for [T] is registered.
  T get<T extends Object>();

  /// Resolves a dependency of type [T] from this scope or an ancestor scope,
  /// returning `null` if no binding is registered.
  T? maybeGet<T extends Object>();

  /// Creates a child [MicroScope] that inherits dependencies from this scope
  /// while isolating its own registrations and LIFO disposal lifecycle.
  MicroScope createChildScope();

  /// Registers a callback to be executed when this scope is disposed.
  void onDispose(FutureOr<void> Function() callback);

  /// Disposes this scope, executing all registered callbacks in LIFO order.
  Future<void> dispose();
}

/// The default implementation of [MicroScope].
class DefaultMicroScope implements MicroScope {
  @override
  final MicroContractBus bus;

  final MicroScope? _parent;
  final Map<Type, Object> _singletons = {};
  final Map<Type, Object Function()> _lazySingletons = {};
  final Map<Type, FutureOr<void> Function(Object)> _lazyDisposers = {};
  final Map<Type, Object Function()> _factories = {};
  final List<FutureOr<void> Function()> _disposers = [];
  bool _isDisposed = false;

  DefaultMicroScope({required this.bus, MicroScope? parent}) : _parent = parent;

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError('Cannot use a disposed MicroScope.');
    }
  }

  @override
  void registerSingleton<T extends Object>(
    T instance, {
    FutureOr<void> Function(T instance)? dispose,
  }) {
    _ensureNotDisposed();
    _singletons[T] = instance;
    if (dispose != null) {
      _disposers.add(() => dispose(instance));
    }
  }

  @override
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    FutureOr<void> Function(T instance)? dispose,
  }) {
    _ensureNotDisposed();
    _lazySingletons[T] = factory;
    if (dispose != null) {
      _lazyDisposers[T] = (Object instance) => dispose(instance as T);
    }
  }

  @override
  void registerFactory<T extends Object>(T Function() factory) {
    _ensureNotDisposed();
    _factories[T] = factory;
  }

  @override
  T get<T extends Object>() {
    final instance = maybeGet<T>();
    if (instance == null) {
      throw StateError('No dependency of type $T registered in MicroScope.');
    }
    return instance;
  }

  @override
  T? maybeGet<T extends Object>() {
    if (_singletons.containsKey(T)) {
      return _singletons[T] as T;
    }
    if (_lazySingletons.containsKey(T)) {
      final instance = _lazySingletons[T]!() as T;
      _singletons[T] = instance;
      final disposer = _lazyDisposers[T];
      if (disposer != null) {
        _disposers.add(() => disposer(instance));
      }
      return instance;
    }
    if (_factories.containsKey(T)) {
      return _factories[T]!() as T;
    }
    return _parent?.maybeGet<T>();
  }

  @override
  MicroScope createChildScope() {
    _ensureNotDisposed();
    return DefaultMicroScope(bus: bus, parent: this);
  }

  @override
  void onDispose(FutureOr<void> Function() callback) {
    if (_isDisposed) {
      throw StateError('Cannot register a disposer on a disposed MicroScope.');
    }
    _disposers.add(callback);
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;

    // Execute disposers in LIFO order
    for (var i = _disposers.length - 1; i >= 0; i--) {
      await _disposers[i]();
    }
    _disposers.clear();
    _singletons.clear();
    _lazySingletons.clear();
    _lazyDisposers.clear();
    _factories.clear();
  }
}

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

/// Builds the widget for one navigation-graph node.
///
/// [params] holds the path parameters bound by the matcher, keyed by
/// parameter name. Generated federations also pass declared query
/// parameters through the same map.
typedef MicroRouteBuilder =
    Widget Function(BuildContext context, Map<String, Object?> params);

/// A module that initializes a specific MicroFrontend.
abstract class MicroAppModule {
  /// Registers the necessary intent handlers and dependencies for this module.
  void registerOnBus(MicroContractBus bus);

  /// Resolves a route path directly to a widget if supported by this module.
  ///
  /// Pageless entry point. The host builds pages through [buildPage].
  @Deprecated('Legacy pageless route. Prefer buildPage. Removed in M18.')
  Widget? handleRoute(String path, BuildContext context) => null;

  /// Generates a [Route] for the given [settings] if matched by this module.
  ///
  /// Pageless entry point. The host builds pages through [buildPage].
  @Deprecated('Legacy pageless route. Prefer buildPage. Removed in M18.')
  Route<dynamic>? onGenerateRoute(RouteSettings settings) => null;

  /// Page-API counterpart of `onGenerateRoute` used by `MicroRouterDelegate`:
  /// a transition-aware [Page] for [settings] (keyed by [key], restorable via
  /// [restorationId]) if matched by this module.
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) => null;
}
