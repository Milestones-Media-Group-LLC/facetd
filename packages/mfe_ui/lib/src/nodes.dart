import 'package:design_tokens_core/ir.dart';

/// Semantic icons shared across Flutter (`Icons.*`) and Jaspr (inline SVG).
enum MfeIcon {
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

/// Visual emphasis variants for [MfeButton].
enum MfeButtonVariant { filled, outlined, text }

/// Main-axis flex alignment shared across Flutter and Jaspr layouts.
enum MfeMainAxisAlignment { start, center, end, spaceBetween }

/// Cross-axis flex alignment shared across Flutter and Jaspr layouts.
enum MfeCrossAxisAlignment { start, center, end, stretch }

/// Pure-Dart declarative UI tree lowered identically into Flutter widgets
/// (`mfe_ui_flutter`) and Jaspr DOM components (`mfe_ui_jaspr`).
sealed class MfeNode {
  const MfeNode();
}

/// Page scaffold with an optional top app bar and scrollable/structured body.
final class MfeScaffold extends MfeNode {
  final String? title;
  final bool showBackButton;
  final void Function()? onBack;
  final MfeSurfaceRole background;
  final List<MfeNode> actions;
  final MfeNode body;

  const MfeScaffold({
    this.title,
    this.showBackButton = false,
    this.onBack,
    this.background = MfeSurfaceRole.background,
    this.actions = const <MfeNode>[],
    required this.body,
  });
}

/// Centers [child] within a maximum width and optional tokenized padding.
final class MfeCenteredContainer extends MfeNode {
  final double maxWidth;
  final MfeSpacingRole padding;
  final MfeNode child;

  const MfeCenteredContainer({
    this.maxWidth = 560,
    this.padding = MfeSpacingRole.none,
    required this.child,
  });
}

/// Vertical flex/list container with optional tokenized gap and scrolling.
final class MfeColumn extends MfeNode {
  final MfeSpacingRole gap;
  final MfeMainAxisAlignment mainAxisAlignment;
  final MfeCrossAxisAlignment crossAxisAlignment;
  final bool scrollable;
  final bool shrinkWrap;
  final MfeSpacingRole padding;
  final List<MfeNode> children;

  const MfeColumn({
    this.gap = MfeSpacingRole.none,
    this.mainAxisAlignment = MfeMainAxisAlignment.start,
    this.crossAxisAlignment = MfeCrossAxisAlignment.stretch,
    this.scrollable = false,
    this.shrinkWrap = false,
    this.padding = MfeSpacingRole.none,
    required this.children,
  });
}

/// Horizontal flex container with tokenized gap.
final class MfeRow extends MfeNode {
  final MfeSpacingRole gap;
  final MfeMainAxisAlignment mainAxisAlignment;
  final MfeCrossAxisAlignment crossAxisAlignment;
  final List<MfeNode> children;

  const MfeRow({
    this.gap = MfeSpacingRole.none,
    this.mainAxisAlignment = MfeMainAxisAlignment.start,
    this.crossAxisAlignment = MfeCrossAxisAlignment.center,
    required this.children,
  });
}

/// Elevated and rounded surface card backed by semantic design tokens.
final class MfeCard extends MfeNode {
  final MfeSurfaceRole surface;
  final MfeRadiusRole radius;
  final MfeElevationRole elevation;
  final MfeSpacingRole padding;
  final bool bordered;
  final MfeNode child;

  const MfeCard({
    this.surface = MfeSurfaceRole.surface,
    this.radius = MfeRadiusRole.medium,
    this.elevation = MfeElevationRole.low,
    this.padding = MfeSpacingRole.md,
    this.bordered = true,
    required this.child,
  });
}

/// Styled text element using semantic typography and color roles.
final class MfeText extends MfeNode {
  final String text;
  final MfeTypographyRole typography;
  final MfeSurfaceRole color;
  final String? testId;
  final String? semanticsLabel;

  const MfeText(
    this.text, {
    this.typography = MfeTypographyRole.bodyMd,
    this.color = MfeSurfaceRole.textPrimary,
    this.testId,
    this.semanticsLabel,
  });
}

/// Controlled text input field with Material-3-matched outlined styling.
final class MfeTextField extends MfeNode {
  final String fieldKey;
  final String label;
  final String value;
  final String? errorText;
  final String? placeholder;
  final bool enabled;
  final void Function(String value)? onChanged;
  final void Function(String value)? onSubmitted;

  const MfeTextField({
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
final class MfeButton extends MfeNode {
  final String label;
  final MfeButtonVariant variant;
  final MfeIcon? icon;
  final bool enabled;
  final bool loading;
  final String? testId;
  final String? href;
  final void Function()? onPressed;

  const MfeButton({
    required this.label,
    this.variant = MfeButtonVariant.filled,
    this.icon,
    this.enabled = true,
    this.loading = false,
    this.testId,
    this.href,
    this.onPressed,
  });
}

/// List row item with optional leading icon, subtitle, trailing node, and tap.
final class MfeListTile extends MfeNode {
  final String title;
  final String? subtitle;
  final MfeIcon? leadingIcon;
  final MfeNode? trailing;
  final String? testId;
  final String? href;
  final void Function()? onTap;

  const MfeListTile({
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
final class MfeBadge extends MfeNode {
  final String label;
  final MfeSurfaceRole surface;
  final MfeSurfaceRole foreground;
  final String? testId;

  const MfeBadge({
    required this.label,
    this.surface = MfeSurfaceRole.primary,
    this.foreground = MfeSurfaceRole.onPrimary,
    this.testId,
  });
}

/// Horizontal hairline divider with vertical spacing.
final class MfeDivider extends MfeNode {
  final MfeSpacingRole spacing;

  const MfeDivider({this.spacing = MfeSpacingRole.sm});
}

/// Fixed tokenized whitespace spacer.
final class MfeSpacer extends MfeNode {
  final MfeSpacingRole size;

  const MfeSpacer({this.size = MfeSpacingRole.md});
}

/// Escape hatch allowing renderer-specific custom widgets or Jaspr components
/// (or hybrid Flutter islands) to plug into a pure-Dart [MfeNode] tree.
final class MfeCustomSlot extends MfeNode {
  final String slotId;
  final Map<String, Object?> props;
  final MfeNode? fallback;

  const MfeCustomSlot({
    required this.slotId,
    this.props = const <String, Object?>{},
    this.fallback,
  });
}
