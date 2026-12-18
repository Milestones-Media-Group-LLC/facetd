import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_core/facetd_core.dart';

import 'facetd_localizations.dart';
import 'micro_fault_reporter.dart';
import 'micro_scope.dart';

/// Host-level defaults for [MicroBoundary] registered on a [MicroScope]
/// (typically `rootScope` via `MicroApp`).
final class MicroBoundaryDefaults {
  final WidgetBuilder? fallbackBuilder;
  final MicroBoundaryErrorBuilder? errorBuilder;
  final Locale? localeOverride;

  const MicroBoundaryDefaults({
    this.fallbackBuilder,
    this.errorBuilder,
    this.localeOverride,
  });
}

/// Signature for building a custom fault fallback inside [MicroBoundary].
///
/// Receives the trapped [error], optional [stackTrace], and a [retry] callback
/// that remounts the isolated subtree. Returned widgets are rendered directly
/// without wrapping them in a `Scaffold` or `Material`.
typedef MicroBoundaryErrorBuilder = Widget Function(
  BuildContext context,
  Object error,
  StackTrace? stackTrace,
  VoidCallback retry,
);

/// A fault-isolating boundary that wraps a MicroFrontend route.
///
/// Build errors raised anywhere in the child subtree are trapped by a custom
/// [StatelessElement] (`_FaultIsolatingElement`) for the synchronous duration
/// of the subtree build; the global [ErrorWidget.builder] / [FlutterError.onError]
/// hooks are swapped only inside `performRebuild` and restored in `finally`,
/// so no persistent global state is mutated and the host shell keeps running.
///
/// Asynchronous faults (event handlers, futures, streams) can be routed into
/// the enclosing boundary via [MicroBoundary.captureError] or
/// [MicroBoundary.runGuarded].
///
/// The boundary installs a [MicroScopeProvider] for its [scope], respects
/// ambient [Directionality] and [ThemeData.colorScheme], localizes copy via
/// [FacetdLocalizations], enforces a [maxRetries] circuit breaker, supports
/// optional [resetScopeOnRetry], and disposes its [scope] on unmount (INV-05).
class MicroBoundary<I extends MicroIntent, R extends MicroResult>
    extends StatefulWidget {
  final MicroScope scope;
  final Widget child;
  final WidgetBuilder? fallbackBuilder;

  /// Optional custom error builder receiving `(context, error, stackTrace, retry)`.
  ///
  /// When provided, takes precedence over [fallbackBuilder] and the default
  /// fallback card, rendering directly inside the boundary bounds with no
  /// `Scaffold` or `Material` chrome.
  final MicroBoundaryErrorBuilder? errorBuilder;
  final VoidCallback? onMount;
  final VoidCallback? onUnmount;
  final Locale? localeOverride;

  /// Id of the MFE this boundary isolates (set by generated routes).
  final String? mfeId;

  /// Route pattern this boundary mounts, e.g. `/catalog/product/:productId`.
  final String? routeName;

  /// Maximum number of user-triggered retries before the circuit breaker trips
  /// and disables further retry attempts. Defaults to `3`.
  final int maxRetries;

  /// When `true`, retrying disposes the active retry child scope and creates a
  /// clean child scope (or invokes [scopeFactory]) so corrupted route state is
  /// discarded.
  final bool resetScopeOnRetry;

  /// Optional factory used to create a clean [MicroScope] on retry when
  /// [resetScopeOnRetry] is `true`.
  final MicroScope Function()? scopeFactory;

  /// Optional escape-hatch callback rendered as a Dismiss button in the default
  /// fallback card (in addition to automatic Back navigation when the enclosing
  /// [Navigator] can pop).
  final VoidCallback? onDismiss;

  const MicroBoundary({
    super.key,
    required this.scope,
    required this.child,
    this.fallbackBuilder,
    this.errorBuilder,
    this.onMount,
    this.onUnmount,
    this.localeOverride,
    this.mfeId,
    this.routeName,
    this.maxRetries = 3,
    this.resetScopeOnRetry = false,
    this.scopeFactory,
    this.onDismiss,
  });

  /// Routes an asynchronous or callback [error] into the nearest enclosing
  /// [MicroBoundary], triggering fault reporting and rendering the fallback UI.
  ///
  /// Returns `true` if an enclosing [MicroBoundary] handled the error.
  static bool captureError(
    BuildContext context,
    Object error, [
    StackTrace? stackTrace,
  ]) {
    final handler = context
        .getInheritedWidgetOfExactType<_MicroBoundaryScope>()
        ?.onError;
    if (handler == null) return false;
    handler(error, stackTrace ?? StackTrace.current);
    return true;
  }

  /// Executes [action] and forwards any synchronous or asynchronous error into
  /// the nearest enclosing [MicroBoundary].
  static Future<T?> runGuarded<T>(
    BuildContext context,
    FutureOr<T> Function() action,
  ) async {
    final handler = context
        .getInheritedWidgetOfExactType<_MicroBoundaryScope>()
        ?.onError;
    try {
      return await action();
    } catch (error, stackTrace) {
      if (handler != null) {
        handler(error, stackTrace);
        return null;
      }
      rethrow;
    }
  }

  @override
  State<MicroBoundary<I, R>> createState() => _MicroBoundaryState<I, R>();
}

