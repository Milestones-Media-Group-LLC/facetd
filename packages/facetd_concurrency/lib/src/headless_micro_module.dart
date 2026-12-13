import 'dart:async';

import 'package:facetd_flutter/facetd_flutter.dart';

import 'isolate_manager.dart';

/// Base class for headless Microfrontends that run without UI widgets
/// (e.g., background synchronizers, analytics collectors, receipt generators).
abstract class HeadlessMicroModule extends MicroAppModule {
  final MicroScope scope;
  final IsolateManager isolateManager;

  HeadlessMicroModule({required this.scope, IsolateManager? isolateManager})
    : isolateManager = isolateManager ?? IsolateManager.instance;

  /// Unique module identifier.
  String get moduleId;

  /// Hook called to initialize background listeners, workers, or timers.
  Future<void> onInitialize();

  /// Offloads [task] with [input] to a background isolate.
  ///
  /// **[task] must be a top-level function or a `static` method.** Execution is
  /// delegated to Flutter's `compute`, which sends the function to another
  /// isolate; instance methods and closures that capture `this`, fields or
  /// local variables cannot be serialized and will throw at runtime. Pass all
  /// state explicitly through [input], which (together with the result) must be
  /// isolate-sendable.
  ///
  /// ```dart
  /// static int _sum(List<int> values) => values.fold(0, (a, b) => a + b);
  ///
  /// Future<int> total(List<int> values) => runInBackground(_sum, values);
  /// ```
  Future<R> runInBackground<P, R>(
    FutureOr<R> Function(P payload) task,
    P input,
  ) {
    return isolateManager.computeTask(
      task,
      input,
      debugLabel: '$moduleId:task',
    );
  }

  @override
  void registerOnBus(MicroContractBus bus);
}
