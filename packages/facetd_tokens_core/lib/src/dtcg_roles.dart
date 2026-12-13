part of 'dtcg_ir.dart';

/// Renderer-agnostic surface color roles backed by `semantic.surface.*`.
enum FacetdSurfaceRole {
  background('--facetd-surface-background'),
  surface('--facetd-surface-surface'),
  primary('--facetd-surface-primary'),
  onPrimary('--facetd-surface-on-primary'),
  textPrimary('--facetd-surface-text-primary'),
  textSecondary('--facetd-surface-text-secondary'),
  error('--facetd-surface-error'),
  onError('--facetd-surface-on-error'),
  border('--facetd-surface-border');

  final String cssVarName;
  const FacetdSurfaceRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic spacing scale roles backed by `semantic.spacing.*`.
enum FacetdSpacingRole {
  none('--facetd-spacing-none'),
  sm('--facetd-spacing-sm'),
  md('--facetd-spacing-md'),
  lg('--facetd-spacing-lg'),
  xl('--facetd-spacing-xl');

  final String cssVarName;
  const FacetdSpacingRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic corner radius roles backed by `semantic.radius.*`.
enum FacetdRadiusRole {
  small('--facetd-radius-small'),
  medium('--facetd-radius-medium'),
  large('--facetd-radius-large');

  final String cssVarName;
  const FacetdRadiusRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic typography roles backed by `semantic.typography.*`.
enum FacetdTypographyRole {
  headingLg('--facetd-typography-heading-lg', 'facetd-type-heading-lg'),
  headingMd('--facetd-typography-heading-md', 'facetd-type-heading-md'),
  bodyMd('--facetd-typography-body-md', 'facetd-type-body-md'),
  caption('--facetd-typography-caption', 'facetd-type-caption');

  final String cssVarName;
  final String cssClass;
  const FacetdTypographyRole(this.cssVarName, this.cssClass);

  String get fontSizeCssVar => 'var($cssVarName-font-size)';
  String get fontWeightCssVar => 'var($cssVarName-font-weight)';
  String get lineHeightCssVar => 'var($cssVarName-line-height)';
}

/// Renderer-agnostic elevation roles backed by `semantic.elevation.*`.
enum FacetdElevationRole {
  none('--facetd-elevation-none', 'facetd-elevation-none'),
  low('--facetd-elevation-low', 'facetd-elevation-low'),
  medium('--facetd-elevation-medium', 'facetd-elevation-medium'),
  high('--facetd-elevation-high', 'facetd-elevation-high');

  final String cssVarName;
  final String cssClass;
  const FacetdElevationRole(this.cssVarName, this.cssClass);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic motion duration roles backed by `semantic.motion.*`.
enum FacetdMotionRole {
  fast('--facetd-motion-fast'),
  normal('--facetd-motion-normal'),
  slow('--facetd-motion-slow');

  final String cssVarName;
  const FacetdMotionRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}
