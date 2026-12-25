import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'flutter_viewport.dart';
import 'media_delegates.dart';
import 'token_mapping.dart';

/// Builder hook for rendering a [FacetdCustomSlot] in Flutter.
typedef FacetdFlutterCustomSlotBuilder = Widget Function(
  BuildContext context,
  Map<String, Object?> props,
);

/// Resolves a managed [TextEditingController] for [FacetdTextField].
typedef FacetdFlutterTextControllerProvider = TextEditingController Function(
  String fieldKey,
  String value,
);

/// Lowers a pure-Dart [FacetdNode] tree into Material 3 Flutter widgets styled
/// strictly via [FacetdDesignTokens].
Widget renderFacetdNodeToFlutter(
  BuildContext context,
  FacetdNode node, {
  FacetdFlutterTextControllerProvider? controllerFor,
  Map<String, FacetdFlutterCustomSlotBuilder> customSlots =
      const <String, FacetdFlutterCustomSlotBuilder>{},
  VoidCallback? defaultOnBack,
}) {
  final tokens = context.tokens;

  Widget render(FacetdNode child) => renderFacetdNodeToFlutter(
    context,
    child,
    controllerFor: controllerFor,
    customSlots: customSlots,
    defaultOnBack: defaultOnBack,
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
      Scaffold(
        backgroundColor: resolveFlutterSurface(tokens, background),
        appBar: (title != null || showBackButton || actions.isNotEmpty)
            ? AppBar(
                automaticallyImplyLeading: showBackButton,
                leading: showBackButton
                    ? BackButton(onPressed: onBack ?? defaultOnBack)
                    : null,
                title: title != null
                    ? Text(
                        title,
                        style:
                            resolveFlutterTypography(
                              tokens,
                              FacetdTypographyRole.headingMd,
                            ).copyWith(
                              color: resolveFlutterSurface(
                                tokens,
                                FacetdSurfaceRole.textPrimary,
                              ),
                            ),
                      )
                    : null,
                backgroundColor: resolveFlutterSurface(
                  tokens,
                  FacetdSurfaceRole.surface,
                ),
                foregroundColor: resolveFlutterSurface(
                  tokens,
                  FacetdSurfaceRole.textPrimary,
                ),
                elevation: 0,
                scrolledUnderElevation: 0,
                shape: Border(
                  bottom: BorderSide(
                    color: resolveFlutterSurface(
                      tokens,
                      FacetdSurfaceRole.border,
                    ),
                  ),
                ),
                actions: <Widget>[for (final action in actions) render(action)],
              )
            : null,
        body: render(body),
      ),

    FacetdCenteredContainer(:final maxWidth, :final padding, :final child) =>
      Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: EdgeInsets.all(resolveFlutterSpacing(tokens, padding)),
            child: render(child),
          ),
        ),
      ),

    FacetdColumn(
      :final gap,
      :final mainAxisAlignment,
      :final crossAxisAlignment,
      :final scrollable,
      :final shrinkWrap,
      :final padding,
      :final children,
    ) =>
      () {
        final gapPx = resolveFlutterSpacing(tokens, gap);
        final padPx = resolveFlutterSpacing(tokens, padding);
        final spaced = <Widget>[
          for (var i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0 && gapPx > 0) SizedBox(height: gapPx),
            render(children[i]),
          ],
        ];
        if (scrollable) {
          return ListView(
            padding: EdgeInsets.all(padPx),
            shrinkWrap: shrinkWrap,
            children: spaced,
          );
        }
        final col = Column(
          mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: _mainAxis(mainAxisAlignment),
          crossAxisAlignment: _crossAxis(crossAxisAlignment),
          children: spaced,
        );
        if (padPx > 0) {
          return Padding(padding: EdgeInsets.all(padPx), child: col);
        }
        return col;
      }(),

    FacetdRow(
      :final gap,
      :final mainAxisAlignment,
      :final crossAxisAlignment,
      :final children,
    ) =>
      () {
        final gapPx = resolveFlutterSpacing(tokens, gap);
        return Row(
          mainAxisAlignment: _mainAxis(mainAxisAlignment),
          crossAxisAlignment: _crossAxis(crossAxisAlignment),
          children: <Widget>[
            for (var i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0 && gapPx > 0) SizedBox(width: gapPx),
              render(children[i]),
            ],
          ],
        );
      }(),

    FacetdCard(
      :final surface,
      :final radius,
      :final elevation,
      :final padding,
      :final bordered,
      :final child,
    ) =>
      Material(
        color: resolveFlutterSurface(tokens, surface),
        elevation: resolveFlutterElevation(tokens, elevation),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            resolveFlutterRadius(tokens, radius),
          ),
          side: bordered
              ? BorderSide(
                  color: resolveFlutterSurface(
                    tokens,
                    FacetdSurfaceRole.border,
                  ),
                )
              : BorderSide.none,
        ),
        child: Padding(
          padding: EdgeInsets.all(resolveFlutterSpacing(tokens, padding)),
          child: render(child),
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
        final textWidget = Text(
          text,
          key: testId != null ? Key(testId) : null,
          semanticsLabel: semanticsLabel,
          style: resolveFlutterTypography(
            tokens,
            typography,
          ).copyWith(color: resolveFlutterSurface(tokens, color)),
        );
        final isHeading =
            typography == FacetdTypographyRole.headingLg ||
            typography == FacetdTypographyRole.headingMd;
        return isHeading
            ? Semantics(header: true, child: textWidget)
            : textWidget;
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
        final radius = resolveFlutterRadius(tokens, FacetdRadiusRole.small);
        final borderColor = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.border,
        );
        final primaryColor = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.primary,
        );
        final errorColor = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.error,
        );
        return TextField(
          key: Key(fieldKey),
          controller: controllerFor?.call(fieldKey, value),
          enabled: enabled,
          style: resolveFlutterTypography(tokens, FacetdTypographyRole.bodyMd)
              .copyWith(
                color: resolveFlutterSurface(
                  tokens,
                  FacetdSurfaceRole.textPrimary,
                ),
              ),
          decoration: InputDecoration(
            labelText: label,
            hintText: placeholder,
            errorText: errorText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: BorderSide(color: errorColor),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: BorderSide(color: errorColor, width: 2),
            ),
          ),
          onChanged: onChanged,
          onSubmitted: onSubmitted,
        );
      }(),

    FacetdButton(
      :final label,
      :final variant,
      :final icon,
      :final enabled,
      :final loading,
      :final testId,
      :final onPressed,
    ) =>
      () {
        final primary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.primary,
        );
        final onPrimary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.onPrimary,
        );
        final border = resolveFlutterSurface(tokens, FacetdSurfaceRole.border);
        final radius = resolveFlutterRadius(tokens, FacetdRadiusRole.medium);
        final child = icon == null
            ? Text(label)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(resolveFlutterIcon(icon), size: 18),
                  SizedBox(
                    width: resolveFlutterSpacing(tokens, FacetdSpacingRole.sm),
                  ),
                  Text(label),
                ],
              );
        final handler = (enabled && !loading) ? onPressed : null;
        final shape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        );
        final buttonTextStyle = resolveFlutterTypography(
          tokens,
          FacetdTypographyRole.bodyMd,
        ).copyWith(fontWeight: FontWeight.w500);
        return switch (variant) {
          FacetdButtonVariant.filled => FilledButton(
            key: testId != null ? Key(testId) : null,
            onPressed: handler,
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: onPrimary,
              minimumSize: const Size(64, 48),
              shape: shape,
              textStyle: buttonTextStyle,
            ),
            child: child,
          ),
          FacetdButtonVariant.outlined => OutlinedButton(
            key: testId != null ? Key(testId) : null,
            onPressed: handler,
            style: OutlinedButton.styleFrom(
              foregroundColor: primary,
              side: BorderSide(color: border),
              minimumSize: const Size(64, 48),
              shape: shape,
              textStyle: buttonTextStyle,
            ),
            child: child,
          ),
          FacetdButtonVariant.text => TextButton(
            key: testId != null ? Key(testId) : null,
            onPressed: handler,
            style: TextButton.styleFrom(
              foregroundColor: primary,
              minimumSize: const Size(64, 48),
              shape: shape,
              textStyle: buttonTextStyle,
            ),
            child: child,
          ),
        };
      }(),

    FacetdListTile(
      :final title,
      :final subtitle,
      :final leadingIcon,
      :final trailing,
      :final testId,
      :final onTap,
    ) =>
      ListTile(
        key: testId != null ? Key(testId) : null,
        leading: leadingIcon != null
            ? Icon(
                resolveFlutterIcon(leadingIcon),
                color: resolveFlutterSurface(tokens, FacetdSurfaceRole.primary),
              )
            : null,
        title: Text(
          title,
          style: resolveFlutterTypography(tokens, FacetdTypographyRole.bodyMd)
              .copyWith(
                color: resolveFlutterSurface(
                  tokens,
                  FacetdSurfaceRole.textPrimary,
                ),
              ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style:
                    resolveFlutterTypography(
                      tokens,
                      FacetdTypographyRole.caption,
                    ).copyWith(
                      color: resolveFlutterSurface(
                        tokens,
                        FacetdSurfaceRole.textSecondary,
                      ),
                    ),
              )
            : null,
        trailing: trailing != null ? render(trailing) : null,
        onTap: onTap,
      ),

    FacetdBadge(
      :final label,
      :final surface,
      :final foreground,
      :final testId,
    ) =>
      Container(
        key: testId != null ? Key(testId) : null,
        padding: EdgeInsets.symmetric(
          horizontal: resolveFlutterSpacing(tokens, FacetdSpacingRole.sm),
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: resolveFlutterSurface(tokens, surface),
          borderRadius: BorderRadius.circular(
            resolveFlutterRadius(tokens, FacetdRadiusRole.large),
          ),
        ),
        child: Text(
          label,
          style: resolveFlutterTypography(tokens, FacetdTypographyRole.caption)
              .copyWith(
                color: resolveFlutterSurface(tokens, foreground),
                fontWeight: FontWeight.w500,
              ),
        ),
      ),

    FacetdDivider(:final spacing) => Padding(
      padding: EdgeInsets.symmetric(
        vertical: resolveFlutterSpacing(tokens, spacing),
      ),
      child: Divider(
        height: 1,
        thickness: 1,
        color: resolveFlutterSurface(tokens, FacetdSurfaceRole.border),
      ),
    ),

    FacetdSpacer(:final size) => () {
      final px = resolveFlutterSpacing(tokens, size);
      return SizedBox(width: px, height: px);
    }(),

    FacetdCustomSlot(:final slotId, :final props, :final fallback) =>
      customSlots[slotId]?.call(context, props) ??
          (fallback != null ? render(fallback) : const SizedBox.shrink()),

    FacetdLink(
      :final child,
      :final testId,
      :final semanticsLabel,
      :final onPressed,
    ) =>
      Semantics(
        link: true,
        label: semanticsLabel,
        child: MouseRegion(
          cursor: onPressed != null
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: InkWell(
            key: testId != null ? Key(testId) : null,
            onTap: onPressed,
            borderRadius: BorderRadius.circular(
              resolveFlutterRadius(tokens, FacetdRadiusRole.small),
            ),
            child: render(child),
          ),
        ),
      ),

    FacetdChip(
      :final label,
      :final selected,
      :final enabled,
      :final testId,
      :final onPressed,
    ) =>
      () {
        final primary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.primary,
        );
        final onPrimary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.onPrimary,
        );
        final surface = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.surface,
        );
        final textPrimary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.textPrimary,
        );
        final border = resolveFlutterSurface(tokens, FacetdSurfaceRole.border);
        return FilterChip(
          key: testId != null ? Key(testId) : null,
          label: Text(
            label,
            style: resolveFlutterTypography(tokens, FacetdTypographyRole.bodyMd)
                .copyWith(
                  color: !enabled
                      ? resolveFlutterSurface(
                          tokens,
                          FacetdSurfaceRole.textSecondary,
                        )
                      : (selected ? onPrimary : textPrimary),
                ),
          ),
          selected: selected,
          onSelected: (enabled && onPressed != null)
              ? (_) => onPressed()
              : null,
          backgroundColor: surface,
          selectedColor: primary,
          checkmarkColor: onPrimary,
          side: BorderSide(color: selected ? primary : border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              resolveFlutterRadius(tokens, FacetdRadiusRole.large),
            ),
          ),
        );
      }(),

    FacetdSegmentedControl() => () {
      if (node.options.isEmpty) return const SizedBox.shrink();
      final idx = node.selectedIndex;
      final primary = resolveFlutterSurface(tokens, FacetdSurfaceRole.primary);
      final onPrimary = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.onPrimary,
      );
      final surface = resolveFlutterSurface(tokens, FacetdSurfaceRole.surface);
      final textPrimary = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.textPrimary,
      );
      final textSecondary = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.textSecondary,
      );
      final border = resolveFlutterSurface(tokens, FacetdSurfaceRole.border);
      final radius = resolveFlutterRadius(tokens, FacetdRadiusRole.medium);
      final textStyle = resolveFlutterTypography(
        tokens,
        FacetdTypographyRole.bodyMd,
      );
      final control = SegmentedButton<int>(
        key: node.testId != null ? Key(node.testId!) : null,
        showSelectedIcon: false,
        emptySelectionAllowed: node.emptySelectionAllowed || idx == null,
        selected: idx != null ? <int>{idx} : const <int>{},
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          textStyle: WidgetStatePropertyAll<TextStyle>(textStyle),
          side: WidgetStatePropertyAll<BorderSide>(BorderSide(color: border)),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
          ),
          backgroundColor: WidgetStateProperty.resolveWith<Color>(
            (states) =>
                states.contains(WidgetState.selected) ? primary : surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) return textSecondary;
            return states.contains(WidgetState.selected)
                ? onPrimary
                : textPrimary;
          }),
        ),
        segments: <ButtonSegment<int>>[
          for (var i = 0; i < node.options.length; i++)
            ButtonSegment<int>(
              value: i,
              icon: node.options[i].icon != null
                  ? Icon(resolveFlutterIcon(node.options[i].icon!), size: 18)
                  : null,
              label: Text(node.options[i].label),
              enabled: node.enabled && node.options[i].enabled,
            ),
        ],
        onSelectionChanged: node.isInteractive
            ? (Set<int> next) {
                if (next.isNotEmpty) node.selectIndex(next.first);
              }
            : null,
      );
      if (node.semanticsLabel != null) {
        return Semantics(label: node.semanticsLabel, child: control);
      }
      return control;
    }(),

    FacetdSelect() => () {
      final radius = resolveFlutterRadius(tokens, FacetdRadiusRole.small);
      final borderColor = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.border,
      );
      final primaryColor = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.primary,
      );
      final surfaceColor = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.surface,
      );
      final textPrimary = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.textPrimary,
      );
      final textSecondary = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.textSecondary,
      );
      final bodyStyle = resolveFlutterTypography(
        tokens,
        FacetdTypographyRole.bodyMd,
      );
      final labelStyle = resolveFlutterTypography(
        tokens,
        FacetdTypographyRole.caption,
      ).copyWith(color: textSecondary);
      final selectedIdx = node.selectedIndex;
      return InputDecorator(
        isEmpty: selectedIdx == null && node.placeholder == null,
        decoration: InputDecoration(
          labelText: node.label,
          labelStyle: labelStyle,
          isDense: true,
          enabled: node.enabled,
          filled: true,
          fillColor: surfaceColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide(color: borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide(color: primaryColor, width: 2),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide(color: borderColor),
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            key: node.testId != null ? Key(node.testId!) : null,
            value: selectedIdx,
            isExpanded: true,
            isDense: true,
            dropdownColor: surfaceColor,
            style: bodyStyle.copyWith(
              color: node.enabled ? textPrimary : textSecondary,
            ),
            hint: node.placeholder != null
                ? Text(
                    node.placeholder!,
                    style: bodyStyle.copyWith(color: textSecondary),
                  )
                : null,
            items: <DropdownMenuItem<int>>[
              for (var i = 0; i < node.options.length; i++)
                DropdownMenuItem<int>(
                  value: i,
                  enabled: node.options[i].enabled,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (node.options[i].icon != null) ...<Widget>[
                        Icon(
                          resolveFlutterIcon(node.options[i].icon!),
                          size: 18,
                          color: node.enabled && node.options[i].enabled
                              ? textPrimary
                              : textSecondary,
                        ),
                        SizedBox(
                          width: resolveFlutterSpacing(
                            tokens,
                            FacetdSpacingRole.sm,
                          ),
                        ),
                      ],
                      Flexible(
                        child: Text(
                          node.options[i].label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            onChanged: node.isInteractive
                ? (int? idx) {
                    if (idx != null) node.selectIndex(idx);
                  }
                : null,
          ),
        ),
      );
    }(),

    FacetdSwitch(
      :final label,
      :final value,
      :final enabled,
      :final testId,
      :final onChanged,
    ) =>
      () {
        final primary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.primary,
        );
        final onPrimary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.onPrimary,
        );
        final surface = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.surface,
        );
        final border = resolveFlutterSurface(tokens, FacetdSurfaceRole.border);
        final textPrimary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.textPrimary,
        );
        final textSecondary = resolveFlutterSurface(
          tokens,
          FacetdSurfaceRole.textSecondary,
        );
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Switch(
              key: testId != null ? Key(testId) : null,
              value: value,
              onChanged: enabled ? onChanged : null,
              activeThumbColor: onPrimary,
              activeTrackColor: primary,
              inactiveThumbColor: textSecondary,
              inactiveTrackColor: surface,
              trackOutlineColor: WidgetStateProperty.resolveWith<Color>(
                (states) =>
                    states.contains(WidgetState.selected) ? primary : border,
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            SizedBox(
              width: resolveFlutterSpacing(tokens, FacetdSpacingRole.sm),
            ),
            Flexible(
              child: Text(
                label,
                style: resolveFlutterTypography(
                  tokens,
                  FacetdTypographyRole.bodyMd,
                ).copyWith(color: enabled ? textPrimary : textSecondary),
              ),
            ),
          ],
        );
      }(),

    FacetdImage(
      :final src,
      :final alt,
      :final aspectRatio,
      :final fit,
      :final testId,
    ) =>
      _buildFacetdImage(
        tokens: tokens,
        src: src,
        alt: alt,
        aspectRatio: aspectRatio,
        fit: fit,
        testId: testId,
      ),

    FacetdForm(:final testId, :final children) => Form(
      key: testId != null ? Key(testId) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[for (final child in children) render(child)],
      ),
    ),

    FacetdWrap(:final gap, :final runGap, :final alignment, :final children) =>
      Wrap(
        spacing: resolveFlutterSpacing(tokens, gap),
        runSpacing: resolveFlutterSpacing(tokens, runGap),
        alignment: _wrapAlignment(alignment),
        children: <Widget>[for (final child in children) render(child)],
      ),

    FacetdVideo() =>
      _maybeResolveDelegate<FacetdFlutterVideoDelegate>(context)
              ?.buildVideo(context, node) ??
          (node.fallback != null
              ? render(node.fallback!)
              : _buildVideoPlaceholder(tokens, node)),

    FacetdAudio() =>
      _maybeResolveDelegate<FacetdFlutterAudioDelegate>(context)
              ?.buildAudio(context, node) ??
          (node.fallback != null
              ? render(node.fallback!)
              : _buildAudioPlaceholder(tokens, node)),

    FacetdViewportNode(:final breakpoints) => FacetdViewportWidget(
      breakpoints: breakpoints,
      builder: (context, viewport) {
        final resolved = node.resolve(viewport);
        if (resolved == null) return const SizedBox.shrink();
        return render(resolved);
      },
    ),
  };
}

