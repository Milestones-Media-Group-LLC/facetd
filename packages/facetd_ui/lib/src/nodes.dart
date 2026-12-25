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

/// Image sizing behavior shared across Flutter (`BoxFit`) and Jaspr (`object-fit`).
enum FacetdImageFit { cover, contain, fill }

/// HTTP method for [FacetdForm] submissions in SSR renderers.
enum FacetdFormMethod { get, post }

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

/// Semantic anchor link (`<a>` in Jaspr, tappable wrapper in Flutter).
///
/// Use [FacetdButton.href] or [FacetdListTile.href] for button- or tile-styled
/// links; use [FacetdLink] for inline text links or wrapping arbitrary subtrees.
final class FacetdLink extends FacetdNode {
  final String href;
  final FacetdNode child;
  final String? testId;
  final String? semanticsLabel;
  final void Function()? onPressed;

  const FacetdLink({
    required this.href,
    required this.child,
    this.testId,
    this.semanticsLabel,
    this.onPressed,
  });
}

/// Compact interactive filter or tag chip.
final class FacetdChip extends FacetdNode {
  final String label;
  final bool selected;
  final bool enabled;
  final String? testId;
  final String? href;
  final void Function()? onPressed;

  const FacetdChip({
    required this.label,
    this.selected = false,
    this.enabled = true,
    this.testId,
    this.href,
    this.onPressed,
  });
}

/// Option entry shared by [FacetdSegmentedControl] and [FacetdSelect].
final class FacetdOption<T> {
  final T value;
  final String label;
  final FacetdIcon? icon;
  final bool enabled;
  final String? testId;

  const FacetdOption({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
    this.testId,
  });
}

/// Compact single-select segmented control for 2-4 mutually exclusive options.
///
/// Use [isInteractive], [selectedIndex], and [selectIndex] inside generic
/// [FacetdNode] renderers instead of reading the contravariant [onChanged]
/// callback through the non-generic supertype.
final class FacetdSegmentedControl<T> extends FacetdNode {
  final List<FacetdOption<T>> options;
  final T? selected;
  final bool enabled;
  final bool emptySelectionAllowed;
  final String? semanticsLabel;
  final String? testId;
  final void Function(T value)? onChanged;

  const FacetdSegmentedControl({
    required this.options,
    this.selected,
    this.enabled = true,
    this.emptySelectionAllowed = false,
    this.semanticsLabel,
    this.testId,
    this.onChanged,
  });

  /// Whether this control accepts user interaction.
  bool get isInteractive => enabled && onChanged != null;

  /// Returns the index of the option matching [selected], or `null` when
  /// [selected] is `null` or does not match any option.
  int? get selectedIndex {
    final current = selected;
    if (current == null) return null;
    for (var i = 0; i < options.length; i++) {
      if (options[i].value == current) return i;
    }
    return null;
  }

  /// Calls [onChanged] with the option at [index] when enabled and in bounds.
  void selectIndex(int index) {
    if (!enabled || index < 0 || index >= options.length) return;
    final option = options[index];
    if (!option.enabled) return;
    onChanged?.call(option.value);
  }
}

/// Strictly controlled single-select dropdown control for 5+ options.
///
/// Use [isInteractive], [selectedIndex], and [selectIndex] inside generic
/// [FacetdNode] renderers instead of reading the contravariant [onChanged]
/// callback through the non-generic supertype.
final class FacetdSelect<T> extends FacetdNode {
  final List<FacetdOption<T>> options;
  final T? selected;
  final String? label;
  final String? placeholder;
  final String? fieldKey;
  final bool enabled;
  final String? testId;
  final void Function(T value)? onChanged;

  const FacetdSelect({
    required this.options,
    this.selected,
    this.label,
    this.placeholder,
    this.fieldKey,
    this.enabled = true,
    this.testId,
    this.onChanged,
  });

  /// Whether this control accepts user interaction.
  bool get isInteractive => enabled && onChanged != null;

