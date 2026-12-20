import 'package:facetd_ui/facetd_ui.dart';
import 'package:flutter/widgets.dart';

/// Classifies the enclosing box via [LayoutBuilder] (falling back to
/// [MediaQuery.sizeOf] on unbounded axes) and builds content for the resolved
/// [FacetdViewportClass].
class FacetdViewportWidget extends StatelessWidget {
  final FacetdViewportBreakpoints breakpoints;
  final Widget Function(BuildContext context, FacetdViewportClass viewport)
  builder;

  const FacetdViewportWidget({
    super.key,
    this.breakpoints = const FacetdViewportBreakpoints(),
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = classifyFlutterConstraints(
          context,
          constraints,
          breakpoints: breakpoints,
        );
        return builder(context, viewport);
      },
    );
  }
}

/// Classifies [constraints] using [MediaQuery.sizeOf] for any unbounded axis.
FacetdViewportClass classifyFlutterConstraints(
  BuildContext context,
  BoxConstraints constraints, {
  FacetdViewportBreakpoints breakpoints = const FacetdViewportBreakpoints(),
}) {
  final mediaSize = constraints.hasBoundedWidth && constraints.hasBoundedHeight
      ? null
      : MediaQuery.sizeOf(context);
  final width = constraints.hasBoundedWidth
      ? constraints.maxWidth
      : mediaSize!.width;
  final height = constraints.hasBoundedHeight
      ? constraints.maxHeight
      : mediaSize!.height;
  return breakpoints.classify(width: width, height: height);
}

/// Convenience extension reading the current screen [FacetdViewportClass] from
/// [MediaQuery.sizeOf].
extension FacetdViewportBuildContext on BuildContext {
  FacetdViewportClass viewportOf({
    FacetdViewportBreakpoints breakpoints = const FacetdViewportBreakpoints(),
  }) {
    final size = MediaQuery.sizeOf(this);
    return breakpoints.classify(width: size.width, height: size.height);
  }
}
