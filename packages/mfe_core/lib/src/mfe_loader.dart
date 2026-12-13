import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_runtime/mfe_runtime.dart' as runtime;

import 'micro_scope.dart';

export 'package:mfe_runtime/mfe_runtime.dart'
    show MfeIdle, MfeLoading, MfeLoadFailed, MfeLoadSignal, MfeLoadReport,
        MfeClock, SystemMfeClock, FakeMfeClock;

typedef MfeLoadState = runtime.MfeLoadState<MicroAppModule>;
typedef MfeLoaded = runtime.MfeLoaded<MicroAppModule>;

class _FlutterLoadCell extends ValueNotifier<MfeLoadState>
    implements runtime.RuntimeStateCell<MfeLoadState> {
  _FlutterLoadCell(super.value);
}

/// Flutter adapter for the shared loader. Preserves ValueListenable, typed
/// module results, and existing constructor and static defaults.
final class MfeLoader {
  MfeLoader({
    required Future<MicroAppModule> Function(String mfeId) ensureLoaded,
    runtime.MfeClock clock = const runtime.SystemMfeClock(),
    List<Duration> backoff = defaultBackoff,
    int maxAttempts = defaultMaxAttempts,
    bool Function(Object error)? retryable,
  }) : _runtime = runtime.RuntimeMfeLoader<MicroAppModule>(
         ensureLoaded: ensureLoaded,
         createStateCell: _FlutterLoadCell.new,
         clock: clock,
         backoff: backoff,
         maxAttempts: maxAttempts,
         retryable: retryable,
       );

  static const List<Duration> defaultBackoff =
      runtime.RuntimeMfeLoader.defaultBackoff;
  static const int defaultMaxAttempts = runtime.RuntimeMfeLoader.defaultMaxAttempts;

  final runtime.RuntimeMfeLoader<MicroAppModule> _runtime;

  Stream<runtime.MfeLoadReport> get reports => _runtime.reports;

  bool autoRetryPending(String mfeId) => _runtime.autoRetryPending(mfeId);

  bool isRetryable(Object error) => _runtime.isRetryable(error);

  ValueListenable<MfeLoadState> stateOf(String mfeId) =>
      _runtime.stateOf(mfeId) as _FlutterLoadCell;

  Future<void> load(
    String mfeId, {
    MfeLoadPolicy policy = MfeLoadPolicy.onDemand,
  }) => _runtime.load(mfeId, policy: policy);

  Future<void> retryNow(String mfeId) => _runtime.retryNow(mfeId);

  Future<void> prefetchNear(List<String> mfeIds, {int k = 1}) =>
      _runtime.prefetchNear(mfeIds, k: k);

  void dispose() => _runtime.dispose();
}

/// Shown while a chunk load has failed. A scheduled retry has no button;
/// an exhausted one does.
class MfeRetryPage extends StatelessWidget {
  final String mfeId;
  final Object error;
  final DateTime? nextRetryAt;
  final bool exhausted;
  final VoidCallback? onRetry;

  const MfeRetryPage({super.key, 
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
