import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:mfe_ui/mfe_ui.dart';

import 'jaspr_icons.dart';

/// Builder hook for rendering a [MfeCustomSlot] in Jaspr.
typedef MfeJasprCustomSlotBuilder =
    Component Function(BuildContext context, Map<String, Object?> props);

/// Lowers a pure-Dart [MfeNode] tree into semantic Jaspr HTML components
/// styled with CSS custom properties matching Flutter Material 3 rendering.
Component renderMfeNodeToJaspr(
  BuildContext context,
  MfeNode node, {
  Map<String, MfeJasprCustomSlotBuilder> customSlots =
      const <String, MfeJasprCustomSlotBuilder>{},
  void Function()? defaultOnBack,
}) {
  Component render(MfeNode child) => renderMfeNodeToJaspr(
    context,
    child,
    customSlots: customSlots,
    defaultOnBack: defaultOnBack,
  );

  return switch (node) {
    MfeScaffold(
      :final title,
      :final showBackButton,
      :final onBack,
      :final background,
      :final actions,
      :final body,
    ) =>
      div(
        <Component>[
          if (title != null || showBackButton || actions.isNotEmpty)
            header(
              <Component>[
                if (showBackButton)
                  button(
                    <Component>[renderJasprIcon(MfeIcon.arrowBack)],
                    type: ButtonType.button,
                    classes: 'mfe-app-bar-back',
                    onClick: onBack ?? defaultOnBack,
                    attributes: const <String, String>{
                      'aria-label': 'Back',
                      'title': 'Back',
                    },
                  ),
                if (title != null)
                  span(
                    <Component>[Component.text(title)],
                    classes: 'mfe-app-bar-title ${MfeTypographyRole.headingMd.cssClass}',
                  ),
                if (actions.isNotEmpty)
                  div(
                    <Component>[for (final action in actions) render(action)],
                    classes: 'mfe-app-bar-actions',
                  ),
              ],
              classes: 'mfe-app-bar',
            ),
          main_(
            <Component>[render(body)],
            classes: 'mfe-scaffold-body',
          ),
        ],
        classes: 'mfe-scaffold',
        styles: Styles(
          raw: <String, String>{'background-color': background.cssVar},
        ),
      ),

    MfeCenteredContainer(:final maxWidth, :final padding, :final child) =>
      div(
        <Component>[
          div(
            <Component>[render(child)],
            classes: 'mfe-constrained',
            styles: Styles(
              raw: <String, String>{
                'max-width': '${_fmtPx(maxWidth)}px',
                if (padding != MfeSpacingRole.none) 'padding': padding.cssVar,
              },
            ),
          ),
        ],
        classes: 'mfe-centered',
      ),

    MfeColumn(
      :final gap,
      :final mainAxisAlignment,
      :final crossAxisAlignment,
      :final scrollable,
      :final shrinkWrap,
      :final padding,
      :final children,
    ) =>
      div(
        <Component>[for (final child in children) render(child)],
        classes: scrollable ? 'mfe-column mfe-column-scroll' : 'mfe-column',
        styles: Styles(
          raw: <String, String>{
            if (gap != MfeSpacingRole.none) 'gap': gap.cssVar,
            if (padding != MfeSpacingRole.none) 'padding': padding.cssVar,
            'justify-content': _justifyContent(mainAxisAlignment),
            'align-items': _alignItems(crossAxisAlignment),
            if (!shrinkWrap && !scrollable) 'flex': '1 1 auto',
          },
        ),
      ),

    MfeRow(
      :final gap,
      :final mainAxisAlignment,
      :final crossAxisAlignment,
      :final children,
    ) =>
      div(
        <Component>[for (final child in children) render(child)],
        classes: 'mfe-row',
        styles: Styles(
          raw: <String, String>{
            if (gap != MfeSpacingRole.none) 'gap': gap.cssVar,
            'justify-content': _justifyContent(mainAxisAlignment),
            'align-items': _alignItems(crossAxisAlignment),
          },
        ),
      ),

    MfeCard(
      :final surface,
      :final radius,
      :final elevation,
      :final padding,
      :final bordered,
      :final child,
    ) =>
      div(
        <Component>[render(child)],
        classes: bordered
            ? 'mfe-card mfe-card-bordered ${elevation.cssClass}'
            : 'mfe-card ${elevation.cssClass}',
        styles: Styles(
          raw: <String, String>{
            'background-color': surface.cssVar,
            'border-radius': radius.cssVar,
            if (padding != MfeSpacingRole.none) 'padding': padding.cssVar,
          },
        ),
      ),

    MfeText(
      :final text,
      :final typography,
      :final color,
      :final testId,
      :final semanticsLabel,
    ) =>
      span(
        <Component>[Component.text(text)],
        key: testId != null ? ValueKey<String>(testId) : null,
        classes: typography.cssClass,
        styles: Styles(raw: <String, String>{'color': color.cssVar}),
        attributes: <String, String>{
          if (testId != null) 'data-testid': testId,
          if (semanticsLabel != null) 'aria-label': semanticsLabel,
        },
      ),

    MfeTextField(
      :final fieldKey,
      :final label,
      :final value,
      :final errorText,
      :final placeholder,
      :final enabled,
      :final onChanged,
      :final onSubmitted,
    ) =>
      () {
        final inputComponent = input<String>(
          key: ValueKey<String>('field:$fieldKey'),
          id: fieldKey,
          type: InputType.text,
          classes: 'mfe-field-input',
          value: value,
          disabled: !enabled,
          onInput: onChanged,
          attributes: <String, String>{
            'data-testid': fieldKey,
            if (placeholder != null) 'placeholder': placeholder,
            if (errorText != null) 'aria-invalid': 'true',
          },
        );
        return div(
          <Component>[
            Component.element(
              tag: 'label',
              classes: 'mfe-field-label',
              attributes: <String, String>{'for': fieldKey},
              children: <Component>[Component.text(label)],
            ),
            if (onSubmitted != null)
              form(
                <Component>[inputComponent],
                classes: 'mfe-field-form',
                events: <String, EventCallback>{
                  'submit': (event) {
                    if (kIsWeb) {
                      event.preventDefault();
                    }
                    onSubmitted(value);
                  },
                },
              )
            else
              inputComponent,
            if (errorText != null)
              span(
                <Component>[Component.text(errorText)],
                classes: 'mfe-field-error',
                attributes: const <String, String>{'role': 'alert'},
              ),
          ],
          classes: errorText != null ? 'mfe-field mfe-field--error' : 'mfe-field',
        );
      }(),

    MfeButton(
      :final label,
      :final variant,
      :final icon,
      :final enabled,
      :final loading,
      :final testId,
      :final href,
      :final onPressed,
    ) =>
      () {
        final children = <Component>[
          if (icon != null) renderJasprIcon(icon, size: 18),
          Component.text(label),
        ];
        final classes = 'mfe-btn ${_buttonVariantClass(variant)}';
        final key = testId != null ? ValueKey<String>(testId) : null;
        final attributes = testId != null
            ? <String, String>{'data-testid': testId}
            : null;
        if (href != null && enabled && !loading) {
          return a(
            children,
            key: key,
            href: href,
            classes: classes,
            attributes: attributes,
            events: onPressed != null
                ? <String, EventCallback>{
                    'click': (event) {
                      if (kIsWeb) {
                        event.preventDefault();
                      }
                      onPressed();
                    },
                  }
                : null,
          );
        }
        return button(
          children,
          key: key,
          type: ButtonType.button,
          classes: classes,
          disabled: !enabled || loading,
          onClick: (enabled && !loading) ? onPressed : null,
          attributes: attributes,
        );
      }(),

    MfeListTile(
      :final title,
      :final subtitle,
      :final leadingIcon,
      :final trailing,
      :final testId,
      :final href,
      :final onTap,
    ) =>
      () {
        final children = <Component>[
          if (leadingIcon != null)
            span(
              <Component>[renderJasprIcon(leadingIcon, size: 22)],
              classes: 'mfe-list-tile-icon',
            ),
          div(
            <Component>[
              span(
                <Component>[Component.text(title)],
                classes: 'mfe-list-tile-title ${MfeTypographyRole.bodyMd.cssClass}',
              ),
              if (subtitle != null)
                span(
                  <Component>[Component.text(subtitle)],
                  classes: 'mfe-list-tile-subtitle ${MfeTypographyRole.caption.cssClass}',
                ),
            ],
            classes: 'mfe-list-tile-content',
          ),
          if (trailing != null)
            span(
              <Component>[render(trailing)],
              classes: 'mfe-list-tile-trailing',
            ),
        ];
        final key = testId != null ? ValueKey<String>(testId) : null;
        if (href != null) {
          return a(
            children,
            key: key,
            href: href,
            classes: 'mfe-list-tile mfe-list-tile-clickable',
            attributes: testId != null
                ? <String, String>{'data-testid': testId}
                : null,
            events: onTap != null
                ? <String, EventCallback>{
                    'click': (event) {
                      if (kIsWeb) {
                        event.preventDefault();
                      }
                      onTap();
                    },
                  }
                : null,
          );
        }
        return div(
          children,
          key: key,
          classes: onTap != null
              ? 'mfe-list-tile mfe-list-tile-clickable'
              : 'mfe-list-tile',
          attributes: <String, String>{
            if (testId != null) 'data-testid': testId,
            if (onTap != null) 'role': 'button',
            if (onTap != null) 'tabindex': '0',
          },
          events: onTap != null
              ? <String, EventCallback>{'click': (_) => onTap()}
              : null,
        );
      }(),

    MfeBadge(:final label, :final surface, :final foreground, :final testId) =>
      span(
        <Component>[Component.text(label)],
        key: testId != null ? ValueKey<String>(testId) : null,
        classes: 'mfe-badge',
        styles: Styles(
          raw: <String, String>{
            'background-color': surface.cssVar,
            'color': foreground.cssVar,
          },
        ),
        attributes: testId != null
            ? <String, String>{'data-testid': testId}
            : null,
      ),

    MfeDivider(:final spacing) => div(
      <Component>[
        const Component.element(tag: 'hr', classes: 'mfe-divider'),
      ],
      styles: Styles(
        raw: <String, String>{'padding': '${spacing.cssVar} 0'},
      ),
    ),

    MfeSpacer(:final size) => div(
      const <Component>[],
      classes: 'mfe-spacer',
      styles: Styles(
        raw: <String, String>{'width': size.cssVar, 'height': size.cssVar},
      ),
    ),

    MfeCustomSlot(:final slotId, :final props, :final fallback) =>
      customSlots[slotId]?.call(context, props) ??
          (fallback != null ? render(fallback) : const Component.empty()),
  };
}

String _buttonVariantClass(MfeButtonVariant variant) => switch (variant) {
  MfeButtonVariant.filled => 'mfe-btn-filled',
  MfeButtonVariant.outlined => 'mfe-btn-outlined',
  MfeButtonVariant.text => 'mfe-btn-text',
};

String _justifyContent(MfeMainAxisAlignment alignment) => switch (alignment) {
  MfeMainAxisAlignment.start => 'flex-start',
  MfeMainAxisAlignment.center => 'center',
  MfeMainAxisAlignment.end => 'flex-end',
  MfeMainAxisAlignment.spaceBetween => 'space-between',
};

String _alignItems(MfeCrossAxisAlignment alignment) => switch (alignment) {
  MfeCrossAxisAlignment.start => 'flex-start',
  MfeCrossAxisAlignment.center => 'center',
  MfeCrossAxisAlignment.end => 'flex-end',
  MfeCrossAxisAlignment.stretch => 'stretch',
};

String _fmtPx(double value) =>
    value == value.roundToDouble() ? value.round().toString() : value.toString();
