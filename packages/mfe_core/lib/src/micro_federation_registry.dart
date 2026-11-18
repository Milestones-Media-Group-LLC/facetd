import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:pub_semver/pub_semver.dart';

import 'micro_contract_bus.dart';
import 'micro_scope.dart';
import 'mfe_loader.dart';

/// Navigation graph installed on [MicroFederationRegistry.composition].
///
/// When non-null, the router builds deep-link stacks with [stackFor] and
/// ignores `stackBuilder`. [evaluate] reads capability grants at resolution
/// time only.
abstract interface class MicroComposition {
  List<MfeGraphDescriptor> get descriptors;

  Map<String, String> get addressBindings;

  Map<String, MicroRouteBuilder> get hostBuilders;

  /// Locations bottom-first. The leaf keeps the resolved URI's query.
  List<String> stackFor(Uri location);

  /// Static ACL for [chain]. Missing caps deny the page before load.
  AclDecision evaluate(MatchedChain chain);

  /// Owning MFE id, or `null` when [node] is a host node.
  String? mfeIdOf(NodeKey node);
}

/// Signature for the deferred-library loader of an MFE bundle, typically
/// `checkout_mfe.loadLibrary`.
typedef MfeLibraryLoader = Future<void> Function();

/// Signature for constructing a generated federation (e.g.
/// `$CheckoutModuleFederation.new`) once its library is loaded.
typedef MfeModuleBuilder = MicroAppModule Function(MicroScope scope);

/// Decides whether navigation into a federated MFE route may proceed.
///
/// Guards are evaluated by [MicroFederationRegistry.onGenerateRoute] before
/// the deferred bundle is loaded, so a rejected route never pays the download
/// cost. Return `false` (synchronously or asynchronously) to block navigation;
/// the registry then renders [buildRejected] instead of the MFE route.
abstract class MicroRouteGuard {
  const MicroRouteGuard();

  /// Whether the route described by [settings] may be activated.
  FutureOr<bool> canActivate(RouteSettings settings);

  /// Widget rendered in place of the MFE when [canActivate] returned `false`.
  Widget buildRejected(BuildContext context, RouteSettings settings) {
    return _DefaultMessagePage(
      icon: Icons.lock_outline,
      title: 'Route blocked',
      message:
          'Navigation to "${settings.name}" was rejected by a route guard.',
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
    Widget Function(BuildContext context, RouteSettings settings)?
    rejectedBuilder,
  }) : _predicate = predicate,
       _rejectedBuilder = rejectedBuilder;

  @override
  FutureOr<bool> canActivate(RouteSettings settings) => _predicate(settings);

  @override
  Widget buildRejected(BuildContext context, RouteSettings settings) {
    final builder = _rejectedBuilder;
    if (builder != null) return builder(context, settings);
    return super.buildRejected(context, settings);
  }
}

/// Static description of a federated MFE known to the host shell.
///
/// The manifest is pure metadata: the MFE's code is only pulled in when
/// [MicroFederationRegistry.ensureLoaded] runs [loadLibrary].
/// @deprecated Use generated graph descriptors and host composition (M17+).
/// Removed in M18.7. Call sites should move to [MicroComposition].
@Deprecated('Use generated graph descriptors and host composition.')
class MfeManifest {
  /// Unique MFE identifier, matching `@MicroFrontend(id)`.
  final String id;

  /// Route prefixes owned by this MFE (`/checkout` matches `/checkout` and
  /// `/checkout/...`). A prefix of `/` matches every route.
  final List<String> routePrefixes;

  /// Loads the deferred library that contains the generated federation.
  final MfeLibraryLoader loadLibrary;

  /// Constructs the generated federation once the library is loaded.
  final MfeModuleBuilder builder;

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

  const MfeManifest({
    required this.id,
    required this.routePrefixes,
    required this.loadLibrary,
    required this.builder,
    this.guards = const [],
    this.intents = const {},
    this.requires = const {},
    this.loadedRequires,
  });

