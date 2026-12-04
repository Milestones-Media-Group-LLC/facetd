import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:source_gen/source_gen.dart';

import 'mfe_federation_emitter.dart';

/// One intent type owned by an MFE, as a const type literal the descriptor
/// can name. [importUri] is the contract library that defines it.
class MfeIntentSpec {
  final String name;
  final String importUri;

  const MfeIntentSpec({required this.name, required this.importUri});
}

/// Everything generators need from one `@MicroFrontend` or
/// `@MicroFrontendTarget` class.
class MfeModuleModel {
  final String className;
  final String? sourceClassName;
  final String mfeId;
  final String moduleUri;
  final String? tokensImport;
  final Map<String, String> requires;
  final List<MfeIntentSpec> intents;
  final List<MfeRouteSpec> routes;
  final bool hasOnRegisterHook;
  final bool onRegisterTakesScope;

  const MfeModuleModel({
    required this.className,
    this.sourceClassName,
    required this.mfeId,
    required this.moduleUri,
    this.tokensImport,
    required this.requires,
    required this.intents,
    required this.routes,
    required this.hasOnRegisterHook,
    this.onRegisterTakesScope = false,
  });

  String get implementationClassName => sourceClassName ?? className;
}

const _frontendAnnotationChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:mfe_annotations/src/annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:mfe_annotations/mfe_annotations.dart#MicroFrontend',
  ),
]);

/// Reads [element] annotated with `@MicroFrontend` into a [MfeModuleModel].
///
/// `foo.descriptor.g.dart` is only emitted for the library file `foo.dart`.
/// A `@MicroFrontend` in a part fails that convention. Intent types are taken
/// from `registerIntentHandler<I, ...>` calls in `onRegister`, and each one
/// must be declared in a `*_contract` package so the descriptor's import
/// closure never reaches the module.
Future<MfeModuleModel> readMfeModule(
  Element element,
  ConstantReader annotation,
  BuildStep buildStep,
) async {
  if (element is! ClassElement) {
    throw InvalidGenerationSourceError(
      '@MicroFrontend can only be applied to classes.',
      element: element,
    );
  }
  final libraryUri = _validateDescriptorEntryLibrary(
    element,
    buildStep,
    annotationLabel: '@MicroFrontend',
  );
  final extracted = await _extractModuleData(element, annotation);
  return MfeModuleModel(
    className: element.name ?? '',
    mfeId: extracted.mfeId,
    moduleUri: libraryUri.toString(),
    tokensImport: _optionalString(annotation, 'tokensImport'),
    requires: extracted.requires,
    intents: extracted.intents,
    routes: extracted.routes,
    hasOnRegisterHook: extracted.hasOnRegisterHook,
    onRegisterTakesScope: extracted.onRegisterTakesScope,
  );
}

/// Reads [element] annotated with `@MicroFrontendTarget(SourceFeature)` into a
/// [MfeModuleModel] whose generated federation/descriptor target
/// [element]'s library while delegating routes, contracts, and bus
/// registration to `SourceFeature`.
Future<MfeModuleModel> readMfeTargetModule(
  Element element,
  ConstantReader annotation,
  BuildStep buildStep,
) async {
  if (element is! ClassElement) {
    throw InvalidGenerationSourceError(
      '@MicroFrontendTarget can only be applied to classes.',
      element: element,
    );
  }
  final libraryUri = _validateDescriptorEntryLibrary(
    element,
    buildStep,
    annotationLabel: '@MicroFrontendTarget',
  );
  final sourceType = annotation.read('source').typeValue;
  final sourceElement = sourceType.element;
  if (sourceElement is! ClassElement) {
    throw InvalidGenerationSourceError(
      '@MicroFrontendTarget source must be a class.',
      element: element,
    );
  }
  final sourceAnnotation = _frontendAnnotationChecker.firstAnnotationOf(
    sourceElement,
  );
  if (sourceAnnotation == null) {
    throw InvalidGenerationSourceError(
      '@MicroFrontendTarget(${sourceElement.name}) requires '
      '${sourceElement.name} to be annotated with @MicroFrontend.',
      element: element,
    );
  }
  final extracted = await _extractModuleData(
    sourceElement,
    ConstantReader(sourceAnnotation),
  );
  return MfeModuleModel(
    className: element.name ?? '',
    sourceClassName: sourceElement.name ?? '',
    mfeId: extracted.mfeId,
    moduleUri: libraryUri.toString(),
    tokensImport: _optionalString(annotation, 'tokensImport'),
    requires: extracted.requires,
    intents: extracted.intents,
    routes: extracted.routes,
    hasOnRegisterHook: extracted.hasOnRegisterHook,
    onRegisterTakesScope: extracted.onRegisterTakesScope,
  );
}

