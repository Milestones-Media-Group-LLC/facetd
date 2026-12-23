import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:facetd_codegen_core/facetd_codegen_core.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:source_gen/source_gen.dart';

import 'facetd_host_emitter.dart';

/// Generates `<library>.host.g.dart` from a [@MicroHost] class.
class MicroHostGenerator extends GeneratorForAnnotation<MicroHost> {
  const MicroHostGenerator();

  @override
  Future<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) async {
    return emitHostLibrary(
      await decodeHostProgram(element, annotation, buildStep),
    );
  }
}
