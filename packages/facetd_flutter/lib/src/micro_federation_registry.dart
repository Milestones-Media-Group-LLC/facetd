import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:facetd_runtime/facetd_runtime.dart'
    show UnknownFacetdException, FacetdIncompatibleContractException;

import 'capability_grant_controller.dart';
import 'facetd_chunk_installer.dart';
import 'facetd_localizations.dart';
import 'micro_contract_bus.dart';
import 'micro_page.dart';
import 'micro_router.dart';
import 'micro_scope.dart';
import 'facetd_loader.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show UnknownFacetdException, FacetdIncompatibleContractException;

/// Wraps a [ShellNodeSpec]'s nested [ShellNavigator] in persistent host chrome.
///
/// [shellKey] identifies the active shell node, [activeLocation] is the concrete
/// location (`path?query`) of the top route inside the shell, and [child] is the
/// nested [ShellNavigator].
typedef MicroShellBuilder = Widget Function(
  BuildContext context,
  NodeKey shellKey,
  String activeLocation,
  Widget child,
);

/// Navigation graph installed on [MicroFederationRegistry.composition].
///
/// When non-null, the router builds deep-link stacks with [stackFor] and
/// ignores `stackBuilder`. [evaluate] reads capability grants at resolution
/// time (and reactively when [grantController] is attached).
abstract interface class MicroComposition {
  List<FacetdGraphDescriptor> get descriptors;

  Map<String, String> get addressBindings;

  Map<String, MicroRouteBuilder> get hostBuilders;

  /// Optional wrappers keyed by [ShellNodeSpec.id] rendered around nested [ShellNavigator]s.
  Map<String, MicroShellBuilder> get shellBuilders;

  /// Configurators invoked when acquiring a mount-edge [MicroScope].
  Map<NodeKey, MicroScopeConfigurator> get mountScopes;

  /// Configurators invoked when acquiring a shell-node [MicroScope].
  Map<NodeKey, MicroScopeConfigurator> get shellScopes;

  /// Optional reactive capability grant controller.
  CapabilityGrantController? get grantController;

  /// Strategy used by the router when capabilities change on an active stack.
  CapabilityRevocationStrategy get revocationStrategy;

  /// Locations bottom-first. The leaf keeps the resolved URI's query.
  List<String> stackFor(Uri location);

  /// Static ACL for [chain]. Missing caps deny the page before load.
  AclDecision evaluate(MatchedChain chain);

  /// Owning MFE id, or `null` when [node] is a host node.
  String? mfeIdOf(NodeKey node);
}

/// Signature for the deferred-library loader of an MFE bundle, typically
/// `checkout_mfe.loadLibrary`.
typedef FacetdLibraryLoader = Future<void> Function();

/// Signature for constructing a generated federation (e.g.
/// `$CheckoutModuleFederation.new`) once its library is loaded.
typedef FacetdModuleBuilder = MicroAppModule Function(MicroScope scope);

/// Builder for deferred loading UI that receives current [FacetdLoadState] and
/// optional [FacetdChunkInstallProgress].
typedef FacetdProgressLoadingBuilder = Widget Function(
  BuildContext context,
  RouteSettings settings,
  FacetdLoadState state,
  FacetdChunkInstallProgress? progress,
);

/// Decides whether navigation into a federated MFE route may proceed.
///
/// Guards are evaluated by [MicroFederationRegistry.buildPage] before
/// the deferred bundle is loaded, so a rejected route never pays the download
/// cost. Return `false` (synchronously or asynchronously) to block navigation;
/// the registry then renders [buildRejected] instead of the MFE route.
abstract class MicroRouteGuard {
  const MicroRouteGuard();

  /// Whether the route described by [settings] may be activated.
  FutureOr<bool> canActivate(RouteSettings settings);

  /// Widget rendered in place of the MFE when [canActivate] returned `false`.
  Widget buildRejected(BuildContext context, RouteSettings settings) {
    final l10n = FacetdLocalizations.of(context);
    return _DefaultMessagePage(
      icon: Icons.lock_outline,
      title: l10n.routeBlockedTitle,
      message: l10n.routeBlockedMessage(kDebugMode ? settings.name : null),
    );
  }
}

