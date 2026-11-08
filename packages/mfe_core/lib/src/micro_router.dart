import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'micro_federation_registry.dart';

/// A URL-addressable location in the federated app: path plus query string,
/// independent of scheme/host so web URLs and mobile `RouteInformation`
/// resolve identically.
@immutable
class MicroRouteConfiguration {
  /// Normalized location: always an absolute path, query kept verbatim
  /// (still percent-encoded), no scheme, host or fragment.
  final Uri uri;

  MicroRouteConfiguration(Uri uri) : uri = _normalize(uri);

  /// Parses a location such as `/catalog/product/p-2?ref=home`.
  factory MicroRouteConfiguration.parse(String location) =>
      MicroRouteConfiguration(Uri.parse(location));

  /// The path, e.g. `/catalog/product/p-2`.
  String get path => uri.path;

  /// Decoded query parameters (last value wins for repeated keys).
  Map<String, String> get queryParameters => uri.queryParameters;

  /// `path?query`, the value used as route name, page key and restoration id.
  String get location => uri.toString();

  static Uri _normalize(Uri uri) {
    final path = uri.path.isEmpty
        ? '/'
        : (uri.path.startsWith('/') ? uri.path : '/${uri.path}');
    return Uri(path: path, query: uri.query.isEmpty ? null : uri.query);
  }

  @override
  bool operator ==(Object other) =>
      other is MicroRouteConfiguration && other.location == location;

  @override
  int get hashCode => location.hashCode;

  @override
  String toString() => 'MicroRouteConfiguration($location)';
}

/// Converts platform [RouteInformation] (browser URL, Android/iOS deep link)
/// to and from [MicroRouteConfiguration].
class MicroRouteInformationParser
    extends RouteInformationParser<MicroRouteConfiguration> {
  const MicroRouteInformationParser();

  @override
  Future<MicroRouteConfiguration> parseRouteInformation(
    RouteInformation routeInformation,
  ) => SynchronousFuture<MicroRouteConfiguration>(
    MicroRouteConfiguration(routeInformation.uri),
  );

  @override
  RouteInformation restoreRouteInformation(
    MicroRouteConfiguration configuration,
  ) => RouteInformation(uri: configuration.uri);
}

/// Expands a deep-linked location into the full page stack it should open
/// with (bottom first), e.g. `/catalog/product/p-2` →
/// `[/, /catalog, /catalog/product/p-2]`, so back navigation is meaningful
/// after a cold start.
typedef MicroStackBuilder =
    List<MicroRouteConfiguration> Function(MicroRouteConfiguration target);

/// Builds host-owned (non-MFE) screens such as the dashboard at `/`. Return
/// `null` for locations the host does not own.
typedef MicroHostPageBuilder =
    Widget? Function(BuildContext context, MicroRouteConfiguration location);

