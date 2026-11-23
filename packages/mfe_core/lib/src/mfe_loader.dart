import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

import 'micro_federation_registry.dart';
import 'micro_scope.dart';

/// Load progress for one MFE. The loading page, retry loop, and load
/// reports all switch on this.
sealed class MfeLoadState {
  const MfeLoadState();
}

/// No load has been requested, or the previous attempt was not started.
final class MfeIdle extends MfeLoadState {
  const MfeIdle();
}

/// [attempt] is 1-based.
final class MfeLoading extends MfeLoadState {
  final int attempt;

  const MfeLoading(this.attempt);
}

/// [ensureLoaded] returned. The registry has registered the module.
final class MfeLoaded extends MfeLoadState {
  final MicroAppModule module;

  const MfeLoaded(this.module);
}

/// The last attempt failed. [nextRetryAt] is when the next attempt starts,
/// or "now" when automatic retries are exhausted.
final class MfeLoadFailed extends MfeLoadState {
  final Object error;
  final DateTime nextRetryAt;

  const MfeLoadFailed(this.error, this.nextRetryAt);
}

/// One observation on the load path.
enum MfeLoadSignal { started, failed, succeeded, exhausted }

/// A single loader transition. `failed` still has a retry armed;
/// `exhausted` does not.
final class MfeLoadReport {
  final String mfeId;
  final MfeLoadSignal signal;
  final int attempt;
  final DateTime at;
  final MfeLoadPolicy policy;
  final Object? error;
  final DateTime? nextRetryAt;

  const MfeLoadReport({
    required this.mfeId,
    required this.signal,
    required this.attempt,
    required this.at,
    required this.policy,
    this.error,
    this.nextRetryAt,
  });
}

/// Time source for backoff. [delay] must schedule a timer so `FakeAsync`
/// (and `WidgetTester.pump`) can drive retries without a wall clock.
abstract interface class MfeClock {
  DateTime now();

  Future<void> delay(Duration duration);
}

/// Wall clock. Backoff uses [Future.delayed].
final class SystemMfeClock implements MfeClock {
  const SystemMfeClock();

  @override
  DateTime now() => DateTime.now();

  @override
  Future<void> delay(Duration duration) {
    if (duration <= Duration.zero) return Future<void>.delayed(Duration.zero);
    return Future<void>.delayed(duration);
  }
}

/// Deterministic clock. [now] jumps to each delay's deadline when that
/// delay's timer fires, so `FakeAsync.elapse` is the only way time moves.
final class FakeMfeClock implements MfeClock {
  FakeMfeClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  @override
  Future<void> delay(Duration duration) {
    final due = _now.add(duration);
    return Future<void>.delayed(duration, () {
      if (due.isAfter(_now)) _now = due;
    });
  }
}

/// Retry/backoff and the prefetch queue. [ensureLoaded] stays the choke
/// point (single-flight, contract checks, exactly-once `registerOnBus`).
///
/// [MfeLoadPolicy.prefetchWhenIdle] waits until no on-demand or eager load
/// is in flight, and yields the queue to those. An on-demand load of a
/// queued id starts immediately.
final class MfeLoader {
  MfeLoader({
    required Future<MicroAppModule> Function(String mfeId) ensureLoaded,
    MfeClock clock = const SystemMfeClock(),
    List<Duration> backoff = defaultBackoff,
    int maxAttempts = defaultMaxAttempts,
    bool Function(Object error)? retryable,
  }) : _ensureLoaded = ensureLoaded,
       _clock = clock,
       _backoff = List<Duration>.unmodifiable(backoff),
       _maxAttempts = maxAttempts,
       _retryable = retryable ?? _defaultRetryable;

  static const List<Duration> defaultBackoff = <Duration>[
    Duration(milliseconds: 200),
    Duration(milliseconds: 400),
    Duration(milliseconds: 800),
  ];

  static const int defaultMaxAttempts = 4;

  static bool _defaultRetryable(Object error) =>
      error is! MfeIncompatibleContractException &&
      error is! UnknownMfeException;

  final Future<MicroAppModule> Function(String mfeId) _ensureLoaded;
  final MfeClock _clock;
  final List<Duration> _backoff;
  final int _maxAttempts;
  final bool Function(Object error) _retryable;

  final StreamController<MfeLoadReport> _reports =
      StreamController<MfeLoadReport>.broadcast(sync: true);
  final Map<String, ValueNotifier<MfeLoadState>> _states =
      <String, ValueNotifier<MfeLoadState>>{};
  final Map<String, Completer<void>> _gates = <String, Completer<void>>{};
  final Map<String, Future<void>> _inflight = <String, Future<void>>{};
  final Map<String, Completer<void>> _backoffWakeups =
      <String, Completer<void>>{};
  final ListQueue<String> _prefetch = ListQueue<String>();
  final Set<String> _armed = <String>{};

