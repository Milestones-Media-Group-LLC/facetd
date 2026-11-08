@Tags(['golden'])
library;

import 'package:design_tokens/testing.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// One sheet per palette: the MD3 color role pairs, the full type scale, the
/// shape (corner) scale and the elevation levels.
class _TokenSpecimen extends StatelessWidget {
  const _TokenSpecimen();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final onSurface = t.resolveColor(t.colorOnSurface);
    final label = t.resolveTypography(t.typographyLabelSmall);
    final gap = SizedBox(height: t.resolveSpacing(t.spacingMd));

    Widget swatch(String name, ColorToken background, ColorToken foreground) =>
        Container(
          width: 128,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.resolveColor(background),
            borderRadius: BorderRadius.circular(t.resolveShape(t.shapeExtraSmall)),
            border: Border.all(color: t.resolveColor(t.colorOutlineVariant)),
          ),
          child: Text(name, style: label.copyWith(color: t.resolveColor(foreground))),
        );

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(t.resolveSpacing(t.spacingMd)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: t.resolveSpacing(t.spacingSm),
              runSpacing: t.resolveSpacing(t.spacingSm),
              children: [
                swatch('primary', t.colorPrimary, t.colorOnPrimary),
                swatch('primaryContainer', t.colorPrimaryContainer, t.colorOnPrimaryContainer),
                swatch('secondary', t.colorSecondary, t.colorOnSecondary),
                swatch('secondaryContainer', t.colorSecondaryContainer, t.colorOnSecondaryContainer),
                swatch('tertiary', t.colorTertiary, t.colorOnTertiary),
                swatch('tertiaryContainer', t.colorTertiaryContainer, t.colorOnTertiaryContainer),
                swatch('error', t.colorError, t.colorOnError),
                swatch('errorContainer', t.colorErrorContainer, t.colorOnErrorContainer),
                swatch('surface', t.colorSurface, t.colorOnSurface),
                swatch('containerLow', t.colorSurfaceContainerLow, t.colorOnSurface),
                swatch('containerHigh', t.colorSurfaceContainerHigh, t.colorOnSurfaceVariant),
                swatch('inverseSurface', t.colorInverseSurface, t.colorOnInverseSurface),
              ],
            ),
            gap,
            for (final (name, token) in [
              ('Display Small', t.typographyDisplaySmall),
              ('Headline Medium', t.typographyHeadlineMedium),
              ('Title Large', t.typographyTitleLarge),
              ('Title Medium', t.typographyTitleMedium),
              ('Body Large', t.typographyBodyLarge),
              ('Body Medium', t.typographyBodyMedium),
              ('Label Large', t.typographyLabelLarge),
              ('Body Small', t.typographyBodySmall),
            ])
              Text(name, style: t.resolveTypography(token).copyWith(color: onSurface)),
            gap,
            Row(
              children: [
                for (final (name, shape, elevation) in [
                  ('xs · 1', t.shapeExtraSmall, t.elevationLevel1),
                  ('sm · 2', t.shapeSmall, t.elevationLevel2),
                  ('md · 3', t.shapeMedium, t.elevationLevel3),
                  ('lg · 4', t.shapeLarge, t.elevationLevel4),
                  ('xl · 5', t.shapeExtraLarge, t.elevationLevel5),
                ])
                  Padding(
                    padding: EdgeInsets.only(right: t.resolveSpacing(t.spacingMd)),
                    child: Material(
                      color: t.resolveColor(t.colorSurfaceContainerLow),
                      elevation: t.resolveElevation(elevation),
                      borderRadius: BorderRadius.circular(t.resolveShape(shape)),
                      child: SizedBox(
                        width: 72,
                        height: 56,
                        child: Center(
                          child: Text(name, style: label.copyWith(color: onSurface)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  setUpAll(loadGoldenFonts);

  for (final (name, tokens, dark) in goldenThemes) {
    testWidgets('MD3 token specimen ($name)', (tester) async {
      tester.view.physicalSize = const Size(480, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: tokenTheme(tokens, dark: dark),
          home: const _TokenSpecimen(),
        ),
      );

      await expectLater(
        find.byType(_TokenSpecimen),
        matchesGoldenFile('tokens_$name.png'),
      );
    });
  }
}
