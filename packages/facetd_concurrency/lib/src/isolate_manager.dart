import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'data_envelope.dart';

/// Manages background Isolate task execution to ensure UI 60fps fluidity
/// while offloading compute-intensive MFE workloads.
class IsolateManager {
  /// Process-wide default manager.
  static final IsolateManager instance = IsolateManager();

  final bool _inline;

  /// Creates a manager. Prefer [instance] in production; see
  /// [IsolateManager.inline] for deterministic inline execution in tests.
  IsolateManager() : _inline = false;

  /// Creates a manager that executes all tasks inline on the calling isolate
  /// without spawning a background isolate.
  ///
  /// Useful for deterministic tests under `fake_async` or `WidgetTester` where
  /// spawning real isolates introduces non-deterministic scheduling.
  IsolateManager.inline() : _inline = true;

  /// Runs [callback] with [message] on a background isolate using Flutter's compute engine.
  ///
  /// **[callback] must be a top-level function or a `static` method.** It is
  /// sent to another isolate, so instance methods and closures that capture
  /// `this` or local state cannot be serialized and will fail at runtime with
  /// an "Illegal argument in isolate message" error. Likewise, [message] and
  /// the returned value must be isolate-sendable (primitives, collections of
  /// them, [TransferableTypedData], or `@pragma('vm:isolate-unsendable')`-free
  /// objects).
  Future<R> computeTask<M, R>(
    ComputeCallback<M, R> callback,
    M message, {
    String? debugLabel,
  }) async {
    if (_inline) {
      return await callback(message);
    }
    return compute(callback, message, debugLabel: debugLabel);
  }

  /// Dispatches a zero-copy [TransferableDataEnvelope] to a background isolate,
  /// executing [processor] and returning the resultant [TransferableDataEnvelope].
  ///
  /// [processor] must be a top-level function or `static` method (see
  /// [computeTask]), and [input] must not have been materialized yet.
  Future<TransferableDataEnvelope> dispatchZeroCopy(
    TransferableDataEnvelope Function(TransferableDataEnvelope input) processor,
    TransferableDataEnvelope input,
  ) async {
    if (_inline) {
      return processor(input);
    }
    return compute((TransferableDataEnvelope env) => processor(env), input);
  }

  /// Computes the SHA-256 digest of [data] in a background isolate and returns
  /// it as a 64-character lowercase hex string (uses `package:crypto`).
  Future<String> computeSha256Checksum(Uint8List data) async {
    if (_inline) {
      return _sha256Hex(data);
    }
    return compute(_sha256Hex, data, debugLabel: 'IsolateManager.sha256');
  }

  /// Computes a fast, non-cryptographic 32-bit FNV-1a hash of [data] in a
  /// background isolate, returned as an 8-character lowercase hex string.
  ///
  /// Suitable for cache keys and change detection only; it offers no
  /// collision resistance and must not be used for integrity or security.
  Future<String> computeFnv1aHash(Uint8List data) async {
    if (_inline) {
      return _fnv1aHex(data);
    }
    return compute(_fnv1aHex, data, debugLabel: 'IsolateManager.fnv1a');
  }

  /// Computes the SHA-256 hex digest of [bytes] synchronously on the calling
  /// isolate. Useful for verification of small payloads and for inline test
  /// doubles of [computeSha256Checksum].
  static String sha256HexSync(Uint8List bytes) => _sha256Hex(bytes);

  static String _sha256Hex(Uint8List bytes) => sha256.convert(bytes).toString();

  static String _fnv1aHex(Uint8List bytes) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < bytes.length; i++) {
      hash ^= bytes[i];
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
