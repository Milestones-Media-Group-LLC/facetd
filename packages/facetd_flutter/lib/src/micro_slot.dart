import 'dart:async';

import 'package:facetd_core/facetd_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'facetd_loader.dart';
import 'micro_boundary.dart';
import 'micro_contract_bus.dart';
import 'micro_fault_reporter.dart';
import 'micro_federation_registry.dart';
import 'micro_scope.dart';

/// Builds the loaded content inside a standalone [MicroSlot].
///
/// [child] is the caller-owned live widget passed via [MicroSlot.child],
/// wrapped in a stable internal [KeyedSubtree] so stateful media canvases
/// preserve their [Element] and [State] across loading, loaded, build-fault,
/// and retry transitions.
typedef MicroSlotBuilder = Widget Function(BuildContext context, Widget? child);

/// Builds the loaded content inside a registry-backed [MicroSlot.registry].
typedef MicroSlotModuleBuilder = Widget Function(
  BuildContext context,
  MicroAppModule module,
  Widget? child,
);

/// Builds a placeholder shown while a [MicroSlot] is loading its deferred
/// library.
typedef MicroSlotPlaceholderBuilder = Widget Function(
  BuildContext context,
  Widget? child,
);

/// Builds an error fallback when either deferred loading fails or the mounted
/// subtree throws a synchronous build error inside [MicroBoundary].
///
/// Returned widgets are rendered directly inside the slot bounds with zero
/// `Scaffold` or `Material` chrome.
typedef MicroSlotErrorBuilder = Widget Function(
  BuildContext context,
  Object error,
  StackTrace? stackTrace,
  VoidCallback retry,
  Widget? child,
);

/// Embeds a deferred microfrontend inside any Flutter layout without requiring
/// [MicroRouterDelegate] or a `Scaffold` ancestor.
///
/// Multiple [MicroSlot] instances can mount side-by-side inside a custom host
/// shell (such as a multi-pane workstation). Each slot:
/// 1. Loads its deferred library through [FacetdLoader] with retry/backoff.
/// 2. Wraps the mounted subtree in [MicroBoundary] + a dedicated child
///    [MicroScope] that is disposed on unmount (INV-05).
/// 3. Reports synchronous build faults to [MicroFaultReporter].
/// 4. Preserves a caller-owned live [child] widget (e.g. a WebRTC / DVR media
///    canvas) across loading, error, and retry transitions.
/// 5. Renders caller-supplied [placeholder] / [placeholderBuilder] and
///    [errorBuilder] directly inside the slot bounds without wrapping them in
///    a `Scaffold` or `Material`.
class MicroSlot extends StatefulWidget {
  /// Identifier of the MFE mounted in this slot (used for [FacetdLoader],
  /// [MicroBoundary.mfeId], and [MicroFaultReport.mfeId]).
  final String mfeId;

  /// Optional live caller-owned widget (such as a live media feed) passed into
  /// [placeholderBuilder], [errorBuilder], and [builder] / [moduleBuilder].
  final Widget? child;

  /// Static placeholder rendered while the deferred module is loading.
  ///
  /// When neither [placeholder] nor [placeholderBuilder] is supplied, [child]
  /// is rendered if provided, otherwise [SizedBox.shrink].
  final Widget? placeholder;

  /// Builder for the placeholder rendered while the deferred module is loading.
  final MicroSlotPlaceholderBuilder? placeholderBuilder;

  /// Custom fallback rendered on deferred-load failure or synchronous build
  /// fault. Rendered directly inside slot bounds without `Scaffold` chrome.
  final MicroSlotErrorBuilder? errorBuilder;

  /// Optional external [FacetdLoader] for sharing single-flight loads and retry
  /// state across sibling slots or injecting a `FakeFacetdClock` in tests.
  final FacetdLoader? loader;

  /// Backoff schedule used when [MicroSlot] creates its own [FacetdLoader].
  final List<Duration> backoff;

  /// Maximum load attempts used when [MicroSlot] creates its own [FacetdLoader].
  final int maxAttempts;

  /// Clock used when [MicroSlot] creates its own [FacetdLoader].
  final FacetdClock clock;

  /// Optional retryability predicate when [MicroSlot] creates its own
  /// [FacetdLoader].
  final bool Function(Object error)? retryable;

  /// Load policy forwarded to [FacetdLoader.load].
  final FacetdLoadPolicy loadPolicy;

  /// Optional parent [MicroScope] from which this slot creates its child scope.
  ///
  /// Defaults to `registry.rootScope` (in registry mode), then
  /// `MicroScopeProvider.maybeOf(context)`, or a standalone [DefaultMicroScope].
  final MicroScope? parentScope;