/// Convenience [MicroRouteGuard] backed by a predicate.
class CallbackRouteGuard extends MicroRouteGuard {
  final FutureOr<bool> Function(RouteSettings settings) _predicate;
  final Widget Function(BuildContext context, RouteSettings settings)?
  _rejectedBuilder;

  const CallbackRouteGuard(
    FutureOr<bool> Function(RouteSettings settings) predicate, {
    this._rejectedBuilder,
  }) : _predicate = predicate;

  @override
  FutureOr<bool> canActivate(RouteSettings settings) => _predicate(settings);

  @override
  Widget buildRejected(BuildContext context, RouteSettings settings) {
    final builder = _rejectedBuilder;
    if (builder != null) return builder(context, settings);
    return super.buildRejected(context, settings);
  }
}

/// Static description of a federated MFE bundle known to the host shell.
///
/// The registration is pure metadata: the MFE's code is only pulled in when
/// [MicroFederationRegistry.ensureLoaded] runs [loadLibrary].
class FacetdBundleRegistration {
  /// Unique MFE identifier, matching `@MicroFrontend(id)`.
  final String id;

  /// Loads the deferred library that contains the generated federation.
  final FacetdLibraryLoader loadLibrary;

  /// Constructs the generated federation once the library is loaded.
  final FacetdModuleBuilder builder;

  /// Guards consulted before any route of this MFE is mounted.
  final List<MicroRouteGuard> guards;

  /// Intent types whose handlers are registered by this MFE's `registerOnBus`.
  /// Lets [MicroFederationRegistry.dispatch] lazily load the owning MFE.
  final Set<Type> intents;

  /// Contract name → semver constraint known up front (before loading), e.g.
  /// `{'checkout': '^1.0.0'}`. Checked by [MicroFederationRegistry] before
  /// [loadLibrary], so an incompatible MFE is never downloaded or mounted.
  final Map<String, String> requires;

  /// Requirements only readable once the deferred library is loaded, usually
  /// the generated `$<Class>Federation.contractRequirements`. Checked after
  /// [loadLibrary] and before [builder].
  final Map<String, String> Function()? loadedRequires;

  const FacetdBundleRegistration({
    required this.id,
    required this.loadLibrary,
    required this.builder,
    this.guards = const [],
    this.intents = const {},
    this.requires = const {},
    this.loadedRequires,
  });

  /// Whether this MFE declares a handler for intent type [intentType].
  bool handlesIntent(Type intentType) => intents.contains(intentType);
}

/// Host-side registry that lazily loads deferred MFE bundles, initializes each
/// federation on the shared [MicroContractBus] exactly once, evaluates
/// [MicroRouteGuard]s and exposes [buildPage] for [MicroRouterDelegate].
class MicroFederationRegistry {
  /// The bus every loaded federation registers its handlers on.
  final MicroContractBus bus;

  /// Root scope; each loaded MFE receives its own child scope so disposing
  /// one MFE never tears down another.
  final MicroScope rootScope;

  /// Builder for the placeholder shown while a bundle is being loaded.
  final Widget Function(BuildContext context, RouteSettings settings)?
  loadingBuilder;

  /// Optional progress-aware loading builder receiving load state and chunk
  /// install progress.
  final FacetdProgressLoadingBuilder? progressLoadingBuilder;

  /// Builder used when a loaded MFE does not recognize a route it claimed.
  final Widget Function(BuildContext context, RouteSettings settings)?
  notFoundBuilder;

  /// Optional default capability denial builder forwarded from [MicroApp].
  final MicroCapabilityDeniedBuilder? deniedBuilder;

  /// Contract name → version linked into the host (e.g. `checkoutContractVersion`).
  /// Every bundle's `requires` must be satisfied by these before its MFE
  /// is loaded.
  final Map<String, String> providedContracts;

  /// Composed graph, when the host was built with `MicroApp`.
  ///
  /// When non-null, the router builds stacks with [MicroComposition.stackFor]
  /// and ignores `stackBuilder`.
  MicroComposition? composition;

  /// When set, deferred routes and intent resolution load through it.
  /// [ensureLoaded] stays the choke point; retry and prefetch live here.
  FacetdLoader? loader;

