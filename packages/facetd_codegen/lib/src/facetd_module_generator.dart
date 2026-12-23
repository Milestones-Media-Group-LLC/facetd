import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'facetd_federation_emitter.dart';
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

/// Base generator that scans `@MicroFrontend` and `@MicroFrontendTarget`
/// declarations and delegates federation emission to [emitModule].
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

  /// Emits the target-specific `$<Class>Federation` source for [model].
  String emitModule(FacetdModuleModel model);
}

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
