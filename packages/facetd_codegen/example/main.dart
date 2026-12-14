import 'package:build/build.dart';
import 'package:facetd_codegen/facetd_codegen.dart';
import 'package:facetd_core/facetd_core.dart';

void main() {
  final moduleBuilder = facetdModuleBuilder(BuilderOptions.empty);
  final descriptorBuilder = facetdDescriptorBuilder(BuilderOptions.empty);
  final hostBuilder = facetdHostBuilder(BuilderOptions.empty);
  final sandboxBuilder = facetdSandboxBuilder(BuilderOptions.empty);

  assert(moduleBuilder.buildExtensions['.dart']!.contains('.mfe.g.dart'));
  assert(
    descriptorBuilder.buildExtensions['.dart']!.contains('.descriptor.g.dart'),
  );
  assert(hostBuilder.buildExtensions['.dart']!.contains('.host.g.dart'));
  assert(sandboxBuilder.buildExtensions['.dart']!.contains('.sandbox.g.dart'));

  const emitter = FacetdFederationEmitter();
  final generated = emitter.emit(
    className: 'NotesModule',
    mfeId: 'notes',
    hasOnRegisterHook: false,
    requires: const <String, String>{'notes': '^1.0.0'},
    routes: const <FacetdRouteSpec>[
      FacetdRouteSpec(
        methodName: 'list',
        isStatic: true,
        path: '/notes',
        transition: MicroTransition.fade,
        parameters: <FacetdParamSpec>[FacetdParamSpec.context()],
      ),
    ],
  );

  assert(generated.contains(r'$NotesModuleFederation'));
  assert(generated.contains('MicroBoundary'));
}
