import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'mfe_descriptor_emitter.dart';
import 'mfe_module_reader.dart';

const _descriptorFrontendChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:mfe_annotations/src/annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:mfe_annotations/mfe_annotations.dart#MicroFrontend',
  ),
]);

const _descriptorTargetChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:mfe_annotations/src/annotations.dart#MicroFrontendTarget',
  ),
  TypeChecker.fromUrl(
    'package:mfe_annotations/mfe_annotations.dart#MicroFrontendTarget',
  ),
]);

/// Generates the eagerly importable `<module>.descriptor.g.dart` library for
/// `@MicroFrontend` and `@MicroFrontendTarget` classes.
///
/// The file's import closure is `mfe_annotations` plus the contract libraries
/// that declare the MFE's intents. It never imports the module.
class MicroDescriptorGenerator extends Generator {
  const MicroDescriptorGenerator();

  static const _emitter = MfeDescriptorEmitter();

  @override
  Future<String?> generate(LibraryReader library, BuildStep buildStep) async {
    final outputs = <String>[];
    final seen = <Element>{};

    for (final annotated in library.annotatedWith(_descriptorFrontendChecker)) {
      seen.add(annotated.element);
      outputs.add(
        await generateForAnnotatedElement(
          annotated.element,
          annotated.annotation,
          buildStep,
        ),
      );
    }
    for (final annotated in library.annotatedWith(_descriptorTargetChecker)) {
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
      outputs.add(_emitter.emit(model));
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
    return _emitter.emit(model);
  }
}
