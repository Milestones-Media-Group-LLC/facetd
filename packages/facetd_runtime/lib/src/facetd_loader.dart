import 'dart:async';
import 'dart:collection';

import 'package:facetd_core/facetd_core.dart';

import 'facetd_load_errors.dart';
import 'runtime_value.dart';

/// Load progress for one MFE. The loading page, retry loop, and load
/// reports all switch on this.
sealed class FacetdLoadState<M extends Object> {
  const FacetdLoadState();
}

/// No load has been requested, or the previous attempt was not started.
final class FacetdIdle extends FacetdLoadState<Never> {
  const FacetdIdle();
}

/// [attempt] is 1-based.
final class FacetdLoading extends FacetdLoadState<Never> {
  final int attempt;

  const FacetdLoading(this.attempt);
}

/// [ensureLoaded] returned. The registry has registered the module.
final class FacetdLoaded<M extends Object> extends FacetdLoadState<M> {
  final M module;

  const FacetdLoaded(this.module);
}

/// The last attempt failed. [nextRetryAt] is when the next attempt starts,
/// or "now" when automatic retries are exhausted.
final class FacetdLoadFailed extends FacetdLoadState<Never> {
  final Object error;
  final DateTime nextRetryAt;

  const FacetdLoadFailed(this.error, this.nextRetryAt);
}

/// One observation on the load path.
enum FacetdLoadSignal { started, failed, succeeded, exhausted }

/// A single loader transition. `failed` still has a retry armed;
/// `exhausted` does not.
final class FacetdLoadReport {
  final String mfeId;
  final FacetdLoadSignal signal;
  final int attempt;
  final DateTime at;
  final FacetdLoadPolicy policy;
  final Object? error;
  final DateTime? nextRetryAt;

