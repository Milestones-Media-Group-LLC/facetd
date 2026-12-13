import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart' as runtime;

import 'micro_scope.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show
        FacetdIdle,
        FacetdLoading,
        FacetdLoadFailed,
        FacetdLoadSignal,
        FacetdLoadReport,
        FacetdClock,
        SystemFacetdClock,
        FakeFacetdClock;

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
  }) : _runtime = runtime.RuntimeFacetdLoader<MicroAppModule>(
         ensureLoaded: ensureLoaded,
         createStateCell: _FlutterLoadCell.new,
         clock: clock,
         backoff: backoff,
         maxAttempts: maxAttempts,
         retryable: retryable,
       );

  static const List<Duration> defaultBackoff =
      runtime.RuntimeFacetdLoader.defaultBackoff;
  static const int defaultMaxAttempts =
      runtime.RuntimeFacetdLoader.defaultMaxAttempts;

  final runtime.RuntimeFacetdLoader<MicroAppModule> _runtime;

  Stream<runtime.FacetdLoadReport> get reports => _runtime.reports;

  bool autoRetryPending(String mfeId) => _runtime.autoRetryPending(mfeId);

  bool isRetryable(Object error) => _runtime.isRetryable(error);

  ValueListenable<FacetdLoadState> stateOf(String mfeId) =>
      _runtime.stateOf(mfeId) as _FlutterLoadCell;

  Future<void> load(
    String mfeId, {
    FacetdLoadPolicy policy = FacetdLoadPolicy.onDemand,
  }) => _runtime.load(mfeId, policy: policy);

  Future<void> retryNow(String mfeId) => _runtime.retryNow(mfeId);

  Future<void> prefetchNear(List<String> mfeIds, {int k = 1}) =>
      _runtime.prefetchNear(mfeIds, k: k);

  void dispose() => _runtime.dispose();
}

/// Shown while a chunk load has failed. A scheduled retry has no button;
/// an exhausted one does.
class FacetdRetryPage extends StatelessWidget {
  final String mfeId;
  final Object error;
  final DateTime? nextRetryAt;
  final bool exhausted;
  final VoidCallback? onRetry;

  const FacetdRetryPage({
    super.key,
    required this.mfeId,
    required this.error,
    this.nextRetryAt,
    this.exhausted = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Couldn't load $mfeId", style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(
                kDebugMode
                    ? '$error'
                    : 'Check your connection, then try again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              if (!exhausted) const Text('Retrying…'),
              if (exhausted && onRetry != null)
                TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}
