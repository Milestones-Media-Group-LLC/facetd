import 'package:facetd_codegen_core/facetd_codegen_core.dart';

import 'facetd_federation_emitter.dart';

/// Generates `$<Class>Federation` (a `MicroAppModule`) for every
/// `@MicroFrontend` or `@MicroFrontendTarget` class: regex route matching for
/// `@MicroRoute` methods, path/query parameter extraction, transition-aware
/// `Route`s and a `MicroBoundary` (with a per-route child scope) around every
/// mounted route.
class MicroModuleGenerator extends FacetdModuleGeneratorBase {
  const MicroModuleGenerator();

  static const _emitter = FacetdFederationEmitter();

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
