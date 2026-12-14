import 'package:facetd_tokens_core/facetd_tokens_core.dart';

void main() {
  const tokensJson = '''
{
  "primitive": {
    "color": {
      "blue": { "\$type": "color", "\$value": "#2196F3" },
      "lightBlue": { "\$type": "color", "\$value": "#90CAF9" }
    }
  },
  "semantic": {
    "surface": {
      "primary": { "\$type": "color", "\$value": "{primitive.color.blue}" }
    },
    "spacing": {
      "md": { "\$type": "dimension", "\$value": "16px" }
    },
    "dark": {
      "surface": {
        "primary": { "\$type": "color", "\$value": "{primitive.color.lightBlue}" }
      }
    }
  }
}
''';

  final doc = DtcgTokenDocument.parse(tokensJson);
  assert(doc.tokens.length == 2);

  final primary = doc.tokens.firstWhere(
    (DtcgSemanticToken t) => t.key == 'semantic.surface.primary',
  );
  assert(primary.cssVarName == '--facetd-surface-primary');
  assert(primary.darkValue != null);

  final fontStack = formatCssFontFamily('Inter', const <String>['sans-serif']);
  assert(fontStack == "'Inter', sans-serif");
}
