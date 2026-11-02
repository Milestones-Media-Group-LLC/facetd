import 'dart:async';
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:source_gen/source_gen.dart';

class MicroSandboxGenerator extends GeneratorForAnnotation<MicroFrontend> {
  const MicroSandboxGenerator();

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
    final tokensImport = annotation.peek('tokensImport')?.stringValue ?? _defaultTokensImport;
    if (tokensImport.isEmpty || tokensImport.contains("'")) {
      throw InvalidGenerationSourceError(
        '@MicroFrontend.tokensImport must be a non-empty import URI without quotes.',
        element: element,
      );
    }
    final sourceFileName = buildStep.inputId.pathSegments.last;

    final routeChecker = const TypeChecker.any([
      TypeChecker.fromUrl('package:mfe_annotations/src/annotations.dart#MicroRoute'),
      TypeChecker.fromUrl('package:mfe_annotations/mfe_annotations.dart#MicroRoute'),
    ]);

    String defaultRoute = '/';
    for (final method in element.methods) {
      if (routeChecker.hasAnnotationOf(method)) {
        final routeAnnotation = routeChecker.firstAnnotationOf(method)!;
        final path = ConstantReader(routeAnnotation).read('path').stringValue;
        // Turn /checkout/:cartId into /checkout/demo-cart-123 for default sandbox route text
        defaultRoute = path.replaceAllMapped(
          RegExp(r':([a-zA-Z0-9_]+)'),
          (match) => 'demo-${match.group(1)}',
        );
        break;
      }
    }

