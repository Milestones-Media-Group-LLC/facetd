import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_codegen/mfe_codegen.dart';
import 'package:source_gen/source_gen.dart';

import 'jaspr_host_emitter.dart';

const _frontendChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:mfe_annotations/src/annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:mfe_annotations/mfe_annotations.dart#MicroFrontend',
  ),
]);

/// Generates `<library>.jaspr_host.g.dart` from a [@MicroHost] class.
///
/// The emitted composition is a [JasprMicroApp]. Graph descriptors are the
/// same consts `mfe_codegen` already writes to `*.descriptor.g.dart`.
class JasprMicroHostGenerator extends GeneratorForAnnotation<MicroHost> {
  const JasprMicroHostGenerator();

  @override
  Future<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) async {
    if (element is! ClassElement) {
      throw InvalidGenerationSourceError(
        '@MicroHost can only be applied to classes.',
        element: element,
      );
    }
    final className = element.name;
    if (className == null) {
      throw InvalidGenerationSourceError(
        '@MicroHost class is missing a name.',
        element: element,
      );
    }
    final hostNodes = [
      for (final object in annotation.read('host').listValue)
        decodeNode(object),
    ];
    final mounts = <HostMount>[];
    for (final object in annotation.read('mounts').listValue) {
      mounts.add(await _decodeMount(object, element, buildStep));
    }
    return emitJasprHostLibrary(
      HostProgram(
        className: className,
        libraryUri: element.library.uri.toString(),
        hostNodes: hostNodes,
        mounts: mounts,
        rootGrants: _stringSet(annotation.read('grants').objectValue),
      ),
    );
  }
}

Future<HostMount> _decodeMount(
  DartObject object,
  Element element,
  BuildStep buildStep,
) async {
  final reader = ConstantReader(object);
  final descriptorObject = reader.read('descriptor').objectValue;
  final variable = descriptorObject.variable;
  final variableName = variable?.name;
  if (variable == null || variableName == null) {
    throw InvalidGenerationSourceError(
      'Mount descriptor must be a top-level const MfeGraphDescriptor. '
      'Inline descriptors are not supported.',
      element: element,
    );
  }
  final decoded = decodeDescriptor(descriptorObject);
  final library = await buildStep.resolver.libraryFor(
    AssetId.resolve(Uri.parse(decoded.moduleUri)),
  );
  final federation = _federationClass(library);
  if (federation == null) {
    throw InvalidGenerationSourceError(
      'No @MicroFrontend class in ${decoded.moduleUri}.',
      element: element,
    );
  }
  final descriptorLibrary = variable.library;
  if (descriptorLibrary == null) {
    throw InvalidGenerationSourceError(
      'Mount descriptor "$variableName" has no library.',
      element: element,
    );
  }
  return HostMount(
    descriptorName: variableName,
    descriptorImport: descriptorLibrary.uri.toString(),
    descriptor: decoded,
    under: reader.read('under').stringValue,
    addressId: reader.read('addressId').stringValue,
    canonical: reader.read('canonical').boolValue,
    grants: _stringSet(reader.read('grants').objectValue),
    maskCaps: _stringSet(reader.read('maskCaps').objectValue),
    deniedCaps: _stringSet(reader.read('deniedCaps').objectValue),
    deferredPrefix: _prefixFor(decoded.moduleUri),
    federationClass: federation,
    moduleUri: decoded.moduleUri,
  );
}

String? _federationClass(LibraryElement library) {
  for (final candidate in library.classes) {
    final name = candidate.name;
    if (name != null && _frontendChecker.hasAnnotationOf(candidate)) {
      return name;
    }
  }
  return null;
}

String _prefixFor(String moduleUri) {
  final uri = Uri.parse(moduleUri);
  if (uri.scheme != 'package' || uri.pathSegments.isEmpty) {
    throw InvalidGenerationSourceError(
      'moduleUri "$moduleUri" is not a package: URI.',
    );
  }
  return uri.pathSegments.first;
}

Set<String> _stringSet(DartObject? object) {
  final values = object?.toSetValue();
  if (values == null) return const {};
  return {
    for (final value in values)
      if (value.toStringValue() != null) value.toStringValue()!,
  };
}
