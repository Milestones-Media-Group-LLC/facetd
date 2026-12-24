import 'package:build/build.dart';
import 'package:facetd_codegen_core/facetd_codegen_core.dart';
import 'package:facetd_jaspr_codegen/facetd_jaspr_codegen.dart';

void main() {
  final moduleBuilder = facetdJasprModuleBuilder(BuilderOptions.empty);
  final descriptorBuilder = facetdJasprDescriptorBuilder(BuilderOptions.empty);
  final hostBuilder = facetdJasprHostBuilder(BuilderOptions.empty);

  assert(moduleBuilder.buildExtensions['.dart']!.contains('.jaspr.g.dart'));
  assert(
    descriptorBuilder.buildExtensions['.dart']!.contains('.descriptor.g.dart'),
  );
  assert(hostBuilder.buildExtensions['.dart']!.contains('.jaspr_host.g.dart'));

  const emitter = JasprFederationEmitter();
  final generated = emitter.emit(
    className: 'NotesPage',
    mfeId: 'notes',
    hasOnRegisterHook: false,
    requires: const <String, String>{'notes': '^1.0.0'},
    routes: const <FacetdRouteSpec>[
      FacetdRouteSpec(
        methodName: 'buildNotes',
        isStatic: false,
        path: '/notes',
        parameters: <FacetdParamSpec>[FacetdParamSpec.context()],
      ),
    ],
  );

  assert(generated.contains('implements JasprMicroModule'));
  assert(generated.contains('JasprMicroBoundary'));
}