  /// Whether [routeName] (path only, query ignored) belongs to this MFE.
  bool matchesRoute(String routeName) {
    final path = Uri.parse(routeName).path;
    for (final prefix in routePrefixes) {
      if (prefix == '/' || path == prefix) return true;
      final normalized = prefix.endsWith('/') ? prefix : '$prefix/';
      if (path.startsWith(normalized)) return true;
    }
    return false;
  }

  /// Whether this MFE declares a handler for intent type [intentType].
  bool handlesIntent(Type intentType) => intents.contains(intentType);
}

/// Thrown by [MicroFederationRegistry] when an unknown MFE id is requested.
class UnknownMfeException implements Exception {
  final String mfeId;
  const UnknownMfeException(this.mfeId);

  @override
  String toString() =>
      'UnknownMfeException: no MfeManifest registered for "$mfeId".';
}

/// Thrown when an MFE's contract requirements are not satisfied by the
/// registry's [MicroFederationRegistry.providedContracts].
class MfeIncompatibleContractException implements Exception {
  final String mfeId;

  /// Contract name, e.g. `checkout`.
  final String contract;

  /// The unsatisfied semver constraint, e.g. `^2.0.0`.
  final String requiredVersion;

  /// The version the host provides, or `null` when it provides none.
  final String? providedVersion;

  const MfeIncompatibleContractException(
    this.mfeId,
    this.contract,
    this.requiredVersion,
    this.providedVersion,
  );

  @override
  String toString() =>
      'MfeIncompatibleContractException: "$mfeId" requires "$contract" $requiredVersion, but ${providedVersion ?? "none"} is provided.';
}

/// Host-side registry that lazily loads deferred MFE bundles, initializes each
/// federation on the shared [MicroContractBus] exactly once, evaluates
/// [MicroRouteGuard]s and exposes a single [onGenerateRoute] for the host
/// `MaterialApp`.
class MicroFederationRegistry {
  /// The bus every loaded federation registers its handlers on.
  final MicroContractBus bus;

  /// Root scope; each loaded MFE receives its own child scope so disposing
  /// one MFE never tears down another.
  final MicroScope rootScope;

  /// Builder for the placeholder shown while a bundle is being loaded.
  final Widget Function(BuildContext context, RouteSettings settings)?
  loadingBuilder;

  /// Builder used when a loaded MFE does not recognize a route it claimed.
  final Widget Function(BuildContext context, RouteSettings settings)?
  notFoundBuilder;

  /// Contract name → version linked into the host (e.g. `checkoutContractVersion`).
  /// Every manifest's `requires` must be satisfied by these before its MFE
  /// is loaded.
  final Map<String, String> providedContracts;

  /// Composed graph, when the host was built with `MicroApp`.
  ///
  /// Null keeps the manifest prefix adapter (`matchManifests`) so existing
  /// registry tests stay on that path. The router ignores `stackBuilder`
  /// while this is set.
  MicroComposition? composition;

  /// When set, deferred routes and intent resolution load through it.
  /// [ensureLoaded] stays the choke point; retry and prefetch live here.
  MfeLoader? loader;

  final Map<String, MfeManifest> _manifests = <String, MfeManifest>{};
  final Map<String, MicroAppModule> _modules = <String, MicroAppModule>{};
  final Map<String, MicroScope> _moduleScopes = <String, MicroScope>{};
  final Map<String, Future<MicroAppModule>> _pendingLoads =
      <String, Future<MicroAppModule>>{};
  final Map<String, int> _registerOnBusCalls = <String, int>{};
  bool _isDisposed = false;

  /// Creates a registry for [bus]. Unless [installLazyHandlerResolver] is
  /// `false`, the registry becomes the bus's [MicroContractBus.lazyHandlerResolver]
  /// so that dispatching an intent owned by a not-yet-loaded MFE (declared via
  /// [MfeManifest.intents]) loads that MFE first instead of failing.
  MicroFederationRegistry({
    required this.bus,
    MicroScope? rootScope,
    this.loadingBuilder,
    this.notFoundBuilder,
    this.providedContracts = const {},
    bool installLazyHandlerResolver = true,
  }) : rootScope = rootScope ?? DefaultMicroScope(bus: bus) {
    if (installLazyHandlerResolver) {
      bus.lazyHandlerResolver = resolveIntentOwner;
    }
  }

