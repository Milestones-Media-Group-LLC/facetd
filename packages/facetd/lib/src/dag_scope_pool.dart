import 'dart:async';

import 'package:meta/meta.dart';
import 'package:facetd_annotations/facetd_annotations.dart';

import 'micro_scope.dart';

/// Pairs a graph [NodeKey] with an optional [MicroScopeConfigurator] invoked when
/// the host creates the node's scope in [DagScopePool].
@immutable
class DagScopeNode {
  final NodeKey key;
  final MicroScopeConfigurator? configurator;

  const DagScopeNode({required this.key, this.configurator});
}

class _ManagedDagScope {
  final MicroScope scope;
  int refCount;

  _ManagedDagScope({required this.scope, required this.refCount});
}

/// Reference-counted registry of active shell and mount [MicroScope]s keyed by
/// composed [NodeKey].
///
/// Scopes are chained outermost -> innermost under [rootScope] upon
/// [acquire] and disposed in LIFO order when their final lease
/// unmounts or when [dispose] is called.
class DagScopePool {
  final MicroScope rootScope;
  final Map<NodeKey, _ManagedDagScope> _scopes = <NodeKey, _ManagedDagScope>{};
  bool _isDisposed = false;

  DagScopePool({required this.rootScope});

  /// Number of currently live DAG scopes tracked by this pool.
  int get activeScopeCount => _scopes.length;

  /// Returns the currently active [MicroScope] for [key], or `null` when none
  /// is mounted.
  MicroScope? scopeFor(NodeKey key) => _scopes[key]?.scope;

  /// Acquires scopes along [nodes] (ordered outermost -> innermost) and
  /// returns the acquired scopes reversed (innermost -> outermost).
  List<MicroScope> acquire(List<DagScopeNode> nodes) {
    if (_isDisposed) {
      throw StateError('Cannot acquire scopes from a disposed DagScopePool.');
    }
    final acquiredScopes = <MicroScope>[];
    final acquiredKeys = <NodeKey>[];
    var parent = rootScope;
    try {
      for (final node in nodes) {
        final existing = _scopes[node.key];
        if (existing != null && !existing.scope.isDisposed) {
          existing.refCount++;
          acquiredScopes.add(existing.scope);
          acquiredKeys.add(node.key);
          parent = existing.scope;
          continue;
        }
        final scope = parent.createChildScope();
        try {
          node.configurator?.call(scope);
        } catch (_) {
          unawaited(scope.dispose());
          rethrow;
        }
        _scopes[node.key] = _ManagedDagScope(scope: scope, refCount: 1);
        acquiredScopes.add(scope);
        acquiredKeys.add(node.key);
        parent = scope;
      }
    } catch (_) {
      release(acquiredKeys);
      rethrow;
    }
    return acquiredScopes.reversed.toList(growable: false);
  }

  /// Releases one reference per key in reverse (innermost -> outermost) order,
  /// disposing any scope whose reference count reaches zero.
  void release(List<NodeKey> keys) {
    for (final key in keys.reversed) {
      final entry = _scopes[key];
      if (entry == null) continue;
      entry.refCount--;
      if (entry.refCount <= 0) {
        _scopes.remove(key);
        unawaited(entry.scope.dispose());
      }
    }
  }

  /// Disposes all active DAG scopes in reverse acquisition order.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    final entries = _scopes.values.toList().reversed;
    _scopes.clear();
    for (final entry in entries) {
      await entry.scope.dispose();
    }
  }
}