  final Map<String, FacetdBundleRegistration> _bundles =
      <String, FacetdBundleRegistration>{};
  final Map<String, MicroAppModule> _modules = <String, MicroAppModule>{};
  final Map<String, MicroScope> _moduleScopes = <String, MicroScope>{};
  final Map<String, List<BusSubscription>> _moduleSubscriptions =
      <String, List<BusSubscription>>{};
  final Map<String, Future<MicroAppModule>> _pendingLoads =
      <String, Future<MicroAppModule>>{};
  final Map<String, int> _registerOnBusCalls = <String, int>{};
  bool _isDisposed = false;

  /// Creates a registry for [bus]. Unless [installLazyHandlerResolver] is
  /// `false`, the registry becomes the bus's [MicroContractBus.lazyHandlerResolver]
  /// so that dispatching an intent owned by a not-yet-loaded MFE (declared via
  /// [FacetdBundleRegistration.intents]) loads that MFE first instead of failing.
  MicroFederationRegistry({
    required this.bus,
    MicroScope? rootScope,
    this.loadingBuilder,
    this.progressLoadingBuilder,
    this.notFoundBuilder,
    this.deniedBuilder,
    this.providedContracts = const {},
    bool installLazyHandlerResolver = true,
  }) : rootScope = rootScope ?? DefaultMicroScope(bus: bus) {
    if (installLazyHandlerResolver) {
      bus.lazyHandlerResolver = resolveIntentOwner;
    }
  }

  /// Loads the MFE whose bundle registration declares [intentType], if any and
  /// not yet loaded. Safe to use directly as a [LazyHandlerResolver].
  Future<void> resolveIntentOwner(Type intentType) async {
    if (_isDisposed) return;
    final owner = bundleForIntent(intentType);
    if (owner != null && !isLoaded(owner.id)) {
      final active = loader;
      if (active != null) {
        await active.load(owner.id);
      } else {
        await ensureLoaded(owner.id);
      }
    }
  }

  /// All registered bundles in registration order.
  Iterable<FacetdBundleRegistration> get bundles => _bundles.values;

  /// Registers [bundle]. Throws a [StateError] for duplicate ids.
  void registerBundle(FacetdBundleRegistration bundle) {
    _ensureNotDisposed();
    if (_bundles.containsKey(bundle.id)) {
      throw StateError(
        'An FacetdBundleRegistration with id "${bundle.id}" already exists.',
      );
    }
    _bundles[bundle.id] = bundle;
  }

  /// Returns the bundle registration for [mfeId], or `null`.
  FacetdBundleRegistration? bundleById(String mfeId) => _bundles[mfeId];

  /// Id of the MFE whose bundle declares a handler for [intentType], or
  /// `null`. Suitable as `MicroTraceInterceptor.ownerOf`.
  String? ownerOfIntent(Type intentType) => bundleForIntent(intentType)?.id;

  /// Returns the first bundle declaring a handler for [intentType].
  FacetdBundleRegistration? bundleForIntent(Type intentType) {
    for (final bundle in _bundles.values) {
      if (bundle.handlesIntent(intentType)) return bundle;
    }
    return null;
  }

  /// Whether the federation for [mfeId] has been loaded and registered.
  bool isLoaded(String mfeId) => _modules.containsKey(mfeId);

  /// Number of times `registerOnBus` has run for [mfeId] (0 or 1).
  int registerOnBusCount(String mfeId) => _registerOnBusCalls[mfeId] ?? 0;

  /// The loaded federation for [mfeId], or `null` if not loaded yet.
  MicroAppModule? moduleFor(String mfeId) => _modules[mfeId];

  void _validateContracts(String mfeId, Map<String, String> requires) {
    for (final entry in requires.entries) {
      final contract = entry.key;
      final constraint = VersionConstraint.parse(entry.value);
      final provided = providedContracts[contract];
      if (provided == null || !constraint.allows(Version.parse(provided))) {
        throw FacetdIncompatibleContractException(
          mfeId,
          contract,
          entry.value,
          provided,
        );
      }
    }
  }