class _MicroBoundaryScope extends InheritedWidget {
  final void Function(Object error, StackTrace stackTrace) onError;

  const _MicroBoundaryScope({
    required this.onError,
    required super.child,
  });

  @override
  bool updateShouldNotify(_MicroBoundaryScope oldWidget) =>
      oldWidget.onError != onError;
}

class _MicroBoundaryState<I extends MicroIntent, R extends MicroResult>
    extends State<MicroBoundary<I, R>> {
  bool _hasError = false;
  Object? _error;
  StackTrace? _stackTrace;
  int _retryGeneration = 0;
  String? _location;
  List<MicroScope> _lastDagScopes = const [];
  MicroScope? _activeLocalScope;
  MicroScope? _effectiveScope;

  MicroScope get _localScope {
    if (_activeLocalScope != null) return _activeLocalScope!;
    if (widget.resetScopeOnRetry) {
      _activeLocalScope =
          widget.scopeFactory?.call() ?? widget.scope.createChildScope();
      return _activeLocalScope!;
    }
    return widget.scope;
  }

  MicroScope _syncEffectiveScope(BuildContext context) {
    final dagScopes =
        MicroDagScopeProvider.maybeOf(context) ?? const <MicroScope>[];
    final local = _localScope;
    if (_effectiveScope == null ||
        !sameMicroScopeList(_lastDagScopes, dagScopes)) {
      _lastDagScopes = dagScopes;
      _effectiveScope = dagScopes.isEmpty
          ? local
          : CompositeMicroScope(local: local, overrides: dagScopes);
    }
    return _effectiveScope!;
  }

  @override
  void initState() {
    super.initState();
    widget.onMount?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _location = ModalRoute.of(context)?.settings.name;
    _syncEffectiveScope(context);
  }

  @override
  void didUpdateWidget(MicroBoundary<I, R> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scope, widget.scope)) {
      _disposeResetScope();
      _effectiveScope = null;
      if (!oldWidget.scope.isDisposed) {
        oldWidget.scope.dispose();
      }
    }
  }

  void _disposeResetScope() {
    final active = _activeLocalScope;
    _activeLocalScope = null;
    if (active != null &&
        !identical(active, widget.scope) &&
        !active.isDisposed) {
      active.dispose();
    }
  }

  @override
  void dispose() {
    widget.onUnmount?.call();
    _disposeResetScope();
    if (!widget.scope.isDisposed) {
      widget.scope.dispose();
    }
    super.dispose();
  }

  void _handleError(Object e, StackTrace s) {
    if (!mounted) return;
    _hasError = true;
    _error = e;
    _stackTrace = s;
    // Resolve now (the scope is alive) but report after the frame, so a
    // reporter that updates UI never calls setState during this build.
    final reporter = (_effectiveScope ?? _localScope)
        .maybeGet<MicroFaultReporter>();
    final report = MicroFaultReport(
      mfeId: widget.mfeId,
      route: widget.routeName,
      location: _location,
      error: e,
      stackTrace: s,
      retryCount: _retryGeneration,
      timestamp: DateTime.now(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      reporter?.report(report);
      if (mounted) {
        setState(() {});
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool get _canRetry => _retryGeneration < widget.maxRetries;

  void _retry() {
    if (!mounted || !_canRetry) return;
    if (widget.resetScopeOnRetry) {
      _disposeResetScope();
      _effectiveScope = null;
    }
    setState(() {
      _hasError = false;
      _error = null;
      _stackTrace = null;
      _retryGeneration++;
    });
  }

  Widget _buildFallback(
    BuildContext context,
    Object? error,
    StackTrace? stackTrace,
  ) {
    final defaults = (_effectiveScope ?? _localScope)
        .maybeGet<MicroBoundaryDefaults>();
    final effectiveErrorBuilder = widget.errorBuilder ?? defaults?.errorBuilder;
    if (effectiveErrorBuilder != null) {
      return effectiveErrorBuilder(
        context,
        error ?? StateError('Unknown build fault'),
        stackTrace,
        _retry,
      );
    }
    final effectiveFallbackBuilder =
        widget.fallbackBuilder ?? defaults?.fallbackBuilder;
    if (effectiveFallbackBuilder != null) {
      return effectiveFallbackBuilder(context);
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = FacetdLocalizations.of(context);
    final canPop = Navigator.maybeOf(context)?.canPop() ?? false;
    final exhausted = !_canRetry;
    final bodyText = exhausted ? l10n.faultRetriesExhausted : l10n.faultBody;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: colors.surface,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                color: colors.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: colors.onErrorContainer,
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.faultTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        bodyText,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                      // Exception text helps developers, not end users.
                      if (kDebugMode && error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          error.toString(),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onErrorContainer,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          if (canPop)
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(context).maybePop(),
                              child: Text(l10n.goBackLabel),
                            ),
                          if (widget.onDismiss != null)
                            TextButton(
                              onPressed: widget.onDismiss,
                              child: Text(l10n.dismissLabel),
                            ),
                          if (!exhausted)
                            FilledButton.tonal(
                              onPressed: _retry,
                              child: Text(l10n.retryLabel),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeScope = _syncEffectiveScope(context);
    final defaults = activeScope.maybeGet<MicroBoundaryDefaults>();
    final effectiveLocale = widget.localeOverride ?? defaults?.localeOverride;

    Widget content;
    if (_hasError) {
      content = _buildFallback(context, _error, _stackTrace);
    } else {
      content = _MicroBoundaryScope(
        onError: _handleError,
        child: _FaultIsolatingBoundary(
          key: ValueKey<int>(_retryGeneration),
          onError: _handleError,
          fallbackBuilder: _buildFallback,
          child: MicroScopeProvider(scope: activeScope, child: widget.child),
        ),
      );
    }

    if (effectiveLocale != null) {
      if (Localizations.maybeLocaleOf(context) != null) {
        content = Localizations.override(
          context: context,
          locale: effectiveLocale,
          child: content,
        );
      } else {
        content = Localizations(
          locale: effectiveLocale,
          delegates: const <LocalizationsDelegate<dynamic>>[
            DefaultWidgetsLocalizations.delegate,
            DefaultMaterialLocalizations.delegate,
            FacetdLocalizations.delegate,
          ],
          child: content,
        );
      }
    }

    return content;
  }
}

class _FaultIsolatingBoundary extends StatelessWidget {
  final Widget child;
  final void Function(Object error, StackTrace stackTrace) onError;
  final Widget Function(
    BuildContext context,
    Object? error,
    StackTrace? stackTrace,
  )
  fallbackBuilder;

  const _FaultIsolatingBoundary({
    super.key,
    required this.child,
    required this.onError,
    required this.fallbackBuilder,
  });

  @override
  StatelessElement createElement() => _FaultIsolatingElement(this);

  @override
  Widget build(BuildContext context) => child;
}

class _FaultIsolatingElement extends StatelessElement {
  _FaultIsolatingElement(_FaultIsolatingBoundary super.widget);

  Object? _caughtError;
  StackTrace? _caughtStack;

  @override
  _FaultIsolatingBoundary get widget => super.widget as _FaultIsolatingBoundary;

  @override
  Widget build() {
    if (_caughtError != null) {
      return widget.fallbackBuilder(this, _caughtError, _caughtStack);
    }
    return super.build();
  }

  @override
  void performRebuild() {
    Object? caughtError;
    StackTrace? caughtStack;

    final previousOnError = FlutterError.onError;
    final previousErrorBuilder = ErrorWidget.builder;

    FlutterError.onError = (FlutterErrorDetails details) {
      caughtError ??= details.exception;
      caughtStack ??= details.stack ?? StackTrace.empty;
    };
    ErrorWidget.builder = (FlutterErrorDetails details) {
      caughtError ??= details.exception;
      caughtStack ??= details.stack ?? StackTrace.empty;
      return const SizedBox.shrink();
    };

    try {
      super.performRebuild();
    } catch (error, stackTrace) {
      caughtError ??= error;
      caughtStack ??= stackTrace;
    } finally {
      FlutterError.onError = previousOnError;
      ErrorWidget.builder = previousErrorBuilder;
    }

    if (caughtError != null && _caughtError == null) {
      _caughtError = caughtError;
      _caughtStack = caughtStack;
      widget.onError(caughtError!, caughtStack ?? StackTrace.empty);
      super.performRebuild();
    }
  }
}