  /// Returns the index of the option matching [selected], or `null` when
  /// [selected] is `null` or does not match any option.
  int? get selectedIndex {
    final current = selected;
    if (current == null) return null;
    for (var i = 0; i < options.length; i++) {
      if (options[i].value == current) return i;
    }
    return null;
  }

  /// Calls [onChanged] with the option at [index] when enabled and in bounds.
  void selectIndex(int index) {
    if (!enabled || index < 0 || index >= options.length) return;
    final option = options[index];
    if (!option.enabled) return;
    onChanged?.call(option.value);
  }
}

/// Controlled binary toggle switch with an accessible text label.
final class FacetdSwitch extends FacetdNode {
  final String label;
  final bool value;
  final bool enabled;
  final String? fieldKey;
  final String? testId;
  final void Function(bool value)? onChanged;

  const FacetdSwitch({
    required this.label,
    required this.value,
    this.enabled = true,
    this.fieldKey,
    this.testId,
    this.onChanged,
  });
}

/// Network or asset image with required accessibility text and optional ratio.
final class FacetdImage extends FacetdNode {
  final String src;
  final String alt;
  final double? aspectRatio;
  final FacetdImageFit fit;
  final String? testId;

  const FacetdImage({
    required this.src,
    required this.alt,
    this.aspectRatio,
    this.fit = FacetdImageFit.cover,
    this.testId,
  });
}

/// Declarative form container supporting zero-JS SSR submission and Flutter submit.
///
/// In Flutter, this renders a `Form` container and relies on descendant
/// [FacetdTextField.onSubmitted] / [FacetdButton.onPressed] rather than
/// auto-invoking [onSubmit].
final class FacetdForm extends FacetdNode {
  final String? action;
  final FacetdFormMethod method;
  final void Function()? onSubmit;
  final String? testId;
  final List<FacetdNode> children;

  const FacetdForm({
    this.action,
    this.method = FacetdFormMethod.get,
    this.onSubmit,
    this.testId,
    required this.children,
  });
}

/// Responsive wrapping flex container with tokenized main/cross-axis gaps.
final class FacetdWrap extends FacetdNode {
  final FacetdSpacingRole gap;
  final FacetdSpacingRole runGap;
  final FacetdMainAxisAlignment alignment;
  final List<FacetdNode> children;

  const FacetdWrap({
    this.gap = FacetdSpacingRole.none,
    this.runGap = FacetdSpacingRole.none,
    this.alignment = FacetdMainAxisAlignment.start,
    required this.children,
  });
}

/// Pure-Dart typed video node lowered to `<video>` in Jaspr and resolved via
/// a `MicroScope`-registered delegate in Flutter (with [fallback] or tokenized
/// poster placeholder when unregistered).
final class FacetdVideo extends FacetdNode {
  final String src;
  final String? posterSrc;
  final String? title;
  final double? aspectRatio;
  final bool controls;
  final bool autoplay;
  final bool loop;
  final bool muted;
  final String? testId;
  final FacetdNode? fallback;

  const FacetdVideo({
    required this.src,
    this.posterSrc,
    this.title,
    this.aspectRatio,
    this.controls = true,
    this.autoplay = false,
    this.loop = false,
    this.muted = false,
    this.testId,
    this.fallback,
  });
}

/// Pure-Dart typed audio node lowered to `<audio>` in Jaspr and resolved via
/// a `MicroScope`-registered delegate in Flutter (with [fallback] or tokenized
/// placeholder when unregistered).
final class FacetdAudio extends FacetdNode {
  final String src;
  final String? title;
  final bool controls;
  final bool autoplay;
  final bool loop;
  final bool muted;
  final String? testId;
  final FacetdNode? fallback;

  const FacetdAudio({
    required this.src,
    this.title,
    this.controls = true,
    this.autoplay = false,
    this.loop = false,
    this.muted = false,
    this.testId,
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
