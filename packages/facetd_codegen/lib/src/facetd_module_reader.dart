import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:build/build.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:source_gen/source_gen.dart';

import 'facetd_federation_emitter.dart';

/// One intent type owned by an MFE, as a const type literal the descriptor
/// can name. [importUri] is the contract library that defines it.
class FacetdIntentSpec {
  final String name;
  final String importUri;

  const FacetdIntentSpec({required this.name, required this.importUri});
}

/// Everything generators need from one `@MicroFrontend` or
/// `@MicroFrontendTarget` class.
class FacetdModuleModel {
  final String className;
  final String? sourceClassName;
  final String mfeId;
  final String moduleUri;
  final String? tokensImport;
  final Map<String, String> requires;
  final List<FacetdIntentSpec> intents;
  final List<FacetdRouteSpec> routes;
  final bool hasOnRegisterHook;
  final bool onRegisterTakesScope;
  final Element? element;
  final Map<String, Element> routeElements;

  const FacetdModuleModel({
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
    this.element,
    this.routeElements = const {},
  });

  String get implementationClassName => sourceClassName ?? className;
}

const _frontendAnnotationChecker = TypeChecker.any([
  TypeChecker.fromUrl('package:facetd_core/src/annotations.dart#MicroFrontend'),
  TypeChecker.fromUrl('package:facetd_core/facetd_core.dart#MicroFrontend'),
]);

/// Reads [element] annotated with `@MicroFrontend` into a [FacetdModuleModel].
///
/// `foo.descriptor.g.dart` is only emitted for the library file `foo.dart`.
/// A `@MicroFrontend` in a part fails that convention. Intent types are taken
/// from `registerIntentHandler<I, ...>` calls in `onRegister`, and each one
/// must be declared in a `*_contract` package so the descriptor's import
/// closure never reaches the module.
Future<FacetdModuleModel> readFacetdModule(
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
  return FacetdModuleModel(
    className: element.name ?? '',
    mfeId: extracted.mfeId,
    moduleUri: libraryUri.toString(),
    tokensImport: _optionalString(annotation, 'tokensImport'),
    requires: extracted.requires,
    intents: extracted.intents,
    routes: extracted.routes,
    hasOnRegisterHook: extracted.hasOnRegisterHook,
    onRegisterTakesScope: extracted.onRegisterTakesScope,
    element: element,
    routeElements: extracted.routeElements,
  );
}

