import 'package:jaspr/jaspr.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd/facetd.dart';
import 'package:facetd_ui/facetd_ui.dart';

import 'jaspr_node_renderer.dart';

/// Mounts a pure-Dart [FacetdViewController] inside a Jaspr component subtree,
/// bridging [JasprMicroScopeProvider], [JasprMicroNavigation], and optional
/// [FacetdCustomSlot] builders.
class FacetdJasprViewHost<TState> extends StatefulComponent {
  final FacetdViewController<TState> Function(FacetdViewContext context)
  controllerFactory;
  final Map<String, Object?> params;
  final Map<String, FacetdJasprCustomSlotBuilder> customSlots;

  const FacetdJasprViewHost({
    super.key,
    required this.controllerFactory,
    this.params = const <String, Object?>{},
    this.customSlots = const <String, FacetdJasprCustomSlotBuilder>{},
  });

  @override
  State<FacetdJasprViewHost<TState>> createState() =>
      _FacetdJasprViewHostState<TState>();
}

class _FacetdJasprViewHostState<TState>
    extends State<FacetdJasprViewHost<TState>> {
  MicroScope? _boundScope;
  FacetdViewController<TState>? _controller;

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
      final viewContext = FacetdViewContext(
        scope: scope,
        navigator: _JasprFacetdNavigator(context),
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
    return renderFacetdNodeToJaspr(
      context,
      tree,
      customSlots: component.customSlots,
      defaultOnBack: controller.navigator.pop,
    );
  }
}

final class _JasprFacetdNavigator implements FacetdNavigator {
  final BuildContext _context;

  const _JasprFacetdNavigator(this._context);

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