Uri _validateDescriptorEntryLibrary(
  ClassElement element,
  BuildStep buildStep, {
  required String annotationLabel,
}) {
  final libraryUri = element.library.uri;
  final inputUri = buildStep.inputId.uri;
  if (libraryUri != inputUri) {
    throw InvalidGenerationSourceError(
      '$annotationLabel must be declared in $libraryUri so '
      '${_basename(inputUri.path)} lines up with '
      '${_basename(libraryUri.path)}.descriptor.g.dart. '
      'Parts are not descriptor entry points.',
      element: element,
    );
  }
  final base = _basename(libraryUri.path);
  if (!base.endsWith('.dart') || base.contains('.g.')) {
    throw InvalidGenerationSourceError(
      'Descriptor filename convention requires a library file '
      'ending in `.dart` (not a generated file). Got $base.',
      element: element,
    );
  }
  return libraryUri;
}

class _ExtractedModuleData {
  final String mfeId;
  final Map<String, String> requires;
  final List<MfeIntentSpec> intents;
  final List<MfeRouteSpec> routes;
  final bool hasOnRegisterHook;
  final bool onRegisterTakesScope;

  const _ExtractedModuleData({
    required this.mfeId,
    required this.requires,
    required this.intents,
    required this.routes,
    required this.hasOnRegisterHook,
    required this.onRegisterTakesScope,
  });
}

