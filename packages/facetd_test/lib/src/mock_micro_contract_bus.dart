import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

/// Test double for [MicroContractBus] that records every dispatched
/// [MicroIntent] and emitted [MicroEvent] for ergonomic assertions.
class MockMicroContractBus extends MicroContractBus {
  final List<MicroIntent> _dispatchedIntents = <MicroIntent>[];
  final List<MicroEvent> _emittedEvents = <MicroEvent>[];

  /// All intents passed to [dispatch] in call order.
  List<MicroIntent> get dispatchedIntents =>
      List<MicroIntent>.unmodifiable(_dispatchedIntents);

  /// All events passed to [emit] in call order.
  List<MicroEvent> get emittedEvents =>
      List<MicroEvent>.unmodifiable(_emittedEvents);

  @override
  Future<MicroResolution<R>> dispatch<
    I extends MicroIntent,
    R extends MicroResult
  >(I intent, {Duration? timeout}) {
    _dispatchedIntents.add(intent);
    return super.dispatch<I, R>(intent, timeout: timeout);
  }

  @override
  void fireEvent(MicroEvent event) {
    _emittedEvents.add(event);
    super.fireEvent(event);
  }

  /// Returns all recorded intents of type [I].
  List<I> intentsOf<I extends MicroIntent>() =>
      _dispatchedIntents.whereType<I>().toList();

  /// Returns all recorded events of type [E].
  List<E> eventsOf<E extends MicroEvent>() =>
      _emittedEvents.whereType<E>().toList();

  /// Asserts that at least [count] (default: 1) intent(s) of type [I] were
  /// dispatched, optionally satisfying [where].
  void expectDispatched<I extends MicroIntent>({
    int? count,
    bool Function(I intent)? where,
  }) {
    final matches = intentsOf<I>()
        .where((intent) => where == null || where(intent))
        .toList();
    if (count != null) {
      expect(
        matches,
        hasLength(count),
        reason:
            'Expected $count dispatched $I intent(s), found ${matches.length}.',
      );
    } else {
      expect(
        matches,
        isNotEmpty,
        reason: 'Expected at least one dispatched $I intent.',
      );
    }
  }

  /// Asserts that at least [count] (default: 1) event(s) of type [E] were
  /// emitted, optionally satisfying [where].
  void expectEmitted<E extends MicroEvent>({
    int? count,
    bool Function(E event)? where,
  }) {
    final matches = eventsOf<E>()
        .where((event) => where == null || where(event))
        .toList();
    if (count != null) {
      expect(
        matches,
        hasLength(count),
        reason: 'Expected $count emitted $E event(s), found ${matches.length}.',
      );
    } else {
      expect(
        matches,
        isNotEmpty,
        reason: 'Expected at least one emitted $E event.',
      );
    }
  }

  /// Clears recorded intents and events without removing registered handlers.
  void clearHistory() {
    _dispatchedIntents.clear();
    _emittedEvents.clear();
  }
}
