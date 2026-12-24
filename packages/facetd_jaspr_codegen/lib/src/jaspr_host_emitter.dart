import 'package:facetd_codegen_core/facetd_codegen_core.dart';

const _jasprHostConfig = HostEmitConfig(
  headerPrefix: 'Generated Jaspr host composition',
  runtimeImports: ['package:facetd_jaspr/facetd_jaspr.dart'],
  generatedClassSuffix: 'JasprMicroApp',
  appTypeName: 'JasprMicroApp',
  routeBuilderTypeName: 'JasprRouteBuilder',
  routeGuardTypeName: 'JasprRouteGuard',
  grantControllerTypeName: 'RuntimeCapabilityGrantController',
  registryTypeName: 'JasprFederationRegistry',
  warmUpFunctionName: 'warmUpJasprFederatedLibraries',
);

/// Emits `<app>.jaspr_host.g.dart`.
///
/// Runs `validate()` and throws `InvalidGenerationSourceError` listing every
/// `MicroGraphError`. `MicroGraphWarning`s are reported via [onWarning], or
/// `log.warning` when that callback is omitted, and do not fail the build.
/// Deferred `loadLibrary` symbols are the hydration chunks.
String emitJasprHostLibrary(
  HostProgram program, {
  void Function(String message)? onWarning,
}) {
  return emitTargetHostLibrary(
    program,
    _jasprHostConfig,
    onWarning: onWarning,
  );
}
