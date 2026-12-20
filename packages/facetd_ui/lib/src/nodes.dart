import 'package:facetd_tokens_core/ir.dart';

import 'viewport.dart';

/// Semantic icons shared across Flutter (`Icons.*`) and Jaspr (inline SVG).
enum FacetdIcon {
  checkCircleOutline,
  add,
  arrowBack,
  warning,
  error,
  refresh,
  chevronRight,
  info,
  close,
  taskAlt,
}

/// Visual emphasis variants for [FacetdButton].
enum FacetdButtonVariant { filled, outlined, text }

/// Main-axis flex alignment shared across Flutter and Jaspr layouts.
enum FacetdMainAxisAlignment { start, center, end, spaceBetween }

/// Cross-axis flex alignment shared across Flutter and Jaspr layouts.
enum FacetdCrossAxisAlignment { start, center, end, stretch }

/// Pure-Dart declarative UI tree lowered identically into Flutter widgets
/// (`facetd_ui_flutter`) and Jaspr DOM components (`facetd_ui_jaspr`).
sealed class FacetdNode {
  const FacetdNode();
}

/// Page scaffold with an optional top app bar and scrollable/structured body.
final class FacetdScaffold extends FacetdNode {
  final String? title;
  final bool showBackButton;
  final void Function()? onBack;
  final FacetdSurfaceRole background;
  final List<FacetdNode> actions;
  final FacetdNode body;

  const FacetdScaffold({
    this.title,
    this.showBackButton = false,
    this.onBack,
    this.background = FacetdSurfaceRole.background,
    this.actions = const <FacetdNode>[],
    required this.body,
  });
}

/// Centers [child] within a maximum width and optional tokenized padding.
final class FacetdCenteredContainer extends FacetdNode {
  final double maxWidth;
  final FacetdSpacingRole padding;
  final FacetdNode child;

  const FacetdCenteredContainer({
    this.maxWidth = 560,
    this.padding = FacetdSpacingRole.none,
    required this.child,
  });
}

/// Vertical flex/list container with optional tokenized gap and scrolling.
final class FacetdColumn extends FacetdNode {
  final FacetdSpacingRole gap;
  final FacetdMainAxisAlignment mainAxisAlignment;
  final FacetdCrossAxisAlignment crossAxisAlignment;
  final bool scrollable;
  final bool shrinkWrap;
  final FacetdSpacingRole padding;
  final List<FacetdNode> children;

  const FacetdColumn({
    this.gap = FacetdSpacingRole.none,
    this.mainAxisAlignment = FacetdMainAxisAlignment.start,
    this.crossAxisAlignment = FacetdCrossAxisAlignment.stretch,
    this.scrollable = false,
    this.shrinkWrap = false,
    this.padding = FacetdSpacingRole.none,
    required this.children,
  });
}

/// Horizontal flex container with tokenized gap.
final class FacetdRow extends FacetdNode {
  final FacetdSpacingRole gap;
  final FacetdMainAxisAlignment mainAxisAlignment;
  final FacetdCrossAxisAlignment crossAxisAlignment;
  final List<FacetdNode> children;

  const FacetdRow({
    this.gap = FacetdSpacingRole.none,
    this.mainAxisAlignment = FacetdMainAxisAlignment.start,
    this.crossAxisAlignment = FacetdCrossAxisAlignment.center,
    required this.children,
  });
}

/// Elevated and rounded surface card backed by semantic design tokens.
final class FacetdCard extends FacetdNode {
  final FacetdSurfaceRole surface;
  final FacetdRadiusRole radius;
  final FacetdElevationRole elevation;
  final FacetdSpacingRole padding;
  final bool bordered;
  final FacetdNode child;

  const FacetdCard({
    this.surface = FacetdSurfaceRole.surface,
    this.radius = FacetdRadiusRole.medium,
    this.elevation = FacetdElevationRole.low,
    this.padding = FacetdSpacingRole.md,
    this.bordered = true,
    required this.child,
  });
}

/// Styled text element using semantic typography and color roles.
final class FacetdText extends FacetdNode {
  final String text;
  final FacetdTypographyRole typography;
  final FacetdSurfaceRole color;
  final String? testId;
  final String? semanticsLabel;

  const FacetdText(
    this.text, {
    this.typography = FacetdTypographyRole.bodyMd,
    this.color = FacetdSurfaceRole.textPrimary,
    this.testId,
    this.semanticsLabel,
  });
}

/// Controlled text input field with Material-3-matched outlined styling.
final class FacetdTextField extends FacetdNode {
  final String fieldKey;
  final String label;
  final String value;
  final String? errorText;
  final String? placeholder;
  final bool enabled;
  final void Function(String value)? onChanged;
  final void Function(String value)? onSubmitted;

  const FacetdTextField({
    required this.fieldKey,
    required this.label,
    this.value = '',
    this.errorText,
    this.placeholder,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });
}

/// Interactive action button mapped to Material 3 filled/outlined/text variants.
final class FacetdButton extends FacetdNode {
  final String label;
  final FacetdButtonVariant variant;
  final FacetdIcon? icon;
  final bool enabled;
  final bool loading;
  final String? testId;
  final String? href;
  final void Function()? onPressed;

  const FacetdButton({
    required this.label,
    this.variant = FacetdButtonVariant.filled,
    this.icon,
    this.enabled = true,
    this.loading = false,
    this.testId,
    this.href,
    this.onPressed,
  });
}

/// List row item with optional leading icon, subtitle, trailing node, and tap.
final class FacetdListTile extends FacetdNode {
  final String title;
  final String? subtitle;
  final FacetdIcon? leadingIcon;
  final FacetdNode? trailing;
  final String? testId;
  final String? href;
  final void Function()? onTap;