  /// Optional [MicroContractBus] used when creating a standalone root scope.
  final MicroContractBus? bus;

  /// Optional [MicroFaultReporter] registered into this slot's child
  /// [MicroScope] so [MicroBoundary] reports trapped build faults to it.
  final MicroFaultReporter? faultReporter;

  /// Lifecycle hooks and locale override forwarded to [MicroBoundary].
  final VoidCallback? onMount;
  final VoidCallback? onUnmount;
  final Locale? localeOverride;

  /// Standalone brownfield deferred loader callback.
  final FacetdLibraryLoader? load;

  /// Standalone widget builder invoked once [load] succeeds.
  final MicroSlotBuilder? builder;

  /// Hint for standalone callers that have already loaded the deferred library,
  /// avoiding placeholder flicker while still mounting inside [MicroBoundary].
  final bool isAlreadyLoaded;

  /// Optional registry for registry-backed [MicroSlot.registry] mounts.
  final MicroFederationRegistry? registry;

  /// Optional node id for resolving a builder from `module.builders[nodeId]`.
  final String? nodeId;

  /// Optional route parameters passed to `module.builders[nodeId]`.
  final Map<String, Object?> params;

  /// Optional custom builder receiving the loaded [MicroAppModule] and [child].
  final MicroSlotModuleBuilder? moduleBuilder;

  /// Creates a standalone embedded [MicroSlot] for brownfield hosts that do
  /// not mount a [MicroFederationRegistry].
  const MicroSlot({
    super.key,
    required FacetdLibraryLoader this.load,
    required MicroSlotBuilder this.builder,
    this.mfeId = 'micro_slot',
    this.child,
    this.placeholder,
    this.placeholderBuilder,
    this.errorBuilder,
    this.isAlreadyLoaded = false,
    this.loader,
    this.backoff = FacetdLoader.defaultBackoff,
    this.maxAttempts = FacetdLoader.defaultMaxAttempts,
    this.clock = const SystemFacetdClock(),
    this.retryable,
    this.loadPolicy = FacetdLoadPolicy.onDemand,
    this.parentScope,
    this.bus,
    this.faultReporter,
    this.onMount,
    this.onUnmount,
    this.localeOverride,
  }) : registry = null,
       nodeId = null,
       params = const <String, Object?>{},
       moduleBuilder = null;

  /// Creates a registry-backed [MicroSlot] that resolves [mfeId] through
  /// [registry] (and `registry.loader` when attached).
  ///
  /// Either [moduleBuilder] or [nodeId] (matching a key in
  /// `MicroAppModule.builders`) must be provided.
  const MicroSlot.registry({
    super.key,
    required MicroFederationRegistry this.registry,
    required this.mfeId,
    this.nodeId,
    this.params = const <String, Object?>{},
    this.moduleBuilder,
    this.child,
    this.placeholder,
    this.placeholderBuilder,
    this.errorBuilder,
    this.loader,
    this.backoff = FacetdLoader.defaultBackoff,
    this.maxAttempts = FacetdLoader.defaultMaxAttempts,
    this.clock = const SystemFacetdClock(),
    this.retryable,
    this.loadPolicy = FacetdLoadPolicy.onDemand,
    this.parentScope,
    this.faultReporter,
    this.onMount,
    this.onUnmount,
    this.localeOverride,
  }) : assert(
         nodeId != null || moduleBuilder != null,
         'MicroSlot.registry requires either nodeId or moduleBuilder.',
       ),
       load = null,
       builder = null,
       isAlreadyLoaded = false,
       bus = null;

  @override
  State<MicroSlot> createState() => _MicroSlotState();
}

class _MicroSlotState extends State<MicroSlot> {
  final GlobalKey _liveChildKey = GlobalKey(debugLabel: 'MicroSlot.liveChild');

  FacetdLoader? _ownedLoader;
  FacetdLoader? _activeLoader;
  MicroContractBus? _ownedBus;
  MicroScope? _childScope;
  MicroScope? _resolvedParentScope;
  bool _standaloneReady = false;
  StackTrace? _lastLoadStack;

  @override
  void initState() {
    super.initState();
    _standaloneReady = widget.registry == null && widget.isAlreadyLoaded;
    _initLoader();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final parent = _resolveParentScope(listen: true);
    if (_childScope == null ||
        _childScope!.isDisposed ||
        !identical(parent, _resolvedParentScope)) {
      _recreateChildScope(parent: parent);
    }
  }

  MicroScope? _resolveParentScope({required bool listen}) {
    final explicit = widget.parentScope ?? widget.registry?.rootScope;
    if (explicit != null) return explicit;
    return listen
        ? MicroScopeProvider.maybeOf(context)
        : context.getInheritedWidgetOfExactType<MicroScopeProvider>()?.scope;
  }