  /// Loads the deferred library for [mfeId] (if needed), constructs the
  /// federation inside a child scope and calls `registerOnBus` exactly once.
  /// Concurrent callers share the same in-flight future.
  Future<MicroAppModule> ensureLoaded(String mfeId) {
    _ensureNotDisposed();
    final loaded = _modules[mfeId];
    if (loaded != null) return Future<MicroAppModule>.value(loaded);

    final pending = _pendingLoads[mfeId];
    if (pending != null) return pending;

    final bundle = _bundles[mfeId];
    if (bundle == null) {
      return Future<MicroAppModule>.error(UnknownFacetdException(mfeId));
    }

    try {
      _validateContracts(bundle.id, bundle.requires);
    } on FacetdIncompatibleContractException catch (e) {
      return Future<MicroAppModule>.error(e);
    }

    final future = _load(bundle);
    _pendingLoads[mfeId] = future;
    return future.whenComplete(() => _pendingLoads.remove(mfeId));
  }

  Future<MicroAppModule> _load(FacetdBundleRegistration bundle) async {
    await bundle.loadLibrary();
    _ensureNotDisposed();
    final loadedRequires = bundle.loadedRequires;
    if (loadedRequires != null) {
      _validateContracts(bundle.id, loadedRequires());
    }
    final scope = rootScope.createChildScope();
    final module = bundle.builder(scope);
    final subscriptions = bus.trackRegistrations(() {
      module.registerOnBus(bus);
    });
    _moduleSubscriptions[bundle.id] = subscriptions;
    _registerOnBusCalls[bundle.id] = (_registerOnBusCalls[bundle.id] ?? 0) + 1;
    _moduleScopes[bundle.id] = scope;
    _modules[bundle.id] = module;
    return module;
  }

  /// Invalidates and re-binds the loaded module [mfeId] during Flutter Hot
  /// Reload.
  ///
  /// Cancels any tracked [BusSubscription]s registered by the previous module
  /// instance, reconstructs the module against its existing [MicroScope], and
  /// re-runs `registerOnBus` cleanly without throwing [StateError] on duplicate
  /// intent handler registration. No-op if [mfeId] has not been loaded yet or
  /// the registry is disposed.
  void reassembleModule(String mfeId) {
    if (_isDisposed) return;
    final bundle = _bundles[mfeId];
    final scope = _moduleScopes[mfeId];
    if (bundle == null || scope == null || !_modules.containsKey(mfeId)) {
      return;
    }
    _cancelModuleSubscriptions(mfeId);
    final module = bundle.builder(scope);
    final subscriptions = bus.trackRegistrations(() {
      module.registerOnBus(bus);
    });
    _moduleSubscriptions[mfeId] = subscriptions;
    _registerOnBusCalls[mfeId] = (_registerOnBusCalls[mfeId] ?? 0) + 1;
    _modules[mfeId] = module;
  }

  /// Reassembles every currently loaded module (cancelling and re-binding
  /// tracked [BusSubscription]s and rebuilding module route builders).
  void reassemble() {
    if (_isDisposed) return;
    for (final mfeId in _modules.keys.toList()) {
      reassembleModule(mfeId);
    }
  }

  void _cancelModuleSubscriptions(String mfeId) {
    final existing = _moduleSubscriptions.remove(mfeId);
    if (existing == null) return;
    for (final subscription in existing) {
      subscription.cancel();
    }
  }

  /// Eagerly loads every registered MFE.
  Future<void> ensureAllLoaded() async {
    for (final id in _bundles.keys.toList()) {
      await ensureLoaded(id);
    }
  }

  /// Dispatches [intent] over the bus, first lazily loading the MFE whose
  /// bundle declares a handler for [I] (if any and not yet loaded). Works
  /// even when the registry was created with `installLazyHandlerResolver: false`.
  Future<MicroResolution<R>> dispatch<
    I extends MicroIntent,
    R extends MicroResult
  >(I intent, {Duration? timeout}) async {
    if (!bus.hasHandler<I>()) {
      await resolveIntentOwner(I);
    }
    return bus.dispatch<I, R>(intent, timeout: timeout);
  }

  /// Returns `true` when [owner]'s contract requirements are satisfied and all
  /// of its guards synchronously allow [settings].
  bool canEagerlyLoad(FacetdBundleRegistration owner, RouteSettings settings) {
    try {
      _validateContracts(owner.id, owner.requires);
    } on FacetdIncompatibleContractException {
      return false;
    }
    return _evaluateGuardsSync(owner, settings) is _GuardAllowed;
  }

