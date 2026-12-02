import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_codegen/mfe_codegen.dart';
import 'package:source_gen/source_gen.dart';

import 'jaspr_federation_emitter.dart';

/// Generates `$<Class>Federation` as a `JasprMicroModule` for every
/// `@MicroFrontend` class. Descriptors stay in `mfe_codegen`; this part only
/// emits Jaspr component builders keyed by the same node ids.
class JasprMicroModuleGenerator extends GeneratorForAnnotation<MicroFrontend> {
  const JasprMicroModuleGenerator();

  static const _emitter = JasprFederationEmitter();

  @override
  Future<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) async {
    final model = await readMfeModule(element, annotation, buildStep);
    return _emitter.emit(
      className: model.className,
      mfeId: model.mfeId,
      routes: model.routes,
      hasOnRegisterHook: model.hasOnRegisterHook,
      onRegisterTakesScope: model.onRegisterTakesScope,
      requires: model.requires,
    );
  }
}
