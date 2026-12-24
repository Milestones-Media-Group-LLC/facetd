part of 'dtcg_ir.dart';

/// Minimum contrast ratio for normal text under WCAG 2.2 SC 1.4.3 (Level AA).
const double wcagAaNormalTextContrast = 4.5;

/// Minimum contrast ratio for large text under WCAG 2.2 SC 1.4.3 (Level AA).
const double wcagAaLargeTextContrast = 3.0;

/// Minimum contrast ratio for non-text UI boundaries under WCAG 2.2 SC 1.4.11 (Level AA).
const double wcagAaNonTextContrast = 3.0;

/// A single WCAG 2.2 contrast failure detected on a semantic surface pair.
final class WcagContrastViolation {
  final String mode;
  final String pairName;
  final DtcgColorValue foreground;
  final DtcgColorValue background;
  final double ratio;
  final double minimumRatio;
  final String criterion;

  const WcagContrastViolation({
    required this.mode,
    required this.pairName,
    required this.foreground,
    required this.background,
    required this.ratio,
    required this.minimumRatio,
    required this.criterion,
  });

  @override
  String toString() =>
      '[$mode] $pairName (${foreground.hexCss} on ${background.hexCss}) '
      'has contrast ${ratio.toStringAsFixed(2)}:1 < '
      '${minimumRatio.toStringAsFixed(1)}:1 ($criterion)';
}

/// Computes the WCAG 2.2 relative-luminance contrast ratio between [a] and [b].
double wcagContrastRatio(DtcgColorValue a, DtcgColorValue b) =>
    a.contrastRatio(b);

/// Validates a complete semantic surface palette against WCAG 2.2 Level AA:
/// - SC 1.4.3 (>= 4.5:1) for text and primary/error foreground pairs.
/// - SC 1.4.11 (>= 3.0:1) for non-text `border` UI component boundaries.
List<WcagContrastViolation> validateSurfacePaletteContrast({
  required String mode,
  required DtcgColorValue background,
  required DtcgColorValue surface,
  required DtcgColorValue primary,
  required DtcgColorValue onPrimary,
  required DtcgColorValue textPrimary,
  required DtcgColorValue textSecondary,
  required DtcgColorValue error,
  required DtcgColorValue onError,
  required DtcgColorValue border,
}) {
  final violations = <WcagContrastViolation>[];

  void check(
    String pairName,
    DtcgColorValue fg,
    DtcgColorValue bg,
    double minimumRatio,
    String criterion,
  ) {
    final ratio = wcagContrastRatio(fg, bg);
    if (ratio < minimumRatio) {
      violations.add(
        WcagContrastViolation(
          mode: mode,
          pairName: pairName,
          foreground: fg,
          background: bg,
          ratio: ratio,
          minimumRatio: minimumRatio,
          criterion: criterion,
        ),
      );
    }
  }

  // WCAG 2.2 SC 1.4.3 — Contrast (Minimum) for text and accents used as text.
  check(
    'text.primary on background',
    textPrimary,
    background,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'text.primary on surface',
    textPrimary,
    surface,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'text.secondary on background',
    textSecondary,
    background,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'text.secondary on surface',
    textSecondary,
    surface,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'primary on background',
    primary,
    background,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'primary on surface',
    primary,
    surface,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'onPrimary on primary',
    onPrimary,
    primary,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'error on background',
    error,
    background,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'error on surface',
    error,
    surface,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );
  check(
    'onError on error',
    onError,
    error,
    wcagAaNormalTextContrast,
    'WCAG 2.2 SC 1.4.3',
  );

  // WCAG 2.2 SC 1.4.11 — Non-text Contrast for UI component boundaries.
  check(
    'border on background',
    border,
    background,
    wcagAaNonTextContrast,
    'WCAG 2.2 SC 1.4.11',
  );
  check(
    'border on surface',
    border,
    surface,
    wcagAaNonTextContrast,
    'WCAG 2.2 SC 1.4.11',
  );

  return List<WcagContrastViolation>.unmodifiable(violations);
}

/// Validates all light (and dark, if defined) semantic surface palettes in a
/// parsed [DtcgTokenDocument] against WCAG 2.2 Level AA contrast rules.
List<WcagContrastViolation> validateDtcgDocumentContrast(
  DtcgTokenDocument document,
) {
  final surfaceByField = <String, DtcgSemanticToken>{
    for (final token in document.tokens)
      if (token.category == DtcgCategory.surface) token.fieldName: token,
  };

  DtcgColorValue requireColor(String fieldName, {required bool dark}) {
    final token = surfaceByField[fieldName];
    if (token == null) {
      throw DtcgParseException(
        'semantic.${dark ? 'dark.' : ''}surface',
        'Missing required surface token $fieldName for WCAG contrast validation.',
      );
    }
    final raw = dark ? (token.darkValue ?? token.value) : token.value;
    if (raw is! DtcgColorValue) {
      throw DtcgParseException(
        token.key,
        'Expected DtcgColorValue for $fieldName, got $raw.',
      );
    }
    return raw;
  }

  final violations = <WcagContrastViolation>[
    ...validateSurfacePaletteContrast(
      mode: 'light',
      background: requireColor('surfaceBackground', dark: false),
      surface: requireColor('surfaceSurface', dark: false),
      primary: requireColor('surfacePrimary', dark: false),
      onPrimary: requireColor('surfaceOnPrimary', dark: false),
      textPrimary: requireColor('surfaceTextPrimary', dark: false),
      textSecondary: requireColor('surfaceTextSecondary', dark: false),
      error: requireColor('surfaceError', dark: false),
      onError: requireColor('surfaceOnError', dark: false),
      border: requireColor('surfaceBorder', dark: false),
    ),
  ];

  final hasDarkOverrides = surfaceByField.values.any(
    (token) => token.darkValue != null,
  );
  if (hasDarkOverrides) {
    violations.addAll(
      validateSurfacePaletteContrast(
        mode: 'dark',
        background: requireColor('surfaceBackground', dark: true),
        surface: requireColor('surfaceSurface', dark: true),
        primary: requireColor('surfacePrimary', dark: true),
        onPrimary: requireColor('surfaceOnPrimary', dark: true),
        textPrimary: requireColor('surfaceTextPrimary', dark: true),
        textSecondary: requireColor('surfaceTextSecondary', dark: true),
        error: requireColor('surfaceError', dark: true),
        onError: requireColor('surfaceOnError', dark: true),
        border: requireColor('surfaceBorder', dark: true),
      ),
    );
  }

  return List<WcagContrastViolation>.unmodifiable(violations);
}