  /// Page-API route builder used by `MicroRouterDelegate`: returns `null` when
  /// [settings.name] or [owner] is `null`, otherwise a [Page] that renders the
  /// incompatibility page, a synchronous guard rejection, the already-loaded
  /// MFE route, or a deferred route that awaits guards and the bundle (showing
  /// [loadingBuilder] meanwhile).
  ///
  /// When [nodeId] is provided and the loaded module exposes a matching entry
  /// in [MicroAppModule.builders], that builder is invoked directly with
  /// [params] inside a [MicroPage] using [transition] (defaulting to
  /// [MicroTransition.native]). Otherwise it falls back to
  /// [MicroAppModule.buildPage] so existing modules and test stubs keep working.
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
    FacetdBundleRegistration? owner,
    String? nodeId,
    Map<String, Object?>? params,
    MicroTransition? transition,
    Widget Function(Widget child)? wrapChild,
  }) {
    final name = settings.name;
    if (name == null || owner == null) return null;

    final effectiveTransition = transition ?? MicroTransition.native;
    Widget maybeWrap(Widget child) =>
        wrapChild != null ? wrapChild(child) : child;

    MicroPage<Object?> microPage(Widget child) => MicroPage<Object?>(
      key: key,
      name: name,
      arguments: settings.arguments,
      restorationId: restorationId,
      transition: effectiveTransition,
      child: maybeWrap(child),
    );

    MaterialPage<Object?> page(WidgetBuilder builder) => MaterialPage<Object?>(
      key: key,
      name: name,
      arguments: settings.arguments,
      restorationId: restorationId,
      child: Builder(builder: builder),
    );

    try {
      _validateContracts(owner.id, owner.requires);
    } on FacetdIncompatibleContractException catch (e) {
      return page((context) => _IncompatibleFacetdPage(error: e));
    }

    final syncDecision = _evaluateGuardsSync(owner, settings);
    if (syncDecision is _GuardRejected) {
      return page(
        (context) => syncDecision.guard.buildRejected(context, settings),
      );
    }

    final module = _modules[owner.id];
    if (syncDecision is _GuardAllowed && module != null) {
      if (nodeId != null) {
        final routeBuilder = module.builders[nodeId];
        if (routeBuilder != null) {
          return microPage(
            _CachedRouteBuilderWidget(
              builder: routeBuilder,
              params: params ?? const <String, Object?>{},
              registry: this,
              mfeId: owner.id,
              nodeId: nodeId,
            ),
          );
        }
      }
      final fallback = module.buildPage(
        settings,
        key: key,
        restorationId: restorationId,
      );
      if (fallback == null) {
        return page((context) => buildNotFound(context, settings));
      }
      if (wrapChild != null) {
        if (fallback is MicroPage<Object?>) {
          return MicroPage<Object?>(
            key: fallback.key,
            name: fallback.name,
            arguments: fallback.arguments,
            restorationId: fallback.restorationId,
            transition: fallback.transition,
            child: wrapChild(fallback.child),
          );
        }
        if (fallback is MaterialPage<Object?>) {
          return MaterialPage<Object?>(
            key: fallback.key,
            name: fallback.name,
            arguments: fallback.arguments,
            restorationId: fallback.restorationId,
            maintainState: fallback.maintainState,
            fullscreenDialog: fallback.fullscreenDialog,
            allowSnapshotting: fallback.allowSnapshotting,
            child: wrapChild(fallback.child),
          );
        }
      }
      return fallback;
    }

    return microPage(
      _DeferredFacetdRoute(
        registry: this,
        bundle: owner,
        settings: settings,
        nodeId: nodeId,
        params: params,
      ),
    );
  }

  /// Disposes every loaded MFE scope (LIFO) and then the root scope.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    loader?.dispose();
    loader = null;
    if (bus.lazyHandlerResolver == resolveIntentOwner) {
      bus.lazyHandlerResolver = null;
    }
    for (final mfeId in _moduleSubscriptions.keys.toList()) {
      _cancelModuleSubscriptions(mfeId);
    }
    final scopes = _moduleScopes.values.toList().reversed;
    for (final scope in scopes) {
      await scope.dispose();
    }
    _moduleScopes.clear();
    _modules.clear();
    await rootScope.dispose();
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError('Cannot use a disposed MicroFederationRegistry.');
    }
  }

  _GuardDecision _evaluateGuardsSync(
    FacetdBundleRegistration bundle,
    RouteSettings settings,
  ) {
    for (final guard in bundle.guards) {
      final result = guard.canActivate(settings);
      if (result is! bool) return const _GuardPending();
      if (!result) return _GuardRejected(guard);
    }
    return const _GuardAllowed();
  }

  Future<MicroRouteGuard?> _firstRejectingGuard(
    FacetdBundleRegistration bundle,
    RouteSettings settings,
  ) async {
    for (final guard in bundle.guards) {
      final allowed = await Future<bool>.value(guard.canActivate(settings));
      if (!allowed) return guard;
    }
    return null;
  }

  Widget _buildLoading(
    BuildContext context,
    RouteSettings settings, {
    FacetdLoadState state = const FacetdLoading(1),
    FacetdChunkInstallProgress? progress,
  }) {
    final progressBuilder = progressLoadingBuilder;
    if (progressBuilder != null) {
      return progressBuilder(context, settings, state, progress);
    }
    final builder = loadingBuilder;
    if (builder != null) return builder(context, settings);
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  /// Renders [notFoundBuilder] (or a default page) for [settings].
  Widget buildNotFound(BuildContext context, RouteSettings settings) {
    final builder = notFoundBuilder;
    if (builder != null) return builder(context, settings);
    final l10n = FacetdLocalizations.of(context);
    return _DefaultMessagePage(
      icon: Icons.explore_off_outlined,
      title: l10n.routeNotFoundTitle,
      message: l10n.routeNotFoundMessage(kDebugMode ? settings.name : null),
    );
  }
}

