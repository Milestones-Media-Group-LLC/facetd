import 'package:mfe_tokens_flutter/mfe_tokens_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mfe_ui/mfe_ui.dart';

/// Maps semantic surface roles to [MfeDesignTokens] colors.
Color resolveFlutterSurface(MfeDesignTokens tokens, MfeSurfaceRole role) {
  return switch (role) {
    MfeSurfaceRole.background => tokens.resolveSurface(tokens.surfaceBackground),
    MfeSurfaceRole.surface => tokens.resolveSurface(tokens.surfaceSurface),
    MfeSurfaceRole.primary => tokens.resolveSurface(tokens.surfacePrimary),
    MfeSurfaceRole.onPrimary => tokens.resolveSurface(tokens.surfaceOnPrimary),
    MfeSurfaceRole.textPrimary =>
      tokens.resolveSurface(tokens.surfaceTextPrimary),
    MfeSurfaceRole.textSecondary =>
      tokens.resolveSurface(tokens.surfaceTextSecondary),
    MfeSurfaceRole.error => tokens.resolveSurface(tokens.surfaceError),
    MfeSurfaceRole.onError => tokens.resolveSurface(tokens.surfaceOnError),
    MfeSurfaceRole.border => tokens.resolveSurface(tokens.surfaceBorder),
  };
}

/// Maps semantic spacing roles to [MfeDesignTokens] logical pixel sizes.
double resolveFlutterSpacing(MfeDesignTokens tokens, MfeSpacingRole role) {
  return switch (role) {
    MfeSpacingRole.none => tokens.resolveSpacing(tokens.spacingNone),
    MfeSpacingRole.sm => tokens.resolveSpacing(tokens.spacingSm),
    MfeSpacingRole.md => tokens.resolveSpacing(tokens.spacingMd),
    MfeSpacingRole.lg => tokens.resolveSpacing(tokens.spacingLg),
    MfeSpacingRole.xl => tokens.resolveSpacing(tokens.spacingXl),
  };
}

/// Maps semantic radius roles to [MfeDesignTokens] border radii.
double resolveFlutterRadius(MfeDesignTokens tokens, MfeRadiusRole role) {
  return switch (role) {
    MfeRadiusRole.small => tokens.resolveRadius(tokens.radiusSmall),
    MfeRadiusRole.medium => tokens.resolveRadius(tokens.radiusMedium),
    MfeRadiusRole.large => tokens.resolveRadius(tokens.radiusLarge),
  };
}

/// Maps semantic typography roles to [MfeDesignTokens] text styles.
TextStyle resolveFlutterTypography(
  MfeDesignTokens tokens,
  MfeTypographyRole role,
) {
  return switch (role) {
    MfeTypographyRole.headingLg =>
      tokens.resolveTypography(tokens.typographyHeadingLg),
    MfeTypographyRole.headingMd =>
      tokens.resolveTypography(tokens.typographyHeadingMd),
    MfeTypographyRole.bodyMd =>
      tokens.resolveTypography(tokens.typographyBodyMd),
    MfeTypographyRole.caption =>
      tokens.resolveTypography(tokens.typographyCaption),
  };
}

/// Maps semantic elevation roles to [MfeDesignTokens] dp values.
double resolveFlutterElevation(MfeDesignTokens tokens, MfeElevationRole role) {
  return switch (role) {
    MfeElevationRole.none => tokens.resolveElevation(tokens.elevationNone),
    MfeElevationRole.low => tokens.resolveElevation(tokens.elevationLow),
    MfeElevationRole.medium => tokens.resolveElevation(tokens.elevationMedium),
    MfeElevationRole.high => tokens.resolveElevation(tokens.elevationHigh),
  };
}

/// Maps semantic motion roles to [MfeDesignTokens] durations.
Duration resolveFlutterMotion(MfeDesignTokens tokens, MfeMotionRole role) {
  return switch (role) {
    MfeMotionRole.fast => tokens.resolveMotion(tokens.motionFast),
    MfeMotionRole.normal => tokens.resolveMotion(tokens.motionNormal),
    MfeMotionRole.slow => tokens.resolveMotion(tokens.motionSlow),
  };
}

/// Maps semantic [MfeIcon] values to Material [IconData].
IconData resolveFlutterIcon(MfeIcon icon) {
  return switch (icon) {
    MfeIcon.checkCircleOutline => Icons.check_circle_outline,
    MfeIcon.add => Icons.add,
    MfeIcon.arrowBack => Icons.arrow_back,
    MfeIcon.warning => Icons.warning_amber_rounded,
    MfeIcon.error => Icons.error_outline,
    MfeIcon.refresh => Icons.refresh,
    MfeIcon.chevronRight => Icons.chevron_right,
    MfeIcon.info => Icons.info_outline,
    MfeIcon.close => Icons.close,
    MfeIcon.taskAlt => Icons.task_alt,
  };
}
