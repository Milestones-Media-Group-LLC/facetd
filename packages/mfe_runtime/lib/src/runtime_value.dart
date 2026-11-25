import 'dart:async';

/// Small observable cell seam; Flutter hosts may provide a ValueNotifier
/// adapter without changing the shared scheduler.
abstract interface class RuntimeStateCell<T> {
  T get value;
  set value(T next);
  void addListener(void Function() listener);
  void removeListener(void Function() listener);
  void dispose();
}

/// Synchronous observable for a pure Dart host. Scoped to the owner/session.
class RuntimeValue<T> implements RuntimeStateCell<T> {
  RuntimeValue(this._value);

  T _value;
  final List<void Function()> _listeners = [];
  bool _disposed = false;

  @override
  T get value => _value;

  @override
  set value(T next) {
    _ensureActive();
    if (_value == next) return;
    _value = next;
    for (final listener in List<void Function()>.of(_listeners)) {
      if (_disposed) break;
      if (!_listeners.contains(listener)) continue;
      try {
        listener();
      } catch (error, stack) {
        Zone.current.handleUncaughtError(error, stack);
      }
    }
  }

  @override
  void addListener(void Function() listener) {
    _ensureActive();
    _listeners.add(listener);
  }

  @override
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  @override
  void dispose() {
    _disposed = true;
    _listeners.clear();
  }

  void _ensureActive() {
    if (_disposed) throw StateError('RuntimeValue has been disposed.');
  }
}
