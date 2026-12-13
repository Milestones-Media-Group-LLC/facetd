@Tags(['golden'])
library;

import 'package:facetd_tokens_flutter/testing.dart';
import 'package:facetd_tokens_flutter/tokens/default.tokens.g.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// One sheet: surface roles, the type scale, and the elevation levels.
class _TokenSpecimen extends StatelessWidget {
  const _TokenSpecimen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final onSurface = tokens.resolveSurface(tokens.surfaceTextPrimary);
    final label = tokens.resolveTypography(tokens.typographyCaption);
    final gap = SizedBox(height: tokens.resolveSpacing(tokens.spacingMd));

    Widget swatch(
      String name,
      SurfaceToken background,
      SurfaceToken foreground,
    ) {
      return Container(
        width: 140,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tokens.resolveSurface(background),
          borderRadius: BorderRadius.circular(
            tokens.resolveRadius(tokens.radiusSmall),
          ),
          border: Border.all(
            color: tokens.resolveSurface(tokens.surfaceTextSecondary),
          ),
        ),
        child: Text(
          name,
          style: label.copyWith(color: tokens.resolveSurface(foreground)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      body: Padding(
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: tokens.resolveSpacing(tokens.spacingSm),
              runSpacing: tokens.resolveSpacing(tokens.spacingSm),
              children: [
                swatch(
                  'background',
                  tokens.surfaceBackground,
                  tokens.surfaceTextPrimary,
                ),
                swatch(
                  'surface',
                  tokens.surfaceSurface,
                  tokens.surfaceTextPrimary,
                ),
                swatch(
                  'primary',
                  tokens.surfacePrimary,
                  tokens.surfaceOnPrimary,
                ),
                swatch(
                  'onPrimary',
                  tokens.surfaceOnPrimary,
                  tokens.surfacePrimary,
                ),
                swatch(
                  'textPrimary',
                  tokens.surfaceTextPrimary,
                  tokens.surfaceBackground,
                ),
                swatch(
                  'textSecondary',
                  tokens.surfaceTextSecondary,
                  tokens.surfaceTextPrimary,
                ),
              ],
            ),
            gap,
            Text(
              'Heading large',
              style: tokens
                  .resolveTypography(tokens.typographyHeadingLg)
                  .copyWith(color: onSurface),
            ),
            Text(
              'Heading medium',
              style: tokens
                  .resolveTypography(tokens.typographyHeadingMd)
                  .copyWith(color: onSurface),
            ),
            Text(
              'Body medium',
              style: tokens
                  .resolveTypography(tokens.typographyBodyMd)
                  .copyWith(color: onSurface),
            ),
            Text(
              'Caption',
              style: tokens
                  .resolveTypography(tokens.typographyCaption)
                  .copyWith(color: onSurface),
            ),
            gap,
            Row(
              children: [
                for (final (name, radius, elevation) in [
                  ('none', tokens.radiusSmall, tokens.elevationNone),
                  ('low', tokens.radiusMedium, tokens.elevationLow),
                  ('medium', tokens.radiusLarge, tokens.elevationMedium),
                  ('high', tokens.radiusLarge, tokens.elevationHigh),
                ])
                  Padding(
                    padding: EdgeInsets.only(
                      right: tokens.resolveSpacing(tokens.spacingMd),
                    ),
                    child: Material(
                      color: tokens.resolveSurface(tokens.surfaceSurface),
                      elevation: tokens.resolveElevation(elevation),
                      borderRadius: BorderRadius.circular(
                        tokens.resolveRadius(radius),
                      ),
                      child: SizedBox(
                        width: 72,
                        height: 56,
                        child: Center(
                          child: Text(
                            name,
                            style: label.copyWith(color: onSurface),
                          ),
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
    testWidgets('token specimen ($name)', (tester) async {
      tester.view.physicalSize = const Size(520, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: tokenTheme(tokens, dark: dark),
          home: const _TokenSpecimen(),
        ),
      );
      await tester.pump();

      await expectLater(
        find.byType(_TokenSpecimen),
        matchesGoldenFile('tokens_$name.png'),
      );
    });
  }
}