  String? _prefetching;
  int _immediate = 0;
  bool _prefetchPumpScheduled = false;
  bool _disposed = false;

  Stream<MfeLoadReport> get reports => _reports.stream;

  /// True while a backoff timer for [mfeId] has not fired yet.
  bool autoRetryPending(String mfeId) => _armed.contains(mfeId);

  bool isRetryable(Object error) => _retryable(error);

  ValueListenable<MfeLoadState> stateOf(String mfeId) => _notifier(mfeId);

  ValueNotifier<MfeLoadState> _notifier(String mfeId) => _states.putIfAbsent(
    mfeId,
    () => ValueNotifier<MfeLoadState>(const MfeIdle()),
  );

  /// Loads [mfeId]. On-demand and eager start now and preempt the prefetch
  /// queue. Prefetch runs one at a time, only while no immediate load is
  /// in flight. Concurrent callers share one attempt.
  Future<void> load(
    String mfeId, {
    MfeLoadPolicy policy = MfeLoadPolicy.onDemand,
  }) {
    if (_disposed) {
      return Future<void>.error(StateError('MfeLoader disposed.'));
    }
    final current = _states[mfeId]?.value;
    if (current is MfeLoaded) return Future<void>.value();
    if (_inflight.containsKey(mfeId)) {
      if (policy != MfeLoadPolicy.prefetchWhenIdle && _prefetching == mfeId) {
        _wakeBackoff(mfeId);
      }
      return _gate(mfeId);
    }

    if (policy == MfeLoadPolicy.prefetchWhenIdle) {
      if (_prefetching == mfeId || _prefetch.contains(mfeId)) {
        return _gate(mfeId);
      }
      _prefetch.add(mfeId);
      final future = _gate(mfeId);
      _pumpPrefetch();
      return future;
    }

    _prefetch.remove(mfeId);
    final future = _gate(mfeId);
    _beginImmediate(mfeId, policy);
    return future;
  }

  /// Immediately retries [mfeId], waking any armed backoff wait without
  /// waiting out the remaining delay. If [mfeId] is already loaded, returns
  /// immediately; if no load is in flight, starts a fresh `onDemand` load.
  Future<void> retryNow(String mfeId) {
    if (_disposed) {
      return Future<void>.error(StateError('MfeLoader disposed.'));
    }
    final current = _states[mfeId]?.value;
    if (current is MfeLoaded) return Future<void>.value();
    if (_inflight.containsKey(mfeId)) {
      _wakeBackoff(mfeId);
      return _gate(mfeId);
    }
    return load(mfeId, policy: MfeLoadPolicy.onDemand);
  }

  void _wakeBackoff(String mfeId) {
    final wakeup = _backoffWakeups.remove(mfeId);
    if (wakeup != null && !wakeup.isCompleted) {
      wakeup.complete();
    }
  }

  /// Prefetches the next [k] MFEs from [mfeIds] in parallel (subject to the
  /// existing single-flight and on-demand preemption rules). Used by deep-link
  /// resolution to warm the chain ahead of the primary load.
  ///
  /// Failed prefetches do not fail the caller; they are best-effort.
  Future<void> prefetchNear(
    List<String> mfeIds, {
    int k = 1,
  }) async {
    if (_disposed || k <= 0 || mfeIds.isEmpty) return;
    final take = mfeIds.take(k).toList();
    final futures = <Future<void>>[];
    for (final id in take) {
      futures.add(
        load(id, policy: MfeLoadPolicy.prefetchWhenIdle).catchError((_) {}),
      );
    }
    await Future.wait(futures);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _armed.clear();
    for (final wakeup in _backoffWakeups.values) {
      if (!wakeup.isCompleted) wakeup.complete();
    }
    _backoffWakeups.clear();
    _prefetch.clear();
    for (final gate in _gates.values) {
      if (!gate.isCompleted) {
        gate.completeError(StateError('MfeLoader disposed.'));
      }
    }
    _gates.clear();
    for (final notifier in _states.values) {
      notifier.dispose();
    }
    _states.clear();
    if (!_reports.isClosed) _reports.close();
  }

  Future<void> _gate(String mfeId) =>
      _gates.putIfAbsent(mfeId, Completer<void>.new).future;

