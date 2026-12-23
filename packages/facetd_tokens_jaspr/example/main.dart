import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

void main() {
  Jaspr.initializeApp();
  runApp(
    Document(
      lang: 'en',
      title: 'Facetd Tokens (Jaspr)',
      head: <Component>[facetdUiStyleElement()],
      body: FacetdJasprThemeProvider(
        tokens: FacetdCssDesignTokens.baseline(),
        darkTokens: FacetdCssDesignTokens.dark(),
        child: const _TokenSampleCard(),
      ),
    ),
  );
}

class _TokenSampleCard extends StatelessComponent {
  const _TokenSampleCard();

  @override
  Component build(BuildContext context) {
    final tokens = context.cssTokens;
    return div(
      <Component>[
        span(<Component>[
          Component.text('Primary: ${tokens.surfacePrimary.color}'),
        ], classes: FacetdTypographyRole.bodyMd.cssClass),
      ],
      classes: 'facetd-card',
      styles: Styles(
        raw: <String, String>{
          'background-color': FacetdSurfaceRole.surface.cssVar,
          'padding': FacetdSpacingRole.md.cssVar,
        },
      ),
    );
  }
}
