import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:source_gen/source_gen.dart';

import 'mfe_federation_emitter.dart';
import 'mfe_module_reader.dart';

/// Generates `$<Class>Federation` (a [MicroAppModule]) for every
/// `@MicroFrontend` class: regex route matching for `@MicroRoute` methods,
/// path/query parameter extraction, transition-aware `Route`s and a
/// `MicroBoundary` (with a per-route child scope) around every mounted route.
class MicroModuleGenerator extends GeneratorForAnnotation<MicroFrontend> {
  const MicroModuleGenerator();

  static const _emitter = MfeFederationEmitter();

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
