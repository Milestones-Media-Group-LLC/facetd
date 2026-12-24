import 'package:facetd_codegen_core/facetd_codegen_core.dart';

const _flutterHostConfig = HostEmitConfig(
  headerPrefix: 'Generated host composition',
  runtimeImports: [
    'package:flutter/widgets.dart',
    'package:facetd_flutter/facetd_flutter.dart',
  ],
  generatedClassSuffix: 'MicroApp',
  appTypeName: 'MicroApp',
  routeBuilderTypeName: 'MicroRouteBuilder',
  routeGuardTypeName: 'MicroRouteGuard',
  grantControllerTypeName: 'CapabilityGrantController',
  registryTypeName: 'MicroFederationRegistry',
  warmUpFunctionName: 'warmUpFederatedLibraries',
  supportsShellBuilders: true,
  extraParamsBeforeInitialLocation: ['FacetdChunkInstaller? chunkInstaller,'],
  extraParamsAfterRevocation: [
    'MicroBoundaryErrorBuilder? errorBuilder,',
    'MicroCapabilityDeniedBuilder? deniedBuilder,',
    'Locale? localeOverride,',
  ],
  extraAppArgsBeforeInitialLocation: ['chunkInstaller'],
  extraAppArgsAfterRevocation: [
    'errorBuilder',
    'deniedBuilder',
    'localeOverride',
  ],
  extraClassMembers: [
    '  List<MicroRouteConfiguration> stackFor(Uri uri) => [',
    '    for (final location in app.stackFor(uri))',
    '      MicroRouteConfiguration.parse(location),',
    '  ];',
  ],
);

/// Emits `<app>.host.g.dart`.
///
/// Runs `validate()` and throws `InvalidGenerationSourceError` listing every
/// `MicroGraphError`. `MicroGraphWarning`s are reported via [onWarning], or
/// `log.warning` when that callback is omitted, and do not fail the build.
String emitHostLibrary(
  HostProgram program, {
  void Function(String message)? onWarning,
}) {
  return emitTargetHostLibrary(
    program,
    _flutterHostConfig,
    onWarning: onWarning,
  );
}
