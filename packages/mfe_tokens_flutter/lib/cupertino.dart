/// Opt-in Cupertino theme helpers derived from [MfeDesignTokens].
///
/// Kept in a separate entrypoint (`package:mfe_tokens_flutter/cupertino.dart`) so
/// Material-only web shells do not pay Cupertino widget tree-shaking overhead.
library;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'mfe_tokens_flutter.dart';

/// Builds a [CupertinoThemeData] derived strictly from [MfeDesignTokens].
extension MfeDesignTokensCupertino on MfeDesignTokens {
  CupertinoThemeData toCupertinoThemeData({
    Brightness brightness = Brightness.light,
  }) {
    final primary = resolveSurface(surfacePrimary);
    final background = resolveSurface(surfaceBackground);
    final surface = resolveSurface(surfaceSurface);
    final ink = resolveSurface(surfaceTextPrimary);
    final title = resolveTypography(typographyHeadingMd);
    final body = resolveTypography(typographyBodyMd);

    return CupertinoThemeData(
      brightness: brightness,
      primaryColor: primary,
      scaffoldBackgroundColor: background,
      barBackgroundColor: surface,
      textTheme: CupertinoTextThemeData(
        textStyle: body.copyWith(color: ink),
        navTitleTextStyle: title.copyWith(color: ink),
      ),
    );
  }
}
