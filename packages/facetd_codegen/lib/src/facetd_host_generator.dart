import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:source_gen/source_gen.dart';

import 'facetd_host_emitter.dart';

const _frontendChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:facetd_annotations/src/annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:facetd_annotations/facetd_annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:facetd_annotations/src/annotations.dart#MicroFrontendTarget',
  ),
  TypeChecker.fromUrl(
    'package:facetd_annotations/facetd_annotations.dart#MicroFrontendTarget',
  ),
]);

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

/// Decodes a `@MicroHost`-annotated [element] into a validated [HostProgram].
Future<HostProgram> decodeHostProgram(
  Element element,
  ConstantReader annotation,
  BuildStep buildStep,
) async {
  if (element is! ClassElement || element.name == null) {
    throw InvalidGenerationSourceError(
      '@MicroHost can only be applied to classes.',
      element: element,
    );
  }
  final hostNodes = [
    for (final object in annotation.read('host').listValue) decodeNode(object),
  ];
  final mounts = <HostMount>[];
  for (final object in annotation.read('mounts').listValue) {
    mounts.add(await _decodeMount(object, element, buildStep));
  }
  return HostProgram(
    className: element.name!,
    libraryUri: element.library.uri.toString(),
    hostNodes: hostNodes,
    mounts: mounts,
    rootGrants: _stringSet(annotation.read('grants').objectValue),
  );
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
      'Mount descriptor must be a top-level const FacetdGraphDescriptor. '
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
      'No @MicroFrontend or @MicroFrontendTarget class in ${decoded.moduleUri}.',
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

FacetdGraphDescriptor decodeDescriptor(DartObject object) {
  final nodes = object.getField('nodes')?.toListValue();
  if (nodes == null) {
    throw InvalidGenerationSourceError(
      'FacetdGraphDescriptor.nodes could not be read.',
    );
  }
  return FacetdGraphDescriptor(
    mfeId: object.getField('mfeId')?.toStringValue() ?? '',
    moduleUri: object.getField('moduleUri')?.toStringValue() ?? '',
    requires: _stringMap(object.getField('requires')),
    nodes: [for (final node in nodes) decodeNode(node)],
  );
}

MicroNodeSpec decodeNode(DartObject object) {
  final kind = object.type?.element?.name;
  final id = _field(object, 'id')?.toStringValue() ?? '';
  final parent = _field(object, 'parent')?.toStringValue();
  final requiredCaps = _stringSet(_field(object, 'requiredCaps'));
  switch (kind) {
    case 'PageNodeSpec':
      return PageNodeSpec(
        id: id,
        parent: parent,
        requiredCaps: requiredCaps,
        segments: _segments(object),
        transition: _transition(_field(object, 'transition')),
      );
    case 'MountNodeSpec':
      return MountNodeSpec(
        id: id,
        parent: parent,
        requiredCaps: requiredCaps,
        addressId: _field(object, 'addressId')?.toStringValue() ?? '',
        maskCaps: _stringSet(_field(object, 'maskCaps')),
        deniedCaps: _stringSet(_field(object, 'deniedCaps')),
      );
    case 'GroupNodeSpec':
      return GroupNodeSpec(
        id: id,
        parent: parent,
        requiredCaps: requiredCaps,
        segments: _segments(object),
      );
    case 'RedirectNodeSpec':
      return RedirectNodeSpec(
        id: id,
        parent: parent,
        requiredCaps: requiredCaps,
        segments: _segments(object),
        toNodeId: _field(object, 'toNodeId')?.toStringValue() ?? '',
      );
    case 'ShellNodeSpec':
      return ShellNodeSpec(
        id: id,
        parent: parent,
        requiredCaps: requiredCaps,
        segments: _segments(object),
      );
    default:
      throw InvalidGenerationSourceError(
        'Unsupported host node ${kind ?? object.type}.',
      );
  }
}

/// Const objects store superclass fields on a nested `(super)` value.
DartObject? _field(DartObject object, String name) {
  final direct = object.getField(name);
  if (direct != null) return direct;
  final inherited = object.getField('(super)');
  if (inherited == null) return null;
  return _field(inherited, name);
}

List<PathSegment> _segments(DartObject object) {
  final list =
      _field(object, 'segments')?.toListValue() ?? const <DartObject>[];
  return [for (final item in list) _segment(item)];
}

PathSegment _segment(DartObject object) {
  final kind = object.type?.element?.name;
  if (kind == 'ParamSegment') {
    return ParamSegment(
      object.getField('name')?.toStringValue() ?? '',
      type: _paramType(object.getField('type')),
    );
  }
  return LiteralSegment(object.getField('value')?.toStringValue() ?? '');
}

MicroTransition _transition(DartObject? object) =>
    switch (object?.variable?.name) {
      'fade' => MicroTransition.fade,
      'modal' => MicroTransition.modal,
      'none' => MicroTransition.none,
      _ => MicroTransition.native,
    };

ParamType _paramType(DartObject? object) => switch (object?.variable?.name) {
  'integer' => ParamType.integer,
  'uuid' => ParamType.uuid,
  _ => ParamType.string,
};

Set<String> _stringSet(DartObject? object) {
  final values = object?.toSetValue();
  if (values == null) return const {};
  return {
    for (final value in values)
      if (value.toStringValue() != null) value.toStringValue()!,
  };
}

Map<String, String> _stringMap(DartObject? object) {
  final raw = object?.toMapValue();
  if (raw == null) return const {};
  return {
    for (final entry in raw.entries)
      if (entry.key?.toStringValue() != null &&
          entry.value?.toStringValue() != null)
        entry.key!.toStringValue()!: entry.value!.toStringValue()!,
  };
}
