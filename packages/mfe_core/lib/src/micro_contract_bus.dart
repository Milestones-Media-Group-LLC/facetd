import 'dart:async';
import 'package:mfe_annotations/mfe_annotations.dart';

/// A typed handler function that processes a [MicroIntent] and returns a [MicroResolution].
typedef IntentHandler<I extends MicroIntent, R extends MicroResult> =
    Future<MicroResolution<R>> Function(I intent);

/// A centralized bus for routing [MicroIntent]s to registered handlers and broadcasting [MicroEvent]s.
class MicroContractBus {
  final _intentHandlers = <Type, Function>{};
  final _eventController = StreamController<MicroEvent>.broadcast();

  /// Registers a handler for a specific intent type.
  /// Throws a [StateError] if a handler is already registered for [I].
  void registerIntentHandler<I extends MicroIntent, R extends MicroResult>(
    IntentHandler<I, R> handler,
  ) {
    if (_intentHandlers.containsKey(I)) {
      throw StateError('A handler for intent type $I is already registered.');
    }
    _intentHandlers[I] = handler;
  }

  /// Dispatches an intent to the registered handler.
  /// Throws a [StateError] if no handler is registered for [I].
  Future<MicroResolution<R>>
  dispatch<I extends MicroIntent, R extends MicroResult>(I intent) async {
    final handler = _intentHandlers[I];
    if (handler == null) {
      throw StateError('No handler registered for intent type $I.');
    }
    // We cast the handler back to the correct type.
    return await (handler as IntentHandler<I, R>)(intent);
  }

  /// Broadcasts an event to all active listeners.
  void fireEvent(MicroEvent event) {
    _eventController.add(event);
  }

  /// Returns a stream of events, optionally filtered by type [E].
  Stream<E> on<E extends MicroEvent>() {
    if (E == MicroEvent) {
      return _eventController.stream as Stream<E>;
    } else {
      return _eventController.stream.where((event) => event is E).cast<E>();
    }
  }

  /// Closes the event stream. Should be called when the application is shutting down.
  void dispose() {
    _eventController.close();
    _intentHandlers.clear();
  }
}
