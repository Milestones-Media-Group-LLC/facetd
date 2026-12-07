import 'dart:async';

import 'package:meta/meta.dart';
import 'package:mfe_runtime/mfe_runtime.dart';

import 'navigator.dart';
import 'nodes.dart';

/// Host-provided context injected into shared [MfeViewController]s.
final class MfeViewContext {
  final MicroScope scope;
  final MfeNavigator navigator;
  final Map<String, Object?> params;

  const MfeViewContext({
    required this.scope,
    required this.navigator,
    this.params = const <String, Object?>{},
  });

  MicroContractBus get bus => scope.bus;
}

/// Renderer-independent stateful controller driving a pure-Dart [MfeNode] tree.
abstract class MfeViewController<TState> {
  final MfeViewContext context;
  TState _state;
  bool _disposed = false;
  final List<void Function()> _listeners = <void Function()>[];
  final List<FutureOr<void> Function()> _disposers =
      <FutureOr<void> Function()>[];

  MfeViewController(this.context, TState initialState) : _state = initialState;

  MicroScope get scope => context.scope;
  MicroContractBus get bus => context.scope.bus;
  MfeNavigator get navigator => context.navigator;
  Map<String, Object?> get params => context.params;
  TState get state => _state;
  bool get isDisposed => _disposed;

  /// Called once by the renderer view host after construction.
  void init() {}

  /// Builds the declarative pure-Dart [MfeNode] UI for [state].
  MfeNode build(TState state);

  /// Updates [state] and notifies active renderer hosts. No-op after [dispose].
  @protected
  void emit(TState next) {
    if (_disposed) return;
    _state = next;
    for (final listener in List<void Function()>.of(_listeners)) {
      if (_disposed) break;
      listener();
    }
  }

  /// Registers a cleanup callback invoked in LIFO order when [dispose] runs.
  @protected
  void onDispose(FutureOr<void> Function() disposer) {
    if (_disposed) {
      final result = disposer();
      if (result is Future<void>) result.ignore();
      return;
    }
    _disposers.add(disposer);
  }

  void addListener(void Function() listener) {
    if (_disposed) return;
    _listeners.add(listener);
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  @mustCallSuper
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _listeners.clear();
    final disposers = _disposers.reversed.toList(growable: false);
    _disposers.clear();
    for (final disposer in disposers) {
      final result = disposer();
      if (result is Future<void>) result.ignore();
    }
  }
}
