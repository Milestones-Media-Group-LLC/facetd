import 'package:facetd_codegen_core/facetd_codegen_core.dart';

import 'jaspr_federation_emitter.dart';

/// Generates `$<Class>Federation` as a `JasprMicroModule` for every
/// `@MicroFrontend` or `@MicroFrontendTarget` class. Descriptors use the
/// shared graph format (`*.descriptor.g.dart`); this part emits Jaspr
/// component or `FacetdJasprViewHost` builders keyed by the same node ids.
class JasprMicroModuleGenerator extends FacetdModuleGeneratorBase {
  const JasprMicroModuleGenerator();

  static const _emitter = JasprFederationEmitter();

  @override
  String emitModule(FacetdModuleModel model) {
    return _emitter.emit(
      className: model.className,
      sourceClassName: model.sourceClassName,
      mfeId: model.mfeId,
      routes: model.routes,
      hasOnRegisterHook: model.hasOnRegisterHook,
      onRegisterTakesScope: model.onRegisterTakesScope,
      requires: model.requires,
    );
  }
}
