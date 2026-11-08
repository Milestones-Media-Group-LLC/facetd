import 'dart:async';
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:source_gen/source_gen.dart';

import 'mfe_federation_emitter.dart';

/// Generates `$<Class>Federation` (a [MicroAppModule]) for every
/// `@MicroFrontend` class: regex route matching for `@MicroRoute` methods,
/// path/query parameter extraction, transition-aware `Route`s and a
/// `MicroBoundary` (with a per-route child scope) around every mounted route.
class MicroModuleGenerator extends GeneratorForAnnotation<MicroFrontend> {
  const MicroModuleGenerator();

  static const _emitter = MfeFederationEmitter();

  @override
  FutureOr<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) {
    if (element is! ClassElement) {
      throw InvalidGenerationSourceError(
        '@MicroFrontend can only be applied to classes.',
        element: element,
      );
    }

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
      TypeChecker.fromUrl('package:mfe_annotations/src/annotations.dart#MicroRoute'),
      TypeChecker.fromUrl('package:mfe_annotations/mfe_annotations.dart#MicroRoute'),
    ]);
    final pathParamChecker = const TypeChecker.any([
      TypeChecker.fromUrl('package:mfe_annotations/src/annotations.dart#PathParam'),
      TypeChecker.fromUrl('package:mfe_annotations/mfe_annotations.dart#PathParam'),
    ]);
    final queryParamChecker = const TypeChecker.any([
      TypeChecker.fromUrl('package:mfe_annotations/src/annotations.dart#QueryParam'),
      TypeChecker.fromUrl('package:mfe_annotations/mfe_annotations.dart#QueryParam'),
    ]);

    final routes = <MfeRouteSpec>[];
    var hasOnRegisterHook = false;

    for (final method in element.methods) {
      if (method.name == MfeFederationEmitter.onRegisterHook) {
        if (!method.isStatic) {
          throw InvalidGenerationSourceError(
            '`${MfeFederationEmitter.onRegisterHook}` must be declared `static` so the generated '
            'federation can invoke it without constructing the module.',
            element: method,
          );
        }
        if (method.formalParameters.length != 1) {
          throw InvalidGenerationSourceError(
            '`${MfeFederationEmitter.onRegisterHook}` must accept exactly one parameter: '
            'the MicroContractBus to register handlers on.',
            element: method,
          );
        }
        hasOnRegisterHook = true;
        continue;
      }

      if (!routeChecker.hasAnnotationOf(method)) continue;

      final routeAnnotation = routeChecker.firstAnnotationOf(method)!;
      final reader = ConstantReader(routeAnnotation);
      final path = reader.read('path').stringValue;
      final transitionIndex = reader.peek('transition')?.peek('index')?.intValue ?? 0;
      final transition = MicroTransition.values[transitionIndex];
      final segments = _parsePathSegments(path, method);

      final params = <MfeParamSpec>[];
      for (final param in method.formalParameters) {
        final isPathParam = pathParamChecker.hasAnnotationOf(param);
        final isQueryParam = queryParamChecker.hasAnnotationOf(param);
        final paramName = param.name ?? '';
        String name = paramName;
        String? customPattern;

        if (isPathParam) {
          final paramReader = ConstantReader(pathParamChecker.firstAnnotationOf(param)!);
          name = paramReader.peek('name')?.stringValue ?? paramName;
          customPattern = paramReader.peek('pattern')?.stringValue;
        } else if (isQueryParam) {
          final paramReader = ConstantReader(queryParamChecker.firstAnnotationOf(param)!);
          name = paramReader.peek('name')?.stringValue ?? paramName;
        }

        final typeName = param.type.getDisplayString();
        final isContext = typeName.startsWith('BuildContext') || paramName == 'context';
        final segment = segments[name];
        final resolvedPathParam = isPathParam || (!isContext && !isQueryParam && segment != null);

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
        if (resolvedPathParam && segment!.isOptional && !isNullable && defaultValueCode == null) {
          throw InvalidGenerationSourceError(
            "Optional path segment ':$name?' requires parameter '$paramName' "
            'to be nullable or have a default value.',
            element: param,
          );
        }

        params.add(MfeParamSpec(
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
                  MfeFederationEmitter.inferSegmentPattern(typeName, segment!.isCatchAll))
              : null,
        ));
      }

      routes.add(MfeRouteSpec(
        methodName: method.name ?? '',
        isStatic: method.isStatic,
        path: path,
        transition: transition,
        parameters: params,
      ));
    }

    return _emitter.emit(
      className: className,
      mfeId: mfeId,
      routes: routes,
      hasOnRegisterHook: hasOnRegisterHook,
      requires: requiresMap,
    );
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
      segments[name] = _SegmentInfo(isOptional: isOptional, isCatchAll: isCatchAll);
    }
    return segments;
  }
}

class _SegmentInfo {
  final bool isOptional;
  final bool isCatchAll;

  const _SegmentInfo({required this.isOptional, required this.isCatchAll});
}
