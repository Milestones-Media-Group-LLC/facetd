import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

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
/// [acquire] and disposed in LIFO order when their final [DagScopeLease]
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

/// Mount-synchronized widget lease keeping the DAG scopes for [nodes] alive in
/// [pool] while [child] remains mounted in the widget tree.
class DagScopeLease extends StatefulWidget {
  final DagScopePool pool;
  final List<DagScopeNode> nodes;
  final Widget child;

  const DagScopeLease({
    super.key,
    required this.pool,
    required this.nodes,
    required this.child,
  });

  @override
  State<DagScopeLease> createState() => _DagScopeLeaseState();
}

class _DagScopeLeaseState extends State<DagScopeLease> {
  List<MicroScope> _dagScopes = const <MicroScope>[];
  List<NodeKey> _leasedKeys = const <NodeKey>[];

  @override
  void initState() {
    super.initState();
    _acquireInitial();
  }

  void _acquireInitial() {
    final keys = [for (final node in widget.nodes) node.key];
    _dagScopes = widget.pool.acquire(widget.nodes);
    _leasedKeys = keys;
  }

  static bool _sameKeys(List<NodeKey> leased, List<DagScopeNode> nodes) {
    if (leased.length != nodes.length) return false;
    for (var i = 0; i < leased.length; i++) {
      if (leased[i] != nodes[i].key) return false;
    }
    return true;
  }

  @override
  void didUpdateWidget(DagScopeLease oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.pool, widget.pool) ||
        !_sameKeys(_leasedKeys, widget.nodes)) {
      final previousKeys = _leasedKeys;
      final nextKeys = [for (final node in widget.nodes) node.key];
      final nextScopes = widget.pool.acquire(widget.nodes);
      oldWidget.pool.release(previousKeys);
      _dagScopes = nextScopes;
      _leasedKeys = nextKeys;
    }
  }

  @override
  void dispose() {
    widget.pool.release(_leasedKeys);
    _dagScopes = const <MicroScope>[];
    _leasedKeys = const <NodeKey>[];
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ambientScope = _dagScopes.isNotEmpty
        ? _dagScopes.first
        : widget.pool.rootScope;
    return MicroScopeProvider(
      scope: ambientScope,
      child: MicroDagScopeProvider(scopes: _dagScopes, child: widget.child),
    );
  }
}
