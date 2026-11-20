import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:source_gen/source_gen.dart';

import 'mfe_descriptor_emitter.dart';
import 'mfe_module_reader.dart';

/// Generates the eagerly importable `<module>.descriptor.g.dart` library.
///
/// The file's import closure is `mfe_annotations` plus the contract libraries
/// that declare the MFE's intents. It never imports the module.
class MicroDescriptorGenerator extends GeneratorForAnnotation<MicroFrontend> {
  const MicroDescriptorGenerator();

  static const _emitter = MfeDescriptorEmitter();

  @override
  Future<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) async {
    final model = await readMfeModule(element, annotation, buildStep);
    return _emitter.emit(model);
  }
}