sealed class _GuardDecision {
  const _GuardDecision();
}

final class _GuardAllowed extends _GuardDecision {
  const _GuardAllowed();
}

final class _GuardPending extends _GuardDecision {
  const _GuardPending();
}

final class _GuardRejected extends _GuardDecision {
  final MicroRouteGuard guard;
  const _GuardRejected(this.guard);
}

/// Caches the widget produced by a [MicroRouteBuilder] so rebuilds do not
/// re-invoke the builder or allocate duplicate child [MicroScope]s.
///
/// Invalidates the cached widget and reassembles the owning module on Flutter
/// Hot Reload (`reassemble()`), preserving INV-05 [MicroBoundary] isolation.
class _CachedRouteBuilderWidget extends StatefulWidget {
  final MicroRouteBuilder builder;
  final Map<String, Object?> params;
  final MicroFederationRegistry? registry;
  final String? mfeId;
  final String? nodeId;

  const _CachedRouteBuilderWidget({
    required this.builder,
    required this.params,
    this.registry,
    this.mfeId,
    this.nodeId,
  });

  @override
  State<_CachedRouteBuilderWidget> createState() =>
      _CachedRouteBuilderWidgetState();
}

class _CachedRouteBuilderWidgetState extends State<_CachedRouteBuilderWidget> {
  Widget? _cached;

  @override
  void didUpdateWidget(_CachedRouteBuilderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.builder, widget.builder) ||
        !identical(oldWidget.params, widget.params) ||
        !identical(oldWidget.registry, widget.registry) ||
        oldWidget.mfeId != widget.mfeId ||
        oldWidget.nodeId != widget.nodeId) {
      _cached = null;
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    _cached = null;
    final registry = widget.registry;
    final mfeId = widget.mfeId;
    if (registry != null && mfeId != null) {
      registry.reassembleModule(mfeId);
    }
  }

  MicroRouteBuilder _resolveBuilder() {
    final registry = widget.registry;
    final mfeId = widget.mfeId;
    final nodeId = widget.nodeId;
    if (registry != null && mfeId != null && nodeId != null) {
      final refreshed = registry.moduleFor(mfeId)?.builders[nodeId];
      if (refreshed != null) return refreshed;
    }
    return widget.builder;
  }

  @override
  Widget build(BuildContext context) =>
      _cached ??= _resolveBuilder()(context, widget.params);
}

/// Awaits guards and the deferred bundle, then mounts the MFE route widget.
class _DeferredFacetdRoute extends StatefulWidget {
  final MicroFederationRegistry registry;
  final FacetdBundleRegistration bundle;
  final RouteSettings settings;
  final String? nodeId;
  final Map<String, Object?>? params;

