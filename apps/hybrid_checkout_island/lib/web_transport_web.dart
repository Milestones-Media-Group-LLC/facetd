import 'dart:async';
import 'dart:js_interop';

import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:web/web.dart' as web;

/// Origin-validated `window.postMessage` transport connecting this Flutter Web
/// island frame back to its parent Jaspr SSR shell.
HybridIslandTransport createBrowserIslandTransport() =>
    _WebPostMessageTransport();

final class _WebPostMessageTransport implements HybridIslandTransport {
  _WebPostMessageTransport() {
    _listener = ((web.MessageEvent event) {
      if (event.origin != _origin) return;
      final data = event.data;
      if (data.isA<JSString>()) {
        _controller.add((data as JSString).toDart);
      }
    }).toJS;
    web.window.addEventListener('message', _listener);
  }

  final String _origin = web.window.location.origin;
  final StreamController<String> _controller =
      StreamController<String>.broadcast();
  late final JSFunction _listener;
  bool _closed = false;

  @override
  Stream<String> get incoming => _controller.stream;

  @override
  void send(String rawEnvelope) {
    if (_closed) return;
    final parent = web.window.parent;
    if (parent != null && parent != web.window) {
      parent.postMessage(rawEnvelope.toJS, _origin.toJS);
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    web.window.removeEventListener('message', _listener);
    await _controller.close();
  }
}
