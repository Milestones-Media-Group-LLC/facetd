import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show
        MicroSpanOutcome,
        MicroTraceSpan,
        MicroTelemetrySink,
        MicroTraceInterceptor,
        DeveloperTimelineSink;

/// Bounded in-memory sink (ring buffer of the latest [capacity] spans plus
/// per-type event counts) with latency percentiles; notifies listeners on
/// every record so dashboards can rebuild.
class InMemoryTelemetrySink extends ChangeNotifier
    implements MicroTelemetrySink {
  final int capacity;
  final ListQueue<MicroTraceSpan> _spans = ListQueue<MicroTraceSpan>();
  final Map<String, int> _eventCounts = <String, int>{};

  InMemoryTelemetrySink({this.capacity = 256})
    : assert(capacity > 0, 'capacity must be positive');

  /// Recorded spans, oldest first.
  List<MicroTraceSpan> get spans => List.unmodifiable(_spans);

  /// Fired event counts keyed by event type name.
  Map<String, int> get eventCounts => Map.unmodifiable(_eventCounts);

  /// Span counts per outcome (every outcome present, possibly `0`).
  Map<MicroSpanOutcome, int> get outcomeCounts => {
    for (final outcome in MicroSpanOutcome.values)
      outcome: _spans.where((s) => s.outcome == outcome).length,
  };

  /// Nearest-rank [percentile] (0–100) of the buffered span durations, or
  /// `null` when nothing was recorded.
  Duration? latencyPercentile(double percentile) {
    assert(percentile >= 0 && percentile <= 100);
    if (_spans.isEmpty) return null;
    final sorted = _spans.map((s) => s.duration).toList()..sort();
    final rank = (percentile / 100 * sorted.length).ceil().clamp(
      1,
      sorted.length,
    );
    return sorted[rank - 1];
  }

  Duration? get p50 => latencyPercentile(50);

  Duration? get p95 => latencyPercentile(95);

  @override
  void recordSpan(MicroTraceSpan span) {
    _spans.addLast(span);
    while (_spans.length > capacity) {
      _spans.removeFirst();
    }
    notifyListeners();
  }

  @override
  void recordEvent(MicroEvent event) {
    _eventCounts.update(
      event.runtimeType.toString(),
      (n) => n + 1,
      ifAbsent: () => 1,
    );
    notifyListeners();
  }

  /// Drops every span and event count.
  void clear() {
    _spans.clear();
    _eventCounts.clear();
    notifyListeners();
  }
}
