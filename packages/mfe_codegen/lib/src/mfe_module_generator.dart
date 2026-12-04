import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'mfe_federation_emitter.dart';
import 'mfe_module_reader.dart';

const _moduleFrontendChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:mfe_annotations/src/annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:mfe_annotations/mfe_annotations.dart#MicroFrontend',
  ),
]);

const _moduleTargetChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:mfe_annotations/src/annotations.dart#MicroFrontendTarget',
  ),
  TypeChecker.fromUrl(
    'package:mfe_annotations/mfe_annotations.dart#MicroFrontendTarget',
  ),
]);

/// Generates `$<Class>Federation` (a [MicroAppModule]) for every
/// `@MicroFrontend` or `@MicroFrontendTarget` class: regex route matching for
/// `@MicroRoute` methods, path/query parameter extraction, transition-aware
/// `Route`s and a `MicroBoundary` (with a per-route child scope) around every
/// mounted route.
class MicroModuleGenerator extends Generator {
  const MicroModuleGenerator();

  static const _emitter = MfeFederationEmitter();

  @override
  Future<String?> generate(LibraryReader library, BuildStep buildStep) async {
    final outputs = <String>[];
    final seen = <Element>{};

    for (final annotated in library.annotatedWith(_moduleFrontendChecker)) {
      seen.add(annotated.element);
      outputs.add(
        await generateForAnnotatedElement(
          annotated.element,
          annotated.annotation,
          buildStep,
        ),
      );
    }
    for (final annotated in library.annotatedWith(_moduleTargetChecker)) {
      if (seen.contains(annotated.element)) {
        throw InvalidGenerationSourceError(
          'Class cannot be annotated with both @MicroFrontend and @MicroFrontendTarget.',
          element: annotated.element,
        );
      }
      final model = await readMfeTargetModule(
        annotated.element,
        annotated.annotation,
        buildStep,
      );
      outputs.add(_emit(model));
    }

    if (outputs.isEmpty) return null;
    return outputs.join('\n\n');
  }

  Future<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) async {
    final model = await readMfeModule(element, annotation, buildStep);
    return _emit(model);
  }

  String _emit(MfeModuleModel model) {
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
