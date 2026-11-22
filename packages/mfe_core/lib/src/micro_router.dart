import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

import 'micro_federation_registry.dart';
import 'micro_graph_adapter.dart';
import 'shell_navigator.dart';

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

/// [RouterDelegate] whose page stack is backed by a [MicroFederationRegistry].
/// Each location is resolved with [matchManifests] (registration-order prefix
/// specs), unless [MicroFederationRegistry.composition] is set — then the
/// composed graph is matched and `stackBuilder` is ignored. A [MatchedChain]
/// goes through [MicroFederationRegistry.buildPage] — contract checks, guards,
/// deferred loading, `MicroBoundary`-wrapped routes. A denied capability
/// renders [CapabilityDeniedPage] without loading. [NoMatch] goes through
/// [hostPageBuilder], then the registry's not-found page. A claimed route that
/// the loaded module does not recognize stays on
/// [MicroFederationRegistry.buildNotFound] and never falls through to a host
/// page.
///
/// Pages are reconciled by location: [notifyListeners] reuses the cached
/// [Page], browser back truncates to a location already on the stack, and a
/// fresh location keeps the common prefix of entries. `Page.name` is the
/// full location, which restoration uses as its id.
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

  /// Forces the current stack to re-evaluate ACL decisions.
  ///
  /// Call after mutating [CapabilityGrants] in a scope. Clears cached pages
  /// so the next build re-runs [MicroComposition.evaluate] and may replace
  /// a page with the rejection page.
  void reevaluateGrants() {
    for (final entry in _entries) {
      entry.page = null;
    }
    notifyListeners();
  }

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
    // Browser back/forward to a location already on the stack truncates to
    // it, so the pages below keep their identity and MFE state. Anything
    // else is a fresh deep link that reuses the common location prefix.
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
    final composition = registry.composition;
    final targets = composition != null
        ? <MicroRouteConfiguration>[
            for (final location in composition.stackFor(target.uri))
              MicroRouteConfiguration.parse(location),
          ]
        : (_stackBuilder ?? defaultStackFor)(target);
    assert(targets.isNotEmpty, 'stackBuilder returned an empty stack');
    _reconcile(targets.isEmpty ? <MicroRouteConfiguration>[target] : targets);
  }

  /// Drops the suffix that diverges from [incoming] and appends the rest.
  /// Entries in the shared location prefix — and the [Page]s cached on
  /// them — are left in place.
  void _reconcile(List<MicroRouteConfiguration> incoming) {
    var shared = 0;
    while (shared < _entries.length &&
        shared < incoming.length &&
        _entries[shared].location == incoming[shared]) {
      shared++;
    }
    for (final entry in _entries.sublist(shared).reversed) {
      _complete(entry, null);
    }
    _entries.removeRange(shared, _entries.length);
    for (final location in incoming.skip(shared)) {
      _entries.add(_StackEntry(location, _nextEntryId++));
    }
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
        if (entry != null) {
          _entries.remove(entry);
          if (!entry.hasRoute) _complete(entry, null);
          notifyListeners();
        }
      },
      // Legacy `Navigator.pushNamed` calls from MFEs become pageless routes.
      onGenerateRoute: registry.onGenerateRoute,
    );
  }

  Page<Object?> _buildPage(_StackEntry entry) {
    if (registry.composition != null) return _buildComposedPage(entry);
    final location = entry.location.location;
    final settings = RouteSettings(name: location);
    final key = ValueKey<String>('micro-page-${entry.id}');
    final restorationId = 'micro-page-$location';
    final matched = matchManifests(registry.manifests, entry.location.uri);
    switch (matched.result) {
      case MatchedChain():
        return registry.buildPage(
              settings,
              key: key,
              restorationId: restorationId,
              owner: matched.manifest,
            ) ??
            _fallbackPage(entry, settings, key, restorationId, claimed: true);
      case RedirectTo():
        // Synthesized prefix specs never redirect. Don't hand the location
        // to a host page.
        return _fallbackPage(
          entry,
          settings,
          key,
          restorationId,
          claimed: true,
        );
      case NoMatch():
        return _fallbackPage(
          entry,
          settings,
          key,
          restorationId,
          claimed: false,
        );
    }
  }

  /// Composition path. Host pages prefer [hostPageBuilder], then the
  /// generated host builder. An MFE page that fails [MicroComposition.evaluate]
  /// is a rejection page and is not loaded. Otherwise the existing
  /// [MicroFederationRegistry.buildPage] keeps the synchronous guard fast path.
  Page<Object?> _buildComposedPage(_StackEntry entry) {
    final composition = registry.composition!;
    final location = entry.location.location;
    final settings = RouteSettings(name: location);
    final key = ValueKey<String>('micro-page-${entry.id}');
    final restorationId = 'micro-page-$location';
    final matched = match(
      composition.descriptors,
      entry.location.uri,
      addressBindings: composition.addressBindings,
    );
    switch (matched) {
      case MatchedChain():
        if (matched.frames.isEmpty) {
          return _fallbackPage(
            entry,
            settings,
            key,
            restorationId,
            claimed: false,
          );
        }
        final leaf = matched.frames.last;
        final ownerId = composition.mfeIdOf(leaf);
        final shellKey = _shellKey(matched, composition);
        if (ownerId == null) {
          return MaterialPage<Object?>(
            key: key,
            name: location,
            restorationId: restorationId,
            child: _maybeShell(
              shellKey,
              Builder(
                builder: (context) {
                  final host = hostPageBuilder?.call(context, entry.location);
                  if (host != null) return host;
                  final builder = composition.hostBuilders[leaf.nodeId];
                  if (builder != null) return builder(context, matched.params);
                  return registry.buildNotFound(context, settings);
                },
              ),
            ),
          );
        }
        final decision = composition.evaluate(matched);
        if (decision is Denied) {
          return MaterialPage<Object?>(
            key: key,
            name: location,
            restorationId: restorationId,
            child: CapabilityDeniedPage(missing: decision.missing),
          );
        }
        return registry.buildPage(
              settings,
              key: key,
              restorationId: restorationId,
              owner: registry.manifestById(ownerId),
            ) ??
            _fallbackPage(entry, settings, key, restorationId, claimed: true);
      case RedirectTo():
        return _fallbackPage(
          entry,
          settings,
          key,
          restorationId,
          claimed: true,
        );
      case NoMatch():
        return _fallbackPage(
          entry,
          settings,
          key,
          restorationId,
          claimed: false,
        );
    }
  }

  Page<Object?> _fallbackPage(
    _StackEntry entry,
    RouteSettings settings,
    LocalKey key,
    String restorationId, {
    required bool claimed,
  }) {
    final location = entry.location.location;
    return MaterialPage<Object?>(
      key: key,
      name: location,
      restorationId: restorationId,
      child: Builder(
        builder: (context) {
          if (!claimed) {
            final host = hostPageBuilder?.call(context, entry.location);
            if (host != null) return host;
          }
          return registry.buildNotFound(context, settings);
        },
      ),
    );
  }

  /// First shell in the visited path, if any.
  NodeKey? _shellKey(MatchedChain chain, MicroComposition composition) {
    for (final key in chain.visited) {
      for (final descriptor in composition.descriptors) {
        for (final node in descriptor.nodes) {
          if (node is ShellNodeSpec && node.id == key.nodeId) return key;
        }
      }
    }
    return null;
  }

  Widget _maybeShell(NodeKey? shellKey, Widget child) {
    if (shellKey == null) return child;
    return ShellNavigator(
      nodeKey: shellKey,
      pages: [
        MaterialPage<Object?>(
          key: ValueKey<String>('shell-page-${shellKey.nodeId}'),
          child: child,
        ),
      ],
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
    for (final entry in _entryObserver.takePending()) {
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
  bool hasRoute = false;

  _StackEntry(this.location, this.id);
}

/// Forwards each page route's pop result to its stack entry, since
/// `onDidRemovePage` does not expose it.
class _EntryObserver extends NavigatorObserver {
  final MicroRouterDelegate delegate;
  final Map<Route<dynamic>, _StackEntry> _routes =
      <Route<dynamic>, _StackEntry>{};

  _EntryObserver(this.delegate);

  Iterable<_StackEntry> takePending() {
    final pending = _routes.values.toList();
    _routes.clear();
    return pending;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final entry = delegate._entries
        .where((e) => identical(e.page, route.settings))
        .firstOrNull;
    if (entry == null) return;
    entry.hasRoute = true;
    _routes[route] = entry;
    route.popped.then((value) {
      _routes.remove(route);
      delegate._complete(entry, value);
    });
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final entry = _routes.remove(route);
    if (entry != null) delegate._complete(entry, null);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute == null) return;
    final entry = _routes.remove(oldRoute);
    if (entry != null) delegate._complete(entry, null);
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

/// Rejection page for a static capability denial.
///
/// Shown instead of loading the MFE, so `isLoaded` stays false and no chunk
/// is fetched. [missing] is sorted for a stable label.
class CapabilityDeniedPage extends StatelessWidget {
  final Set<String> missing;

  const CapabilityDeniedPage({super.key, required this.missing});

  @override
  Widget build(BuildContext context) {
    final names = missing.toList()..sort();
    return Scaffold(
      body: Center(child: Text('Access denied: ${names.join(', ')}')),
    );
  }
}
