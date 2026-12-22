import 'dart:async';

import 'package:facetd_core/facetd_core.dart';

/// A typed handler function that processes a [MicroIntent] and returns a [MicroResolution].
typedef IntentHandler<I extends MicroIntent, R extends MicroResult> =
    Future<MicroResolution<R>> Function(I intent);

/// A disposable handle returned when registering an intent handler or interceptor
/// on [MicroContractBus].
class BusSubscription {
  final void Function() _onCancel;
  bool _isCancelled = false;

  BusSubscription(this._onCancel);

  /// Whether this subscription has already been cancelled.
  bool get isCancelled => _isCancelled;

  /// Unregisters the associated handler or interceptor from the bus.
  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    _onCancel();
  }
}

/// Interceptor interface for observing [MicroContractBus] intent lifecycles and events.
///
/// Implementations must not throw: interceptor callbacks are invoked without
/// try/catch guards on the dispatch and event-broadcast paths.
abstract class MicroBusInterceptor {
  const MicroBusInterceptor();

  /// Invoked immediately before [intent] is dispatched to its registered handler.
  void onIntentDispatch(MicroIntent intent) {}

  /// Invoked after [intent] resolves to [resolution] with the measured [elapsed] duration.
  void onIntentResolved(
    MicroIntent intent,
    MicroResolution<MicroResult> resolution,
    Duration elapsed,
  ) {}

  /// Invoked whenever an [event] is broadcast via [MicroContractBus.fireEvent].
  void onEventFired(MicroEvent event) {}
}

/// Invoked by [MicroContractBus.dispatch] when no handler exists for
/// [intentType]; gives a host the chance to lazily load the MFE that owns the
/// intent and register its handlers before dispatch is retried once.
typedef LazyHandlerResolver = FutureOr<void> Function(Type intentType);

/// A centralized bus for routing [MicroIntent]s to registered handlers and broadcasting [MicroEvent]s.
class MicroContractBus {
  final _intentHandlers = <Type, Function>{};
  final _interceptors = <MicroBusInterceptor>[];
  final _eventController = StreamController<MicroEvent>.broadcast();
  final _trackingScopes = <List<BusSubscription>>[];

  /// Optional hook consulted when an intent has no registered handler.
  /// Typically installed by `MicroFederationRegistry` to load deferred MFEs
  /// on first dispatch. If the handler is still missing afterwards,
  /// [dispatch] throws the usual [StateError].
  LazyHandlerResolver? lazyHandlerResolver;

  MicroContractBus({
    List<MicroBusInterceptor>? interceptors,
    this.lazyHandlerResolver,
  }) {
    if (interceptors != null) {
      _interceptors.addAll(interceptors);
    }
  }

  /// Runs [action] while recording every [BusSubscription] created by
  /// [registerIntentHandler] or [addInterceptor], returning the recorded
  /// subscriptions so callers (such as Hot Reload re-binding) can cancel them
  /// cleanly as a group.
  List<BusSubscription> trackRegistrations(void Function() action) {
    final recorded = <BusSubscription>[];
    _trackingScopes.add(recorded);
    try {
      action();
    } finally {
      _trackingScopes.removeLast();
    }
    return recorded;
  }

  BusSubscription _track(BusSubscription subscription) {
    if (_trackingScopes.isNotEmpty) {
      _trackingScopes.last.add(subscription);
    }
    return subscription;
  }

  /// Registers an interceptor to observe intents and events on this bus.
  BusSubscription addInterceptor(MicroBusInterceptor interceptor) {
    _interceptors.add(interceptor);
    return _track(
      BusSubscription(() {
        _interceptors.remove(interceptor);
      }),
    );
  }

  /// Removes a previously added [interceptor].
  bool removeInterceptor(MicroBusInterceptor interceptor) {
    return _interceptors.remove(interceptor);
  }

  /// Returns whether a handler is currently registered for intent type [I].
  bool hasHandler<I extends MicroIntent>() => _intentHandlers.containsKey(I);

  /// Registers a handler for a specific intent type and returns a [BusSubscription]
  /// that can be cancelled to unregister the handler.
  ///
  /// Throws a [StateError] if a handler is already registered for [I], unless
  /// [replace] is `true` (used during Hot Reload re-binding).
  BusSubscription registerIntentHandler<
    I extends MicroIntent,
    R extends MicroResult
  >(IntentHandler<I, R> handler, {bool replace = false}) {
    if (!replace && _intentHandlers.containsKey(I)) {
      throw StateError('A handler for intent type $I is already registered.');
    }
    _intentHandlers[I] = handler;
    return _track(
      BusSubscription(() {
        if (identical(_intentHandlers[I], handler)) {
          _intentHandlers.remove(I);
        }
      }),
    );
  }

  /// Dispatches an intent to the registered handler with an optional [timeout].
  /// Throws a [StateError] if no handler is registered for [I] (after giving
  /// [lazyHandlerResolver], when set, one chance to register it).
  /// Uncaught handler exceptions and timeouts are converted into [MicroFaulted].
  Future<MicroResolution<R>> dispatch<
    I extends MicroIntent,
    R extends MicroResult
  >(I intent, {Duration? timeout}) async {
    var handler = _intentHandlers[I];
    if (handler == null) {
      final resolver = lazyHandlerResolver;
      if (resolver != null) {
        await resolver(I);
        handler = _intentHandlers[I];
      }
    }
    if (handler == null) {
      throw StateError('No handler registered for intent type $I.');
    }

    final snapshotInterceptors = List<MicroBusInterceptor>.of(_interceptors);
    for (final interceptor in snapshotInterceptors) {
      interceptor.onIntentDispatch(intent);
    }

    final stopwatch = Stopwatch()..start();
    late final MicroResolution<R> resolution;
    try {
      final future = Future<MicroResolution<R>>.sync(
        () => (handler as IntentHandler<I, R>)(intent),
      );
      if (timeout != null) {
        resolution = await future.timeout(timeout);
      } else {
        resolution = await future;
      }
    } catch (error, stackTrace) {
      resolution = MicroFaulted<R>(error, stackTrace);
    } finally {
      stopwatch.stop();
    }

    for (final interceptor in List<MicroBusInterceptor>.of(_interceptors)) {
      interceptor.onIntentResolved(intent, resolution, stopwatch.elapsed);
    }

    return resolution;
  }

  /// Broadcasts an event to all active listeners.
  void fireEvent(MicroEvent event) {
    for (final interceptor in List<MicroBusInterceptor>.of(_interceptors)) {
      interceptor.onEventFired(event);
    }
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
    _interceptors.clear();
    lazyHandlerResolver = null;
  }
}