  const FacetdLoadReport({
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
abstract interface class FacetdClock {
  DateTime now();

  Future<void> delay(Duration duration);
}

/// Wall clock. Backoff uses [Future.delayed].
final class SystemFacetdClock implements FacetdClock {
  const SystemFacetdClock();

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
final class FakeFacetdClock implements FacetdClock {
  FakeFacetdClock(this._now);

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
/// [FacetdLoadPolicy.prefetchWhenIdle] waits until no on-demand or eager load
/// is in flight, and yields the queue to those. An on-demand load of a
/// queued id starts immediately.
final class RuntimeFacetdLoader<M extends Object> {
  RuntimeFacetdLoader({
    required this._ensureLoaded,
    RuntimeStateCell<FacetdLoadState<M>> Function(FacetdLoadState<M>)?
    createStateCell,
    this._clock = const SystemFacetdClock(),
    List<Duration> backoff = defaultBackoff,
    this._maxAttempts = defaultMaxAttempts,
    bool Function(Object error)? retryable,
    this._attemptTimeout,
    this._graceDelay = Duration.zero,
  }) : _createStateCell =
           createStateCell ?? RuntimeValue<FacetdLoadState<M>>.new,
       _backoff = List<Duration>.unmodifiable(backoff),
       _retryable = retryable ?? _defaultRetryable;

  static const List<Duration> defaultBackoff = <Duration>[
    Duration(milliseconds: 200),
    Duration(milliseconds: 400),
    Duration(milliseconds: 800),
  ];

  static const int defaultMaxAttempts = 4;

  static bool _defaultRetryable(Object error) =>
      error is! FacetdIncompatibleContractException &&
      error is! UnknownFacetdException;

  final Future<M> Function(String mfeId) _ensureLoaded;
  final RuntimeStateCell<FacetdLoadState<M>> Function(FacetdLoadState<M>)
  _createStateCell;
  final FacetdClock _clock;
  final List<Duration> _backoff;
  final int _maxAttempts;
  final bool Function(Object error) _retryable;
  final Duration? _attemptTimeout;
  final Duration _graceDelay;

  /// Optional per-attempt timeout enforced on [_ensureLoaded].
  Duration? get attemptTimeout => _attemptTimeout;

  /// Delay before showing a loading indicator for fast deferred loads.
  Duration get graceDelay => _graceDelay;

  /// Clock used for backoff and timeout calculations.
  FacetdClock get clock => _clock;

  final StreamController<FacetdLoadReport> _reports =
      StreamController<FacetdLoadReport>.broadcast(sync: true);
  final Map<String, RuntimeStateCell<FacetdLoadState<M>>> _states =
      <String, RuntimeStateCell<FacetdLoadState<M>>>{};
  final Map<String, Completer<void>> _gates = <String, Completer<void>>{};
  final Map<String, Future<void>> _inflight = <String, Future<void>>{};
  final Map<String, Completer<void>> _backoffWakeups =
      <String, Completer<void>>{};
  final Map<String, Timer> _backoffTimers = <String, Timer>{};
  final Map<String, Timer> _attemptTimers = <String, Timer>{};
  final ListQueue<String> _prefetch = ListQueue<String>();
  final Set<String> _armed = <String>{};

  String? _prefetching;
  int _immediate = 0;
  bool _prefetchPumpScheduled = false;
  bool _disposed = false;

  Stream<FacetdLoadReport> get reports => _reports.stream;

  /// True while a backoff timer for [mfeId] has not fired yet.
  bool autoRetryPending(String mfeId) => _armed.contains(mfeId);

  bool isRetryable(Object error) => _retryable(error);

  RuntimeStateCell<FacetdLoadState<M>> stateOf(String mfeId) =>
      _notifier(mfeId);

  RuntimeStateCell<FacetdLoadState<M>> _notifier(String mfeId) =>
      _states.putIfAbsent(mfeId, () => _createStateCell(const FacetdIdle()));

  /// Loads [mfeId]. On-demand and eager start now and preempt the prefetch
  /// queue. Prefetch runs one at a time, only while no immediate load is
  /// in flight. Concurrent callers share one attempt.
  Future<void> load(
    String mfeId, {
    FacetdLoadPolicy policy = FacetdLoadPolicy.onDemand,
  }) {
    if (_disposed) {
      return Future<void>.error(StateError('FacetdLoader disposed.'));
    }
    final current = _states[mfeId]?.value;
    if (current is FacetdLoaded<M>) return Future<void>.value();
    if (_inflight.containsKey(mfeId)) {
      if (policy != FacetdLoadPolicy.prefetchWhenIdle &&
          _prefetching == mfeId) {
        _wakeBackoff(mfeId);
      }
      return _gate(mfeId);
    }

    if (policy == FacetdLoadPolicy.prefetchWhenIdle) {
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
      return Future<void>.error(StateError('FacetdLoader disposed.'));
    }
    final current = _states[mfeId]?.value;
    if (current is FacetdLoaded<M>) return Future<void>.value();
    if (_inflight.containsKey(mfeId)) {
      _wakeBackoff(mfeId);
      return _gate(mfeId);
    }
    return load(mfeId, policy: FacetdLoadPolicy.onDemand);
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
  Future<void> prefetchNear(List<String> mfeIds, {int k = 1}) async {
    if (_disposed || k <= 0 || mfeIds.isEmpty) return;
    final take = mfeIds.take(k).toList();
    final futures = <Future<void>>[];
    for (final id in take) {
      futures.add(
        load(id, policy: FacetdLoadPolicy.prefetchWhenIdle).catchError((_) {}),
      );
    }
    await Future.wait(futures);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _armed.clear();
    for (final timer in _backoffTimers.values) {
      timer.cancel();
    }
    _backoffTimers.clear();
    for (final timer in _attemptTimers.values) {
      timer.cancel();
    }
    _attemptTimers.clear();
    for (final wakeup in _backoffWakeups.values) {
      if (!wakeup.isCompleted) wakeup.complete();
    }
    _backoffWakeups.clear();
    _prefetch.clear();
    for (final gate in _gates.values) {
      if (!gate.isCompleted) {
        gate.completeError(StateError('FacetdLoader disposed.'));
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
    final future = _run(mfeId, FacetdLoadPolicy.prefetchWhenIdle);
    _inflight[mfeId] = future;
    future.whenComplete(() {
      if (_prefetching == mfeId) _prefetching = null;
      if (identical(_inflight[mfeId], future)) _inflight.remove(mfeId);
      _pumpPrefetch();
    });
  }

  void _beginImmediate(String mfeId, FacetdLoadPolicy policy) {
    _immediate++;
    final future = _run(mfeId, policy);
    _inflight[mfeId] = future;
    future.whenComplete(() {
      _immediate--;
      if (identical(_inflight[mfeId], future)) _inflight.remove(mfeId);
      _pumpPrefetch();
    });
  }

  Future<void> _run(String mfeId, FacetdLoadPolicy policy) async {
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      if (_disposed) return;
      _publish(mfeId, FacetdLoading(attempt));
      _emit(
        FacetdLoadReport(
          mfeId: mfeId,
          signal: FacetdLoadSignal.started,
          attempt: attempt,
          at: _clock.now(),
          policy: policy,
        ),
      );
      try {
        final module = await _loadWithTimeout(mfeId);
        if (_disposed) return;
        _armed.remove(mfeId);
        _publish(mfeId, FacetdLoaded<M>(module));
        _emit(
          FacetdLoadReport(
            mfeId: mfeId,
            signal: FacetdLoadSignal.succeeded,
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
          _publish(mfeId, FacetdLoadFailed(error, at));
          _emit(
            FacetdLoadReport(
              mfeId: mfeId,
              signal: FacetdLoadSignal.exhausted,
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
        _publish(mfeId, FacetdLoadFailed(error, next));
        _emit(
          FacetdLoadReport(
            mfeId: mfeId,
            signal: FacetdLoadSignal.failed,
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
          _waitBackoff(mfeId, wait),
          wakeup.future,
        ]);
        _backoffTimers.remove(mfeId)?.cancel();
        if (identical(_backoffWakeups[mfeId], wakeup)) {
          _backoffWakeups.remove(mfeId);
        }
        _armed.remove(mfeId);
      }
    }
  }

  Future<M> _loadWithTimeout(String mfeId) {
    final timeout = _attemptTimeout;
    if (timeout == null) return _ensureLoaded(mfeId);
    final Future<M> loadFuture;
    try {
      loadFuture = _ensureLoaded(mfeId);
    } catch (error, stack) {
      return Future<M>.error(error, stack);
    }
    final completer = Completer<M>();
    final clock = _clock;
    final due = clock.now().add(timeout);
    _attemptTimers[mfeId]?.cancel();
    late final Timer timer;
    void cancelOwnTimer() {
      timer.cancel();
      if (identical(_attemptTimers[mfeId], timer)) {
        _attemptTimers.remove(mfeId);
      }
    }

    timer = Timer(timeout, () {
      if (identical(_attemptTimers[mfeId], timer)) {
        _attemptTimers.remove(mfeId);
      }
      if (clock is FakeFacetdClock && due.isAfter(clock._now)) {
        clock._now = due;
      }
      if (!completer.isCompleted) {
        completer.completeError(
          TimeoutException(
            'Loading "$mfeId" timed out after $timeout',
            timeout,
          ),
          StackTrace.current,
        );
      }
    });
    _attemptTimers[mfeId] = timer;
    loadFuture.then(
      (module) {
        cancelOwnTimer();
        if (!completer.isCompleted) completer.complete(module);
      },
      onError: (Object error, StackTrace stack) {
        cancelOwnTimer();
        if (!completer.isCompleted) completer.completeError(error, stack);
      },
    );
    return completer.future;
  }

  Future<void> _waitBackoff(String mfeId, Duration wait) {
    final clock = _clock;
    if (clock is SystemFacetdClock) {
      final completer = Completer<void>();
      final effectiveWait = wait <= Duration.zero ? Duration.zero : wait;
      _backoffTimers[mfeId]?.cancel();
      _backoffTimers[mfeId] = Timer(effectiveWait, () {
        if (!completer.isCompleted) completer.complete();
      });
      return completer.future;
    }
    if (clock is FakeFacetdClock) {
      final completer = Completer<void>();
      final due = clock.now().add(wait);
      _backoffTimers[mfeId]?.cancel();
      _backoffTimers[mfeId] = Timer(wait, () {
        if (due.isAfter(clock._now)) clock._now = due;
        if (!completer.isCompleted) completer.complete();
      });
      return completer.future;
    }
    return clock.delay(wait);
  }

  Duration _backoffFor(int failedAttempt) {
    if (_backoff.isEmpty) return Duration.zero;
    final index = failedAttempt - 1;
    if (index >= _backoff.length) return _backoff.last;
    return _backoff[index];
  }

  void _publish(String mfeId, FacetdLoadState<M> state) {
    if (_disposed) return;
    _notifier(mfeId).value = state;
  }

  void _emit(FacetdLoadReport report) {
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
