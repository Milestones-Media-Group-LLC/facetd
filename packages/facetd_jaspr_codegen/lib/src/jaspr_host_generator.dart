import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_codegen/facetd_codegen.dart';
import 'package:source_gen/source_gen.dart';

import 'jaspr_host_emitter.dart';

/// Generates `<library>.jaspr_host.g.dart` from a [@MicroHost] class.
///
/// The emitted composition is a [JasprMicroApp]. Graph descriptors are the
/// same consts emitted to `*.descriptor.g.dart`.
class JasprMicroHostGenerator extends GeneratorForAnnotation<MicroHost> {
  const JasprMicroHostGenerator();

  @override
  Future<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) async {
    return emitJasprHostLibrary(
      await decodeHostProgram(element, annotation, buildStep),
    );
  }
}
