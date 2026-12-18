import 'package:facetd_flutter/facetd_flutter.dart';

/// Convenience [DefaultMicroScope] for unit and widget tests.
///
/// Accepts an optional [bus] (creating a fresh [MicroContractBus] when omitted)
/// and an optional [faultReporter] (defaulting to an [InMemoryFaultReporter]
/// registered on the scope for fault assertions).
class TestMicroScope extends DefaultMicroScope {
  final bool _ownsBus;

  /// The [InMemoryFaultReporter] attached to this scope when none was provided.
  final InMemoryFaultReporter faultReporter;

  TestMicroScope._({
    required super.bus,
    required this._ownsBus,
    required this.faultReporter,
  });

  factory TestMicroScope({
    MicroContractBus? bus,
    InMemoryFaultReporter? faultReporter,
  }) {
    final ownsBus = bus == null;
    final effectiveBus = bus ?? MicroContractBus();
    final reporter = faultReporter ?? InMemoryFaultReporter();
    final scope = TestMicroScope._(
      bus: effectiveBus,
      ownsBus: ownsBus,
      faultReporter: reporter,
    );
    scope.registerSingleton<MicroFaultReporter>(reporter);
    scope.registerSingleton<InMemoryFaultReporter>(reporter);
    return scope;
  }

  @override
  Future<void> dispose() async {
    await super.dispose();
    if (_ownsBus) {
      bus.dispose();
    }
  }
}
