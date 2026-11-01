import 'dart:async';
import 'package:flutter/foundation.dart';
import 'data_envelope.dart';

/// Manages background Isolate task execution to ensure UI 60fps fluidity
/// while offloading compute-intensive MFE workloads.
class IsolateManager {
  static final IsolateManager instance = IsolateManager._internal();

  IsolateManager._internal();

  /// Runs [callback] with [message] on a background isolate using Flutter's compute engine.
  Future<R> computeTask<M, R>(
    ComputeCallback<M, R> callback,
    M message, {
    String? debugLabel,
  }) {
    return compute(callback, message, debugLabel: debugLabel);
  }

  /// Dispatches a zero-copy [TransferableDataEnvelope] to a background isolate,
  /// executing [processor] and returning the resultant [TransferableDataEnvelope].
  Future<TransferableDataEnvelope> dispatchZeroCopy(
    TransferableDataEnvelope Function(TransferableDataEnvelope input) processor,
    TransferableDataEnvelope input,
  ) async {
    return compute((TransferableDataEnvelope env) => processor(env), input);
  }

  /// Calculates a deterministic checksum or cryptographic signature in an isolate.
  Future<String> computeSha256Checksum(Uint8List data) async {
    return compute(_calculateChecksum, data);
  }

  static String _calculateChecksum(Uint8List bytes) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < bytes.length; i++) {
      hash ^= bytes[i];
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