/// [RouterDelegate] whose page stack is backed by a [MicroFederationRegistry]:
/// MFE locations go through [MicroFederationRegistry.buildPage] (contract
/// checks, guards, deferred loading, `MicroBoundary`-wrapped routes), all
/// other locations through [hostPageBuilder].
///
/// Use [push] / [go] / [pop] (or [MicroNavigation]) to navigate so the
/// browser URL tracks the top page. Plain `Navigator.pushNamed` keeps working
/// as a pageless route resolved by [MicroFederationRegistry.onGenerateRoute],
/// but is not reflected in the URL.
class MicroRouterDelegate extends RouterDelegate<MicroRouteConfiguration>
    with
        ChangeNotifier,
        PopNavigatorRouterDelegateMixin<MicroRouteConfiguration> {
  MicroRouterDelegate({
    required this.registry,
    this.hostPageBuilder,
    String initialLocation = '/',
    MicroStackBuilder? stackBuilder,
    this.restorationScopeId,
    this.observers = const [],
    GlobalKey<NavigatorState>? navigatorKey,
  }) : initialLocation = MicroRouteConfiguration.parse(initialLocation),
       _stackBuilder = stackBuilder,
       navigatorKey = navigatorKey ?? GlobalKey<NavigatorState>() {
    _entries.add(_StackEntry(this.initialLocation, _nextEntryId++));
  }

  final MicroFederationRegistry registry;

  /// Builds host-owned screens; locations it returns `null` for (and that no
  /// manifest claims) render the registry's not-found page.
  final MicroHostPageBuilder? hostPageBuilder;

  /// Bottom of every default stack and the location shown before the
  /// platform reports one.
  final MicroRouteConfiguration initialLocation;

  /// Restoration scope id for the inner [Navigator].
  final String? restorationScopeId;

  /// Extra observers for the inner [Navigator].
  final List<NavigatorObserver> observers;

  @override
  final GlobalKey<NavigatorState> navigatorKey;

  final MicroStackBuilder? _stackBuilder;
  final List<_StackEntry> _entries = <_StackEntry>[];
  late final _EntryObserver _entryObserver = _EntryObserver(this);
  int _nextEntryId = 0;

  /// The current page stack, bottom first.
  List<MicroRouteConfiguration> get stack =>
      List.unmodifiable(_entries.map((e) => e.location));

  @override
  MicroRouteConfiguration get currentConfiguration => _entries.last.location;

  /// Default expansion: [initialLocation] below every other target.
  List<MicroRouteConfiguration> defaultStackFor(
    MicroRouteConfiguration target,
  ) => [if (target != initialLocation) initialLocation, target];

  /// Pushes [location] and completes with the value the page is popped with
  /// (like `Navigator.pushNamed`), or `null` if it is removed otherwise.
  Future<T?> push<T extends Object?>(String location) {
    final entry = _StackEntry(
      MicroRouteConfiguration.parse(location),
      _nextEntryId++,
    );
    _entries.add(entry);
    notifyListeners();
    return entry.result.future.then((value) => value as T?);
  }

  /// Replaces the whole stack with the expansion of [location].
  void go(String location) =>
      _replaceStack(MicroRouteConfiguration.parse(location));

  /// Pops the top page with [result]; returns `false` at the root.
  bool pop<T extends Object?>([T? result]) {
    if (_entries.length <= 1) return false;
    final navigator = navigatorKey.currentState;
    if (navigator != null) {
      navigator.pop<T>(result);
    } else {
      _remove(_entries.last, result);
    }
    return true;
  }

  @override
  Future<void> setNewRoutePath(MicroRouteConfiguration configuration) {
    // Browser back/forward to a location already on the stack truncates to it
    // so its MFE state survives; anything else is a fresh deep link.
    final index = _entries.lastIndexWhere((e) => e.location == configuration);
    if (index != -1) {
      for (final entry in _entries.sublist(index + 1).reversed) {
        _complete(entry, null);
      }
      _entries.removeRange(index + 1, _entries.length);
      notifyListeners();
    } else {
      _replaceStack(configuration);
    }
    return SynchronousFuture<void>(null);
  }

  void _replaceStack(MicroRouteConfiguration target) {
    final targets = (_stackBuilder ?? defaultStackFor)(target);
    assert(targets.isNotEmpty, 'stackBuilder returned an empty stack');
    for (final entry in _entries.reversed) {
      _complete(entry, null);
    }
    _entries
      ..clear()
      ..addAll([
        for (final location in targets.isEmpty ? [target] : targets)
          _StackEntry(location, _nextEntryId++),
      ]);
    notifyListeners();
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      restorationScopeId: restorationScopeId,
      observers: [_entryObserver, ...observers],
      pages: [for (final entry in _entries) entry.page ??= _buildPage(entry)],
      onDidRemovePage: (page) {
        final entry = _entries
            .where((e) => identical(e.page, page))
            .firstOrNull;
        if (entry != null) _remove(entry, null);
      },
      // Legacy `Navigator.pushNamed` calls from MFEs become pageless routes.
      onGenerateRoute: registry.onGenerateRoute,
    );
  }

  Page<Object?> _buildPage(_StackEntry entry) {
    final location = entry.location.location;
    final settings = RouteSettings(name: location);
    final key = ValueKey<String>('micro-page-${entry.id}');
    final restorationId = 'micro-page-$location';
    return registry.buildPage(
          settings,
          key: key,
          restorationId: restorationId,
        ) ??
        MaterialPage<Object?>(
          key: key,
          name: location,
          restorationId: restorationId,
          child: Builder(
            builder: (context) =>
                hostPageBuilder?.call(context, entry.location) ??
                registry.buildNotFound(context, settings),
          ),
        );
  }

  void _remove(_StackEntry entry, Object? result) {
    if (!_entries.remove(entry)) return;
    _complete(entry, result);
    notifyListeners();
  }

  void _complete(_StackEntry entry, Object? result) {
    if (!entry.result.isCompleted) entry.result.complete(result);
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      _complete(entry, null);
    }
    super.dispose();
  }
}

