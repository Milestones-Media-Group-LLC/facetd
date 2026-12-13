import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_ui/facetd_ui.dart';

/// Maps semantic surface roles to [FacetdDesignTokens] colors.
Color resolveFlutterSurface(FacetdDesignTokens tokens, FacetdSurfaceRole role) {
  return switch (role) {
    FacetdSurfaceRole.background => tokens.resolveSurface(
      tokens.surfaceBackground,
    ),
    FacetdSurfaceRole.surface => tokens.resolveSurface(tokens.surfaceSurface),
    FacetdSurfaceRole.primary => tokens.resolveSurface(tokens.surfacePrimary),
    FacetdSurfaceRole.onPrimary => tokens.resolveSurface(
      tokens.surfaceOnPrimary,
    ),
    FacetdSurfaceRole.textPrimary => tokens.resolveSurface(
      tokens.surfaceTextPrimary,
    ),
    FacetdSurfaceRole.textSecondary => tokens.resolveSurface(
      tokens.surfaceTextSecondary,
    ),
    FacetdSurfaceRole.error => tokens.resolveSurface(tokens.surfaceError),
    FacetdSurfaceRole.onError => tokens.resolveSurface(tokens.surfaceOnError),
    FacetdSurfaceRole.border => tokens.resolveSurface(tokens.surfaceBorder),
  };
}

/// Maps semantic spacing roles to [FacetdDesignTokens] logical pixel sizes.
double resolveFlutterSpacing(
  FacetdDesignTokens tokens,
  FacetdSpacingRole role,
) {
  return switch (role) {
    FacetdSpacingRole.none => tokens.resolveSpacing(tokens.spacingNone),
    FacetdSpacingRole.sm => tokens.resolveSpacing(tokens.spacingSm),
    FacetdSpacingRole.md => tokens.resolveSpacing(tokens.spacingMd),
    FacetdSpacingRole.lg => tokens.resolveSpacing(tokens.spacingLg),
    FacetdSpacingRole.xl => tokens.resolveSpacing(tokens.spacingXl),
  };
}

/// Maps semantic radius roles to [FacetdDesignTokens] border radii.
double resolveFlutterRadius(FacetdDesignTokens tokens, FacetdRadiusRole role) {
  return switch (role) {
    FacetdRadiusRole.small => tokens.resolveRadius(tokens.radiusSmall),
    FacetdRadiusRole.medium => tokens.resolveRadius(tokens.radiusMedium),
    FacetdRadiusRole.large => tokens.resolveRadius(tokens.radiusLarge),
  };
}

/// Maps semantic typography roles to [FacetdDesignTokens] text styles.
TextStyle resolveFlutterTypography(
  FacetdDesignTokens tokens,
  FacetdTypographyRole role,
) {
  return switch (role) {
    FacetdTypographyRole.headingLg => tokens.resolveTypography(
      tokens.typographyHeadingLg,
    ),
    FacetdTypographyRole.headingMd => tokens.resolveTypography(
      tokens.typographyHeadingMd,
    ),
    FacetdTypographyRole.bodyMd => tokens.resolveTypography(
      tokens.typographyBodyMd,
    ),
    FacetdTypographyRole.caption => tokens.resolveTypography(
      tokens.typographyCaption,
    ),
  };
}

/// Maps semantic elevation roles to [FacetdDesignTokens] dp values.
double resolveFlutterElevation(
  FacetdDesignTokens tokens,
  FacetdElevationRole role,
) {
  return switch (role) {
    FacetdElevationRole.none => tokens.resolveElevation(tokens.elevationNone),
    FacetdElevationRole.low => tokens.resolveElevation(tokens.elevationLow),
    FacetdElevationRole.medium => tokens.resolveElevation(
      tokens.elevationMedium,
    ),
    FacetdElevationRole.high => tokens.resolveElevation(tokens.elevationHigh),
  };
}

/// Maps semantic motion roles to [FacetdDesignTokens] durations.
Duration resolveFlutterMotion(
  FacetdDesignTokens tokens,
  FacetdMotionRole role,
) {
  return switch (role) {
    FacetdMotionRole.fast => tokens.resolveMotion(tokens.motionFast),
    FacetdMotionRole.normal => tokens.resolveMotion(tokens.motionNormal),
    FacetdMotionRole.slow => tokens.resolveMotion(tokens.motionSlow),
  };
}

/// Maps semantic [FacetdIcon] values to Material [IconData].
IconData resolveFlutterIcon(FacetdIcon icon) {
  return switch (icon) {
    FacetdIcon.checkCircleOutline => Icons.check_circle_outline,
    FacetdIcon.add => Icons.add,
    FacetdIcon.arrowBack => Icons.arrow_back,
    FacetdIcon.warning => Icons.warning_amber_rounded,
    FacetdIcon.error => Icons.error_outline,
    FacetdIcon.refresh => Icons.refresh,
    FacetdIcon.chevronRight => Icons.chevron_right,
    FacetdIcon.info => Icons.info_outline,
    FacetdIcon.close => Icons.close,
    FacetdIcon.taskAlt => Icons.task_alt,
  };
}