Future<_ExtractedModuleData> _extractModuleData(
  ClassElement element,
  ConstantReader annotation,
) async {
  final className = element.name ?? '';
  final mfeId = annotation.read('id').stringValue;

  final requiresMap = <String, String>{};
  final requiresReader = annotation.read('requires');
  if (requiresReader.isMap) {
    for (final entry in requiresReader.mapValue.entries) {
      final key = entry.key?.toStringValue();
      final value = entry.value?.toStringValue();
      if (key != null && value != null) {
        requiresMap[key] = value;
      }
    }
  }

  final routeChecker = const TypeChecker.any([
    TypeChecker.fromUrl(
      'package:mfe_annotations/src/annotations.dart#MicroRoute',
    ),
    TypeChecker.fromUrl(
      'package:mfe_annotations/mfe_annotations.dart#MicroRoute',
    ),
  ]);
  final pathParamChecker = const TypeChecker.any([
    TypeChecker.fromUrl(
      'package:mfe_annotations/src/annotations.dart#PathParam',
    ),
    TypeChecker.fromUrl(
      'package:mfe_annotations/mfe_annotations.dart#PathParam',
    ),
  ]);
  final queryParamChecker = const TypeChecker.any([
    TypeChecker.fromUrl(
      'package:mfe_annotations/src/annotations.dart#QueryParam',
    ),
    TypeChecker.fromUrl(
      'package:mfe_annotations/mfe_annotations.dart#QueryParam',
    ),
  ]);

  final routes = <MfeRouteSpec>[];
  var hasOnRegisterHook = false;
  var onRegisterTakesScope = false;
  MethodElement? onRegister;

  for (final method in element.methods) {
    if (method.name == MfeFederationEmitter.onRegisterHook) {
      if (!method.isStatic) {
        throw InvalidGenerationSourceError(
          '`${MfeFederationEmitter.onRegisterHook}` must be declared `static` so the generated '
          'federation can invoke it without constructing the module.',
          element: method,
        );
      }
      final params = method.formalParameters;
      if (params.isEmpty ||
          params.length > 2 ||
          params.any((p) => !p.isPositional)) {
        throw InvalidGenerationSourceError(
          '`${MfeFederationEmitter.onRegisterHook}` must accept '
          '`(MicroContractBus bus)` or `(MicroContractBus bus, MicroScope scope)`.',
          element: method,
        );
      }
      if (params.length == 2) {
        final secondType = params[1].type;
        final secondName = secondType.element?.name;
        final display = secondType.getDisplayString();
        if (secondName != 'MicroScope' && display != 'MicroScope') {
          throw InvalidGenerationSourceError(
            'The optional second parameter of '
            '`${MfeFederationEmitter.onRegisterHook}` must have type '
            '`MicroScope` (got `$display`).',
            element: params[1],
          );
        }
        onRegisterTakesScope = true;
      }
      hasOnRegisterHook = true;
      onRegister = method;
      continue;
    }

    if (!routeChecker.hasAnnotationOf(method)) continue;

    final routeAnnotation = routeChecker.firstAnnotationOf(method)!;
    final reader = ConstantReader(routeAnnotation);
    final path = reader.read('path').stringValue;
    final transitionIndex =
        reader.peek('transition')?.peek('index')?.intValue ?? 0;
    final transition = MicroTransition.values[transitionIndex];
    final nodeId = _optionalString(reader, 'id') ?? method.name ?? '';
    final parentId = _optionalString(reader, 'parent');
    final shell = reader.peek('shell')?.boolValue ?? false;
    final requiredCaps = _stringSetFromReader(
      reader.peek('requiredCaps'),
      element: method,
    );
    if (nodeId.contains("'") || (parentId?.contains("'") ?? false)) {
      throw InvalidGenerationSourceError(
        '@MicroRoute id and parent must not contain single quotes.',
        element: method,
      );
    }
    final segments = _parsePathSegments(path, method);
    final isViewController = _isViewControllerType(method.returnType);

    final params = <MfeParamSpec>[];
    for (final param in method.formalParameters) {
      final isPathParam = pathParamChecker.hasAnnotationOf(param);
      final isQueryParam = queryParamChecker.hasAnnotationOf(param);
      final paramName = param.name ?? '';
      var name = paramName;
      String? customPattern;

      if (isPathParam) {
        final paramReader = ConstantReader(
          pathParamChecker.firstAnnotationOf(param)!,
        );
        name = paramReader.peek('name')?.stringValue ?? paramName;
        customPattern = paramReader.peek('pattern')?.stringValue;
      } else if (isQueryParam) {
        final paramReader = ConstantReader(
          queryParamChecker.firstAnnotationOf(param)!,
        );
        name = paramReader.peek('name')?.stringValue ?? paramName;
      }

      final typeName = param.type.getDisplayString();
      final paramElementName = param.type.element?.name;
      final isContext =
          typeName.startsWith('BuildContext') ||
          typeName.startsWith('MfeViewContext') ||
          paramElementName == 'BuildContext' ||
          paramElementName == 'MfeViewContext' ||
          (!isPathParam && !isQueryParam && paramName == 'context');
      final segment = segments[name];
      final resolvedPathParam =
          isPathParam || (!isContext && !isQueryParam && segment != null);

      if (isPathParam && segment == null) {
        throw InvalidGenerationSourceError(
          "@PathParam '$name' has no matching ':$name' segment in route '$path'.",
          element: param,
        );
      }
      if (customPattern != null && customPattern.contains("'")) {
        throw InvalidGenerationSourceError(
          "@PathParam pattern for '$name' must not contain single quotes.",
          element: param,
        );
      }

      final isNullable = typeName.endsWith('?');
      final defaultValueCode = param.defaultValueCode;
      if (resolvedPathParam &&
          segment!.isOptional &&
          !isNullable &&
          defaultValueCode == null) {
        throw InvalidGenerationSourceError(
          "Optional path segment ':$name?' requires parameter '$paramName' "
          'to be nullable or have a default value.',
          element: param,
        );
      }

      params.add(
        MfeParamSpec(
          name: paramName,
          extractedName: name,
          typeName: typeName,
          isContext: isContext,
          isPathParam: resolvedPathParam,
          isQueryParam: isQueryParam,
          isNamed: param.isNamed,
          isNullable: isNullable,
          defaultValueCode: defaultValueCode,
          segmentPattern: resolvedPathParam
              ? (customPattern ??
                    MfeFederationEmitter.inferSegmentPattern(
                      typeName,
                      segment!.isCatchAll,
                    ))
              : null,
        ),
      );
    }

    routes.add(
      MfeRouteSpec(
        methodName: method.name ?? '',
        isStatic: method.isStatic,
        path: path,
        transition: transition,
        parameters: params,
        nodeId: nodeId,
        parentId: parentId,
        shell: shell,
        requiredCaps: requiredCaps,
        isViewController: isViewController,
      ),
    );
  }

  final knownIds = <String>{};
  for (final route in routes) {
    if (!knownIds.add(route.resolvedId)) {
      throw InvalidGenerationSourceError(
        "Duplicate @MicroRoute id '${route.resolvedId}'.",
        element: element,
      );
    }
  }
  for (final route in routes) {
    final parent = route.parentId;
    if (parent != null && !knownIds.contains(parent)) {
      throw InvalidGenerationSourceError(
        "@MicroRoute parent '$parent' does not match a route id in $className.",
        element: element,
      );
    }
  }

  final intents = await _ownedIntents(element, onRegister);
  return _ExtractedModuleData(
    mfeId: mfeId,
    requires: requiresMap,
    intents: intents,
    routes: routes,
    hasOnRegisterHook: hasOnRegisterHook,
    onRegisterTakesScope: onRegisterTakesScope,
  );
}

