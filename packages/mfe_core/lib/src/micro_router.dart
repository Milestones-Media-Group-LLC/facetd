import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

import 'capability_grant_controller.dart';
import 'dag_scope_pool.dart';
import 'micro_federation_registry.dart';
import 'micro_page.dart';
import 'micro_scope.dart';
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

/// Customizes the widget rendered when static ACL evaluation denies a route.
typedef MicroCapabilityDeniedBuilder =
    Widget Function(
      BuildContext context,
      MicroRouteConfiguration location,
      Set<String> missing,
      Set<String> explicitlyDenied,
    );

/// [RouterDelegate] whose page stack is backed by a [MicroFederationRegistry].
/// When [MicroFederationRegistry.composition] is set, each location is matched
/// against the composed graph and `stackBuilder` is ignored. A [MatchedChain]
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
/// browser URL tracks the top page.
class MicroRouterDelegate extends RouterDelegate<MicroRouteConfiguration>
    with
        ChangeNotifier,
        PopNavigatorRouterDelegateMixin<MicroRouteConfiguration> {
  MicroRouterDelegate({
    required this.registry,
    this.hostPageBuilder,
    this.capabilityDeniedBuilder,
    String initialLocation = '/',
    MicroStackBuilder? stackBuilder,
    this.restorationScopeId,
    this.observers = const [],
    GlobalKey<NavigatorState>? navigatorKey,
    CapabilityGrantController? grantController,
    CapabilityRevocationStrategy? revocationStrategy,
  }) : initialLocation = MicroRouteConfiguration.parse(initialLocation),
       _stackBuilder = stackBuilder,
       navigatorKey = navigatorKey ?? GlobalKey<NavigatorState>(),
       _grantController =
           grantController ?? registry.composition?.grantController,
       _revocationStrategy =
           revocationStrategy ??
           registry.composition?.revocationStrategy ??
           const PreserveInPlace() {
    _entries.add(_StackEntry(this.initialLocation, _nextEntryId++));
    _grantController?.addListener(_onGrantsChanged);
  }

  final MicroFederationRegistry registry;

  /// Builds host-owned screens; locations it returns `null` for (and that no
  /// composed node claims) render the registry's not-found page.
  final MicroHostPageBuilder? hostPageBuilder;

  /// Customizes capability-denial UI rendered before loading an unauthorized MFE.
  final MicroCapabilityDeniedBuilder? capabilityDeniedBuilder;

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
  final CapabilityGrantController? _grantController;
  final CapabilityRevocationStrategy _revocationStrategy;
  final List<_StackEntry> _entries = <_StackEntry>[];
  final Map<NodeKey, GlobalKey<NavigatorState>> _shellNavigatorKeys =
      <NodeKey, GlobalKey<NavigatorState>>{};
  final Map<NodeKey, _EntryObserver> _shellObservers =
      <NodeKey, _EntryObserver>{};
  late final DagScopePool _dagScopePool = DagScopePool(
    rootScope: registry.rootScope,
  );
  late final _EntryObserver _entryObserver = _EntryObserver(this);
  int _nextEntryId = 0;

  /// Returns the currently leased DAG [MicroScope] for [key], or `null` when
  /// no active route or shell holds a lease for [key].
  MicroScope? scopeForNode(NodeKey key) => _dagScopePool.scopeFor(key);

  /// Number of active shell and mount scopes managed by this router delegate.
  int get activeDagScopeCount => _dagScopePool.activeScopeCount;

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
  /// Call after mutating [CapabilityGrants] in a scope. Reconciles the active
  /// stack using the configured [CapabilityRevocationStrategy] and replaces
  /// pages whose ACL status changed.
  void reevaluateGrants() {
    _reconcileGrants();
  }

  void _onGrantsChanged() {
    _reconcileGrants();
  }

  void _reconcileGrants() {
    final composition = registry.composition;
    if (composition == null) {
      for (final entry in _entries) {
        entry.page = null;
      }
      notifyListeners();
      return;
    }

    final evaluated = [
      for (final entry in _entries) _evaluateEntryWithShell(entry, composition),
    ];
    final decisions = <AclDecision?>[for (final e in evaluated) e.decision];

    var changed = false;
    bool applyEntry(int i) {
      final entry = _entries[i];
      final next = evaluated[i].decision;
      final nextShell = evaluated[i].shellAllowed;
      if (!_sameAclDecision(entry.lastDecision, next) ||
          entry.shellAllowed != nextShell) {
        entry.page = null;
        entry.lastDecision = next;
        entry.shellAllowed = nextShell;
        return true;
      }
      return false;
    }

    switch (_revocationStrategy) {
      case PreserveInPlace():
        for (var i = 0; i < _entries.length; i++) {
          if (applyEntry(i)) changed = true;
        }
      case TruncateToAllowed():
        final firstDenied = decisions.indexWhere((d) => d is Denied);
        if (firstDenied == -1) {
          for (var i = 0; i < _entries.length; i++) {
            if (applyEntry(i)) changed = true;
          }
        } else if (firstDenied == 0) {
          if (_entries.length > 1) {
            for (final entry in _entries.sublist(1).reversed) {
              _complete(entry, null);
            }
            _entries.removeRange(1, _entries.length);
            changed = true;
          }
          if (applyEntry(0)) changed = true;
        } else {
          for (final entry in _entries.sublist(firstDenied).reversed) {
            _complete(entry, null);
          }
          _entries.removeRange(firstDenied, _entries.length);
          changed = true;
          for (var i = 0; i < _entries.length; i++) {
            applyEntry(i);
          }
        }
      case TruncateWithDenialPage():
        final firstDenied = decisions.indexWhere((d) => d is Denied);
        if (firstDenied == -1) {
          for (var i = 0; i < _entries.length; i++) {
            if (applyEntry(i)) changed = true;
          }
        } else {
          if (firstDenied + 1 < _entries.length) {
            for (final entry in _entries.sublist(firstDenied + 1).reversed) {
              _complete(entry, null);
            }
            _entries.removeRange(firstDenied + 1, _entries.length);
            changed = true;
          }
          for (var i = 0; i <= firstDenied; i++) {
            if (applyEntry(i)) changed = true;
          }
        }
    }

    if (changed) {
      _pruneUnusedShellKeys();
      notifyListeners();
    }
  }

  ({AclDecision? decision, bool shellAllowed}) _evaluateEntryWithShell(
    _StackEntry entry,
    MicroComposition composition,
  ) {
    final (:result, :resolvedUri) = _matchLocation(
      entry.location.uri,
      composition,
    );
    if (result is! MatchedChain || result.frames.isEmpty) {
      return (decision: null, shellAllowed: false);
    }
    final decision = composition.evaluate(result);
    final sk = _shellKey(result, composition);
    final shellAllowed = sk != null && _isShellAllowed(sk, result, composition);
    return (decision: decision, shellAllowed: shellAllowed);
  }

  bool _sameAclDecision(AclDecision? a, AclDecision? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return false;
    return switch ((a, b)) {
      (Granted(), Granted()) => true,
      (
        Denied(missing: final am, explicitlyDenied: final ad),
        Denied(missing: final bm, explicitlyDenied: final bd),
      ) =>
        setEquals(am, bm) && setEquals(ad, bd),
      _ => false,
    };
  }

  /// Pops the top page with [result]; returns `false` at the root.
  ///
  /// When the top of the stack is inside a [ShellNavigator] with more than one
  /// inner page, unwinds the inner shell navigator first before popping the
  /// outer navigator.
  bool pop<T extends Object?>([T? result]) {
    if (_entries.length <= 1) return false;
    final topShellKey = _topCollapsibleShellKey();
    if (topShellKey != null) {
      final innerNav = _shellNavigatorKeys[topShellKey]?.currentState;
      if (innerNav != null) {
        innerNav.pop<T>(result);
      } else {
        _remove(_entries.last, result);
      }
      return true;
    }
    final navigator = navigatorKey.currentState;
    if (navigator != null) {
      navigator.pop<T>(result);
    } else {
      _remove(_entries.last, result);
    }
    return true;
  }

  @override
  Future<bool> popRoute() async {
    final topShellKey = _topCollapsibleShellKey();
    if (topShellKey != null) {
      final innerNav = _shellNavigatorKeys[topShellKey]?.currentState;
      if (innerNav != null && await innerNav.maybePop()) {
        return true;
      }
    }
    return super.popRoute();
  }

  NodeKey? _topCollapsibleShellKey() {
    if (_entries.length < 2) return null;
    final topShell = _entries.last.shellKey;
    if (topShell == null) return null;
    if (_entries[_entries.length - 2].shellKey == topShell) {
      return topShell;
    }
    return null;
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
      _pruneUnusedShellKeys();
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
    _pruneUnusedShellKeys();
    _scheduleStackLoads();
    notifyListeners();
  }

  void _scheduleStackLoads() {
    final composition = registry.composition;
    final activeLoader = registry.loader;
    if (composition == null || activeLoader == null) return;

    final toLoad = <String>{};
    NodeKey? topAllowedLeaf;
    for (var i = 0; i < _entries.length; i++) {
      final entry = _entries[i];
      final (:result, :resolvedUri) = _matchLocation(
        entry.location.uri,
        composition,
      );
      if (result is! MatchedChain || result.frames.isEmpty) continue;
      if (composition.evaluate(result) is Denied) continue;
      final leaf = result.frames.last;
      if (i == _entries.length - 1) {
        topAllowedLeaf = leaf;
      }
      final ownerId = composition.mfeIdOf(leaf);
      if (ownerId == null || registry.isLoaded(ownerId)) continue;
      final bundle = registry.bundleById(ownerId);
      if (bundle == null) continue;
      final settings = RouteSettings(name: entry.location.location);
      if (!registry.canEagerlyLoad(bundle, settings)) continue;
      toLoad.add(ownerId);
    }

    for (final mfeId in toLoad) {
      activeLoader.load(mfeId, policy: MfeLoadPolicy.eager).catchError((_) {});
    }

    if (topAllowedLeaf != null) {
      final nearby = nearbyMfeIds(
        composition.descriptors,
        composition.addressBindings,
        topAllowedLeaf,
        hops: 1,
      );
      final permittedNearby = <String>[];
      for (final candidateId in nearby) {
        if (toLoad.contains(candidateId) || registry.isLoaded(candidateId)) {
          continue;
        }
        final bundle = registry.bundleById(candidateId);
        if (bundle == null) continue;
        if (!_isNearbyMfePermitted(candidateId, composition, bundle)) {
          continue;
        }
        permittedNearby.add(candidateId);
      }
      if (permittedNearby.isNotEmpty) {
        activeLoader
            .prefetchNear(permittedNearby, k: permittedNearby.length)
            .ignore();
      }
    }
  }

  bool _isNearbyMfePermitted(
    String mfeId,
    MicroComposition composition,
    MfeBundleRegistration bundle,
  ) {
    MfeGraphDescriptor? targetDescriptor;
    for (final descriptor in composition.descriptors) {
      if (descriptor.mfeId == mfeId) {
        targetDescriptor = descriptor;
        break;
      }
    }
    if (targetDescriptor == null) return false;

    final roots = targetDescriptor.nodes
        .where((node) => node.parent == null)
        .toList();
    if (roots.isEmpty) return false;

    // Collect mount chains targeting this MFE to evaluate ACLs accurately.
    final mountChains = <({List<NodeKey> visited, Set<String> caps})>[];
    for (final descriptor in composition.descriptors) {
      final byId = <String, MicroNodeSpec>{
        for (final node in descriptor.nodes) node.id: node,
      };
      for (final node in descriptor.nodes) {
        if (node is! MountNodeSpec) continue;
        if (composition.addressBindings[node.addressId] != mfeId) continue;
        final ancestorVisited = <NodeKey>[];
        final ancestorCaps = <String>{};
        MicroNodeSpec? cursor = node;
        while (cursor != null) {
          ancestorVisited.add(NodeKey('', cursor.id));
          ancestorCaps.addAll(cursor.requiredCaps);
          cursor = cursor.parent == null ? null : byId[cursor.parent!];
        }
        mountChains.add((
          visited: ancestorVisited.reversed.toList(),
          caps: ancestorCaps,
        ));
      }
    }

    var anyRootAllowed = false;
    for (final root in roots) {
      if (mountChains.isEmpty) {
        final synthetic = MatchedChain(
          frames: <NodeKey>[NodeKey('', root.id)],
          visited: <NodeKey>[NodeKey('', root.id)],
          requiredCaps: root.requiredCaps,
        );
        if (composition.evaluate(synthetic) is Granted) {
          anyRootAllowed = true;
          break;
        }
      } else {
        for (final mount in mountChains) {
          final synthetic = MatchedChain(
            frames: <NodeKey>[NodeKey('', root.id)],
            visited: <NodeKey>[...mount.visited, NodeKey('', root.id)],
            requiredCaps: <String>{...mount.caps, ...root.requiredCaps},
          );
          if (composition.evaluate(synthetic) is Granted) {
            anyRootAllowed = true;
            break;
          }
        }
        if (anyRootAllowed) break;
      }
    }
    if (!anyRootAllowed) return false;

    return registry.canEagerlyLoad(bundle, RouteSettings(name: '/$mfeId'));
  }

  @override
  Widget build(BuildContext context) {
    for (final entry in _entries) {
      entry.page ??= _buildPage(entry);
    }

    final outerPages = <Page<Object?>>[];
    var i = 0;
    while (i < _entries.length) {
      final entry = _entries[i];
      final shellKey = entry.shellKey;
      if (shellKey == null) {
        outerPages.add(entry.page!);
        i++;
        continue;
      }
      final group = <_StackEntry>[entry];
      var j = i + 1;
      while (j < _entries.length && _entries[j].shellKey == shellKey) {
        group.add(_entries[j]);
        j++;
      }
      final navKey = _shellNavigatorKeys.putIfAbsent(
        shellKey,
        GlobalKey<NavigatorState>.new,
      );
      final shellObserver = _shellObservers.putIfAbsent(
        shellKey,
        () => _EntryObserver(this),
      );
      final shellNavigator = ShellNavigator(
        key: ValueKey<String>(
          'shell-nav:${shellKey.mountPath}:${shellKey.nodeId}',
        ),
        nodeKey: shellKey,
        navigatorKey: navKey,
        observers: [shellObserver],
        pages: <Page<Object?>>[for (final inner in group) inner.page!],
        onDidRemovePage: _handleDidRemovePage,
      );
      final composition = registry.composition;
      final shellBuilder = composition?.shellBuilders[shellKey.nodeId];
      Widget shellChild = shellBuilder == null
          ? shellNavigator
          : Builder(
              builder: (context) => shellBuilder(
                context,
                shellKey,
                group.last.location.location,
                shellNavigator,
              ),
            );
      if (composition != null && group.any((e) => e.shellAllowed)) {
        shellChild = DagScopeLease(
          pool: _dagScopePool,
          nodes: <DagScopeNode>[
            DagScopeNode(
              key: shellKey,
              configurator: composition.shellScopes[shellKey],
            ),
          ],
          child: shellChild,
        );
      }
      outerPages.add(
        _ShellOuterPage(
          shellKey: shellKey,
          entries: group,
          key: ValueKey<String>(
            'shell:${shellKey.mountPath}:${shellKey.nodeId}',
          ),
          name: 'shell:${shellKey.mountPath}:${shellKey.nodeId}',
          restorationId: 'shell-outer:${shellKey.mountPath}:${shellKey.nodeId}',
          child: shellChild,
        ),
      );
      i = j;
    }

    return MicroScopeProvider(
      scope: registry.rootScope,
      child: Navigator(
        key: navigatorKey,
        restorationScopeId: restorationScopeId,
        observers: [_entryObserver, ...observers],
        pages: outerPages,
        onDidRemovePage: _handleDidRemovePage,
      ),
    );
  }

  void _handleDidRemovePage(Page<Object?> page) {
    if (page is _ShellOuterPage) {
      var removed = false;
      for (final entry in page.entries.reversed) {
        if (_entries.remove(entry)) {
          removed = true;
          if (!entry.hasRoute) _complete(entry, null);
        }
      }
      if (removed) {
        _pruneUnusedShellKeys();
        notifyListeners();
      }
      return;
    }
    final entry = _entries.where((e) => identical(e.page, page)).firstOrNull;
    if (entry != null) {
      _entries.remove(entry);
      if (!entry.hasRoute) _complete(entry, null);
      _pruneUnusedShellKeys();
      notifyListeners();
    }
  }

  void _pruneUnusedShellKeys() {
    if (_shellNavigatorKeys.isEmpty && _shellObservers.isEmpty) return;
    final activeKeys = <NodeKey>{
      for (final entry in _entries)
        if (entry.shellKey != null) entry.shellKey!,
    };
    _shellNavigatorKeys.removeWhere((key, _) => !activeKeys.contains(key));
    _shellObservers.removeWhere((key, _) => !activeKeys.contains(key));
  }

  Page<Object?> _buildPage(_StackEntry entry) {
    if (registry.composition != null) return _buildComposedPage(entry);
    final location = entry.location.location;
    final settings = RouteSettings(name: location);
    final key = ValueKey<String>('micro-page-${entry.id}');
    final restorationId = 'micro-page-$location';
    entry.shellKey = null;
    entry.shellAllowed = false;
    entry.lastDecision = null;
    return _fallbackPage(
      entry,
      settings,
      key,
      restorationId,
      claimed: false,
    );
  }

  ({MatchResult result, Uri resolvedUri}) _matchLocation(
    Uri location,
    MicroComposition composition,
  ) {
    var uri = location;
    MatchResult matched = const NoMatch();
    final roots = composition.descriptors.isEmpty
        ? null
        : <MfeGraphDescriptor>[composition.descriptors.first];
    for (var hop = 0; hop < 8; hop++) {
      matched = match(
        composition.descriptors,
        uri,
        addressBindings: composition.addressBindings,
        rootDescriptors: roots,
      );
      if (matched is! RedirectTo) break;
      uri = matched.location;
    }
    return (result: matched, resolvedUri: uri);
  }

  /// Composition path. Host pages prefer [hostPageBuilder], then the
  /// generated host builder. Both host and MFE pages run
  /// [MicroComposition.evaluate] before rendering/loading.
  Page<Object?> _buildComposedPage(_StackEntry entry) {
    final composition = registry.composition!;
    final location = entry.location.location;
    final settings = RouteSettings(name: location);
    final restorationId = 'micro-page-$location';
    final (:result, :resolvedUri) = _matchLocation(
      entry.location.uri,
      composition,
    );
    switch (result) {
      case MatchedChain():
        if (result.frames.isEmpty) {
          entry.shellKey = null;
          entry.shellAllowed = false;
          entry.lastDecision = null;
          return _fallbackPage(
            entry,
            settings,
            ValueKey<String>('micro-page-${entry.id}'),
            restorationId,
            claimed: false,
          );
        }
        final leaf = result.frames.last;
        final frame = result.resolvedFrames.isNotEmpty
            ? result.resolvedFrames.last
            : null;
        final ownerId = composition.mfeIdOf(leaf);
        final decision = composition.evaluate(result);
        entry.lastDecision = decision;
        entry.shellKey = _shellKey(result, composition);
        entry.shellAllowed =
            entry.shellKey != null &&
            _isShellAllowed(entry.shellKey!, result, composition);
        final isDenied = decision is Denied;
        final key = ValueKey<String>(
          '${isDenied ? 'denied' : 'live'}:micro-page-${entry.id}',
        );
        if (decision is Denied) {
          final deniedBuilder = capabilityDeniedBuilder;
          return MicroPage<Object?>(
            key: key,
            name: location,
            restorationId: restorationId,
            child: deniedBuilder != null
                ? Builder(
                    builder: (context) => deniedBuilder(
                      context,
                      entry.location,
                      decision.missing,
                      decision.explicitlyDenied,
                    ),
                  )
                : CapabilityDeniedPage(
                    missing: decision.missing,
                    explicitlyDenied: decision.explicitlyDenied,
                  ),
          );
        }
        final pathParams = frame?.pathParams ?? result.params;
        final mergedParams = <String, Object?>{
          ...resolvedUri.queryParameters,
          ...pathParams,
        };
        final spec = frame?.spec;
        final transition = spec is PageNodeSpec
            ? spec.transition
            : MicroTransition.native;
        final dagNodes = _dagScopeNodesFor(result, composition);
        Widget wrapWithDag(Widget child) => dagNodes.isEmpty
            ? child
            : DagScopeLease(pool: _dagScopePool, nodes: dagNodes, child: child);
        if (ownerId == null) {
          return MicroPage<Object?>(
            key: key,
            name: location,
            restorationId: restorationId,
            transition: transition,
            child: wrapWithDag(
              Builder(
                builder: (context) {
                  final host = hostPageBuilder?.call(context, entry.location);
                  if (host != null) return host;
                  final builder = composition.hostBuilders[leaf.nodeId];
                  if (builder != null) return builder(context, mergedParams);
                  return registry.buildNotFound(context, settings);
                },
              ),
            ),
          );
        }
        return registry.buildPage(
              settings,
              key: key,
              restorationId: restorationId,
              owner: registry.bundleById(ownerId),
              nodeId: leaf.nodeId,
              params: mergedParams,
              transition: transition,
              wrapChild: dagNodes.isEmpty ? null : wrapWithDag,
            ) ??
            _fallbackPage(entry, settings, key, restorationId, claimed: true);
      case RedirectTo():
        entry.shellKey = null;
        entry.shellAllowed = false;
        entry.lastDecision = null;
        return _fallbackPage(
          entry,
          settings,
          ValueKey<String>('micro-page-${entry.id}'),
          restorationId,
          claimed: true,
        );
      case NoMatch():
        entry.shellKey = null;
        entry.shellAllowed = false;
        entry.lastDecision = null;
        return _fallbackPage(
          entry,
          settings,
          ValueKey<String>('micro-page-${entry.id}'),
          restorationId,
          claimed: false,
        );
      case MatchBudgetExceeded():
        entry.shellKey = null;
        entry.shellAllowed = false;
        entry.lastDecision = null;
        return _fallbackPage(
          entry,
          settings,
          ValueKey<String>('micro-page-${entry.id}'),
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

  /// Outermost -> innermost shell & configured mount nodes along [chain.visited].
  List<DagScopeNode> _dagScopeNodesFor(
    MatchedChain chain,
    MicroComposition composition,
  ) {
    final nodes = <DagScopeNode>[];
    final seen = <NodeKey>{};
    for (final key in chain.visited) {
      if (!seen.add(key)) continue;
      final spec = _findNodeSpec(key, composition);
      if (spec is ShellNodeSpec) {
        nodes.add(
          DagScopeNode(
            key: key,
            configurator: composition.shellScopes[key],
          ),
        );
      } else if (spec is MountNodeSpec &&
          composition.mountScopes.containsKey(key)) {
        nodes.add(
          DagScopeNode(
            key: key,
            configurator: composition.mountScopes[key],
          ),
        );
      }
    }
    return nodes;
  }

  MicroNodeSpec? _findNodeSpec(NodeKey key, MicroComposition composition) {
    final descriptors = composition.descriptors;
    if (descriptors.isEmpty) return null;
    if (key.mountPath.isEmpty) {
      for (final node in descriptors.first.nodes) {
        if (node.id == key.nodeId) return node;
      }
    } else {
      for (final descriptor in descriptors.skip(1)) {
        for (final node in descriptor.nodes) {
          if (node.id == key.nodeId) return node;
        }
      }
    }
    for (final descriptor in descriptors) {
      for (final node in descriptor.nodes) {
        if (node.id == key.nodeId) return node;
      }
    }
    return null;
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

  /// Evaluates static ACLs along the ancestor path up through [shellKey].
  bool _isShellAllowed(
    NodeKey shellKey,
    MatchedChain chain,
    MicroComposition composition,
  ) {
    final idx = chain.visited.indexOf(shellKey);
    if (idx == -1) return false;
    final prefixVisited = chain.visited.sublist(0, idx + 1);
    final caps = <String>{};
    for (final key in prefixVisited) {
      final spec = _findNodeSpec(key, composition);
      if (spec != null && spec.requiredCaps.isNotEmpty) {
        caps.addAll(spec.requiredCaps);
      }
    }
    return composition.evaluate(
          MatchedChain(
            frames: const [],
            visited: prefixVisited,
            requiredCaps: caps,
          ),
        )
        is Granted;
  }

  void _remove(_StackEntry entry, Object? result) {
    if (!_entries.remove(entry)) return;
    _complete(entry, result);
    _pruneUnusedShellKeys();
    notifyListeners();
  }

  void _complete(_StackEntry entry, Object? result) {
    if (!entry.result.isCompleted) entry.result.complete(result);
  }

  @override
  void dispose() {
    _grantController?.removeListener(_onGrantsChanged);
    for (final entry in _entries) {
      _complete(entry, null);
    }
    for (final entry in _entryObserver.takePending()) {
      _complete(entry, null);
    }
    for (final observer in _shellObservers.values) {
      for (final entry in observer.takePending()) {
        _complete(entry, null);
      }
    }
    _shellObservers.clear();
    unawaited(_dagScopePool.dispose());
    super.dispose();
  }
}

class _StackEntry {
  final MicroRouteConfiguration location;
  final int id;
  final Completer<Object?> result = Completer<Object?>();
  Page<Object?>? page;
  NodeKey? shellKey;
  bool shellAllowed = false;
  AclDecision? lastDecision;
  bool hasRoute = false;

  _StackEntry(this.location, this.id);
}

class _ShellOuterPage extends MaterialPage<Object?> {
  final NodeKey shellKey;
  final List<_StackEntry> entries;

  const _ShellOuterPage({
    required this.shellKey,
    required this.entries,
    required super.child,
    super.key,
    super.name,
    super.restorationId,
  });
}

/// Forwards each page route's pop result to its stack entry, since
/// `onDidRemovePage` does not expose it.
class _EntryObserver extends NavigatorObserver {
  final MicroRouterDelegate delegate;
  final Map<Route<dynamic>, _StackEntry> _routes =
      <Route<dynamic>, _StackEntry>{};
  final Map<Route<dynamic>, _ShellOuterPage> _shellRoutes =
      <Route<dynamic>, _ShellOuterPage>{};

  _EntryObserver(this.delegate);

  Iterable<_StackEntry> takePending() {
    final pending = <_StackEntry>[
      ..._routes.values,
      for (final shellPage in _shellRoutes.values) ...shellPage.entries,
    ];
    _routes.clear();
    _shellRoutes.clear();
    return pending;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings is _ShellOuterPage) {
      final shellPage = route.settings as _ShellOuterPage;
      _shellRoutes[route] = shellPage;
      route.popped.then((value) {
        final latest = _shellRoutes.remove(route) ?? shellPage;
        final currentSettings = route.settings;
        final entries = currentSettings is _ShellOuterPage
            ? currentSettings.entries
            : latest.entries;
        if (entries.isNotEmpty) {
          delegate._complete(entries.last, value);
          for (var i = entries.length - 2; i >= 0; i--) {
            delegate._complete(entries[i], null);
          }
        }
      });
      return;
    }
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
    final shellPage = _shellRoutes.remove(route);
    if (shellPage != null) {
      for (final entry in shellPage.entries) {
        delegate._complete(entry, null);
      }
      return;
    }
    final entry = _routes.remove(route);
    if (entry != null) delegate._complete(entry, null);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute == null) return;
    final shellPage = _shellRoutes.remove(oldRoute);
    if (shellPage != null) {
      for (final entry in shellPage.entries) {
        delegate._complete(entry, null);
      }
      return;
    }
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
    MicroCapabilityDeniedBuilder? capabilityDeniedBuilder,
    String initialLocation = '/',
    String? initialRoute,
    MicroStackBuilder? stackBuilder,
    String? restorationScopeId,
    List<NavigatorObserver> observers = const [],
    CapabilityGrantController? grantController,
    CapabilityRevocationStrategy? revocationStrategy,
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
        capabilityDeniedBuilder: capabilityDeniedBuilder,
        initialLocation: initialLocation,
        stackBuilder: stackBuilder,
        restorationScopeId: restorationScopeId,
        observers: observers,
        grantController: grantController,
        revocationStrategy: revocationStrategy,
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

  /// Replaces the current stack with [location].
  void go(String location) {
    final delegate = _delegate;
    if (delegate != null) {
      delegate.go(location);
      return;
    }
    _navigator!.pushReplacementNamed<Object?, Object?>(location);
  }

  /// Pops the top page with [result]; returns `false` at the root.
  bool pop<T extends Object?>([T? result]) {
    final delegate = _delegate;
    if (delegate != null) return delegate.pop<T>(result);
    final navigator = _navigator!;
    if (!navigator.canPop()) return false;
    navigator.pop<T>(result);
    return true;
  }
}

/// Rejection page for a static capability denial.
///
/// Shown instead of loading the MFE, so `isLoaded` stays false and no chunk
/// is fetched. [missing] and [explicitlyDenied] are sorted for a stable label.
class CapabilityDeniedPage extends StatelessWidget {
  final Set<String> missing;
  final Set<String> explicitlyDenied;

  const CapabilityDeniedPage({
    super.key,
    required this.missing,
    this.explicitlyDenied = const {},
  });

  @override
  Widget build(BuildContext context) {
    final names = <String>{...missing, ...explicitlyDenied}.toList()..sort();
    return Scaffold(
      body: Center(child: Text('Access denied: ${names.join(', ')}')),
    );
  }
}
