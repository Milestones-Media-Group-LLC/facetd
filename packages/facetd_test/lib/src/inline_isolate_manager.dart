import 'dart:typed_data';

import 'package:facetd_concurrency/facetd_concurrency.dart';

/// Deterministic [IsolateManager] that executes SHA-256 hashing synchronously
/// on the calling isolate.
///
/// Avoids real isolate / `compute()` deadlocks inside `flutter test` fake-async
/// zones while keeping checksum verification identical to production.
class InlineIsolateManager extends IsolateManager {
  /// Number of [computeSha256Checksum] invocations recorded by this manager.
  int calls = 0;

  @override
  Future<String> computeSha256Checksum(Uint8List data) {
    calls++;
    return Future<String>.value(IsolateManager.sha256HexSync(data));
  }
}