/// Reads [element] annotated with `@MicroFrontendTarget(SourceFeature)` into a
/// [FacetdModuleModel] whose generated federation/descriptor target
/// [element]'s library while delegating routes, contracts, and bus
/// registration to `SourceFeature`.
Future<FacetdModuleModel> readFacetdTargetModule(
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
  return FacetdModuleModel(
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
    element: element,
    routeElements: extracted.routeElements,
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
  final List<FacetdIntentSpec> intents;
  final List<FacetdRouteSpec> routes;
  final Map<String, Element> routeElements;
  final bool hasOnRegisterHook;
  final bool onRegisterTakesScope;

  const _ExtractedModuleData({
    required this.mfeId,
    required this.requires,
    required this.intents,
    required this.routes,
    required this.routeElements,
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

  const routeChecker = TypeChecker.any([
    TypeChecker.fromUrl('package:facetd_core/src/annotations.dart#MicroRoute'),
    TypeChecker.fromUrl('package:facetd_core/facetd_core.dart#MicroRoute'),
  ]);
  const pathParamChecker = TypeChecker.any([
    TypeChecker.fromUrl('package:facetd_core/src/annotations.dart#PathParam'),
    TypeChecker.fromUrl('package:facetd_core/facetd_core.dart#PathParam'),
  ]);
  const queryParamChecker = TypeChecker.any([
    TypeChecker.fromUrl('package:facetd_core/src/annotations.dart#QueryParam'),
    TypeChecker.fromUrl('package:facetd_core/facetd_core.dart#QueryParam'),
  ]);

  final routes = <FacetdRouteSpec>[];
  final routeElements = <String, Element>{};
  var hasOnRegisterHook = false;
  var onRegisterTakesScope = false;
  MethodElement? onRegister;

  for (final method in element.methods) {
    if (method.name == FacetdFederationEmitter.onRegisterHook) {
      if (!method.isStatic) {
        throw InvalidGenerationSourceError(
          '`${FacetdFederationEmitter.onRegisterHook}` must be declared `static` so the generated '
          'federation can invoke it without constructing the module.',
          element: method,
        );
      }
      final params = method.formalParameters;
      if (params.isEmpty ||
          params.length > 2 ||
          params.any((p) => !p.isPositional)) {
        throw InvalidGenerationSourceError(
          '`${FacetdFederationEmitter.onRegisterHook}` must accept '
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
            '`${FacetdFederationEmitter.onRegisterHook}` must have type '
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

    final params = <FacetdParamSpec>[];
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
          typeName.startsWith('FacetdViewContext') ||
          paramElementName == 'BuildContext' ||
          paramElementName == 'FacetdViewContext' ||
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
        FacetdParamSpec(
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
                    FacetdFederationEmitter.inferSegmentPattern(
                      typeName,
                      segment!.isCatchAll,
                    ))
              : null,
        ),
      );
    }

    final spec = FacetdRouteSpec(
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
    );
    routes.add(spec);
    routeElements[spec.resolvedId] = method;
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
    routeElements: routeElements,
    hasOnRegisterHook: hasOnRegisterHook,
    onRegisterTakesScope: onRegisterTakesScope,
  );
}

bool _isViewControllerType(DartType type) {
  if (type is! InterfaceType) return false;
  if (type.element.name == 'FacetdViewController') return true;
  return type.allSupertypes.any(
    (supertype) => supertype.element.name == 'FacetdViewController',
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
  final matches = FacetdFederationEmitter.segmentToken
      .allMatches(path)
      .toList();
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

Future<List<FacetdIntentSpec>> _ownedIntents(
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
  final types = collectOwnedIntentTypes(resolved, owner.name ?? '');
  final specs = <FacetdIntentSpec>[];
  final seen = <String>{};
  for (final type in types) {
    final name = type.element.name;
    if (name == null || !seen.add(name)) continue;
    final uri = type.element.library.uri;
    final package = uri.scheme == 'package' && uri.pathSegments.isNotEmpty
        ? uri.pathSegments.first
        : '';
    if (!package.endsWith('_contract')) {
      throw InvalidGenerationSourceError(
        'Intent $name is declared in $uri. A generated descriptor may only '
        'import facetd_core and contracts/*.',
        element: onRegister,
      );
    }
    specs.add(FacetdIntentSpec(name: name, importUri: uri.toString()));
  }
  return specs;
}

/// Collects intent types passed to `registerIntentHandler<I, R>(...)` from
/// [ownerClassName]'s `onRegister` method, following same-library helper calls
/// with cycle protection.
List<InterfaceType> collectOwnedIntentTypes(
  ResolvedLibraryResult resolved,
  String ownerClassName,
) {
  final localBodies = <Element, FunctionBody>{};
  final entryBodies = <FunctionBody>[];
  for (final unit in resolved.units) {
    for (final declaration in unit.unit.declarations) {
      if (declaration is FunctionDeclaration) {
        final el = declaration.declaredFragment?.element;
        if (el != null) {
          localBodies[el] = declaration.functionExpression.body;
        }
        continue;
      }
      if (declaration is ClassDeclaration) {
        final isOwner = declaration.namePart.typeName.lexeme == ownerClassName;
        for (final member in declaration.body.members) {
          if (member is! MethodDeclaration) continue;
          final el = member.declaredFragment?.element;
          if (el != null) localBodies[el] = member.body;
          if (isOwner &&
              member.name.lexeme == FacetdFederationEmitter.onRegisterHook) {
            entryBodies.add(member.body);
          }
        }
      }
    }
  }
  final collector = _IntentCollector(localBodies);
  for (final body in entryBodies) {
    body.accept(collector);
  }
  return collector.types;
}

class _IntentCollector extends RecursiveAstVisitor<void> {
  final Map<Element, FunctionBody> _localBodies;
  final Set<Element> _visited = <Element>{};
  final List<InterfaceType> types = [];

  _IntentCollector(this._localBodies);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'registerIntentHandler') {
      final args = node.typeArgumentTypes;
      if (args != null && args.isNotEmpty) {
        final first = args.first;
        if (first is InterfaceType) types.add(first);
      }
    } else {
      final target = node.methodName.element;
      if (target != null && _visited.add(target)) {
        _localBodies[target]?.accept(this);
      }
    }
    super.visitMethodInvocation(node);
  }
}
