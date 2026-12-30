/// Pure-Dart CSS custom properties and Jaspr theme helpers compiled from W3C
/// DTCG design tokens for Facetd.
library;

export 'package:facetd_tokens_core/ir.dart'
    show
        DtcgCategory,
        DtcgColorValue,
        DtcgFontFace,
        DtcgParseException,
        DtcgSemanticToken,
        DtcgTokenDocument,
        DtcgTypographyValue,
        formatCssFontFamily,
        FacetdElevationRole,
        FacetdMotionRole,
        FacetdRadiusRole,
        FacetdSpacingRole,
        FacetdSurfaceRole,
        FacetdTypographyRole,
        WcagContrastViolation,
        validateDtcgDocumentContrast,
        validateSurfacePaletteContrast,
        wcagAaLargeTextContrast,
        wcagAaNonTextContrast,
        wcagAaNormalTextContrast,
        wcagContrastRatio;

export 'src/css_token_emitter.dart';
export 'src/jaspr_theme.dart';
export 'tokens/default.css_tokens.g.dart';
