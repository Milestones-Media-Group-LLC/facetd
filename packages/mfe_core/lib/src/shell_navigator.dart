import 'package:flutter/widgets.dart';
import 'package:mfe_annotations/mfe_annotations.dart';

/// Nested navigator hosted by a [ShellNodeSpec].
///
/// A shell emits no outer [RouteFrame]. Its children form an independent
/// back stack whose restoration scope is keyed by the shell's [NodeKey].
///
/// Hosts place this widget where a shell's subtree should appear. The
/// [pages] are the frames that belong to this shell (not the outer stack).
/// [restorationId] should be derived from the shell's [NodeKey] so
/// `restartAndRestore` keeps shell-owned state independent of the outer
/// navigator.
class ShellNavigator extends StatefulWidget {
  const ShellNavigator({
    required this.nodeKey,
    required this.pages,
    this.restorationId,
    super.key,
  });

  /// Composed identity of the shell node.
  final NodeKey nodeKey;

  /// Pages that belong to this shell's nested stack.
  final List<Page<Object?>> pages;

  /// Restoration id for the nested navigator. Defaults to a stable
  /// string derived from [nodeKey].
  final String? restorationId;

  @override
  State<ShellNavigator> createState() => _ShellNavigatorState();
}

class _ShellNavigatorState extends State<ShellNavigator>
    with RestorationMixin {
  @override
  String? get restorationId =>
      widget.restorationId ??
      'shell:${widget.nodeKey.mountPath}:${widget.nodeKey.nodeId}';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {}

  @override
  Widget build(BuildContext context) {
    return Navigator(
      restorationScopeId: restorationId,
      pages: widget.pages,
      onDidRemovePage: (page) {
        // Pop is owned by the outer MicroRouter / host; shells notify
        // through the same stack controller. No-op default keeps the
        // navigator from asserting when a page is removed.
      },
    );
  }
}
