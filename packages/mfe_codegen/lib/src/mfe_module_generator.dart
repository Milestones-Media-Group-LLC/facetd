import 'dart:async';
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:source_gen/source_gen.dart';

class MicroModuleGenerator extends GeneratorForAnnotation<MicroFrontend> {
  const MicroModuleGenerator();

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
    final buffer = StringBuffer();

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

    final routeMethods = <_RouteInfo>[];
    MethodElement? onRegisterMethod;

    for (final method in element.methods) {
      if (method.name == _onRegisterHook) {
        if (!method.isStatic) {
          throw InvalidGenerationSourceError(
            '`$_onRegisterHook` must be declared `static` so the generated '
            'federation can invoke it without constructing the module.',
            element: method,
          );
        }
        if (method.formalParameters.length != 1) {
          throw InvalidGenerationSourceError(
            '`$_onRegisterHook` must accept exactly one parameter: '
            'the MicroContractBus to register handlers on.',
            element: method,
          );
        }
        onRegisterMethod = method;
        continue;
      }

      if (routeChecker.hasAnnotationOf(method)) {
        final routeAnnotation = routeChecker.firstAnnotationOf(method)!;
        final reader = ConstantReader(routeAnnotation);
        final path = reader.read('path').stringValue;
        final transitionIndex = reader.peek('transition')?.peek('index')?.intValue ?? 0;
        final segments = _parsePathSegments(path, method);

        final params = <_ParamInfo>[];
        final methodParams = method.formalParameters;
        for (final param in methodParams) {
          final isPathParam = pathParamChecker.hasAnnotationOf(param);
          final isQueryParam = queryParamChecker.hasAnnotationOf(param);
          final paramName = param.name ?? '';
          String name = paramName;
          String? customPattern;

          if (isPathParam) {
            final paramAnnotation = pathParamChecker.firstAnnotationOf(param)!;
            final paramReader = ConstantReader(paramAnnotation);
            name = paramReader.peek('name')?.stringValue ?? paramName;
            customPattern = paramReader.peek('pattern')?.stringValue;
          } else if (isQueryParam) {
            final paramAnnotation = queryParamChecker.firstAnnotationOf(param)!;
            name = ConstantReader(paramAnnotation).peek('name')?.stringValue ?? paramName;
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

          params.add(_ParamInfo(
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
                ? (customPattern ?? _inferSegmentPattern(typeName, segment!.isCatchAll))
                : null,
          ));
        }

        routeMethods.add(_RouteInfo(
          methodName: method.name ?? '',
          isStatic: method.isStatic,
          path: path,
          transitionIndex: transitionIndex,
          parameters: params,
        ));
      }
    }

    final federationClassName = '\$${className}Federation';

    buffer.writeln('class $federationClassName implements MicroAppModule {');
    buffer.writeln('  final MicroScope scope;');
    buffer.writeln('  $federationClassName(this.scope);');
    buffer.writeln();
    buffer.writeln("  static const String mfeId = '$mfeId';");
    final routeList = routeMethods.map((r) => "'${r.path}'").join(', ');
    buffer.writeln('  static const List<String> routePatterns = [$routeList];');
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  void registerOnBus(MicroContractBus bus) {');
    if (onRegisterMethod != null) {
      buffer.writeln('    $className.$_onRegisterHook(bus);');
    } else {
      buffer.writeln('    // No `static void $_onRegisterHook(MicroContractBus bus)` hook declared on $className.');
    }
    buffer.writeln('  }');
    buffer.writeln();

    // handleRoute method
    buffer.writeln('  Widget? handleRoute(String path, BuildContext context) {');
    buffer.writeln('    final uri = Uri.parse(path);');
    buffer.writeln('    final normalizedPath = uri.path;');
    buffer.writeln();

    for (var i = 0; i < routeMethods.length; i++) {
      final route = routeMethods[i];
      final regexStr = _pathToRegex(route);
      buffer.writeln("    final match$i = RegExp(r'$regexStr').firstMatch(normalizedPath);");
      buffer.writeln('    if (match$i != null) {');
      _generateParamExtraction(buffer, route, i);
      final callTarget = route.isStatic ? '$className.${route.methodName}' : '$className().${route.methodName}';
      final callArgs = route.parameters.map((p) {
        if (p.isContext) return 'context';
        if (p.isNamed) return '${p.name}: ${p.name}';
        return p.name;
      }).join(', ');
      buffer.writeln('      return MicroBoundary(');
      buffer.writeln('        scope: scope,');
      buffer.writeln('        child: Builder(builder: (context) => $callTarget($callArgs)),');
      buffer.writeln('      );');
      buffer.writeln('    }');
    }
    buffer.writeln('    return null;');
    buffer.writeln('  }');
    buffer.writeln();

    // onGenerateRoute method
    buffer.writeln('  Route<dynamic>? onGenerateRoute(RouteSettings settings) {');
    buffer.writeln('    final name = settings.name;');
    buffer.writeln('    if (name == null) return null;');
    buffer.writeln('    final uri = Uri.parse(name);');
    buffer.writeln('    final normalizedPath = uri.path;');
    buffer.writeln();

    for (var i = 0; i < routeMethods.length; i++) {
      final route = routeMethods[i];
      final regexStr = _pathToRegex(route);
      buffer.writeln("    final match$i = RegExp(r'$regexStr').firstMatch(normalizedPath);");
      buffer.writeln('    if (match$i != null) {');
      _generateParamExtraction(buffer, route, i);
      final callTarget = route.isStatic ? '$className.${route.methodName}' : '$className().${route.methodName}';
      final callArgs = route.parameters.map((p) {
        if (p.isContext) return 'context';
        if (p.isNamed) return '${p.name}: ${p.name}';
        return p.name;
      }).join(', ');
      buffer.writeln('      return MaterialPageRoute<dynamic>(');
      buffer.writeln('        settings: settings,');
      buffer.writeln('        builder: (context) => MicroBoundary(');
      buffer.writeln('          scope: scope,');
      buffer.writeln('          child: Builder(builder: (context) => $callTarget($callArgs)),');
      buffer.writeln('        ),');
      buffer.writeln('      );');
      buffer.writeln('    }');
    }
    buffer.writeln('    return null;');
    buffer.writeln('  }');
    buffer.writeln('}');

    return buffer.toString();
  }

  static const _onRegisterHook = 'onRegister';

  /// Matches `:name`, `:name?` (optional) and `*name` (catch-all) tokens.
  static final _segmentToken = RegExp(r'([:*])([a-zA-Z_][a-zA-Z0-9_]*)(\?)?');

  Map<String, _SegmentInfo> _parsePathSegments(String path, Element element) {
    final segments = <String, _SegmentInfo>{};
    final matches = _segmentToken.allMatches(path).toList();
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

  String _inferSegmentPattern(String typeName, bool isCatchAll) {
    if (isCatchAll) return '.*';
    if (typeName.startsWith('int')) return r'-?\d+';
    if (typeName.startsWith('double')) return r'-?\d+(?:\.\d+)?';
    if (typeName.startsWith('bool')) return 'true|false';
    return '[^/?#]+';
  }

  String _pathToRegex(_RouteInfo route) {
    final patterns = {
      for (final p in route.parameters)
        if (p.isPathParam) p.extractedName: p.segmentPattern ?? '[^/?#]+',
    };

    final buffer = StringBuffer('^');
    var cursor = 0;
    for (final match in _segmentToken.allMatches(route.path)) {
      var literal = route.path.substring(cursor, match.start);
      final name = match.group(2)!;
      final isOptional = match.group(3) != null;
      final pattern = patterns[name] ?? _inferSegmentPattern('', match.group(1) == '*');

      if (isOptional && literal.endsWith('/')) {
        literal = literal.substring(0, literal.length - 1);
        buffer.write(RegExp.escape(literal));
        buffer.write('(?:/(?<$name>$pattern))?');
      } else if (isOptional) {
        buffer.write(RegExp.escape(literal));
        buffer.write('(?<$name>$pattern)?');
      } else {
        buffer.write(RegExp.escape(literal));
        buffer.write('(?<$name>$pattern)');
      }
      cursor = match.end;
    }
    buffer.write(RegExp.escape(route.path.substring(cursor)));
    buffer.write('/?\$');
    return buffer.toString();
  }

  void _generateParamExtraction(StringBuffer buffer, _RouteInfo route, int matchIndex) {
    for (final param in route.parameters) {
      if (param.isContext) continue;

      if (param.isPathParam) {
        final groupName = param.extractedName;
        final raw = "match$matchIndex.namedGroup('$groupName')";
        final fallback = param.defaultValueCode;
        String expr;
        if (param.typeName.startsWith('int')) {
          expr = "int.tryParse($raw ?? '')";
          if (!param.isNullable) expr = '$expr ?? ${fallback ?? '0'}';
        } else if (param.typeName.startsWith('double')) {
          expr = "double.tryParse($raw ?? '')";
          if (!param.isNullable) expr = '$expr ?? ${fallback ?? '0.0'}';
        } else if (param.typeName.startsWith('bool')) {
          expr = param.isNullable
              ? "($raw == null ? null : $raw!.toLowerCase() == 'true')"
              : (fallback != null
                  ? "($raw == null ? $fallback : $raw!.toLowerCase() == 'true')"
                  : "($raw ?? '').toLowerCase() == 'true'");
        } else {
          expr = param.isNullable ? raw : "$raw ?? ${fallback ?? "''"}";
        }
        buffer.writeln('      final ${param.name} = $expr;');
      } else if (param.isQueryParam) {
        final queryKey = param.extractedName;
        if (param.typeName.startsWith('int')) {
          buffer.writeln("      final ${param.name} = int.tryParse(uri.queryParameters['$queryKey'] ?? '') ?? 0;");
        } else if (param.typeName.startsWith('double')) {
          buffer.writeln("      final ${param.name} = double.tryParse(uri.queryParameters['$queryKey'] ?? '') ?? 0.0;");
        } else if (param.typeName.startsWith('bool')) {
          buffer.writeln("      final ${param.name} = (uri.queryParameters['$queryKey'] ?? '').toLowerCase() == 'true';");
        } else {
          buffer.writeln("      final ${param.name} = uri.queryParameters['$queryKey'] ?? '';");
        }
      }
    }
  }
}

class _RouteInfo {
  final String methodName;
  final bool isStatic;
  final String path;
  final int transitionIndex;
  final List<_ParamInfo> parameters;

  _RouteInfo({
    required this.methodName,
    required this.isStatic,
    required this.path,
    required this.transitionIndex,
    required this.parameters,
  });
}

class _ParamInfo {
  final String name;
  final String extractedName;
  final String typeName;
  final bool isContext;
  final bool isPathParam;
  final bool isQueryParam;
  final bool isNamed;
  final bool isNullable;
  final String? defaultValueCode;
  final String? segmentPattern;

  _ParamInfo({
    required this.name,
    required this.extractedName,
    required this.typeName,
    required this.isContext,
    required this.isPathParam,
    required this.isQueryParam,
    required this.isNamed,
    this.isNullable = false,
    this.defaultValueCode,
    this.segmentPattern,
  });
}

class _SegmentInfo {
  final bool isOptional;
  final bool isCatchAll;

  const _SegmentInfo({required this.isOptional, required this.isCatchAll});
}
