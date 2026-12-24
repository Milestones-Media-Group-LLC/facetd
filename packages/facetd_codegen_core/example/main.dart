import 'package:facetd_codegen_core/facetd_codegen_core.dart';
import 'package:facetd_core/facetd_core.dart';

void main() {
  const emitter = FacetdDescriptorEmitter();
  const model = FacetdModuleModel(
    className: 'NotesModule',
    mfeId: 'notes',
    moduleUri: 'package:notes_mfe/notes_module.dart',
    requires: <String, String>{'notes': '^1.0.0'},
    intents: <FacetdIntentSpec>[],
    routes: <FacetdRouteSpec>[
      FacetdRouteSpec(
        methodName: 'list',
        isStatic: true,
        path: '/notes',
        transition: MicroTransition.fade,
        parameters: <FacetdParamSpec>[FacetdParamSpec.context()],
      ),
    ],
    hasOnRegisterHook: false,
  );

  final descriptor = emitter.emit(model);
  assert(descriptor.contains('const FacetdGraphDescriptor notesDescriptor = '));
}
