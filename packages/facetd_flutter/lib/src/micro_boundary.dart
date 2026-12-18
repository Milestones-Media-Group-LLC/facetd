import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_core/facetd_core.dart';

import 'micro_fault_reporter.dart';
import 'micro_scope.dart';

/// A fault-isolating boundary that wraps a MicroFrontend route.
///
/// Build errors raised anywhere in the child subtree are trapped by a custom
/// [StatelessElement] (`_FaultIsolatingElement`) for the synchronous duration
/// of the subtree build; the global [ErrorWidget.builder] / [FlutterError.onError]
/// hooks are swapped only inside `performRebuild` and restored in `finally`,
/// so no persistent global state is mutated and the host shell keeps running.
/// The boundary also installs a [MicroScopeProvider] for its [scope], supports
/// an optional [localeOverride], and renders a fallback card with a `Retry`
/// button that remounts the child subtree. The [scope] is disposed when the
/// boundary is unmounted (INV-05).
///
/// Every trapped fault is reported once to the [MicroFaultReporter] resolved
/// from [scope] (if any) as a [MicroFaultReport] tagged with [mfeId],
/// [routeName], the current location and the number of retries so far.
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
  });

  @override
  State<MicroBoundary<I, R>> createState() => _MicroBoundaryState<I, R>();
}

class _MicroBoundaryState<I extends MicroIntent, R extends MicroResult>
    extends State<MicroBoundary<I, R>> {
  bool _hasError = false;
  Object? _error;
  StackTrace? _stackTrace;
  int _retryGeneration = 0;
  String? _location;
  List<MicroScope> _lastDagScopes = const [];
  MicroScope? _effectiveScope;

  MicroScope _syncEffectiveScope(BuildContext context) {
    final dagScopes =
        MicroDagScopeProvider.maybeOf(context) ?? const <MicroScope>[];
    if (_effectiveScope == null ||
        !sameMicroScopeList(_lastDagScopes, dagScopes)) {
      _lastDagScopes = dagScopes;
      _effectiveScope = dagScopes.isEmpty
          ? widget.scope
          : CompositeMicroScope(local: widget.scope, overrides: dagScopes);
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
      _effectiveScope = null;
      if (!oldWidget.scope.isDisposed) {
        oldWidget.scope.dispose();
      }
    }
  }

  @override
  void dispose() {
    widget.onUnmount?.call();
    if (!widget.scope.isDisposed) {
      widget.scope.dispose();
    }
    super.dispose();
  }

  void _handleError(Object e, StackTrace s) {
    _hasError = true;
    _error = e;
    _stackTrace = s;
    // Resolve now (the scope is alive) but report after the frame, so a
    // reporter that updates UI never calls setState during this build.
    final reporter = (_effectiveScope ?? widget.scope)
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
  }

  void _retry() {
    if (!mounted) return;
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
    if (widget.errorBuilder != null) {
      return widget.errorBuilder!(
        context,
        error ?? StateError('Unknown build fault'),
        stackTrace,
        _retry,
      );
    }
    if (widget.fallbackBuilder != null) {
      return widget.fallbackBuilder!(context);
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canPop = Navigator.maybeOf(context)?.canPop() ?? false;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: colors.surface,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              color: colors.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: colors.onErrorContainer,
                      size: 40,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'This section stopped working',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Retry it, or keep using the rest of the app.',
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
                      alignment: WrapAlignment.center,
                      children: [
                        if (canPop)
                          TextButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            child: const Text('Go back'),
                          ),
                        FilledButton.tonal(
                          onPressed: _retry,
                          child: const Text('Retry'),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeScope = _syncEffectiveScope(context);
    Widget content;
    if (_hasError) {
      content = _buildFallback(context, _error, _stackTrace);
    } else {
      content = _FaultIsolatingBoundary(
        key: ValueKey<int>(_retryGeneration),
        onError: _handleError,
        fallbackBuilder: _buildFallback,
        child: MicroScopeProvider(scope: activeScope, child: widget.child),
      );
    }

    if (widget.localeOverride != null) {
      if (Localizations.maybeLocaleOf(context) != null) {
        content = Localizations.override(
          context: context,
          locale: widget.localeOverride,
          child: content,
        );
      } else {
        content = Localizations(
          locale: widget.localeOverride!,
          delegates: const <LocalizationsDelegate<dynamic>>[
            DefaultWidgetsLocalizations.delegate,
            DefaultMaterialLocalizations.delegate,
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
