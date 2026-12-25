import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:facetd_ui/facetd_ui.dart';

import 'jaspr_icons.dart';

/// Builder hook for rendering a [FacetdCustomSlot] in Jaspr.
typedef FacetdJasprCustomSlotBuilder = Component Function(
  BuildContext context,
  Map<String, Object?> props,
);

/// Lowers a pure-Dart [FacetdNode] tree into semantic Jaspr HTML components
/// styled with CSS custom properties matching Flutter Material 3 rendering.
Component renderFacetdNodeToJaspr(
  BuildContext context,
  FacetdNode node, {
  Map<String, FacetdJasprCustomSlotBuilder> customSlots =
      const <String, FacetdJasprCustomSlotBuilder>{},
  void Function()? defaultOnBack,
}) => _renderFacetdNodeToJaspr(
  context,
  node,
  customSlots: customSlots,
  defaultOnBack: defaultOnBack,
);

Component _renderFacetdNodeToJaspr(
  BuildContext context,
  FacetdNode node, {
  Map<String, FacetdJasprCustomSlotBuilder> customSlots =
      const <String, FacetdJasprCustomSlotBuilder>{},
  void Function()? defaultOnBack,
  bool inForm = false,
}) {
  Component render(FacetdNode child) => _renderFacetdNodeToJaspr(
    context,
    child,
    customSlots: customSlots,
    defaultOnBack: defaultOnBack,
    inForm: inForm,
  );

  return switch (node) {
    FacetdScaffold(
      :final title,
      :final showBackButton,
      :final onBack,
      :final background,
      :final actions,
      :final body,
    ) =>
      div(
        <Component>[
          const a(
            <Component>[Component.text('Skip to main content')],
            href: '#main-content',
            classes: 'facetd-skip-link',
          ),
          if (title != null || showBackButton || actions.isNotEmpty)
            header(<Component>[
              if (showBackButton)
                button(
                  <Component>[renderJasprIcon(FacetdIcon.arrowBack)],
                  type: ButtonType.button,
                  classes: 'facetd-app-bar-back',
                  onClick: onBack ?? defaultOnBack,
                  attributes: const <String, String>{
                    'aria-label': 'Back',
                    'title': 'Back',
                  },
                ),
              if (title != null)
                h1(
                  <Component>[Component.text(title)],
                  classes:
                      'facetd-app-bar-title ${FacetdTypographyRole.headingMd.cssClass}',
                ),
              if (actions.isNotEmpty)
                div(<Component>[
                  for (final action in actions) render(action),
                ], classes: 'facetd-app-bar-actions'),
            ], classes: 'facetd-app-bar'),
          main_(
            <Component>[render(body)],
            id: 'main-content',
            classes: 'facetd-scaffold-body',
            attributes: const <String, String>{'tabindex': '-1'},
          ),
        ],
        classes: 'facetd-scaffold',
        styles: Styles(
          raw: <String, String>{'background-color': background.cssVar},
        ),
      ),

    FacetdCenteredContainer(:final maxWidth, :final padding, :final child) =>
      div(<Component>[
        div(
          <Component>[render(child)],
          classes: 'facetd-constrained',
          styles: Styles(
            raw: <String, String>{
              'max-width': '${_fmtPx(maxWidth)}px',
              if (padding != FacetdSpacingRole.none) 'padding': padding.cssVar,
            },
          ),
        ),
      ], classes: 'facetd-centered'),

    FacetdColumn(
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
        classes: scrollable
            ? 'facetd-column facetd-column-scroll'
            : 'facetd-column',
        styles: Styles(
          raw: <String, String>{
            if (gap != FacetdSpacingRole.none) 'gap': gap.cssVar,
            if (padding != FacetdSpacingRole.none) 'padding': padding.cssVar,
            'justify-content': _justifyContent(mainAxisAlignment),
            'align-items': _alignItems(crossAxisAlignment),
            if (!shrinkWrap && !scrollable) 'flex': '1 1 auto',
          },
        ),
      ),

    FacetdRow(
      :final gap,
      :final mainAxisAlignment,
      :final crossAxisAlignment,
      :final children,
    ) =>
      div(
        <Component>[for (final child in children) render(child)],
        classes: 'facetd-row',
        styles: Styles(
          raw: <String, String>{
            if (gap != FacetdSpacingRole.none) 'gap': gap.cssVar,
            'justify-content': _justifyContent(mainAxisAlignment),
            'align-items': _alignItems(crossAxisAlignment),
          },
        ),
      ),

    FacetdCard(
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
            ? 'facetd-card facetd-card-bordered ${elevation.cssClass}'
            : 'facetd-card ${elevation.cssClass}',
        styles: Styles(
          raw: <String, String>{
            'background-color': surface.cssVar,
            'border-radius': radius.cssVar,
            if (padding != FacetdSpacingRole.none) 'padding': padding.cssVar,
          },
        ),
      ),

    FacetdText(
      :final text,
      :final typography,
      :final color,
      :final testId,
      :final semanticsLabel,
    ) =>
      () {
        final children = <Component>[Component.text(text)];
        final key = testId != null ? ValueKey<String>(testId) : null;
        final classes = typography.cssClass;
        final styles = Styles(raw: <String, String>{'color': color.cssVar});
        final attributes = <String, String>{
          'data-testid': ?testId,
          'aria-label': ?semanticsLabel,
        };
        return switch (typography) {
          FacetdTypographyRole.headingLg => h2(
            children,
            key: key,
            classes: classes,
            styles: styles,
            attributes: attributes,
          ),
          FacetdTypographyRole.headingMd => h3(
            children,
            key: key,
            classes: classes,
            styles: styles,
            attributes: attributes,
          ),
          FacetdTypographyRole.bodyMd || FacetdTypographyRole.caption => span(
            children,
            key: key,
            classes: classes,
            styles: styles,
            attributes: attributes,
          ),
        };
      }(),

    FacetdTextField(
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
        final errorId = '$fieldKey-error';
        final inputComponent = input<String>(
          key: ValueKey<String>('field:$fieldKey'),
          id: fieldKey,
          name: fieldKey,
          type: InputType.text,
          classes: 'facetd-field-input',
          value: value,
          disabled: !enabled,
          onInput: onChanged,
          attributes: <String, String>{
            'data-testid': fieldKey,
            'placeholder': ?placeholder,
            if (errorText != null) 'aria-invalid': 'true',
            if (errorText != null) 'aria-describedby': errorId,
          },
        );
        return div(
          <Component>[
            Component.element(
              tag: 'label',
              classes: 'facetd-field-label',
              attributes: <String, String>{'for': fieldKey},
              children: <Component>[Component.text(label)],
            ),
            if (onSubmitted != null && !inForm)
              form(
                <Component>[inputComponent],
                classes: 'facetd-field-form',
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
                id: errorId,
                classes: 'facetd-field-error',
                attributes: const <String, String>{'role': 'alert'},
              ),
          ],
          classes: errorText != null
              ? 'facetd-field facetd-field--error'
              : 'facetd-field',
        );
      }(),

    FacetdButton(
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
        final classes = 'facetd-btn ${_buttonVariantClass(variant)}';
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
        final buttonAttributes = <String, String>{
          'data-testid': ?testId,
          if (loading) 'aria-busy': 'true',
        };
        return button(
          children,
          key: key,
          type: ButtonType.button,
          classes: classes,
          disabled: !enabled || loading,
          onClick: (enabled && !loading) ? onPressed : null,
          attributes: buttonAttributes.isEmpty ? null : buttonAttributes,
        );
      }(),

    FacetdListTile(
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
            span(<Component>[
              renderJasprIcon(leadingIcon, size: 22),
            ], classes: 'facetd-list-tile-icon'),
          span(<Component>[
            span(
              <Component>[Component.text(title)],
              classes:
                  'facetd-list-tile-title ${FacetdTypographyRole.bodyMd.cssClass}',
            ),
            if (subtitle != null)
              span(
                <Component>[Component.text(subtitle)],
                classes:
                    'facetd-list-tile-subtitle ${FacetdTypographyRole.caption.cssClass}',
              ),
          ], classes: 'facetd-list-tile-content'),
          if (trailing != null)
            span(<Component>[
              render(trailing),
            ], classes: 'facetd-list-tile-trailing'),
        ];
        final key = testId != null ? ValueKey<String>(testId) : null;
        if (href != null) {
          return a(
            children,
            key: key,
            href: href,
            classes: 'facetd-list-tile facetd-list-tile-clickable',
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
        if (onTap != null) {
          return button(
            children,
            key: key,
            type: ButtonType.button,
            classes: 'facetd-list-tile facetd-list-tile-clickable',
            attributes: testId != null
                ? <String, String>{'data-testid': testId}
                : null,
            onClick: onTap,
          );
        }
        return div(
          children,
          key: key,
          classes: 'facetd-list-tile',
          attributes: testId != null
              ? <String, String>{'data-testid': testId}
              : null,
        );
      }(),

    FacetdBadge(
      :final label,
      :final surface,
      :final foreground,
      :final testId,
    ) =>
      span(
        <Component>[Component.text(label)],
        key: testId != null ? ValueKey<String>(testId) : null,
        classes: 'facetd-badge',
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

    FacetdDivider(:final spacing) => div(const <Component>[
      Component.element(tag: 'hr', classes: 'facetd-divider'),
    ], styles: Styles(raw: <String, String>{'padding': '${spacing.cssVar} 0'})),

    FacetdSpacer(:final size) => div(
      const <Component>[],
      classes: 'facetd-spacer',
      styles: Styles(
        raw: <String, String>{'width': size.cssVar, 'height': size.cssVar},
      ),
    ),

    FacetdCustomSlot(:final slotId, :final props, :final fallback) =>
      customSlots[slotId]?.call(context, props) ??
          (fallback != null ? render(fallback) : const Component.empty()),

    FacetdLink(
      :final href,
      :final child,
      :final testId,
      :final semanticsLabel,
      :final onPressed,
    ) =>
      a(
        <Component>[render(child)],
        key: testId != null ? ValueKey<String>(testId) : null,
        href: href,
        classes: 'facetd-link',
        attributes: <String, String>{
          'data-testid': ?testId,
          'aria-label': ?semanticsLabel,
        },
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
      ),

    FacetdChip(
      :final label,
      :final selected,
      :final enabled,
      :final testId,
      :final href,
      :final onPressed,
    ) =>
      () {
        final classes = selected
            ? 'facetd-chip facetd-chip--selected'
            : 'facetd-chip';
        final key = testId != null ? ValueKey<String>(testId) : null;
        if (href != null && enabled) {
          return a(
            <Component>[Component.text(label)],
            key: key,
            href: href,
            classes: classes,
            attributes: <String, String>{
              'data-testid': ?testId,
              if (selected) 'aria-current': 'true',
            },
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
          <Component>[Component.text(label)],
          key: key,
          type: ButtonType.button,
          classes: classes,
          disabled: !enabled,
          onClick: enabled ? onPressed : null,
          attributes: <String, String>{
            'data-testid': ?testId,
            'aria-pressed': selected ? 'true' : 'false',
          },
        );
      }(),

    FacetdSegmentedControl() => () {
      if (node.options.isEmpty) return const Component.empty();
      final selectedIdx = node.selectedIndex;
      return div(
        <Component>[
          for (var i = 0; i < node.options.length; i++)
            () {
              final opt = node.options[i];
              final isSelected = selectedIdx == i;
              final isDisabled = !node.enabled || !opt.enabled;
              return button(
                <Component>[
                  if (opt.icon != null) renderJasprIcon(opt.icon!, size: 16),
                  Component.text(opt.label),
                ],
                key: opt.testId != null ? ValueKey<String>(opt.testId!) : null,
                type: ButtonType.button,
                classes: isSelected
                    ? 'facetd-segmented-item facetd-segmented-item--selected'
                    : 'facetd-segmented-item',
                disabled: isDisabled,
                onClick: (node.isInteractive && opt.enabled)
                    ? () => node.selectIndex(i)
                    : null,
                attributes: <String, String>{
                  'role': 'radio',
                  'aria-checked': isSelected ? 'true' : 'false',
                  'data-testid': ?opt.testId,
                },
              );
            }(),
        ],
        key: node.testId != null ? ValueKey<String>(node.testId!) : null,
        classes: 'facetd-segmented',
        attributes: <String, String>{
          'role': 'radiogroup',
          'aria-label': ?node.semanticsLabel,
          'data-testid': ?node.testId,
        },
      );
    }(),

    FacetdSelect() => () {
      final selectedIdx = node.selectedIndex;
      final selectId = node.fieldKey ?? node.testId;
      return div(<Component>[
        if (node.label != null)
          label(
            <Component>[Component.text(node.label!)],
            htmlFor: selectId,
            classes: 'facetd-field-label',
          ),
        select(
          <Component>[
            if (node.placeholder != null)
              option(
                <Component>[Component.text(node.placeholder!)],
                value: '',
                selected: selectedIdx == null,
                disabled: true,
              ),
            for (var i = 0; i < node.options.length; i++)
              option(
                <Component>[Component.text(node.options[i].label)],
                key: node.options[i].testId != null
                    ? ValueKey<String>(node.options[i].testId!)
                    : null,
                value: '$i',
                selected: selectedIdx == i,
                disabled: !node.options[i].enabled,
                attributes: <String, String>{
                  'data-testid': ?node.options[i].testId,
                },
              ),
          ],
          key: node.testId != null ? ValueKey<String>(node.testId!) : null,
          id: selectId,
          name: node.fieldKey,
          value: selectedIdx != null ? '$selectedIdx' : '',
          classes: 'facetd-select',
          disabled: !node.enabled,
          onChange: node.isInteractive
              ? (List<String> values) {
                  if (values.isEmpty) return;
                  final parsed = int.tryParse(values.first);
                  if (parsed != null) node.selectIndex(parsed);
                }
              : null,
          attributes: <String, String>{'data-testid': ?node.testId},
        ),
      ], classes: 'facetd-select-field');
    }(),

    FacetdSwitch() => label(
      <Component>[
        input<bool>(
          key: node.testId != null ? ValueKey<String>(node.testId!) : null,
          type: InputType.checkbox,
          name: node.fieldKey,
          classes: 'facetd-switch-input',
          checked: node.value,
          disabled: !node.enabled,
          onChange: node.enabled ? node.onChanged : null,
          attributes: <String, String>{
            'role': 'switch',
            'data-testid': ?node.testId,
          },
        ),
        const span(
          <Component>[],
          classes: 'facetd-switch-track',
          attributes: <String, String>{'aria-hidden': 'true'},
        ),
        span(<Component>[
          Component.text(node.label),
        ], classes: 'facetd-switch-label'),
      ],
      classes: node.enabled
          ? 'facetd-switch'
          : 'facetd-switch facetd-switch--disabled',
    ),

    FacetdImage(
      :final src,
      :final alt,
      :final aspectRatio,
      :final fit,
      :final testId,
    ) =>
      img(
        key: testId != null ? ValueKey<String>(testId) : null,
        src: src,
        alt: alt,
        classes: 'facetd-image',
        styles: Styles(
          raw: <String, String>{
            if (aspectRatio != null) 'aspect-ratio': aspectRatio.toString(),
            'object-fit': _objectFit(fit),
          },
        ),
        attributes: <String, String>{'data-testid': ?testId, 'loading': 'lazy'},
      ),

    FacetdForm(
      :final action,
      :final method,
      :final onSubmit,
      :final testId,
      :final children,
    ) =>
      form(
        <Component>[
          for (final child in children)
            _renderFacetdNodeToJaspr(
              context,
              child,
              customSlots: customSlots,
              defaultOnBack: defaultOnBack,
              inForm: true,
            ),
        ],
        key: testId != null ? ValueKey<String>(testId) : null,
        action: action,
        method: _formMethod(method),
        classes: 'facetd-form',
        attributes: testId != null
            ? <String, String>{'data-testid': testId}
            : null,
        events: onSubmit != null
            ? <String, EventCallback>{
                'submit': (event) {
                  if (kIsWeb) {
                    event.preventDefault();
                  }
                  onSubmit();
                },
              }
            : null,
      ),

    FacetdWrap(:final gap, :final runGap, :final alignment, :final children) =>
      div(
        <Component>[for (final child in children) render(child)],
        classes: 'facetd-wrap',
        styles: Styles(
          raw: <String, String>{
            if (gap != FacetdSpacingRole.none) 'column-gap': gap.cssVar,
            if (runGap != FacetdSpacingRole.none) 'row-gap': runGap.cssVar,
            'justify-content': _justifyContent(alignment),
          },
        ),
      ),

    FacetdVideo(
      :final src,
      :final posterSrc,
      :final title,
      :final aspectRatio,
      :final controls,
      :final autoplay,
      :final loop,
      :final muted,
      :final testId,
      :final fallback,
    ) =>
      video(
        <Component>[if (fallback != null) render(fallback)],
        key: testId != null ? ValueKey<String>(testId) : null,
        src: src,
        poster: posterSrc,
        controls: controls,
        autoplay: autoplay,
        loop: loop,
        muted: muted,
        classes: 'facetd-video',
        styles: Styles(
          raw: <String, String>{
            if (aspectRatio != null) 'aspect-ratio': aspectRatio.toString(),
          },
        ),
        attributes: <String, String>{
          'playsinline': '',
          'title': ?title,
          'aria-label': ?title,
          'data-testid': ?testId,
        },
      ),

    FacetdAudio(
      :final src,
      :final title,
      :final controls,
      :final autoplay,
      :final loop,
      :final muted,
      :final testId,
      :final fallback,
    ) =>
      audio(
        <Component>[if (fallback != null) render(fallback)],
        key: testId != null ? ValueKey<String>(testId) : null,
        src: src,
        controls: controls,
        autoplay: autoplay,
        loop: loop,
        muted: muted,
        classes: 'facetd-audio',
        attributes: <String, String>{
          'title': ?title,
          'aria-label': ?title,
          'data-testid': ?testId,
        },
      ),

    FacetdViewportNode() => _renderViewportNode(node, render),
  };
}

const _viewportTiers = <(String, FacetdViewportClass)>[
  ('watch', WatchViewport(PortraitViewport())),
  ('phone', PhoneViewport(PortraitViewport())),
  ('tablet', TabletViewport(PortraitViewport())),
  ('desktop', DesktopViewport(PortraitViewport())),
  ('wide', WideViewport(PortraitViewport())),
];

Component _renderViewportNode(
  FacetdViewportNode node,
  Component Function(FacetdNode child) render,
) {
  final bp = node.breakpoints;
  final isDefault = bp == const FacetdViewportBreakpoints();
  final prefix = isDefault ? 'facetd-vp' : 'facetd-vp-${_bpSlug(bp)}';
  final branches = <Component>[];
  for (final (name, viewport) in _viewportTiers) {
    final slot = node.resolveSlot(viewport);
    final cls = '$prefix-$name';
    if (slot is OrientedViewportSlot<FacetdNode> &&
        slot.portrait != null &&
        slot.landscape != null) {
      branches.add(
        div(<Component>[
          render(slot.portrait!()),
        ], classes: '$cls facetd-vp--portrait'),
      );
      branches.add(
        div(<Component>[
          render(slot.landscape!()),
        ], classes: '$cls facetd-vp--landscape'),
      );
      continue;
    }
    final resolved =
        slot?.resolve(const PortraitViewport()) ?? node.fallback?.call();
    if (resolved != null) {
      branches.add(div(<Component>[render(resolved)], classes: cls));
    }
  }
  if (branches.isEmpty) return const Component.empty();
  if (!isDefault) {
    branches.insert(
      0,
      Component.element(
        tag: 'style',
        children: <Component>[RawText(_customViewportCss(prefix, bp))],
      ),
    );
  }
  return div(branches, classes: 'facetd-viewport');
}

String _bpSlug(FacetdViewportBreakpoints bp) {
  final base =
      '${_fmtPx(bp.phoneMinWidth)}-${_fmtPx(bp.tabletMinWidth)}'
      '-${_fmtPx(bp.desktopMinWidth)}-${_fmtPx(bp.wideMinWidth)}';
  final full = bp.phoneLandscapeMaxHeight != 500
      ? '$base-${_fmtPx(bp.phoneLandscapeMaxHeight)}'
      : base;
  return full.replaceAll('.', '_');
}

String _customViewportCss(String prefix, FacetdViewportBreakpoints bp) {
  final p = _fmtPx(bp.phoneMinWidth);
  final t = _fmtPx(bp.tabletMinWidth);
  final d = _fmtPx(bp.desktopMinWidth);
  final w = _fmtPx(bp.wideMinWidth);
  final ph = _fmtPx(bp.phoneLandscapeMaxHeight);
  final wMax = _fmtMaxPx(bp.phoneMinWidth);
  final pMax = _fmtMaxPx(bp.tabletMinWidth);
  final tMax = _fmtMaxPx(bp.desktopMinWidth);
  final dMax = _fmtMaxPx(bp.wideMinWidth);
  return '''
.$prefix-watch, .$prefix-phone, .$prefix-tablet, .$prefix-desktop, .$prefix-wide { display: none; }
@media (max-width: ${wMax}px) { .$prefix-watch { display: contents; } }
@media (min-width: ${p}px) and (max-width: ${pMax}px) { .$prefix-phone { display: contents; } }
@media (min-width: ${t}px) and (max-width: ${tMax}px) { .$prefix-tablet { display: contents; } }
@media (min-width: ${t}px) and (max-width: ${tMax}px) and (max-height: ${ph}px) and (orientation: landscape) { .$prefix-tablet { display: none; } .$prefix-phone { display: contents; } }
@media (min-width: ${d}px) and (max-width: ${dMax}px) { .$prefix-desktop { display: contents; } }
@media (min-width: ${w}px) { .$prefix-wide { display: contents; } }''';
}

String _fmtMaxPx(double minWidth) {
  final raw = (minWidth - 0.02).toStringAsFixed(2);
  if (raw.endsWith('.00')) return raw.substring(0, raw.length - 3);
  if (raw.endsWith('0')) return raw.substring(0, raw.length - 1);
  return raw;
}

String _buttonVariantClass(FacetdButtonVariant variant) => switch (variant) {
  FacetdButtonVariant.filled => 'facetd-btn-filled',
  FacetdButtonVariant.outlined => 'facetd-btn-outlined',
  FacetdButtonVariant.text => 'facetd-btn-text',
};

String _objectFit(FacetdImageFit fit) => switch (fit) {
  FacetdImageFit.cover => 'cover',
  FacetdImageFit.contain => 'contain',
  FacetdImageFit.fill => 'fill',
};

FormMethod _formMethod(FacetdFormMethod method) => switch (method) {
  FacetdFormMethod.get => FormMethod.get,
  FacetdFormMethod.post => FormMethod.post,
};

String _justifyContent(FacetdMainAxisAlignment alignment) =>
    switch (alignment) {
      FacetdMainAxisAlignment.start => 'flex-start',
      FacetdMainAxisAlignment.center => 'center',
      FacetdMainAxisAlignment.end => 'flex-end',
      FacetdMainAxisAlignment.spaceBetween => 'space-between',
    };

String _alignItems(FacetdCrossAxisAlignment alignment) => switch (alignment) {
  FacetdCrossAxisAlignment.start => 'flex-start',
  FacetdCrossAxisAlignment.center => 'center',
  FacetdCrossAxisAlignment.end => 'flex-end',
  FacetdCrossAxisAlignment.stretch => 'stretch',
};

String _fmtPx(double value) => value == value.roundToDouble()
    ? value.round().toString()
    : value.toString();
