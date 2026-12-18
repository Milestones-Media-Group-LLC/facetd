import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart' as runtime;

import 'facetd_chunk_installer.dart';
import 'facetd_localizations.dart';
import 'micro_scope.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show
        FacetdIdle,
        FacetdLoading,
        FacetdLoadFailed,
        FacetdLoadSignal,
        FacetdLoadReport,
        FacetdClock,
        SystemFacetdClock;

/// Deprecated production export of [runtime.FakeFacetdClock].
///
/// Import `FakeFacetdClock` from `package:facetd_test/facetd_test.dart` in test
/// suites so test doubles do not enter production imports.
@Deprecated('Import FakeFacetdClock from package:facetd_test/facetd_test.dart instead.')
typedef FakeFacetdClock = runtime.FakeFacetdClock;

typedef FacetdLoadState = runtime.FacetdLoadState<MicroAppModule>;
typedef FacetdLoaded = runtime.FacetdLoaded<MicroAppModule>;

class _FlutterLoadCell extends ValueNotifier<FacetdLoadState>
    implements runtime.RuntimeStateCell<FacetdLoadState> {
  _FlutterLoadCell(super.value);
}

/// Flutter adapter for the shared loader. Preserves ValueListenable, typed
/// module results, and existing constructor and static defaults.
final class FacetdLoader {
  FacetdLoader({
    required Future<MicroAppModule> Function(String mfeId) ensureLoaded,
    runtime.FacetdClock clock = const runtime.SystemFacetdClock(),
    List<Duration> backoff = defaultBackoff,
    int maxAttempts = defaultMaxAttempts,
    bool Function(Object error)? retryable,
    Duration? attemptTimeout,
    Duration graceDelay = Duration.zero,
    this.chunkInstaller,
    this.onChunkProgress,
  }) : _runtime = runtime.RuntimeFacetdLoader<MicroAppModule>(
         ensureLoaded: ensureLoaded,
         createStateCell: _FlutterLoadCell.new,
         clock: clock,
         backoff: backoff,
         maxAttempts: maxAttempts,
         retryable: retryable,
         attemptTimeout: attemptTimeout,
         graceDelay: graceDelay,
       );

  static const List<Duration> defaultBackoff =
      runtime.RuntimeFacetdLoader.defaultBackoff;
  static const int defaultMaxAttempts =
      runtime.RuntimeFacetdLoader.defaultMaxAttempts;

  /// Recommended grace delay to suppress spinner flashes on fast deferred loads.
  static const Duration defaultGraceDelay = Duration(milliseconds: 150);

  final runtime.RuntimeFacetdLoader<MicroAppModule> _runtime;

  /// Optional platform chunk installer for reporting download progress.
  final FacetdChunkInstaller? chunkInstaller;

  /// Optional callback invoked when chunk install progress is observed.
  final void Function(FacetdChunkInstallProgress progress)? onChunkProgress;

  final Map<String, StreamSubscription<FacetdChunkInstallProgress>>
      _progressSubs = <String, StreamSubscription<FacetdChunkInstallProgress>>{};

  Stream<runtime.FacetdLoadReport> get reports => _runtime.reports;

  Duration? get attemptTimeout => _runtime.attemptTimeout;

  Duration get graceDelay => _runtime.graceDelay;

  runtime.FacetdClock get clock => _runtime.clock;

  /// Returns the chunk install progress stream for [mfeId], if a
  /// [chunkInstaller] is attached.
  Stream<FacetdChunkInstallProgress>? progressOf(String mfeId) {
    final installer = chunkInstaller;
    if (installer == null) return null;
    final stream = installer.progressOf(mfeId);
    final callback = onChunkProgress;
    if (callback != null && !_progressSubs.containsKey(mfeId)) {
      _progressSubs[mfeId] = stream.listen(callback);
    }
    return stream;
  }

  bool autoRetryPending(String mfeId) => _runtime.autoRetryPending(mfeId);

  bool isRetryable(Object error) => _runtime.isRetryable(error);

  ValueListenable<FacetdLoadState> stateOf(String mfeId) =>
      _runtime.stateOf(mfeId) as _FlutterLoadCell;

  Future<void> load(
    String mfeId, {
    FacetdLoadPolicy policy = FacetdLoadPolicy.onDemand,
  }) {
    final installer = chunkInstaller;
    final callback = onChunkProgress;
    if (installer != null &&
        callback != null &&
        !_progressSubs.containsKey(mfeId)) {
      _progressSubs[mfeId] = installer.progressOf(mfeId).listen(callback);
    }
    return _runtime.load(mfeId, policy: policy);
  }

  Future<void> retryNow(String mfeId) => _runtime.retryNow(mfeId);

  Future<void> prefetchNear(List<String> mfeIds, {int k = 1}) =>
      _runtime.prefetchNear(mfeIds, k: k);

  void dispose() {
    for (final sub in _progressSubs.values) {
      unawaited(sub.cancel());
    }
    _progressSubs.clear();
    _runtime.dispose();
  }
}

/// Shown while a chunk load has failed.
///
/// Displays a live countdown to [nextRetryAt] when an automatic retry is armed,
/// offers immediate retry via [onRetry] (both during backoff and once
/// exhausted), and shows a Back action when the enclosing [Navigator] can pop
/// or [onBack] is provided.
class FacetdRetryPage extends StatefulWidget {
  final String mfeId;
  final Object error;
  final DateTime? nextRetryAt;
  final bool exhausted;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;
  final runtime.FacetdClock clock;

  const FacetdRetryPage({
    super.key,
    required this.mfeId,
    required this.error,
    this.nextRetryAt,
    this.exhausted = false,
    this.onRetry,
    this.onBack,
    this.clock = const runtime.SystemFacetdClock(),
  });

  @override
  State<FacetdRetryPage> createState() => _FacetdRetryPageState();
}

class _FacetdRetryPageState extends State<FacetdRetryPage> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(FacetdRetryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.nextRetryAt != widget.nextRetryAt ||
        oldWidget.exhausted != widget.exhausted) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (!widget.exhausted && widget.nextRetryAt != null) {
      final remaining = widget.nextRetryAt!.difference(widget.clock.now());
      if (remaining >= const Duration(seconds: 1)) {
        _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted) return;
          final left = widget.nextRetryAt!.difference(widget.clock.now());
          if (left <= Duration.zero) {
            _countdownTimer?.cancel();
            _countdownTimer = null;
          }
          setState(() {});
        });
      }
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = FacetdLocalizations.of(context);
    final canPop =
        widget.onBack != null || (Navigator.maybeOf(context)?.canPop() ?? false);

    String? countdownText;
    if (!widget.exhausted) {
      final target = widget.nextRetryAt;
      if (target != null) {
        final remaining = target.difference(widget.clock.now());
        countdownText = l10n.retryingInLabel(
          remaining.isNegative ? Duration.zero : remaining,
        );
      } else {
        countdownText = l10n.retryingLabel;
      }
    }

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
                    Icons.cloud_off_outlined,
                    size: 40,
                    color: colors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.loadFailedTitle(kDebugMode ? widget.mfeId : null),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    kDebugMode ? '${widget.error}' : l10n.loadFailedBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (countdownText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      countdownText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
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
                          onPressed: widget.onBack ??
                              () => Navigator.of(context).maybePop(),
                          child: Text(l10n.goBackLabel),
                        ),
                      if (widget.onRetry != null)
                        FilledButton.tonal(
                          onPressed: widget.onRetry,
                          child: Text(
                            widget.exhausted
                                ? l10n.retryLabel
                                : l10n.retryNowLabel,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
