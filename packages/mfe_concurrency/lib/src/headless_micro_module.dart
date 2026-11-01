import 'dart:async';
import 'package:mfe_core/mfe_core.dart';
import 'isolate_manager.dart';

/// Base class for headless Microfrontends that run without UI widgets
/// (e.g., background synchronizers, analytics collectors, receipt generators).
abstract class HeadlessMicroModule implements MicroAppModule {
  final MicroScope scope;
  final IsolateManager isolateManager;

  HeadlessMicroModule({
    required this.scope,
    IsolateManager? isolateManager,
  }) : isolateManager = isolateManager ?? IsolateManager.instance;

  /// Unique module identifier.
  String get moduleId;

  /// Hook called to initialize background listeners, workers, or timers.
  Future<void> onInitialize();

  /// Offloads [task] with [input] to background isolate.
  Future<R> runInBackground<P, R>(
    FutureOr<R> Function(P payload) task,
    P input,
  ) {
    return isolateManager.computeTask(task, input, debugLabel: '$moduleId:task');
  }

  @override
  void registerOnBus(MicroContractBus bus);
}
