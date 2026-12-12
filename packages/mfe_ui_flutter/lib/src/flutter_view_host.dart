import 'package:material_ui/material_ui.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_ui/mfe_ui.dart';

import 'flutter_node_renderer.dart';

/// Mounts a pure-Dart [MfeViewController] inside a Flutter widget subtree,
/// bridging [MicroScopeProvider], [MicroNavigation], managed text controllers,
/// and optional [MfeCustomSlot] builders.
class MfeFlutterViewHost<TState> extends StatefulWidget {
  final MfeViewController<TState> Function(MfeViewContext context)
  controllerFactory;
  final Map<String, Object?> params;
  final Map<String, MfeFlutterCustomSlotBuilder> customSlots;

  const MfeFlutterViewHost({
    super.key,
    required this.controllerFactory,
    this.params = const <String, Object?>{},
    this.customSlots = const <String, MfeFlutterCustomSlotBuilder>{},
  });

  @override
  State<MfeFlutterViewHost<TState>> createState() =>
      _MfeFlutterViewHostState<TState>();
}

class _MfeFlutterViewHostState<TState>
    extends State<MfeFlutterViewHost<TState>> {
  MicroScope? _boundScope;
  MfeViewController<TState>? _controller;
  final Map<String, TextEditingController> _textControllers =
      <String, TextEditingController>{};

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = MicroScopeProvider.of(context);
    if (!identical(_boundScope, scope)) {
      _controller?.removeListener(_onControllerChanged);
      _controller?.dispose();
      _boundScope = scope;
      final nav = _FlutterMfeNavigator(context);
      final viewContext = MfeViewContext(
        scope: scope,
        navigator: nav,
        params: widget.params,
      );
      final controller = widget.controllerFactory(viewContext);
      _controller = controller;
      controller.addListener(_onControllerChanged);
      controller.init();
    }
  }

  TextEditingController _controllerFor(String fieldKey, String value) {
    final existing = _textControllers[fieldKey];
    if (existing != null) {
      if (existing.text != value) {
        existing.value = TextEditingValue(
          text: value,
          selection: TextSelection.collapsed(offset: value.length),
        );
      }
      return existing;
    }
    final created = TextEditingController(text: value);
    _textControllers[fieldKey] = created;
    return created;
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _controller = null;
    for (final textController in _textControllers.values) {
      textController.dispose();
    }
    _textControllers.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final tree = controller.build(controller.state);
    return renderMfeNodeToFlutter(
      context,
      tree,
      controllerFor: _controllerFor,
      customSlots: widget.customSlots,
      defaultOnBack: controller.navigator.pop,
    );
  }
}

final class _FlutterMfeNavigator implements MfeNavigator {
  final BuildContext _context;

  _FlutterMfeNavigator(this._context);

  @override
  Future<void> push(String location) =>
      MicroNavigation.of(_context).push<Object?>(location);

  @override
  void go(String location) {
    final delegate = MicroNavigation.maybeDelegateOf(_context);
    if (delegate != null) {
      delegate.go(location);
      return;
    }
    Navigator.maybeOf(_context)?.pushReplacementNamed<Object?, Object?>(location);
  }

  @override
  void pop() {
    final delegate = MicroNavigation.maybeDelegateOf(_context);
    if (delegate != null) {
      delegate.pop();
      return;
    }
    Navigator.maybeOf(_context)?.maybePop();
  }

  @override
  bool get canPop {
    final delegate = MicroNavigation.maybeDelegateOf(_context);
    if (delegate != null) return delegate.stack.length > 1;
    return Navigator.maybeOf(_context)?.canPop() ?? false;
  }

  @override
  String get currentLocation {
    final delegate = MicroNavigation.maybeDelegateOf(_context);
    if (delegate != null) return delegate.currentConfiguration.location;
    return ModalRoute.of(_context)?.settings.name ?? '/';
  }
}
