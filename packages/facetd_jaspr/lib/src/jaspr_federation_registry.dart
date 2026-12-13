import 'dart:async';

import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:pub_semver/pub_semver.dart';

import 'jaspr_micro_module.dart';

/// Static description of a federated Jaspr MFE known to the host shell.
///
/// The registration is pure metadata: the MFE's code is only pulled in when
/// [JasprFederationRegistry.ensureLoaded] runs [loadLibrary].
class JasprBundleRegistration {
  final String id;
  final JasprLibraryLoader loadLibrary;
  final JasprModuleBuilder builder;
  final List<JasprRouteGuard> guards;
  final Set<Type> intents;

  /// Contract name → semver constraint known before loading.
  final Map<String, String> requires;

  /// Requirements readable only after the deferred library has loaded.
  final Map<String, String> Function()? loadedRequires;

  const JasprBundleRegistration({
    required this.id,
    required this.loadLibrary,
    required this.builder,
    this.guards = const [],
    this.intents = const {},
    this.requires = const {},
    this.loadedRequires,
  });

  bool handlesIntent(Type intentType) => intents.contains(intentType);
}

/// Host-side registry that lazily loads deferred Jaspr bundles, initializes
/// each federation on the shared [MicroContractBus] exactly once, and evaluates
/// [JasprRouteGuard]s before a chunk is fetched.
class JasprFederationRegistry {
  final MicroContractBus bus;
  final MicroScope rootScope;

  /// Contract name → version linked into the host.
  final Map<String, String> providedContracts;

  JasprMicroComposition? composition;

  /// When set, route activation loads through it. [ensureLoaded] stays the
  /// choke point.
  RuntimeFacetdLoader<JasprMicroModule>? loader;

  final Map<String, JasprBundleRegistration> _bundles =
      <String, JasprBundleRegistration>{};
  final Map<String, JasprMicroModule> _modules = <String, JasprMicroModule>{};
  final Map<String, MicroScope> _moduleScopes = <String, MicroScope>{};
  final Map<String, Future<JasprMicroModule>> _pendingLoads =
      <String, Future<JasprMicroModule>>{};
  final Map<String, int> _registerOnBusCalls = <String, int>{};
  bool _isDisposed = false;

  JasprFederationRegistry({
    required this.bus,
    MicroScope? rootScope,
    this.providedContracts = const {},
    bool installLazyHandlerResolver = true,
  }) : rootScope = rootScope ?? DefaultMicroScope(bus: bus) {
    if (installLazyHandlerResolver) {
      bus.lazyHandlerResolver = resolveIntentOwner;
    }
  }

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

  Iterable<JasprBundleRegistration> get bundles => _bundles.values;

  void registerBundle(JasprBundleRegistration bundle) {
    _ensureNotDisposed();
    if (_bundles.containsKey(bundle.id)) {
      throw StateError(
        'A JasprBundleRegistration with id "${bundle.id}" already exists.',
      );
    }
    _bundles[bundle.id] = bundle;
  }

  JasprBundleRegistration? bundleById(String mfeId) => _bundles[mfeId];

  String? ownerOfIntent(Type intentType) => bundleForIntent(intentType)?.id;

  JasprBundleRegistration? bundleForIntent(Type intentType) {
    for (final bundle in _bundles.values) {
      if (bundle.handlesIntent(intentType)) return bundle;
    }
    return null;
  }

  bool isLoaded(String mfeId) => _modules.containsKey(mfeId);

  int registerOnBusCount(String mfeId) => _registerOnBusCalls[mfeId] ?? 0;

  JasprMicroModule? moduleFor(String mfeId) => _modules[mfeId];

  MicroScope? scopeFor(String mfeId) => _moduleScopes[mfeId];

  void _validateContracts(String mfeId, Map<String, String> requires) {
    for (final entry in requires.entries) {
      final constraint = VersionConstraint.parse(entry.value);
      final provided = providedContracts[entry.key];
      if (provided == null || !constraint.allows(Version.parse(provided))) {
        throw FacetdIncompatibleContractException(
          mfeId,
          entry.key,
          entry.value,
          provided,
        );
      }
    }
  }

  /// Loads the deferred library for [mfeId], constructs the federation inside
  /// a child scope, and calls `registerOnBus` exactly once.
  Future<JasprMicroModule> ensureLoaded(String mfeId) {
    _ensureNotDisposed();
    final loaded = _modules[mfeId];
    if (loaded != null) return Future<JasprMicroModule>.value(loaded);

    final pending = _pendingLoads[mfeId];
    if (pending != null) return pending;

    final bundle = _bundles[mfeId];
    if (bundle == null) {
      return Future<JasprMicroModule>.error(UnknownFacetdException(mfeId));
    }

    try {
      _validateContracts(bundle.id, bundle.requires);
    } on FacetdIncompatibleContractException catch (error) {
      return Future<JasprMicroModule>.error(error);
    }

    final future = _load(bundle);
    _pendingLoads[mfeId] = future;
    return future.whenComplete(() => _pendingLoads.remove(mfeId));
  }

  Future<JasprMicroModule> _load(JasprBundleRegistration bundle) async {
    await bundle.loadLibrary();
    _ensureNotDisposed();
    final loadedRequires = bundle.loadedRequires;
    if (loadedRequires != null) {
      _validateContracts(bundle.id, loadedRequires());
    }
    final scope = rootScope.createChildScope();
    final module = bundle.builder(scope);
    module.registerOnBus(bus);
    _registerOnBusCalls[bundle.id] = (_registerOnBusCalls[bundle.id] ?? 0) + 1;
    _moduleScopes[bundle.id] = scope;
    _modules[bundle.id] = module;
    return module;
  }

  /// First guard that rejects [location], or `null` when every guard allows it.
  Future<JasprRouteGuard?> firstRejectingGuard(
    JasprBundleRegistration bundle,
    String location,
  ) async {
    for (final guard in bundle.guards) {
      final allowed = await guard.canActivate(location);
      if (!allowed) return guard;
    }
    return null;
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    loader?.dispose();
    final scopes = _moduleScopes.values.toList().reversed;
    _modules.clear();
    _moduleScopes.clear();
    _bundles.clear();
    for (final scope in scopes) {
      await scope.dispose();
    }
  }

  void _ensureNotDisposed() {
    if (_isDisposed) {
      throw StateError('JasprFederationRegistry is disposed.');
    }
  }
}