  MicroScope _recreateChildScope({MicroScope? parent}) {
    final previous = _childScope;
    if (previous != null && !previous.isDisposed) {
      unawaited(previous.dispose());
    }
    final resolvedParent = parent ?? _resolveParentScope(listen: false);
    _resolvedParentScope = resolvedParent;
    final MicroScope scope;
    if (resolvedParent != null) {
      scope = resolvedParent.createChildScope();
    } else {
      final bus = widget.bus ?? (_ownedBus ??= MicroContractBus());
      scope = DefaultMicroScope(bus: bus);
    }
    if (widget.faultReporter != null) {
      scope.registerSingleton<MicroFaultReporter>(widget.faultReporter!);
    }
    _childScope = scope;
    return scope;
  }

  void _initLoader() {
    if (_standaloneReady) return;

    final registry = widget.registry;
    if (registry != null) {
      final external = widget.loader ?? registry.loader;
      if (external != null) {
        _activeLoader = external;
      } else {
        _ownedLoader = FacetdLoader(
          ensureLoaded: (id) async {
            try {
              return await registry.ensureLoaded(id);
            } catch (error, stack) {
              _lastLoadStack = stack;
              rethrow;
            }
          },
          backoff: widget.backoff,
          maxAttempts: widget.maxAttempts,
          clock: widget.clock,
          retryable: widget.retryable,
        );
        _activeLoader = _ownedLoader;
      }
    } else {
      final external = widget.loader;
      if (external != null) {
        _activeLoader = external;
      } else {
        _ownedLoader = FacetdLoader(
          ensureLoaded: (_) async {
            try {
              await widget.load!();
              return _StandaloneSlotModule();
            } catch (error, stack) {
              _lastLoadStack = stack;
              rethrow;
            }
          },
          backoff: widget.backoff,
          maxAttempts: widget.maxAttempts,
          clock: widget.clock,
          retryable: widget.retryable,
        );
        _activeLoader = _ownedLoader;
      }
    }

    _triggerLoad();
  }

  void _triggerLoad() {
    final loader = _activeLoader;
    if (loader == null) return;
    final current = loader.stateOf(widget.mfeId).value;
    if (current is FacetdLoaded) return;
    if (current is FacetdLoadFailed && !loader.autoRetryPending(widget.mfeId)) {
      return;
    }
    unawaited(
      loader.load(widget.mfeId, policy: widget.loadPolicy).catchError((_) {}),
    );
  }

  void _retryLoad() {
    final loader = _activeLoader;
    if (loader == null) return;
    _lastLoadStack = null;
    unawaited(loader.retryNow(widget.mfeId).catchError((_) {}));
  }

