import 'dart:async';

import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';

/// No-op transport fallback on non-web platforms / VM tests.
HybridIslandTransport createBrowserIslandTransport() => _NoopIslandTransport();

final class _NoopIslandTransport implements HybridIslandTransport {
  final StreamController<String> _controller =
      StreamController<String>.broadcast();

  @override
  Stream<String> get incoming => _controller.stream;

  @override
  void send(String rawEnvelope) {}

  @override
  Future<void> close() => _controller.close();
}
