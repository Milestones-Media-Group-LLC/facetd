import 'package:jaspr/jaspr.dart';
import 'package:mfe_jaspr/mfe_jaspr.dart';
import 'package:mfe_runtime/mfe_runtime.dart';
import 'package:mfe_ui/mfe_ui.dart';

import 'jaspr_node_renderer.dart';

/// Mounts a pure-Dart [MfeViewController] inside a Jaspr component subtree,
/// bridging [JasprMicroScopeProvider], [JasprMicroNavigation], and optional
/// [MfeCustomSlot] builders.
class MfeJasprViewHost<TState> extends StatefulComponent {
  final MfeViewController<TState> Function(MfeViewContext context)
  controllerFactory;
  final Map<String, Object?> params;
  final Map<String, MfeJasprCustomSlotBuilder> customSlots;

  const MfeJasprViewHost({
    super.key,
    required this.controllerFactory,
    this.params = const <String, Object?>{},
    this.customSlots = const <String, MfeJasprCustomSlotBuilder>{},
  });

  @override
  State<MfeJasprViewHost<TState>> createState() =>
      _MfeJasprViewHostState<TState>();
}

class _MfeJasprViewHostState<TState> extends State<MfeJasprViewHost<TState>> {
  MicroScope? _boundScope;
  MfeViewController<TState>? _controller;

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = JasprMicroScopeProvider.of(context);
    if (!identical(_boundScope, scope)) {
      _controller?.removeListener(_onControllerChanged);
      _controller?.dispose();
      _boundScope = scope;
      final viewContext = MfeViewContext(
        scope: scope,
        navigator: _JasprMfeNavigator(context),
        params: component.params,
      );
      final controller = component.controllerFactory(viewContext);
      _controller = controller;
      controller.addListener(_onControllerChanged);
      controller.init();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final controller = _controller!;
    final tree = controller.build(controller.state);
    return renderMfeNodeToJaspr(
      context,
      tree,
      customSlots: component.customSlots,
      defaultOnBack: controller.navigator.pop,
    );
  }
}

final class _JasprMfeNavigator implements MfeNavigator {
  final BuildContext _context;

  const _JasprMfeNavigator(this._context);

  @override
  Future<void> push(String location) async {
    JasprMicroNavigation.maybeOf(_context)?.push(location);
  }

  @override
  void go(String location) {
    JasprMicroNavigation.maybeOf(_context)?.go(location);
  }

  @override
  void pop() {
    JasprMicroNavigation.maybeOf(_context)?.pop();
  }

  @override
  bool get canPop => JasprMicroNavigation.maybeOf(_context)?.canPop ?? false;

  @override
  String get currentLocation =>
      JasprMicroNavigation.maybeOf(_context)?.currentLocation ?? '/';
}
