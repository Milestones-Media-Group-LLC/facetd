import 'package:meta/meta.dart';

/// A fault trapped by a `MicroBoundary`.
@immutable
class MicroFaultReport {
  /// Id of the faulting MFE (`@MicroFrontend` id), when known.
  final String? mfeId;

  /// Route pattern the boundary mounts, e.g. `/catalog/product/:productId`.
  final String? route;

  /// Concrete location of the enclosing route, e.g. `/checkout/c-1?fault=true`.
  final String? location;

  final Object error;
  final StackTrace stackTrace;

  /// How many times the user pressed Retry on this boundary before this fault
  /// (`0` for the first mount).
  final int retryCount;

  final DateTime timestamp;

  const MicroFaultReport({
    required this.error,
    required this.stackTrace,
    required this.retryCount,
    required this.timestamp,
    this.mfeId,
    this.route,
    this.location,
  });

  @override
  String toString() =>
      'MicroFaultReport(${mfeId ?? '?'} ${location ?? route ?? '?'} '
      'retry=$retryCount: $error)';
}

/// Receives every fault trapped by a `MicroBoundary` whose scope (or an
/// ancestor scope) registers it: `rootScope.registerSingleton<MicroFaultReporter>(...)`.
/// Called after the faulting frame, once per fault.
abstract interface class MicroFaultReporter {
  void report(MicroFaultReport report);
}

