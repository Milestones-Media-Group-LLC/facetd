import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TokenizedApp());
}

class TokenizedApp extends StatelessWidget {
  const TokenizedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        extensions: <ThemeExtension<dynamic>>[FacetdDesignTokens.baseline()],
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        extensions: <ThemeExtension<dynamic>>[FacetdDesignTokens.dark()],
      ),
      home: const _TokenSampleCard(),
    );
  }
}

class _TokenSampleCard extends StatelessWidget {
  const _TokenSampleCard();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      body: Center(
        child: Container(
          padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
          decoration: BoxDecoration(
            color: tokens.resolveSurface(tokens.surfacePrimary),
            borderRadius: BorderRadius.circular(
              tokens.resolveRadius(tokens.radiusMedium),
            ),
          ),
          child: Text(
            'Facetd Design Tokens',
            style: tokens
                .resolveTypography(tokens.typographyBodyMd)
                .copyWith(
                  color: tokens.resolveSurface(tokens.surfaceOnPrimary),
                ),
          ),
        ),
      ),
    );
  }
}
