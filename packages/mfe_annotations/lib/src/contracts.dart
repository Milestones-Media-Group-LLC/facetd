/// Marker interface for all intents dispatched across the MicroContractBus.
abstract interface class MicroIntent {}

/// Marker interface for all results returned from a MicroIntent.
abstract interface class MicroResult {}

/// Marker interface for all broadcast events dispatched across the MicroContractBus.
abstract interface class MicroEvent {}

/// Marker for a contract-exported navigation address.
///
/// Final leaves under a sealed root that implements this marker export the
/// address id as `static const String nodeId` (an INV-06 route constant).
/// Dart forbids a static and an instance member of the same name, so the id
/// is the static constant rather than a getter.
abstract interface class MicroNodeAddress {}

/// Represents the final resolution of a dispatched [MicroIntent].
sealed class MicroResolution<R extends MicroResult> {
  const MicroResolution();
}

/// Represents a successful resolution of a [MicroIntent] with a result.
final class MicroCompleted<R extends MicroResult> extends MicroResolution<R> {
  final R result;

  const MicroCompleted(this.result);
}

/// Represents a cancelled resolution of a [MicroIntent] (e.g., user dismissed the flow).
final class MicroCancelled<R extends MicroResult> extends MicroResolution<R> {
  final String? reason;

  const MicroCancelled([this.reason]);
}

/// Represents a failed resolution of a [MicroIntent] (e.g., exception thrown, network error).
final class MicroFaulted<R extends MicroResult> extends MicroResolution<R> {
  final Object error;
  final StackTrace? stackTrace;

  const MicroFaulted(this.error, [this.stackTrace]);
}
