import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'facetd_federation_emitter.dart';
import 'facetd_module_reader.dart';

const _sandboxFrontendChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:facetd_annotations/src/annotations.dart#MicroFrontend',
  ),
  TypeChecker.fromUrl(
    'package:facetd_annotations/facetd_annotations.dart#MicroFrontend',
  ),
]);

const _sandboxTargetChecker = TypeChecker.any([
  TypeChecker.fromUrl(
    'package:facetd_annotations/src/annotations.dart#MicroFrontendTarget',
  ),
  TypeChecker.fromUrl(
    'package:facetd_annotations/facetd_annotations.dart#MicroFrontendTarget',
  ),
]);

/// Generates a standalone `main()` workbench (`.sandbox.g.dart`) for every
/// `@MicroFrontend` or `@MicroFrontendTarget` class: mounts routes through the
/// generated federation, toggles between `FacetdDesignTokens.baseline()` and
/// `FacetdDesignTokens.dark()`, offers quick-launch chips for every `@MicroRoute`,
/// and logs bus events.
class MicroSandboxGenerator extends Generator {
  const MicroSandboxGenerator();

  @override
  Future<String?> generate(LibraryReader library, BuildStep buildStep) async {
    final outputs = <String>[];
    final seen = <Element>{};

    for (final annotated in library.annotatedWith(_sandboxFrontendChecker)) {
      seen.add(annotated.element);
      final model = await readFacetdModule(
        annotated.element,
        annotated.annotation,
        buildStep,
      );
      outputs.add(await _emitSandbox(model, buildStep));
    }
    for (final annotated in library.annotatedWith(_sandboxTargetChecker)) {
      if (seen.contains(annotated.element)) {
        throw InvalidGenerationSourceError(
          'Class cannot be annotated with both @MicroFrontend and @MicroFrontendTarget.',
          element: annotated.element,
        );
      }
      final model = await readFacetdTargetModule(
        annotated.element,
        annotated.annotation,
        buildStep,
      );
      outputs.add(await _emitSandbox(model, buildStep));
    }

    if (outputs.isEmpty) return null;
    return outputs.join('\n\n');
  }

  FutureOr<String> generateForAnnotatedElement(
    Element element,
    ConstantReader annotation,
    BuildStep buildStep,
  ) async {
    final model = await readFacetdModule(element, annotation, buildStep);
    return await _emitSandbox(model, buildStep);
  }