  /// Loads the MFE whose manifest declares [intentType], if any and not yet
  /// loaded. Safe to use directly as a [LazyHandlerResolver].
  Future<void> resolveIntentOwner(Type intentType) async {
    if (_isDisposed) return;
    final owner = manifestForIntent(intentType);
    if (owner != null && !isLoaded(owner.id)) {
      final active = loader;
      if (active != null) {
        await active.load(owner.id);
      } else {
        await ensureLoaded(owner.id);
      }
    }
  }

  /// All registered manifests in registration order.
  Iterable<MfeManifest> get manifests => _manifests.values;

  /// Registers [manifest]. Throws a [StateError] for duplicate ids.
  void registerManifest(MfeManifest manifest) {
    _ensureNotDisposed();
    if (_manifests.containsKey(manifest.id)) {
      throw StateError(
        'An MfeManifest with id "${manifest.id}" already exists.',
      );
    }
    _manifests[manifest.id] = manifest;
  }

  /// Returns the manifest for [mfeId], or `null`.
  MfeManifest? manifestById(String mfeId) => _manifests[mfeId];

  /// Returns the first manifest whose route prefixes match [routeName].
  MfeManifest? manifestForRoute(String routeName) {
    for (final manifest in _manifests.values) {
      if (manifest.matchesRoute(routeName)) return manifest;
    }
    return null;
  }

  /// Id of the MFE whose manifest declares a handler for [intentType], or
  /// `null`. Suitable as `MicroTraceInterceptor.ownerOf`.
  String? ownerOfIntent(Type intentType) => manifestForIntent(intentType)?.id;

