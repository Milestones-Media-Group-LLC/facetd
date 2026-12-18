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
/// is fetched. [missing] and [explicitlyDenied] are sorted for a stable debug
/// label and hidden in release builds.
class CapabilityDeniedPage extends StatelessWidget {
  final Set<String> missing;
  final Set<String> explicitlyDenied;
  final VoidCallback? onBack;

  const CapabilityDeniedPage({
    super.key,
    required this.missing,
    this.explicitlyDenied = const {},
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = FacetdLocalizations.of(context);
    final names = <String>{...missing, ...explicitlyDenied}.toList()..sort();
    final canPop =
        onBack != null || (Navigator.maybeOf(context)?.canPop() ?? false);

    return Semantics(
      liveRegion: true,
      child: Scaffold(
        backgroundColor: colors.surface,
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 40,
                    color: colors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.accessDeniedTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    kDebugMode && names.isNotEmpty
                        ? l10n.accessDeniedDebugDetails(names)
                        : l10n.accessDeniedBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (canPop) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed:
                          onBack ?? () => Navigator.of(context).maybePop(),
                      child: Text(l10n.goBackLabel),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