T? _maybeResolveDelegate<T extends Object>(BuildContext context) =>
    MicroScopeProvider.maybeOf(context)?.maybeGet<T>();

bool _isNetworkImageSrc(String src) =>
    src.startsWith('http://') ||
    src.startsWith('https://') ||
    src.startsWith('data:');

Widget _buildFacetdImage({
  required FacetdDesignTokens tokens,
  required String src,
  required String alt,
  required double? aspectRatio,
  required FacetdImageFit fit,
  required String? testId,
}) {
  final isNetwork = _isNetworkImageSrc(src);
  final boxFit = _boxFit(fit);
  Widget errorFallback(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: resolveFlutterSurface(tokens, FacetdSurfaceRole.surface),
        border: Border.all(
          color: resolveFlutterSurface(tokens, FacetdSurfaceRole.border),
        ),
        borderRadius: BorderRadius.circular(
          resolveFlutterRadius(tokens, FacetdRadiusRole.medium),
        ),
      ),
      padding: EdgeInsets.all(
        resolveFlutterSpacing(tokens, FacetdSpacingRole.md),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.broken_image_outlined,
            color: resolveFlutterSurface(
              tokens,
              FacetdSurfaceRole.textSecondary,
            ),
          ),
          SizedBox(width: resolveFlutterSpacing(tokens, FacetdSpacingRole.sm)),
          Flexible(
            child: Text(
              alt,
              style:
                  resolveFlutterTypography(
                    tokens,
                    FacetdTypographyRole.caption,
                  ).copyWith(
                    color: resolveFlutterSurface(
                      tokens,
                      FacetdSurfaceRole.textSecondary,
                    ),
                  ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  final image = isNetwork
      ? Image.network(
          src,
          key: testId != null ? Key(testId) : null,
          fit: boxFit,
          semanticLabel: alt,
          errorBuilder: errorFallback,
        )
      : Image.asset(
          src,
          key: testId != null ? Key(testId) : null,
          fit: boxFit,
          semanticLabel: alt,
          errorBuilder: errorFallback,
        );

  if (aspectRatio != null) {
    return AspectRatio(aspectRatio: aspectRatio, child: image);
  }
  return image;
}

Widget _buildVideoPlaceholder(FacetdDesignTokens tokens, FacetdVideo node) {
  final surface = resolveFlutterSurface(tokens, FacetdSurfaceRole.surface);
  final border = resolveFlutterSurface(tokens, FacetdSurfaceRole.border);
  final textPrimary = resolveFlutterSurface(
    tokens,
    FacetdSurfaceRole.textPrimary,
  );
  final textSecondary = resolveFlutterSurface(
    tokens,
    FacetdSurfaceRole.textSecondary,
  );
  final radius = resolveFlutterRadius(tokens, FacetdRadiusRole.medium);
  final pad = resolveFlutterSpacing(tokens, FacetdSpacingRole.md);
  final label = node.title ?? 'Video';
  final posterSrc = node.posterSrc;

  final content = Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Icon(Icons.play_circle_outline, size: 40, color: textPrimary),
      SizedBox(height: resolveFlutterSpacing(tokens, FacetdSpacingRole.sm)),
      Text(
        label,
        style: resolveFlutterTypography(
          tokens,
          FacetdTypographyRole.bodyMd,
        ).copyWith(color: textSecondary),
        textAlign: TextAlign.center,
      ),
    ],
  );

  final card = Semantics(
    label: label,
    excludeSemantics: true,
    child: Material(
      key: node.testId != null ? Key(node.testId!) : null,
      color: surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: border),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (posterSrc != null)
            Positioned.fill(
              child: _isNetworkImageSrc(posterSrc)
                  ? Image.network(
                      posterSrc,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    )
                  : Image.asset(
                      posterSrc,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
            ),
          Padding(
            padding: EdgeInsets.all(pad),
            child: posterSrc != null
                ? Container(
                    padding: EdgeInsets.all(pad),
                    decoration: BoxDecoration(
                      color: surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(radius),
                    ),
                    child: content,
                  )
                : content,
          ),
        ],
      ),
    ),
  );

  if (node.aspectRatio != null) {
    return AspectRatio(aspectRatio: node.aspectRatio!, child: card);
  }
  return card;
}

