import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'facetd_module_reader.dart';

const _moduleFrontendChecker = TypeChecker.any([
  TypeChecker.fromUrl('package:facetd_core/src/annotations.dart#MicroFrontend'),
  TypeChecker.fromUrl('package:facetd_core/facetd_core.dart#MicroFrontend'),
]);

const _moduleTargetChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:facetd_core/src/annotations.dart#MicroFrontendTarget',
  ),
  TypeChecker.fromUrl(
    'package:facetd_core/facetd_core.dart#MicroFrontendTarget',
  ),
]);

/// Shared base [Generator] for target-specific federation module generators
/// (e.g. Flutter `MicroModuleGenerator` and Jaspr `JasprMicroModuleGenerator`).
///
/// Handles `@MicroFrontend` and `@MicroFrontendTarget` discovery, duplicate
/// annotation rejection, and [FacetdModuleModel] extraction, delegating only
/// target-specific source emission to [emitModule].
abstract class FacetdModuleGeneratorBase extends Generator {
  const FacetdModuleGeneratorBase();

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
      final model = await readFacetdTargetModule(
        annotated.element,
        annotated.annotation,
        buildStep,
      );
      outputs.add(emitModule(model));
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
    return emitModule(model);
  }

  /// Emits the target-specific federation class source for [model].
  String emitModule(FacetdModuleModel model);
}
