part of 'micro_router.dart';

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