  const FacetdListTile({
    required this.title,
    this.subtitle,
    this.leadingIcon,
    this.trailing,
    this.testId,
    this.href,
    this.onTap,
  });
}

/// Compact pill badge with tokenized surface and foreground contrast.
final class FacetdBadge extends FacetdNode {
  final String label;
  final FacetdSurfaceRole surface;
  final FacetdSurfaceRole foreground;
  final String? testId;

  const FacetdBadge({
    required this.label,
    this.surface = FacetdSurfaceRole.primary,
    this.foreground = FacetdSurfaceRole.onPrimary,
    this.testId,
  });
}

/// Horizontal hairline divider with vertical spacing.
final class FacetdDivider extends FacetdNode {
  final FacetdSpacingRole spacing;

  const FacetdDivider({this.spacing = FacetdSpacingRole.sm});
}

/// Fixed tokenized whitespace spacer.
final class FacetdSpacer extends FacetdNode {
  final FacetdSpacingRole size;

  const FacetdSpacer({this.size = FacetdSpacingRole.md});
}

/// Escape hatch allowing renderer-specific custom widgets or Jaspr components
/// (or hybrid Flutter islands) to plug into a pure-Dart [FacetdNode] tree.
final class FacetdCustomSlot extends FacetdNode {
  final String slotId;
  final Map<String, Object?> props;
  final FacetdNode? fallback;

  const FacetdCustomSlot({
    required this.slotId,
    this.props = const <String, Object?>{},
    this.fallback,
  });
}

/// Responsive layout node selecting a child subtree from sealed viewport tiers
/// (`wide`, `desktop`, `tablet`, `phone`, `watch`) with optional `portrait` /
/// `landscape` specialization.
final class FacetdViewportNode extends FacetdNode {
  final FacetdViewportSlot<FacetdNode>? wideSlot;
  final FacetdViewportSlot<FacetdNode>? desktopSlot;
  final FacetdViewportSlot<FacetdNode>? tabletSlot;
  final FacetdViewportSlot<FacetdNode>? phoneSlot;
  final FacetdViewportSlot<FacetdNode>? watchSlot;
  final FacetdNode Function()? fallback;
  final FacetdViewportBreakpoints breakpoints;

  const FacetdViewportNode({
    this.wideSlot,
    this.desktopSlot,
    this.tabletSlot,
    this.phoneSlot,
    this.watchSlot,
    this.fallback,
    this.breakpoints = const FacetdViewportBreakpoints(),
  });

  /// Resolves the best matching non-empty slot for [viewport], or `null` when
  /// no tier defines a builder.
  FacetdViewportSlot<FacetdNode>? resolveSlot(FacetdViewportClass viewport) =>
      FacetdViewportBuilder<FacetdNode>(
        wideSlot: wideSlot,
        desktopSlot: desktopSlot,
        tabletSlot: tabletSlot,
        phoneSlot: phoneSlot,
        watchSlot: watchSlot,
      ).resolveSlot(viewport);

  /// Resolves the matching node for [viewport] using [FacetdViewportBuilder]'s
  /// fallback order, returning `null` if no slot or [fallback] is defined.
  FacetdNode? resolve(FacetdViewportClass viewport) =>
      resolveSlot(viewport)?.resolve(viewport.orientation) ?? fallback?.call();

  /// Returns a copy with the [WideViewport] tier configured.
  FacetdViewportNode wide({
    FacetdNode Function()? all,
    FacetdNode Function()? portrait,
    FacetdNode Function()? landscape,
  }) => _copyWith(
    wideSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Returns a copy with the [DesktopViewport] tier configured.
  FacetdViewportNode desktop({
    FacetdNode Function()? all,
    FacetdNode Function()? portrait,
    FacetdNode Function()? landscape,
  }) => _copyWith(
    desktopSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Returns a copy with the [TabletViewport] tier configured.
  FacetdViewportNode tablet({
    FacetdNode Function()? all,
    FacetdNode Function()? portrait,
    FacetdNode Function()? landscape,
  }) => _copyWith(
    tabletSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Returns a copy with the [PhoneViewport] tier configured.
  FacetdViewportNode phone({
    FacetdNode Function()? all,
    FacetdNode Function()? portrait,
    FacetdNode Function()? landscape,
  }) => _copyWith(
    phoneSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  /// Returns a copy with the [WatchViewport] tier configured.
  FacetdViewportNode watch({
    FacetdNode Function()? all,
    FacetdNode Function()? portrait,
    FacetdNode Function()? landscape,
  }) => _copyWith(
    watchSlot: makeViewportSlot(
      all: all,
      portrait: portrait,
      landscape: landscape,
    ),
  );

  FacetdViewportNode _copyWith({
    FacetdViewportSlot<FacetdNode>? wideSlot,
    FacetdViewportSlot<FacetdNode>? desktopSlot,
    FacetdViewportSlot<FacetdNode>? tabletSlot,
    FacetdViewportSlot<FacetdNode>? phoneSlot,
    FacetdViewportSlot<FacetdNode>? watchSlot,
  }) => FacetdViewportNode(
    wideSlot: wideSlot ?? this.wideSlot,
    desktopSlot: desktopSlot ?? this.desktopSlot,
    tabletSlot: tabletSlot ?? this.tabletSlot,
    phoneSlot: phoneSlot ?? this.phoneSlot,
    watchSlot: watchSlot ?? this.watchSlot,
    fallback: fallback,
    breakpoints: breakpoints,
  );
}
