import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:facetd_codegen/facetd_codegen.dart';
import 'package:source_gen/source_gen.dart';

import 'jaspr_federation_emitter.dart';

const _jasprFrontendChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:facetd_annotations/src/annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:facetd_annotations/facetd_annotations.dart#MicroFrontend',
  ),
]);

const _jasprTargetChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:facetd_annotations/src/annotations.dart#MicroFrontendTarget',
  ),
  TypeChecker.fromUrl(
    'package:facetd_annotations/facetd_annotations.dart#MicroFrontendTarget',
  ),
]);

/// Generates `$<Class>Federation` as a `JasprMicroModule` for every
/// `@MicroFrontend` or `@MicroFrontendTarget` class. Descriptors use the
/// shared graph format (`*.descriptor.g.dart`); this part emits Jaspr
/// component or `FacetdJasprViewHost` builders keyed by the same node ids.
class JasprMicroModuleGenerator extends Generator {
  const JasprMicroModuleGenerator();

  static const _emitter = JasprFederationEmitter();

  @override
  Future<String?> generate(LibraryReader library, BuildStep buildStep) async {
    final outputs = <String>[];
    final seen = <Element>{};

    for (final annotated in library.annotatedWith(_jasprFrontendChecker)) {
      seen.add(annotated.element);
      outputs.add(
        await generateForAnnotatedElement(
          annotated.element,
          annotated.annotation,
          buildStep,
        ),
      );
    }
    for (final annotated in library.annotatedWith(_jasprTargetChecker)) {
      if (seen.contains(annotated.element)) {
        throw InvalidGenerationSourceError(
          'Class cannot be annotated with both @MicroFrontend and @MicroFrontendTarget.',
          element: annotated.element,
        );
      }
      final model = await readFacetdTargetModule(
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
    final model = await readFacetdModule(element, annotation, buildStep);
    return _emit(model);
  }

  String _emit(FacetdModuleModel model) {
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