    final buffer = StringBuffer();
    buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
    buffer.writeln();
    buffer.writeln("import 'package:flutter/material.dart';");
    buffer.writeln("import 'package:mfe_core/mfe_core.dart';");
    buffer.writeln("import 'package:mfe_annotations/mfe_annotations.dart';");
    buffer.writeln("import '$tokensImport';");
    buffer.writeln("import '$sourceFileName';");
    buffer.writeln();
    buffer.writeln('void main() {');
    buffer.writeln('  runApp(const _MicroSandboxApp());');
    buffer.writeln('}');
    buffer.writeln();
    buffer.writeln('class _MicroSandboxApp extends StatefulWidget {');
    buffer.writeln('  const _MicroSandboxApp();');
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  State<_MicroSandboxApp> createState() => _MicroSandboxAppState();');
    buffer.writeln('}');
    buffer.writeln();
    buffer.writeln('class _MicroSandboxAppState extends State<_MicroSandboxApp> {');
    buffer.writeln('  late final MicroContractBus _bus;');
    buffer.writeln('  late final MicroScope _scope;');
    buffer.writeln('  late final \$${className}Federation _federation;');
    buffer.writeln('  final List<MicroEvent> _eventsLog = [];');
    buffer.writeln('  bool _isDarkMode = false;');
    buffer.writeln("  late final TextEditingController _routeController;");
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  void initState() {');
    buffer.writeln('    super.initState();');
    buffer.writeln("    _routeController = TextEditingController(text: '$defaultRoute');");
    buffer.writeln('    _bus = MicroContractBus();');
    buffer.writeln('    _scope = DefaultMicroScope(bus: _bus);');
    buffer.writeln('    _federation = \$${className}Federation(_scope);');
    buffer.writeln('    _federation.registerOnBus(_bus);');
    buffer.writeln();
    buffer.writeln('    _bus.on<MicroEvent>().listen((event) {');
    buffer.writeln('      if (mounted) {');
    buffer.writeln('        setState(() {');
    buffer.writeln('          _eventsLog.add(event);');
    buffer.writeln('        });');
    buffer.writeln('      }');
    buffer.writeln('    });');
    buffer.writeln('  }');
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  void dispose() {');
    buffer.writeln('    _routeController.dispose();');
    buffer.writeln('    _scope.dispose();');
    buffer.writeln('    _bus.dispose();');
    buffer.writeln('    super.dispose();');
    buffer.writeln('  }');
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  Widget build(BuildContext context) {');
    buffer.writeln('    final tokens = _isDarkMode');
    buffer.writeln('        ? MfeDesignTokens.baseline().copyWith(');
    buffer.writeln('            surfaceBackground: const SurfaceBackground(Color(0xFF121212)),');
    buffer.writeln('            surfaceSurface: const SurfaceSurface(Color(0xFF1E1E1E)),');
    buffer.writeln('            surfaceTextPrimary: const SurfaceTextPrimary(Color(0xFFFFFFFF)),');
    buffer.writeln('            surfaceTextSecondary: const SurfaceTextSecondary(Color(0xFFB0B0B0)),');
    buffer.writeln('          )');
    buffer.writeln('        : MfeDesignTokens.baseline();');
    buffer.writeln();
    buffer.writeln('    return MaterialApp(');
    buffer.writeln("      title: '$className Sandbox',");
    buffer.writeln('      theme: ThemeData(');
    buffer.writeln('        brightness: _isDarkMode ? Brightness.dark : Brightness.light,');
    buffer.writeln('        extensions: [tokens],');
    buffer.writeln('      ),');
    buffer.writeln('      home: Scaffold(');
    buffer.writeln('        appBar: AppBar(');
    buffer.writeln("          title: const Text('$className ($mfeId) Sandbox Harness'),");
    buffer.writeln('          actions: [');
    buffer.writeln('            IconButton(');
    buffer.writeln('              icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),');
    buffer.writeln("              tooltip: 'Toggle Theme',");
    buffer.writeln('              onPressed: () => setState(() => _isDarkMode = !_isDarkMode),');
    buffer.writeln('            ),');
    buffer.writeln('          ],');
    buffer.writeln('        ),');
    buffer.writeln('        body: Column(');
    buffer.writeln('          children: [');
    buffer.writeln('            Container(');
    buffer.writeln('              padding: const EdgeInsets.all(12),');
    buffer.writeln('              color: tokens.surfaceSurface.color,');
    buffer.writeln('              child: Row(');
    buffer.writeln('                children: [');
    buffer.writeln('                  Expanded(');
    buffer.writeln('                    child: TextField(');
    buffer.writeln('                      controller: _routeController,');
    buffer.writeln('                      decoration: const InputDecoration(');
    buffer.writeln("                        labelText: 'Route URI',");
    buffer.writeln('                        border: OutlineInputBorder(),');
    buffer.writeln('                        isDense: true,');
    buffer.writeln('                      ),');
    buffer.writeln('                    ),');
    buffer.writeln('                  ),');
    buffer.writeln('                  const SizedBox(width: 8),');
    buffer.writeln('                  ElevatedButton.icon(');
    buffer.writeln('                    icon: const Icon(Icons.refresh),');
    buffer.writeln("                    label: const Text('Mount Route'),");
    buffer.writeln('                    onPressed: () => setState(() {}),');
    buffer.writeln('                  ),');
    buffer.writeln('                ],');
    buffer.writeln('              ),');
    buffer.writeln('            ),');
    buffer.writeln('            Expanded(');
    buffer.writeln('              child: Builder(');
    buffer.writeln('                builder: (routeContext) {');
    buffer.writeln('                  final path = _routeController.text.trim();');
    buffer.writeln('                  final widget = _federation.handleRoute(path, routeContext);');
    buffer.writeln('                  if (widget == null) {');
    buffer.writeln('                    return Center(');
    buffer.writeln("                      child: Text('No route matches: \$path', style: TextStyle(color: tokens.surfaceTextSecondary.color)),");
    buffer.writeln('                    );');
    buffer.writeln('                  }');
    buffer.writeln('                  return widget;');
    buffer.writeln('                },');
    buffer.writeln('              ),');
    buffer.writeln('            ),');
    buffer.writeln('            const Divider(height: 1),');
    buffer.writeln('            Container(');
    buffer.writeln('              height: 160,');
    buffer.writeln('              color: tokens.surfaceSurface.color,');
    buffer.writeln('              child: Column(');
    buffer.writeln('                crossAxisAlignment: CrossAxisAlignment.stretch,');
    buffer.writeln('                children: [');
    buffer.writeln('                  Container(');
    buffer.writeln('                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),');
    buffer.writeln('                    color: tokens.surfacePrimary.color.withValues(alpha: 0.12),');
    buffer.writeln('                    child: Row(');
    buffer.writeln('                      mainAxisAlignment: MainAxisAlignment.spaceBetween,');
    buffer.writeln('                      children: [');
    buffer.writeln('                        Text(');
    buffer.writeln("                          'MicroContractBus Telemetry',");
    buffer.writeln('                          style: TextStyle(fontWeight: FontWeight.bold, color: tokens.surfaceTextPrimary.color),');
    buffer.writeln('                        ),');
    buffer.writeln('                        Text(');
    buffer.writeln("                          '\${_eventsLog.length} events',");
    buffer.writeln('                          style: TextStyle(color: tokens.surfaceTextSecondary.color),');
    buffer.writeln('                        ),');
    buffer.writeln('                      ],');
    buffer.writeln('                    ),');
    buffer.writeln('                  ),');
    buffer.writeln('                  Expanded(');
    buffer.writeln('                    child: _eventsLog.isEmpty');
    buffer.writeln('                        ? Center(');
    buffer.writeln('                            child: Text(');
    buffer.writeln("                              'No contract events captured yet.',");
    buffer.writeln('                              style: TextStyle(color: tokens.surfaceTextSecondary.color),');
    buffer.writeln('                            ),');
    buffer.writeln('                          )');
    buffer.writeln('                        : ListView.builder(');
    buffer.writeln('                            itemCount: _eventsLog.length,');
    buffer.writeln('                            itemBuilder: (context, index) {');
    buffer.writeln('                              final ev = _eventsLog[index];');
    buffer.writeln('                              return ListTile(');
    buffer.writeln('                                dense: true,');
    buffer.writeln('                                title: Text(ev.runtimeType.toString()),');
    buffer.writeln('                              );');
    buffer.writeln('                            },');
    buffer.writeln('                          ),');
    buffer.writeln('                  ),');
    buffer.writeln('                ],');
    buffer.writeln('              ),');
    buffer.writeln('            ),');
    buffer.writeln('          ],');
    buffer.writeln('        ),');
    buffer.writeln('      ),');
    buffer.writeln('      onGenerateRoute: _federation.onGenerateRoute,');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('}');

    return buffer.toString();
  }

  static const _defaultTokensImport = 'package:design_tokens/tokens/default.tokens.g.dart';
}