Widget _buildAudioPlaceholder(FacetdDesignTokens tokens, FacetdAudio node) {
  final surface = resolveFlutterSurface(tokens, FacetdSurfaceRole.surface);
  final border = resolveFlutterSurface(tokens, FacetdSurfaceRole.border);
  final textPrimary = resolveFlutterSurface(
    tokens,
    FacetdSurfaceRole.textPrimary,
  );
  final textSecondary = resolveFlutterSurface(
    tokens,
    FacetdSurfaceRole.textSecondary,
  );
  final radius = resolveFlutterRadius(tokens, FacetdRadiusRole.medium);
  final sm = resolveFlutterSpacing(tokens, FacetdSpacingRole.sm);
  final md = resolveFlutterSpacing(tokens, FacetdSpacingRole.md);
  final label = node.title ?? 'Audio';

  return Semantics(
    label: label,
    excludeSemantics: true,
    child: Material(
      key: node.testId != null ? Key(node.testId!) : null,
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: border),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: md, vertical: sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.audiotrack_outlined, size: 20, color: textPrimary),
            SizedBox(width: sm),
            Flexible(
              child: Text(
                label,
                style: resolveFlutterTypography(
                  tokens,
                  FacetdTypographyRole.bodyMd,
                ).copyWith(color: textSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

BoxFit _boxFit(FacetdImageFit fit) => switch (fit) {
  FacetdImageFit.cover => BoxFit.cover,
  FacetdImageFit.contain => BoxFit.contain,
  FacetdImageFit.fill => BoxFit.fill,
};

WrapAlignment _wrapAlignment(FacetdMainAxisAlignment alignment) =>
    switch (alignment) {
      FacetdMainAxisAlignment.start => WrapAlignment.start,
      FacetdMainAxisAlignment.center => WrapAlignment.center,
      FacetdMainAxisAlignment.end => WrapAlignment.end,
      FacetdMainAxisAlignment.spaceBetween => WrapAlignment.spaceBetween,
    };

MainAxisAlignment _mainAxis(FacetdMainAxisAlignment alignment) =>
    switch (alignment) {
      FacetdMainAxisAlignment.start => MainAxisAlignment.start,
      FacetdMainAxisAlignment.center => MainAxisAlignment.center,
      FacetdMainAxisAlignment.end => MainAxisAlignment.end,
      FacetdMainAxisAlignment.spaceBetween => MainAxisAlignment.spaceBetween,
    };

CrossAxisAlignment _crossAxis(FacetdCrossAxisAlignment alignment) =>
    switch (alignment) {
      FacetdCrossAxisAlignment.start => CrossAxisAlignment.start,
      FacetdCrossAxisAlignment.center => CrossAxisAlignment.center,
      FacetdCrossAxisAlignment.end => CrossAxisAlignment.end,
      FacetdCrossAxisAlignment.stretch => CrossAxisAlignment.stretch,
    };