bool _isViewControllerType(DartType type) {
  if (type is! InterfaceType) return false;
  if (type.element.name == 'MfeViewController') return true;
  return type.allSupertypes.any(
    (supertype) => supertype.element.name == 'MfeViewController',
  );
}

Set<String> _stringSetFromReader(
  ConstantReader? reader, {
  required Element element,
}) {
  if (reader == null || reader.isNull || !reader.isSet) return const {};
  final values = <String>{};
  for (final item in reader.setValue) {
    final value = item.toStringValue();
    if (value == null) continue;
    if (value.contains("'")) {
      throw InvalidGenerationSourceError(
        "@MicroRoute requiredCaps entries must not contain single quotes: $value",
        element: element,
      );
    }
    values.add(value);
  }
  return values;
}

String? _optionalString(ConstantReader reader, String field) {
  final value = reader.peek(field);
  if (value == null || value.isNull) return null;
  return value.stringValue;
}

String _basename(String path) {
  final slash = path.lastIndexOf('/');
  return slash == -1 ? path : path.substring(slash + 1);
}

Map<String, _SegmentInfo> _parsePathSegments(String path, Element element) {
  final segments = <String, _SegmentInfo>{};
  final matches = MfeFederationEmitter.segmentToken.allMatches(path).toList();
  for (var i = 0; i < matches.length; i++) {
    final match = matches[i];
    final kind = match.group(1)!;
    final name = match.group(2)!;
    final isOptional = match.group(3) != null;
    final isCatchAll = kind == '*';
    final isLast = i == matches.length - 1 && match.end == path.length;

    if (segments.containsKey(name)) {
      throw InvalidGenerationSourceError(
        "Route '$path' declares path parameter '$name' more than once.",
        element: element,
      );
    }
    if ((isOptional || isCatchAll) && !isLast) {
      throw InvalidGenerationSourceError(
        "Optional ('?') and catch-all ('*') segments must be the final "
        "segment of route '$path'.",
        element: element,
      );
    }
    segments[name] = _SegmentInfo(
      isOptional: isOptional,
      isCatchAll: isCatchAll,
    );
  }
  return segments;
}

class _SegmentInfo {
  final bool isOptional;
  final bool isCatchAll;

  const _SegmentInfo({required this.isOptional, required this.isCatchAll});
}

Future<List<MfeIntentSpec>> _ownedIntents(
  ClassElement owner,
  MethodElement? onRegister,
) async {
  if (onRegister == null) return const [];
  final session = owner.session;
  final library = owner.library;
  if (session == null) {
    throw InvalidGenerationSourceError(
      'Cannot read onRegister without an analysis session.',
      element: onRegister,
    );
  }
  final resolved = await session.getResolvedLibraryByElement(library);
  if (resolved is! ResolvedLibraryResult) {
    throw InvalidGenerationSourceError(
      'Resolving ${library.uri} failed; intent types could not be read.',
      element: onRegister,
    );
  }
  final collector = _IntentCollector();
  for (final unit in resolved.units) {
    for (final declaration in unit.unit.declarations) {
      if (declaration is! ClassDeclaration) continue;
      if (declaration.namePart.typeName.lexeme != (owner.name ?? '')) continue;
      for (final member in declaration.body.members) {
        if (member is MethodDeclaration &&
            member.name.lexeme == MfeFederationEmitter.onRegisterHook) {
          member.body.accept(collector);
        }
      }
    }
  }
  final specs = <MfeIntentSpec>[];
  final seen = <String>{};
  for (final type in collector.types) {
    final name = type.element.name;
    if (name == null || !seen.add(name)) continue;
    final uri = type.element.library.uri;
    final package = uri.scheme == 'package' && uri.pathSegments.isNotEmpty
        ? uri.pathSegments.first
        : '';
    if (!package.endsWith('_contract')) {
      throw InvalidGenerationSourceError(
        'Intent $name is declared in $uri. A generated descriptor may only '
        'import mfe_annotations and contracts/*.',
        element: onRegister,
      );
    }
    specs.add(MfeIntentSpec(name: name, importUri: uri.toString()));
  }
  return specs;
}

class _IntentCollector extends RecursiveAstVisitor<void> {
  final List<InterfaceType> types = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'registerIntentHandler') {
      final args = node.typeArgumentTypes;
      if (args != null && args.isNotEmpty) {
        final first = args.first;
        if (first is InterfaceType) types.add(first);
      }
    }
    super.visitMethodInvocation(node);
  }
}