  void _pumpPrefetch() {
    if (_prefetchPumpScheduled || _prefetching != null || _immediate > 0) {
      return;
    }
    if (_prefetch.isEmpty || _disposed) return;
    _prefetchPumpScheduled = true;
    _clock.delay(Duration.zero).then((_) {
      _prefetchPumpScheduled = false;
      if (_disposed || _prefetching != null || _immediate > 0) return;
      if (_prefetch.isEmpty) return;
      _startPrefetch(_prefetch.removeFirst());
    });
  }

  void _startPrefetch(String mfeId) {
    _prefetching = mfeId;
    final future = _run(mfeId, MfeLoadPolicy.prefetchWhenIdle);
    _inflight[mfeId] = future;
    future.whenComplete(() {
      if (_prefetching == mfeId) _prefetching = null;
      if (identical(_inflight[mfeId], future)) _inflight.remove(mfeId);
      _pumpPrefetch();
    });
  }

  void _beginImmediate(String mfeId, MfeLoadPolicy policy) {
    _immediate++;
    final future = _run(mfeId, policy);
    _inflight[mfeId] = future;
    future.whenComplete(() {
      _immediate--;
      if (identical(_inflight[mfeId], future)) _inflight.remove(mfeId);
      _pumpPrefetch();
    });
  }

  Future<void> _run(String mfeId, MfeLoadPolicy policy) async {
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      if (_disposed) return;
      _publish(mfeId, MfeLoading(attempt));
      _emit(
        MfeLoadReport(
          mfeId: mfeId,
          signal: MfeLoadSignal.started,
          attempt: attempt,
          at: _clock.now(),
          policy: policy,
        ),
      );
      try {
        final module = await _ensureLoaded(mfeId);
        if (_disposed) return;
        _armed.remove(mfeId);
        _publish(mfeId, MfeLoaded(module));
        _emit(
          MfeLoadReport(
            mfeId: mfeId,
            signal: MfeLoadSignal.succeeded,
            attempt: attempt,
            at: _clock.now(),
            policy: policy,
          ),
        );
        _succeed(mfeId);
        return;
      } catch (error, stack) {
        if (_disposed) return;
        final giveUp = !_retryable(error) || attempt >= _maxAttempts;
        if (giveUp) {
          _armed.remove(mfeId);
          final at = _clock.now();
          _publish(mfeId, MfeLoadFailed(error, at));
          _emit(
            MfeLoadReport(
              mfeId: mfeId,
              signal: MfeLoadSignal.exhausted,
              attempt: attempt,
              at: at,
              policy: policy,
              error: error,
              nextRetryAt: at,
            ),
          );
          _fail(mfeId, error, stack);
          return;
        }
        final wait = _backoffFor(attempt);
        final next = _clock.now().add(wait);
        _armed.add(mfeId);
        _publish(mfeId, MfeLoadFailed(error, next));
        _emit(
          MfeLoadReport(
            mfeId: mfeId,
            signal: MfeLoadSignal.failed,
            attempt: attempt,
            at: _clock.now(),
            policy: policy,
            error: error,
            nextRetryAt: next,
          ),
        );
        final wakeup = Completer<void>();
        _backoffWakeups[mfeId] = wakeup;
        await Future.any<void>(<Future<void>>[
          _clock.delay(wait),
          wakeup.future,
        ]);
        if (identical(_backoffWakeups[mfeId], wakeup)) {
          _backoffWakeups.remove(mfeId);
        }
        _armed.remove(mfeId);
      }
    }
  }

  Duration _backoffFor(int failedAttempt) {
    if (_backoff.isEmpty) return Duration.zero;
    final index = failedAttempt - 1;
    if (index >= _backoff.length) return _backoff.last;
    return _backoff[index];
  }

  void _publish(String mfeId, MfeLoadState state) {
    if (_disposed) return;
    _notifier(mfeId).value = state;
  }

  void _emit(MfeLoadReport report) {
    if (_disposed || _reports.isClosed) return;
    _reports.add(report);
  }

  void _succeed(String mfeId) {
    final gate = _gates.remove(mfeId);
    if (gate != null && !gate.isCompleted) gate.complete();
  }

  void _fail(String mfeId, Object error, StackTrace stack) {
    final gate = _gates.remove(mfeId);
    if (gate != null && !gate.isCompleted) gate.completeError(error, stack);
  }
}

/// Shown while a chunk load has failed. A scheduled retry has no button;
/// an exhausted one does.
class MfeRetryPage extends StatelessWidget {
  final String mfeId;
  final Object error;
  final DateTime? nextRetryAt;
  final bool exhausted;
  final VoidCallback? onRetry;

  const MfeRetryPage({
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
              Text('$error', textAlign: TextAlign.center),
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
