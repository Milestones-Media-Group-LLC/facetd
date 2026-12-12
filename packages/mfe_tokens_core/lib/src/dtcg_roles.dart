part of 'dtcg_ir.dart';

/// Renderer-agnostic surface color roles backed by `semantic.surface.*`.
enum MfeSurfaceRole {
  background('--mfe-surface-background'),
  surface('--mfe-surface-surface'),
  primary('--mfe-surface-primary'),
  onPrimary('--mfe-surface-on-primary'),
  textPrimary('--mfe-surface-text-primary'),
  textSecondary('--mfe-surface-text-secondary'),
  error('--mfe-surface-error'),
  onError('--mfe-surface-on-error'),
  border('--mfe-surface-border');

  final String cssVarName;
  const MfeSurfaceRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic spacing scale roles backed by `semantic.spacing.*`.
enum MfeSpacingRole {
  none('--mfe-spacing-none'),
  sm('--mfe-spacing-sm'),
  md('--mfe-spacing-md'),
  lg('--mfe-spacing-lg'),
  xl('--mfe-spacing-xl');

  final String cssVarName;
  const MfeSpacingRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic corner radius roles backed by `semantic.radius.*`.
enum MfeRadiusRole {
  small('--mfe-radius-small'),
  medium('--mfe-radius-medium'),
  large('--mfe-radius-large');

  final String cssVarName;
  const MfeRadiusRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic typography roles backed by `semantic.typography.*`.
enum MfeTypographyRole {
  headingLg('--mfe-typography-heading-lg', 'mfe-type-heading-lg'),
  headingMd('--mfe-typography-heading-md', 'mfe-type-heading-md'),
  bodyMd('--mfe-typography-body-md', 'mfe-type-body-md'),
  caption('--mfe-typography-caption', 'mfe-type-caption');

  final String cssVarName;
  final String cssClass;
  const MfeTypographyRole(this.cssVarName, this.cssClass);

  String get fontSizeCssVar => 'var($cssVarName-font-size)';
  String get fontWeightCssVar => 'var($cssVarName-font-weight)';
  String get lineHeightCssVar => 'var($cssVarName-line-height)';
}

/// Renderer-agnostic elevation roles backed by `semantic.elevation.*`.
enum MfeElevationRole {
  none('--mfe-elevation-none', 'mfe-elevation-none'),
  low('--mfe-elevation-low', 'mfe-elevation-low'),
  medium('--mfe-elevation-medium', 'mfe-elevation-medium'),
  high('--mfe-elevation-high', 'mfe-elevation-high');

  final String cssVarName;
  final String cssClass;
  const MfeElevationRole(this.cssVarName, this.cssClass);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic motion duration roles backed by `semantic.motion.*`.
enum MfeMotionRole {
  fast('--mfe-motion-fast'),
  normal('--mfe-motion-normal'),
  slow('--mfe-motion-slow');

  final String cssVarName;
  const MfeMotionRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}
