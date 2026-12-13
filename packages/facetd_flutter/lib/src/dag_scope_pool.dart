import 'package:flutter/widgets.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart'
    show DagScopeNode, DagScopePool;

import 'micro_scope.dart';

export 'package:facetd_runtime/facetd_runtime.dart'
    show DagScopeNode, DagScopePool;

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