  const _DeferredFacetdRoute({
    required this.registry,
    required this.bundle,
    required this.settings,
    this.nodeId,
    this.params,
  });

  @override
  State<_DeferredFacetdRoute> createState() => _DeferredFacetdRouteState();
}

class _DeferredFacetdRouteState extends State<_DeferredFacetdRoute> {
  late Future<_DeferredOutcome> _outcome;
  Widget? _cachedChild;
  late final FocusScopeNode _focusScopeNode = FocusScopeNode(
    debugLabel: 'facetd_route_${widget.bundle.id}',
  );
  bool _focusTransferred = false;
  Timer? _graceTimer;
  bool _showLoading = true;
  StreamSubscription<FacetdChunkInstallProgress>? _progressSub;
  FacetdChunkInstallProgress? _lastProgress;

  @override
  void initState() {
    super.initState();
    _armGraceDelay();
    _subscribeProgress();
    _outcome = _resolve();
  }

  void _armGraceDelay() {
    _graceTimer?.cancel();
    _graceTimer = null;
    final delay = widget.registry.loader?.graceDelay ?? Duration.zero;
    if (delay > Duration.zero) {
      _showLoading = false;
      _graceTimer = Timer(delay, () {
        if (!mounted) return;
        setState(() {
          _showLoading = true;
        });
      });
    } else {
      _showLoading = true;
    }
  }

  void _subscribeProgress() {
    _progressSub?.cancel();
    _progressSub = null;
    final stream = widget.registry.loader?.progressOf(widget.bundle.id);
    if (stream != null) {
      _progressSub = stream.listen((progress) {
        if (!mounted) return;
        setState(() {
          _lastProgress = progress;
        });
      });
    }
  }

  @override
  void dispose() {
    _graceTimer?.cancel();
    _progressSub?.cancel();
    _focusScopeNode.dispose();
    super.dispose();
  }

  @override
  void reassemble() {
    super.reassemble();
    _cachedChild = null;
    _focusTransferred = false;
    widget.registry.reassembleModule(widget.bundle.id);
    _outcome = _resolve();
  }

  Widget? _extractPageWidget(Page<Object?>? page) => switch (page) {
    MicroPage<Object?>(:final child) => child,
    MaterialPage<Object?>(:final child) => child,
    _ => null,
  };

  Future<_DeferredOutcome> _resolve({bool forceRetry = false}) async {
    final rejectingGuard = await widget.registry._firstRejectingGuard(
      widget.bundle,
      widget.settings,
    );
    if (rejectingGuard != null) return _DeferredRejected(rejectingGuard);
    final active = widget.registry.loader;
    final MicroAppModule module;
    if (active != null) {
      final currentState = active.stateOf(widget.bundle.id).value;
      if (!forceRetry &&
          currentState is FacetdLoadFailed &&
          !active.autoRetryPending(widget.bundle.id)) {
        throw currentState.error;
      }
      if (forceRetry) {
        await active.retryNow(widget.bundle.id);
      } else {
        await active.load(widget.bundle.id);
      }
      final state = active.stateOf(widget.bundle.id).value;
      if (state is! FacetdLoaded) {
        throw StateError('"${widget.bundle.id}" did not load.');
      }
      module = state.module;
    } else {
      module = await widget.registry.ensureLoaded(widget.bundle.id);
    }
    final nodeId = widget.nodeId;
    if (nodeId != null) {
      final routeBuilder = module.builders[nodeId];
      if (routeBuilder != null) {
        return _DeferredReadyBuilder(
          routeBuilder,
          widget.params ?? const <String, Object?>{},
        );
      }
    }
    final resolvedPage = module.buildPage(widget.settings);
    return _DeferredReady(_extractPageWidget(resolvedPage));
  }

  void _retry() {
    _cachedChild = null;
    _focusTransferred = false;
    _armGraceDelay();
    final next = _resolve(forceRetry: true);
    setState(() {
      _outcome = next;
    });
  }

