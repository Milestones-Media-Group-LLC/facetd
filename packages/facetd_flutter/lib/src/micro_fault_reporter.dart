import 'package:flutter/foundation.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show MicroFaultReport, MicroFaultReporter;

/// Keeps the latest [capacity] reports in memory and notifies listeners,
/// for dashboards and tests.
class InMemoryFaultReporter extends ChangeNotifier
    implements MicroFaultReporter {
  final int capacity;
  final List<MicroFaultReport> _reports = <MicroFaultReport>[];

  InMemoryFaultReporter({this.capacity = 100})
    : assert(capacity > 0, 'capacity must be positive');

  /// Reports, oldest first.
  List<MicroFaultReport> get reports => List.unmodifiable(_reports);

  @override
  void report(MicroFaultReport report) {
    _reports.add(report);
    if (_reports.length > capacity) _reports.removeAt(0);
    notifyListeners();
  }
}
