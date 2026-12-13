part of 'micro_router.dart';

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