  Widget _wrapLoadedRoute(BuildContext context, Widget child) {
    if (!_focusTransferred) {
      _focusTransferred = true;
      _graceTimer?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _focusScopeNode.canRequestFocus) {
          _focusScopeNode.requestFocus();
        }
      });
    }
    final l10n = FacetdLocalizations.of(context);
    return FocusScope(
      node: _focusScopeNode,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: 1,
            height: 1,
            child: IgnorePointer(
              child: Semantics(
                liveRegion: true,
                label: l10n.routeLoadedAnnouncement,
                child: const SizedBox.shrink(),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DeferredOutcome>(
      future: _outcome,
      builder: (context, snapshot) {
        final error = snapshot.error;
        if (error is FacetdIncompatibleContractException) {
          return _IncompatibleFacetdPage(error: error);
        }
        if (snapshot.hasError) {
          final active = widget.registry.loader;
          if (error != null) {
            return FacetdRetryPage(
              mfeId: widget.bundle.id,
              error: error,
              exhausted: true,
              clock: active?.clock ?? const SystemFacetdClock(),
              onRetry: (active == null || active.isRetryable(error))
                  ? _retry
                  : null,
            );
          }
          final l10n = FacetdLocalizations.of(context);
          return _DefaultMessagePage(
            icon: Icons.error_outline,
            title: l10n.loadFailedTitle(),
            message: l10n.loadFailedBody,
          );
        }
        final outcome = snapshot.data;
        if (outcome == null) return _pending(context);
        return switch (outcome) {
          _DeferredRejected(:final guard) => guard.buildRejected(
            context,
            widget.settings,
          ),
          _DeferredReadyBuilder(:final builder, :final params) =>
            _wrapLoadedRoute(
              context,
              _cachedChild ??= builder(context, params),
            ),
          _DeferredReady(:final childWidget) => _wrapLoadedRoute(
            context,
            childWidget ??
                widget.registry.buildNotFound(context, widget.settings),
          ),
        };
      },
    );
  }

  Widget _pending(BuildContext context) {
    final active = widget.registry.loader;
    if (active == null) {
      if (!_showLoading) return const SizedBox.shrink();
      return widget.registry._buildLoading(
        context,
        widget.settings,
        progress: _lastProgress,
      );
    }
    return ValueListenableBuilder<FacetdLoadState>(
      valueListenable: active.stateOf(widget.bundle.id),
      builder: (context, state, _) {
        return switch (state) {
          FacetdLoadFailed(:final error, :final nextRetryAt) => FacetdRetryPage(
            mfeId: widget.bundle.id,
            error: error,
            nextRetryAt: nextRetryAt,
            exhausted: !active.autoRetryPending(widget.bundle.id),
            clock: active.clock,
            onRetry: active.isRetryable(error) ? _retry : null,
          ),
          FacetdIdle() || FacetdLoading() || FacetdLoaded() =>
            _showLoading
                ? widget.registry._buildLoading(
                    context,
                    widget.settings,
                    state: state,
                    progress: _lastProgress,
                  )
                : const SizedBox.shrink(),
        };
      },
    );
  }
}

sealed class _DeferredOutcome {
  const _DeferredOutcome();
}

final class _DeferredReady extends _DeferredOutcome {
  final Widget? childWidget;
  const _DeferredReady(this.childWidget);
}

final class _DeferredReadyBuilder extends _DeferredOutcome {
  final MicroRouteBuilder builder;
  final Map<String, Object?> params;
  const _DeferredReadyBuilder(this.builder, this.params);
}

final class _DeferredRejected extends _DeferredOutcome {
  final MicroRouteGuard guard;
  const _DeferredRejected(this.guard);
}

class _IncompatibleFacetdPage extends StatelessWidget {
  final FacetdIncompatibleContractException error;

  const _IncompatibleFacetdPage({required this.error});

  @override
  Widget build(BuildContext context) {
    final l10n = FacetdLocalizations.of(context);
    return _DefaultMessagePage(
      icon: Icons.warning_amber_rounded,
      title: l10n.incompatibleVersionTitle,
      message: kDebugMode ? error.toString() : l10n.incompatibleVersionBody,
    );
  }
}

class _DefaultMessagePage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _DefaultMessagePage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = FacetdLocalizations.of(context);
    final canPop = Navigator.maybeOf(context)?.canPop() ?? false;
    return Semantics(
      liveRegion: true,
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 48, color: colors.error),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (canPop) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.of(context).maybePop(),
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