  /// Returns the first manifest declaring a handler for [intentType].
  MfeManifest? manifestForIntent(Type intentType) {
    for (final manifest in _manifests.values) {
      if (manifest.handlesIntent(intentType)) return manifest;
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
        throw MfeIncompatibleContractException(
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

    final manifest = _manifests[mfeId];
    if (manifest == null) {
      return Future<MicroAppModule>.error(UnknownMfeException(mfeId));
    }

    try {
      _validateContracts(manifest.id, manifest.requires);
    } on MfeIncompatibleContractException catch (e) {
      return Future<MicroAppModule>.error(e);
    }

    final future = _load(manifest);
    _pendingLoads[mfeId] = future;
    return future.whenComplete(() => _pendingLoads.remove(mfeId));
  }

  Future<MicroAppModule> _load(MfeManifest manifest) async {
    await manifest.loadLibrary();
    _ensureNotDisposed();
    final loadedRequires = manifest.loadedRequires;
    if (loadedRequires != null) {
      _validateContracts(manifest.id, loadedRequires());
    }
    final scope = rootScope.createChildScope();
    final module = manifest.builder(scope);
    module.registerOnBus(bus);
    _registerOnBusCalls[manifest.id] =
        (_registerOnBusCalls[manifest.id] ?? 0) + 1;
    _moduleScopes[manifest.id] = scope;
    _modules[manifest.id] = module;
    return module;
  }

  /// Eagerly loads every registered MFE.
  Future<void> ensureAllLoaded() async {
    for (final id in _manifests.keys.toList()) {
      await ensureLoaded(id);
    }
  }

  /// Dispatches [intent] over the bus, first lazily loading the MFE whose
  /// manifest declares a handler for [I] (if any and not yet loaded). Works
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

  /// Unified route generator for the host `MaterialApp.onGenerateRoute`.
  ///
  /// * Returns `null` when no manifest claims the route.
  /// * When every guard answers synchronously `true` and the MFE is already
  ///   loaded, delegates straight to the federation's transition-aware
  ///   `onGenerateRoute` (falling back to `handleRoute`).
  /// * Otherwise returns a route that awaits guards and the deferred bundle,
  ///   showing [loadingBuilder] meanwhile, then mounts the MFE route (or the
  ///   guard's rejection widget).
  Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name;
    if (name == null) return null;
    final manifest = manifestForRoute(name);
    if (manifest == null) return null;

    try {
      _validateContracts(manifest.id, manifest.requires);
    } on MfeIncompatibleContractException catch (e) {
      return MaterialPageRoute<dynamic>(
        settings: settings,
        builder: (context) => _IncompatibleMfePage(error: e),
      );
    }

    final syncDecision = _evaluateGuardsSync(manifest, settings);
    if (syncDecision is _GuardRejected) {
      final guard = syncDecision.guard;
      return MaterialPageRoute<dynamic>(
        settings: settings,
        builder: (context) => guard.buildRejected(context, settings),
      );
    }

    if (syncDecision is _GuardAllowed) {
      final module = _modules[manifest.id];
      if (module != null) {
        // ignore: deprecated_member_use_from_same_package
        final route = module.onGenerateRoute(settings);
        if (route != null) return route;
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (context) =>
              // ignore: deprecated_member_use_from_same_package
              module.handleRoute(name, context) ??
              buildNotFound(context, settings),
        );
      }
    }

    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (context) => _DeferredMfeRoute(
        registry: this,
        manifest: manifest,
        settings: settings,
      ),
    );
  }

  /// Page-API counterpart of [onGenerateRoute] used by `MicroRouterDelegate`:
  /// returns `null` when no manifest claims [settings], otherwise a [Page]
  /// that renders the incompatibility page, a synchronous guard rejection,
  /// the already-loaded MFE route, or a deferred route that awaits guards and
  /// the bundle (showing [loadingBuilder] meanwhile).
  ///
  /// [owner], when passed, is the manifest the graph adapter already resolved.
  /// Guards still run here; they are not encoded on the spec.
  ///
  /// Loaded MFEs supply their generated, transition-aware `buildPage`; a
  /// deferred page uses the default material transition for its first load.
  /// The page type for a given [key] must stay stable while the page is on
  /// the stack, so callers should build each page once and reuse it.
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
    MfeManifest? owner,
  }) {
    final name = settings.name;
    if (name == null) return null;
    final manifest = owner ?? manifestForRoute(name);
    if (manifest == null) return null;

    MaterialPage<Object?> page(WidgetBuilder builder) => MaterialPage<Object?>(
      key: key,
      name: name,
      arguments: settings.arguments,
      restorationId: restorationId,
      child: Builder(builder: builder),
    );

    try {
      _validateContracts(manifest.id, manifest.requires);
    } on MfeIncompatibleContractException catch (e) {
      return page((context) => _IncompatibleMfePage(error: e));
    }

    final syncDecision = _evaluateGuardsSync(manifest, settings);
    if (syncDecision is _GuardRejected) {
      return page(
        (context) => syncDecision.guard.buildRejected(context, settings),
      );
    }

    final module = _modules[manifest.id];
    if (syncDecision is _GuardAllowed && module != null) {
      final modulePage = module.buildPage(
        settings,
        key: key,
        restorationId: restorationId,
      );
      if (modulePage != null) return modulePage;
      return page(
        (context) =>
            // ignore: deprecated_member_use_from_same_package
            module.handleRoute(name, context) ??
            buildNotFound(context, settings),
      );
    }

    return page(
      (context) => _DeferredMfeRoute(
        registry: this,
        manifest: manifest,
        settings: settings,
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
    MfeManifest manifest,
    RouteSettings settings,
  ) {
    for (final guard in manifest.guards) {
      final result = guard.canActivate(settings);
      if (result is! bool) return const _GuardPending();
      if (!result) return _GuardRejected(guard);
    }
    return const _GuardAllowed();
  }

  Future<MicroRouteGuard?> _firstRejectingGuard(
    MfeManifest manifest,
    RouteSettings settings,
  ) async {
    for (final guard in manifest.guards) {
      final allowed = await Future<bool>.value(guard.canActivate(settings));
      if (!allowed) return guard;
    }
    return null;
  }

  Widget _buildLoading(BuildContext context, RouteSettings settings) {
    final builder = loadingBuilder;
    if (builder != null) return builder(context, settings);
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  /// Renders [notFoundBuilder] (or a default page) for [settings].
  Widget buildNotFound(BuildContext context, RouteSettings settings) {
    final builder = notFoundBuilder;
    if (builder != null) return builder(context, settings);
    return _DefaultMessagePage(
      icon: Icons.explore_off_outlined,
      title: 'Route not found',
      message: 'No MicroFrontend route matches "${settings.name}".',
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

/// Awaits guards and the deferred bundle, then mounts the MFE route widget.
class _DeferredMfeRoute extends StatefulWidget {
  final MicroFederationRegistry registry;
  final MfeManifest manifest;
  final RouteSettings settings;

  const _DeferredMfeRoute({
    required this.registry,
    required this.manifest,
    required this.settings,
  });

  @override
  State<_DeferredMfeRoute> createState() => _DeferredMfeRouteState();
}

class _DeferredMfeRouteState extends State<_DeferredMfeRoute> {
  late Future<_DeferredOutcome> _outcome;

  @override
  void initState() {
    super.initState();
    _outcome = _resolve();
  }

  Future<_DeferredOutcome> _resolve() async {
    final rejectingGuard = await widget.registry._firstRejectingGuard(
      widget.manifest,
      widget.settings,
    );
    if (rejectingGuard != null) return _DeferredRejected(rejectingGuard);
    final active = widget.registry.loader;
    if (active != null) {
      await active.load(widget.manifest.id);
      final state = active.stateOf(widget.manifest.id).value;
      if (state is! MfeLoaded) {
        throw StateError('"${widget.manifest.id}" did not load.');
      }
      return _DeferredReady(state.module);
    }
    final module = await widget.registry.ensureLoaded(widget.manifest.id);
    return _DeferredReady(module);
  }

  void _retry() {
    final next = _resolve();
    setState(() {
      _outcome = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DeferredOutcome>(
      future: _outcome,
      builder: (context, snapshot) {
        final error = snapshot.error;
        if (error is MfeIncompatibleContractException) {
          return _IncompatibleMfePage(error: error);
        }
        if (snapshot.hasError) {
          final active = widget.registry.loader;
          if (active != null && error != null) {
            return MfeRetryPage(
              mfeId: widget.manifest.id,
              error: error,
              exhausted: true,
              onRetry: active.isRetryable(error) ? _retry : null,
            );
          }
          return _DefaultMessagePage(
            icon: Icons.error_outline,
            title: 'MicroFrontend failed to load',
            message: snapshot.error.toString(),
          );
        }
        final outcome = snapshot.data;
        if (outcome == null) return _pending(context);
        return switch (outcome) {
          _DeferredRejected(:final guard) => guard.buildRejected(
            context,
            widget.settings,
          ),
          _DeferredReady(:final module) =>
            // ignore: deprecated_member_use_from_same_package
            module.handleRoute(widget.settings.name!, context) ??
                widget.registry.buildNotFound(context, widget.settings),
        };
      },
    );
  }

  Widget _pending(BuildContext context) {
    final active = widget.registry.loader;
    if (active == null) {
      return widget.registry._buildLoading(context, widget.settings);
    }
    return ValueListenableBuilder<MfeLoadState>(
      valueListenable: active.stateOf(widget.manifest.id),
      builder: (context, state, _) {
        return switch (state) {
          MfeLoadFailed(:final error, :final nextRetryAt) => MfeRetryPage(
            mfeId: widget.manifest.id,
            error: error,
            nextRetryAt: nextRetryAt,
            exhausted: !active.autoRetryPending(widget.manifest.id),
            onRetry: active.isRetryable(error) ? _retry : null,
          ),
          MfeIdle() || MfeLoading() || MfeLoaded() =>
            widget.registry._buildLoading(context, widget.settings),
        };
      },
    );
  }
}

sealed class _DeferredOutcome {
  const _DeferredOutcome();
}

final class _DeferredReady extends _DeferredOutcome {
  final MicroAppModule module;
  const _DeferredReady(this.module);
}

final class _DeferredRejected extends _DeferredOutcome {
  final MicroRouteGuard guard;
  const _DeferredRejected(this.guard);
}

class _IncompatibleMfePage extends StatelessWidget {
  final MfeIncompatibleContractException error;

  const _IncompatibleMfePage({required this.error});

  @override
  Widget build(BuildContext context) => _DefaultMessagePage(
    icon: Icons.warning_amber_rounded,
    title: 'Incompatible MicroFrontend',
    message: error.toString(),
  );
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
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
