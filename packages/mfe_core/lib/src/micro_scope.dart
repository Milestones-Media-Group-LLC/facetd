import 'dart:async';
import 'micro_contract_bus.dart';

/// Defines the execution scope for a MicroFrontend.
/// It holds a reference to the [MicroContractBus] and manages resource disposal.
abstract class MicroScope {
  /// The global contract bus for cross-MFE communication.
  MicroContractBus get bus;

  /// Registers a callback to be executed when this scope is disposed.
  void onDispose(FutureOr<void> Function() callback);

  /// Disposes this scope, executing all registered callbacks in LIFO order.
  Future<void> dispose();
}

/// The default implementation of [MicroScope].
class DefaultMicroScope implements MicroScope {
  @override
  final MicroContractBus bus;

  final List<FutureOr<void> Function()> _disposers = [];
  bool _isDisposed = false;

  DefaultMicroScope({required this.bus});

  @override
  void onDispose(FutureOr<void> Function() callback) {
    if (_isDisposed) {
      throw StateError('Cannot register a disposer on a disposed MicroScope.');
    }
    _disposers.add(callback);
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;

    // Execute disposers in LIFO order
    for (var i = _disposers.length - 1; i >= 0; i--) {
      await _disposers[i]();
    }
    _disposers.clear();
  }
}

/// A module that initializes a specific MicroFrontend.
abstract class MicroAppModule {
  /// Registers the necessary intent handlers and dependencies for this module.
  void registerOnBus(MicroContractBus bus);
}