  @override
  void didUpdateWidget(covariant MicroSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.registry == null &&
        !_standaloneReady &&
        widget.isAlreadyLoaded) {
      _standaloneReady = true;
    }
    final loaderInputsChanged =
        oldWidget.mfeId != widget.mfeId ||
        !identical(oldWidget.registry, widget.registry) ||
        !identical(oldWidget.loader, widget.loader);
    final scopeInputsChanged =
        loaderInputsChanged ||
        !identical(oldWidget.parentScope, widget.parentScope) ||
        !identical(oldWidget.bus, widget.bus) ||
        !identical(oldWidget.faultReporter, widget.faultReporter);
    if (loaderInputsChanged) {
      _ownedLoader?.dispose();
      _ownedLoader = null;
      _activeLoader = null;
      _lastLoadStack = null;
      _standaloneReady = widget.registry == null && widget.isAlreadyLoaded;
      _initLoader();
    }
    if (scopeInputsChanged) {
      _recreateChildScope();
    }
  }

  @override
  void dispose() {
    _ownedLoader?.dispose();
    _ownedLoader = null;
    _activeLoader = null;
    final scope = _childScope;
    if (scope != null && !scope.isDisposed) {
      unawaited(scope.dispose());
    }
    _childScope = null;
    _ownedBus?.dispose();
    _ownedBus = null;
    super.dispose();
  }

  Widget? _buildLiveChild() {
    final child = widget.child;
    if (child == null) return null;
    return KeyedSubtree(key: _liveChildKey, child: child);
  }

  Widget _buildPlaceholder(BuildContext context, Widget? liveChild) {
    final builder = widget.placeholderBuilder;
    if (builder != null) return builder(context, liveChild);
    final staticPlaceholder = widget.placeholder;
    if (staticPlaceholder != null) {
      if (liveChild != null && identical(staticPlaceholder, widget.child)) {
        return liveChild;
      }
      return staticPlaceholder;
    }
    return liveChild ?? const SizedBox.shrink();
  }

  Widget _buildError(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
    VoidCallback retry,
    Widget? liveChild,
  ) {
    final custom = widget.errorBuilder;
    if (custom != null) {
      return custom(context, error, stackTrace, retry, liveChild);
    }
    return _DefaultMicroSlotFallback(
      mfeId: widget.mfeId,
      error: error,
      onRetry: retry,
    );
  }

  Widget _wrapInBoundary(
    BuildContext context,
    Widget content,
    Widget? liveChild,
  ) {
    final scope = (_childScope == null || _childScope!.isDisposed)
        ? _recreateChildScope()
        : _childScope!;
    return MicroBoundary(
      key: ObjectKey(scope),
      scope: scope,
      mfeId: widget.mfeId,
      onMount: widget.onMount,
      onUnmount: widget.onUnmount,
      localeOverride: widget.localeOverride,
      errorBuilder: (ctx, error, stack, retry) =>
          _buildError(ctx, error, stack, retry, liveChild),
      child: content,
    );
  }

  Widget _buildLoadedModule(
    BuildContext context,
    MicroAppModule module,
    Widget? liveChild,
  ) {
    if (widget.registry == null) {
      return _wrapInBoundary(
        context,
        Builder(builder: (ctx) => widget.builder!(ctx, liveChild)),
        liveChild,
      );
    }

    final customModuleBuilder = widget.moduleBuilder;
    if (customModuleBuilder != null) {
      return _wrapInBoundary(
        context,
        Builder(builder: (ctx) => customModuleBuilder(ctx, module, liveChild)),
        liveChild,
      );
    }

    final nodeId = widget.nodeId!;
    final routeBuilder = module.builders[nodeId];
    if (routeBuilder == null) {
      return _buildError(
        context,
        StateError(
          'Module "${widget.mfeId}" has no builder registered for node "$nodeId".',
        ),
        null,
        _retryLoad,
        liveChild,
      );
    }

    return _wrapInBoundary(
      context,
      Builder(builder: (ctx) => routeBuilder(ctx, widget.params)),
      liveChild,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.parentScope == null && widget.registry?.rootScope == null) {
      MicroScopeProvider.maybeOf(context);
    }
    final liveChild = _buildLiveChild();

    if (_standaloneReady) {
      return _wrapInBoundary(
        context,
        Builder(builder: (ctx) => widget.builder!(ctx, liveChild)),
        liveChild,
      );
    }

    final loader = _activeLoader!;
    return ValueListenableBuilder<FacetdLoadState>(
      valueListenable: loader.stateOf(widget.mfeId),
      builder: (context, state, _) {
        return switch (state) {
          FacetdIdle() ||
          FacetdLoading() => _buildPlaceholder(context, liveChild),
          FacetdLoadFailed(:final error) => _buildError(
            context,
            error,
            _lastLoadStack,
            _retryLoad,
            liveChild,
          ),
          FacetdLoaded(:final module) => _buildLoadedModule(
            context,
            module,
            liveChild,
          ),
        };
      },
    );
  }
}

final class _StandaloneSlotModule extends MicroAppModule {
  _StandaloneSlotModule();

  @override
  void registerOnBus(MicroContractBus bus) {}
}

class _DefaultMicroSlotFallback extends StatelessWidget {
  final String mfeId;
  final Object error;
  final VoidCallback onRetry;

  const _DefaultMicroSlotFallback({
    required this.mfeId,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final hasDirectionality = Directionality.maybeOf(context) != null;
    final hasMaterial = Material.maybeOf(context) != null;
    final hasFocusActions = Actions.maybeFind<NextFocusIntent>(context) != null;
    Widget body = Semantics(
      liveRegion: true,
      container: true,
      label: 'Module $mfeId unavailable',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Unable to load $mfeId', textAlign: TextAlign.center),
              if (kDebugMode) ...[
                const SizedBox(height: 6),
                Text('$error', textAlign: TextAlign.center),
              ],
              const SizedBox(height: 10),
              Semantics(
                label: 'Retry $mfeId',
                child: FilledButton.tonal(
                  onPressed: onRetry,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  child: const Text('Retry'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!hasMaterial) {
      body = Material(type: MaterialType.transparency, child: body);
    }
    if (!hasFocusActions) {
      body = Shortcuts(
        shortcuts: WidgetsApp.defaultShortcuts,
        child: Actions(
          actions: WidgetsApp.defaultActions,
          child: FocusScope(
            autofocus: true,
            child: FocusTraversalGroup(child: body),
          ),
        ),
      );
    }
    if (!hasDirectionality) {
      body = Directionality(textDirection: TextDirection.ltr, child: body);
    }
    return body;
  }
}
