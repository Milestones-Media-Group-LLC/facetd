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

    for (final method in element.methods) {
      if (routeChecker.hasAnnotationOf(method)) {
        final routeAnnotation = routeChecker.firstAnnotationOf(method)!;
        final reader = ConstantReader(routeAnnotation);
        final path = reader.read('path').stringValue;
        final transitionIndex = reader.peek('transition')?.peek('index')?.intValue ?? 0;

        final params = <_ParamInfo>[];
        final methodParams = method.formalParameters;
        for (final param in methodParams) {
          final isPathParam = pathParamChecker.hasAnnotationOf(param);
          final isQueryParam = queryParamChecker.hasAnnotationOf(param);
          final paramName = param.name ?? '';
          String name = paramName;

          if (isPathParam) {
            final paramAnnotation = pathParamChecker.firstAnnotationOf(param)!;
            name = ConstantReader(paramAnnotation).peek('name')?.stringValue ?? paramName;
          } else if (isQueryParam) {
            final paramAnnotation = queryParamChecker.firstAnnotationOf(param)!;
            name = ConstantReader(paramAnnotation).peek('name')?.stringValue ?? paramName;
          }

          final typeName = param.type.getDisplayString();
          final isContext = typeName.startsWith('BuildContext') || paramName == 'context';

          params.add(_ParamInfo(
            name: paramName,
            extractedName: name,
            typeName: typeName,
            isContext: isContext,
            isPathParam: isPathParam || (!isContext && !isQueryParam && path.contains(':$name')),
            isQueryParam: isQueryParam,
            isNamed: param.isNamed,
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
    buffer.writeln('    // Module registration hooks');
    buffer.writeln('  }');
    buffer.writeln();

    // handleRoute method
    buffer.writeln('  Widget? handleRoute(String path, BuildContext context) {');
    buffer.writeln('    final uri = Uri.parse(path);');
    buffer.writeln('    final normalizedPath = uri.path;');
    buffer.writeln();

    for (var i = 0; i < routeMethods.length; i++) {
      final route = routeMethods[i];
      final regexStr = _pathToRegex(route.path);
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
      final regexStr = _pathToRegex(route.path);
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

  String _pathToRegex(String path) {
    // Replace :param with (?<param>[^/?#]+)
    final replaced = path.replaceAllMapped(
      RegExp(r':([a-zA-Z0-9_]+)'),
      (match) => '(?<${match.group(1)}>[^/?#]+)',
    );
    return '^$replaced\$';
  }

  void _generateParamExtraction(StringBuffer buffer, _RouteInfo route, int matchIndex) {
    for (final param in route.parameters) {
      if (param.isContext) continue;

      if (param.isPathParam) {
        final groupName = param.extractedName;
        if (param.typeName.startsWith('int')) {
          buffer.writeln("      final ${param.name} = int.tryParse(match$matchIndex.namedGroup('$groupName') ?? '') ?? 0;");
        } else if (param.typeName.startsWith('double')) {
          buffer.writeln("      final ${param.name} = double.tryParse(match$matchIndex.namedGroup('$groupName') ?? '') ?? 0.0;");
        } else if (param.typeName.startsWith('bool')) {
          buffer.writeln("      final ${param.name} = (match$matchIndex.namedGroup('$groupName') ?? '').toLowerCase() == 'true';");
        } else {
          buffer.writeln("      final ${param.name} = match$matchIndex.namedGroup('$groupName') ?? '';");
        }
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

  _ParamInfo({
    required this.name,
    required this.extractedName,
    required this.typeName,
    required this.isContext,
    required this.isPathParam,
    required this.isQueryParam,
    required this.isNamed,
  });
}
