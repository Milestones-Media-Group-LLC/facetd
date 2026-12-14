import 'dart:async';

/// Raw string-frame transport connecting the Jaspr host shell and a deferred
/// Flutter Web MFE island (backed by `window.postMessage` in browsers or
/// [InMemoryIslandTransportPair] in deterministic tests).
abstract interface class HybridIslandTransport {
  /// Stream of incoming serialized JSON envelope frames from the peer.
  Stream<String> get incoming;

  /// Sends a serialized JSON envelope frame to the peer.
  void send(String rawEnvelope);

  /// Releases transport resources.
  Future<void> close();
}

/// Deterministic in-memory transport pair connecting a shell endpoint and an
/// island endpoint over raw JSON strings (verifying full serialization and
/// deserialization without sharing Dart object references).
final class InMemoryIslandTransportPair {
  InMemoryIslandTransportPair() {
    _shellToIsland = StreamController<String>.broadcast();
    _islandToShell = StreamController<String>.broadcast();
    shell = _ChannelTransport(
      _islandToShell.stream,
      _shellToIsland,
      shellOutboundLog,
    );
    island = _ChannelTransport(
      _shellToIsland.stream,
      _islandToShell,
      islandOutboundLog,
    );
  }

  late final StreamController<String> _shellToIsland;
  late final StreamController<String> _islandToShell;

  /// Transport handle used by the Jaspr host shell.
  late final HybridIslandTransport shell;

  /// Transport handle used by the deferred Flutter Web MFE island.
  late final HybridIslandTransport island;

  /// Raw JSON envelopes sent from shell -> island (for protocol assertions).
  final List<String> shellOutboundLog = <String>[];

  /// Raw JSON envelopes sent from island -> shell (for protocol assertions).
  final List<String> islandOutboundLog = <String>[];

  Future<void> close() async {
    await _shellToIsland.close();
    await _islandToShell.close();
  }
}

final class _ChannelTransport implements HybridIslandTransport {
  _ChannelTransport(this.incoming, this._outbound, this._sentLog);

  @override
  final Stream<String> incoming;
  final StreamController<String> _outbound;
  final List<String> _sentLog;
  bool _closed = false;

  @override
  void send(String rawEnvelope) {
    if (_closed || _outbound.isClosed) return;
    _sentLog.add(rawEnvelope);
    _outbound.add(rawEnvelope);
  }

  @override
  Future<void> close() async {
    _closed = true;
  }
}