  Future<String> _emitSandbox(
    FacetdModuleModel model,
    BuildStep buildStep,
  ) async {
    final className = model.className;
    final mfeId = model.mfeId;
    final tokensImport = model.tokensImport ?? _defaultTokensImport;
    if (tokensImport.isEmpty || tokensImport.contains("'")) {
      throw InvalidGenerationSourceError(
        'tokensImport must be a non-empty import URI without quotes.',
      );
    }
    // The token library is optional: a package without it gets a sandbox
    // themed by plain Material color schemes instead of failing to compile.
    final hasTokens = await _canRead(buildStep, tokensImport);
    final sourceFileName = buildStep.inputId.pathSegments.last;

    // Turn every @MicroRoute pattern (e.g. /checkout/:cartId) into a demo path
    // (/checkout/demo-cartId) for the quick-launch chips; the first one seeds
    // the route text field.
    final quickRoutes = <String>[];
    for (final route in model.routes) {
      final path = route.path;
      final demo = FacetdFederationEmitter.demoPath(path);
      if (demo.contains("'")) {
        throw InvalidGenerationSourceError(
          "@MicroRoute path '$path' must not contain single quotes.",
        );
      }
      quickRoutes.add(demo);
    }
    final defaultRoute = quickRoutes.isEmpty ? '/' : quickRoutes.first;
    final quickRouteList = quickRoutes.map((r) => "'$r'").join(', ');

    final buffer = StringBuffer();
    buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
    buffer.writeln('// ignore_for_file: deprecated_member_use');
    buffer.writeln();
    buffer.writeln("import 'package:material_ui/material_ui.dart';");
    buffer.writeln("import 'package:facetd_flutter/facetd_flutter.dart';");
    buffer.writeln(
      "import 'package:facetd_annotations/facetd_annotations.dart';",
    );
    if (hasTokens) buffer.writeln("import '$tokensImport';");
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
    buffer.writeln(
      '  State<_MicroSandboxApp> createState() => _MicroSandboxAppState();',
    );
    buffer.writeln('}');
    buffer.writeln();
    buffer.writeln(
      'class _MicroSandboxAppState extends State<_MicroSandboxApp> {',
    );
    buffer.writeln('  late final MicroContractBus _bus;');
    buffer.writeln('  late final MicroScope _scope;');
    buffer.writeln('  late final \$${className}Federation _federation;');
    buffer.writeln('  final List<MicroEvent> _eventsLog = [];');
    buffer.writeln('  bool _isDarkMode = false;');
    buffer.writeln("  late final TextEditingController _routeController;");
    buffer.writeln(
      '  static const List<String> _quickRoutes = [$quickRouteList];',
    );
    buffer.writeln();
    buffer.writeln('  @override');
    buffer.writeln('  void initState() {');
    buffer.writeln('    super.initState();');
    buffer.writeln(
      "    _routeController = TextEditingController(text: '$defaultRoute');",
    );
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
    if (hasTokens) {
      buffer.writeln(
        '    final tokens = _isDarkMode ? FacetdDesignTokens.dark() : FacetdDesignTokens.baseline();',
      );
      buffer.writeln('    final colors = (');
      buffer.writeln('      surface: tokens.surfaceSurface.color,');
      buffer.writeln('      primary: tokens.surfacePrimary.color,');
      buffer.writeln('      textPrimary: tokens.surfaceTextPrimary.color,');
      buffer.writeln('      textSecondary: tokens.surfaceTextSecondary.color,');
      buffer.writeln('    );');
    } else {
      buffer.writeln(
        '    final scheme = _isDarkMode ? const ColorScheme.dark() : const ColorScheme.light();',
      );
      buffer.writeln('    final colors = (');
      buffer.writeln('      surface: scheme.surface,');
      buffer.writeln('      primary: scheme.primary,');
      buffer.writeln('      textPrimary: scheme.onSurface,');
      buffer.writeln('      textSecondary: scheme.onSurfaceVariant,');
      buffer.writeln('    );');
    }
    buffer.writeln();
    buffer.writeln('    return Builder(');
    buffer.writeln('      builder: (outerContext) => MaterialApp(');
    buffer.writeln("        title: '$className Sandbox',");
    buffer.writeln('        theme: ThemeData(');
    buffer.writeln(
      '          brightness: _isDarkMode ? Brightness.dark : Brightness.light,',
    );
    buffer.writeln(
      hasTokens
          ? '          extensions: [tokens],'
          : '          colorScheme: scheme,',
    );
    buffer.writeln('        ),');
    buffer.writeln('        home: Scaffold(');
    buffer.writeln('          appBar: AppBar(');
    buffer.writeln(
      "            title: const Text('$className ($mfeId) Sandbox Harness'),",
    );
    buffer.writeln('            actions: [');
    buffer.writeln('              IconButton(');
    buffer.writeln(
      '                icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode),',
    );
    buffer.writeln("                tooltip: 'Toggle Theme',");
    buffer.writeln(
      '                onPressed: () => setState(() => _isDarkMode = !_isDarkMode),',
    );
    buffer.writeln('              ),');
    buffer.writeln('            ],');
    buffer.writeln('          ),');
    buffer.writeln('          body: Column(');
    buffer.writeln('            children: [');
    buffer.writeln('              Container(');
    buffer.writeln('                padding: const EdgeInsets.all(12),');
    buffer.writeln('                color: colors.surface,');
    buffer.writeln('                child: Column(');
    buffer.writeln(
      '                  crossAxisAlignment: CrossAxisAlignment.stretch,',
    );
    buffer.writeln('                  children: [');
    buffer.writeln('                    Row(');
    buffer.writeln('                      children: [');
    buffer.writeln('                        Expanded(');
    buffer.writeln('                          child: TextField(');
    buffer.writeln('                            controller: _routeController,');
    buffer.writeln(
      '                            decoration: const InputDecoration(',
    );
    buffer.writeln("                              labelText: 'Route URI',");
    buffer.writeln(
      '                              border: OutlineInputBorder(),',
    );
    buffer.writeln('                              isDense: true,');
    buffer.writeln('                            ),');
    buffer.writeln('                          ),');
    buffer.writeln('                        ),');
    buffer.writeln('                        const SizedBox(width: 8),');
    buffer.writeln('                        ElevatedButton.icon(');
    buffer.writeln(
      '                          icon: const Icon(Icons.refresh),',
    );
    buffer.writeln(
      "                          label: const Text('Mount Route'),",
    );
    buffer.writeln(
      '                          onPressed: () => setState(() {}),',
    );
    buffer.writeln('                        ),');
    buffer.writeln('                      ],');
    buffer.writeln('                    ),');
    buffer.writeln('                    const SizedBox(height: 8),');
    buffer.writeln('                    Wrap(');
    buffer.writeln('                      spacing: 8,');
    buffer.writeln('                      runSpacing: 4,');
    buffer.writeln('                      children: [');
    buffer.writeln('                        for (final route in _quickRoutes)');
    buffer.writeln('                          ActionChip(');
    buffer.writeln(
      '                            avatar: const Icon(Icons.route, size: 16),',
    );
    buffer.writeln('                            label: Text(route),');
    buffer.writeln(
      '                            onPressed: () => setState(() => _routeController.text = route),',
    );
    buffer.writeln('                          ),');
    buffer.writeln('                      ],');
    buffer.writeln('                    ),');
    buffer.writeln('                  ],');
    buffer.writeln('                ),');
    buffer.writeln('              ),');
    buffer.writeln('              Expanded(');
    buffer.writeln('                child: Builder(');
    buffer.writeln('                  builder: (routeContext) {');
    buffer.writeln(
      '                    final path = _routeController.text.trim();',
    );
    buffer.writeln(
      '                    final page = _federation.buildPage(RouteSettings(name: path));',
    );
    buffer.writeln('                    final widget = switch (page) {');
    buffer.writeln(
      '                      MicroPage<Object?>(:final child) => child,',
    );
    buffer.writeln(
      '                      MaterialPage<Object?>(:final child) => child,',
    );
    buffer.writeln('                      _ => null,');
    buffer.writeln('                    };');
    buffer.writeln('                    if (widget == null) {');
    buffer.writeln('                      return Center(');
    buffer.writeln(
      "                        child: Text('No route matches: \$path', style: TextStyle(color: colors.textSecondary)),",
    );
    buffer.writeln('                      );');
    buffer.writeln('                    }');
    buffer.writeln('                    return widget;');
    buffer.writeln('                  },');
    buffer.writeln('                ),');
    buffer.writeln('              ),');
    buffer.writeln('              const Divider(height: 1),');
    buffer.writeln('              Container(');
    buffer.writeln('                height: 160,');
    buffer.writeln('                color: colors.surface,');
    buffer.writeln('                child: Column(');
    buffer.writeln(
      '                  crossAxisAlignment: CrossAxisAlignment.stretch,',
    );
    buffer.writeln('                  children: [');
    buffer.writeln('                    Container(');
    buffer.writeln(
      '                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),',
    );
    buffer.writeln(
      '                      color: colors.primary.withValues(alpha: 0.12),',
    );
    buffer.writeln('                      child: Row(');
    buffer.writeln(
      '                        mainAxisAlignment: MainAxisAlignment.spaceBetween,',
    );
    buffer.writeln('                        children: [');
    buffer.writeln('                          Text(');
    buffer.writeln("                            'MicroContractBus Telemetry',");
    buffer.writeln(
      '                            style: TextStyle(fontWeight: FontWeight.bold, color: colors.textPrimary),',
    );
    buffer.writeln('                          ),');
    buffer.writeln('                          Text(');
    buffer.writeln(
      "                            '\${_eventsLog.length} events',",
    );
    buffer.writeln(
      '                            style: TextStyle(color: colors.textSecondary),',
    );
    buffer.writeln('                          ),');
    buffer.writeln('                        ],');
    buffer.writeln('                      ),');
    buffer.writeln('                    ),');
    buffer.writeln('                    Expanded(');
    buffer.writeln('                      child: _eventsLog.isEmpty');
    buffer.writeln('                          ? Center(');
    buffer.writeln('                              child: Text(');
    buffer.writeln(
      "                                'No contract events captured yet.',",
    );
    buffer.writeln(
      '                                style: TextStyle(color: colors.textSecondary),',
    );
    buffer.writeln('                              ),');
    buffer.writeln('                            )');
    buffer.writeln('                          : ListView.builder(');
    buffer.writeln(
      '                              itemCount: _eventsLog.length,',
    );
    buffer.writeln(
      '                              itemBuilder: (context, index) {',
    );
    buffer.writeln(
      '                                final ev = _eventsLog[index];',
    );
    buffer.writeln('                                return ListTile(');
    buffer.writeln('                                  dense: true,');
    buffer.writeln(
      '                                  title: Text(ev.runtimeType.toString()),',
    );
    buffer.writeln('                                );');
    buffer.writeln('                              },');
    buffer.writeln('                            ),');
    buffer.writeln('                    ),');
    buffer.writeln('                  ],');
    buffer.writeln('                ),');
    buffer.writeln('              ),');
    buffer.writeln('            ],');
    buffer.writeln('          ),');
    buffer.writeln('        ),');
    buffer.writeln(
      '        onGenerateRoute: (settings) => _federation.buildPage(settings)?.createRoute(outerContext),',
    );
    buffer.writeln('      ),');
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('}');

    return buffer.toString();
  }

  static const _defaultTokensImport =
      'package:facetd_tokens_flutter/tokens/default.tokens.g.dart';
}

Future<bool> _canRead(BuildStep buildStep, String importUri) async {
  try {
    return await buildStep.canRead(AssetId.resolve(Uri.parse(importUri)));
  } on Object {
    return false;
  }
}
