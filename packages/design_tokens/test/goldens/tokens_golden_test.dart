@Tags(['golden'])
library;

import 'package:design_tokens/testing.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// One sheet per palette: every surface token, typography token on the
/// background, and elevation token as a card.
class _TokenSpecimen extends StatelessWidget {
  const _TokenSpecimen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = tokens.resolveSurface(tokens.surfaceTextPrimary);
    final gap = SizedBox(height: tokens.resolveSpacing(tokens.spacingMd));

    Widget swatch(String name, SurfaceToken token, SurfaceToken onToken) =>
        Container(
          width: 112,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.resolveSurface(token),
            borderRadius: BorderRadius.circular(
              tokens.resolveRadius(tokens.radiusSmall),
            ),
            border: Border.all(
              color: tokens.resolveSurface(tokens.surfaceTextSecondary),
            ),
          ),
          child: Text(
            name,
            style: tokens.resolveTypography(tokens.typographyCaption).copyWith(
              color: tokens.resolveSurface(onToken),
            ),
          ),
        );

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: tokens.resolveSpacing(tokens.spacingSm),
              runSpacing: tokens.resolveSpacing(tokens.spacingSm),
              children: [
                swatch('background', tokens.surfaceBackground, tokens.surfaceTextPrimary),
                swatch('surface', tokens.surfaceSurface, tokens.surfaceTextPrimary),
                swatch('primary', tokens.surfacePrimary, tokens.surfaceOnPrimary),
                swatch('onPrimary', tokens.surfaceOnPrimary, tokens.surfacePrimary),
                swatch('textPrimary', tokens.surfaceTextPrimary, tokens.surfaceBackground),
                swatch('textSecondary', tokens.surfaceTextSecondary, tokens.surfaceBackground),
              ],
            ),
            gap,
            for (final (name, token) in [
              ('Heading Lg', tokens.typographyHeadingLg),
              ('Heading Md', tokens.typographyHeadingMd),
              ('Body Md', tokens.typographyBodyMd),
              ('Caption', tokens.typographyCaption),
            ])
              Text(
                '$name · The quick brown fox',
                style: tokens.resolveTypography(token).copyWith(color: text),
              ),
            gap,
            Row(
              children: [
                for (final (name, token) in [
                  ('none', tokens.elevationNone),
                  ('low', tokens.elevationLow),
                  ('medium', tokens.elevationMedium),
                  ('high', tokens.elevationHigh),
                ])
                  Padding(
                    padding: EdgeInsets.only(
                      right: tokens.resolveSpacing(tokens.spacingMd),
                    ),
                    child: Material(
                      color: tokens.resolveSurface(tokens.surfaceSurface),
                      elevation: tokens.resolveElevation(token),
                      borderRadius: BorderRadius.circular(
                        tokens.resolveRadius(tokens.radiusMedium),
                      ),
                      child: SizedBox(
                        width: 72,
                        height: 56,
                        child: Center(
                          child: Text(
                            name,
                            style: tokens
                                .resolveTypography(tokens.typographyCaption)
                                .copyWith(color: text),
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
      tester.view.physicalSize = const Size(420, 420);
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