class _StackEntry {
  final MicroRouteConfiguration location;
  final int id;
  final Completer<Object?> result = Completer<Object?>();
  Page<Object?>? page;

  _StackEntry(this.location, this.id);
}

/// Forwards each page route's pop result to its stack entry, since
/// `onDidRemovePage` does not expose it.
class _EntryObserver extends NavigatorObserver {
  final MicroRouterDelegate delegate;

  _EntryObserver(this.delegate);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final entry = delegate._entries
        .where((e) => identical(e.page, route.settings))
        .firstOrNull;
    if (entry == null) return;
    route.popped.then((value) => delegate._complete(entry, value));
  }
}

/// Bundles a [MicroRouteInformationParser] and [MicroRouterDelegate] for
/// `MaterialApp.router(routerConfig: ...)`.
///
/// [initialLocation] is the home location at the bottom of default stacks;
/// [initialRoute] overrides the platform's initial route (deep link) and
/// defaults to `PlatformDispatcher.defaultRouteName`, falling back to
/// [initialLocation] when the platform reports `/`.
class MicroRouterConfig extends RouterConfig<MicroRouteConfiguration> {
  factory MicroRouterConfig({
    required MicroFederationRegistry registry,
    MicroHostPageBuilder? hostPageBuilder,
    String initialLocation = '/',
    String? initialRoute,
    MicroStackBuilder? stackBuilder,
    String? restorationScopeId,
    List<NavigatorObserver> observers = const [],
  }) {
    final platformRoute =
        WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    final route =
        initialRoute ??
        (platformRoute == Navigator.defaultRouteName
            ? initialLocation
            : platformRoute);
    return MicroRouterConfig._(
      MicroRouterDelegate(
        registry: registry,
        hostPageBuilder: hostPageBuilder,
        initialLocation: initialLocation,
        stackBuilder: stackBuilder,
        restorationScopeId: restorationScopeId,
        observers: observers,
      ),
      route,
    );
  }

  MicroRouterConfig._(MicroRouterDelegate delegate, String initialRoute)
    : super(
        routerDelegate: delegate,
        routeInformationParser: const MicroRouteInformationParser(),
        routeInformationProvider: PlatformRouteInformationProvider(
          initialRouteInformation: RouteInformation(
            uri: Uri.parse(initialRoute),
          ),
        ),
        backButtonDispatcher: RootBackButtonDispatcher(),
      );

  /// The typed delegate, for imperative [MicroRouterDelegate.push] / [go].
  MicroRouterDelegate get delegate => routerDelegate as MicroRouterDelegate;

  /// Disposes the delegate and the route information provider.
  void dispose() {
    delegate.dispose();
    (routeInformationProvider! as PlatformRouteInformationProvider).dispose();
  }
}

/// Router-aware navigation for MFEs and the host: pushes through the
/// enclosing [MicroRouterDelegate] when the app runs on `MaterialApp.router`
/// (so the URL updates), otherwise through `Navigator.pushNamed`.
///
/// Obtain it before any `await` (like `Navigator.of`):
/// `final navigation = MicroNavigation.of(context);`.
final class MicroNavigation {
  final MicroRouterDelegate? _delegate;
  final NavigatorState? _navigator;

  const MicroNavigation._(this._delegate, this._navigator);

  factory MicroNavigation.of(BuildContext context) {
    final delegate = maybeDelegateOf(context);
    return MicroNavigation._(
      delegate,
      delegate == null ? Navigator.of(context) : null,
    );
  }

  /// The enclosing [MicroRouterDelegate], if any.
  static MicroRouterDelegate? maybeDelegateOf(BuildContext context) {
    final delegate = Router.maybeOf(context)?.routerDelegate;
    return delegate is MicroRouterDelegate ? delegate : null;
  }

  /// Whether pushes go through a [MicroRouterDelegate].
  bool get usesRouter => _delegate != null;

  /// Pushes [location] and completes with its pop result.
  Future<T?> push<T extends Object?>(String location) {
    final delegate = _delegate;
    if (delegate != null) return delegate.push<T>(location);
    // Untyped like the registry's `Route<dynamic>`s; a typed `pushNamed<T>`
    // would fail the route cast.
    return _navigator!
        .pushNamed<Object?>(location)
        .then((value) => value as T?);
  }
}
