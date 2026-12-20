import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_ui/facetd_ui.dart';

import 'flutter_viewport.dart';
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
      Text(
        text,
        key: testId != null ? Key(testId) : null,
        semanticsLabel: semanticsLabel,
        style: resolveFlutterTypography(
          tokens,
          typography,
        ).copyWith(color: resolveFlutterSurface(tokens, color)),
      ),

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
