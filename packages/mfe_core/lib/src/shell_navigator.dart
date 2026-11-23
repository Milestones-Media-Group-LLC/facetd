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
    this.navigatorKey,
    this.onDidRemovePage,
    this.observers = const [],
    super.key,
  });

  /// Composed identity of the shell node.
  final NodeKey nodeKey;

  /// Pages that belong to this shell's nested stack.
  final List<Page<Object?>> pages;

  /// Restoration id for the nested navigator. Defaults to a stable
  /// string derived from [nodeKey].
  final String? restorationId;

  /// Optional key for the nested [Navigator], allowing the outer router to
  /// unwind the shell's back stack before popping the outer stack.
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Invoked when a page is removed from this shell's nested [Navigator].
  final void Function(Page<Object?> page)? onDidRemovePage;

  /// Observers attached to the nested [Navigator].
  final List<NavigatorObserver> observers;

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
      key: widget.navigatorKey,
      restorationScopeId: restorationId,
      observers: widget.observers,
      pages: widget.pages,
      onDidRemovePage: (page) {
        widget.onDidRemovePage?.call(page);
      },
    );
  }
}
