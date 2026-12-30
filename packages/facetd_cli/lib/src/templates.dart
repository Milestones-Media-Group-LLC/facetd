import 'package:path/path.dart' as p;

/// Converts a snake_case or kebab-case identifier into PascalCase.
String toPascalCase(String raw) {
  final parts = raw
      .split(RegExp(r'[^a-zA-Z0-9]+'))
      .where((part) => part.isNotEmpty);
  return parts
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join();
}

/// Converts a snake_case or kebab-case identifier into lowerCamelCase.
String toCamelCase(String raw) {
  final pascal = toPascalCase(raw);
  if (pascal.isEmpty) return pascal;
  return '${pascal[0].toLowerCase()}${pascal.substring(1)}';
}

/// Normalizes a user-provided name to a valid Dart snake_case package prefix.
String toSnakeCase(String raw) {
  final cleaned = raw
      .trim()
      .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '')
      .toLowerCase();
  if (cleaned.isEmpty) return 'app';
  if (RegExp(r'^[0-9]').hasMatch(cleaned)) return 'app_$cleaned';
  return cleaned;
}

/// Plain Dart string templates for `facetd init` and `facetd add`.
final class FacetdTemplates {
  static const String facetdVersionConstraint = '^0.2.0';

  static String rootPubspec({
    required String workspaceName,
    required List<String> members,
    String? localSdkPath,
  }) {
    final buffer = StringBuffer()
      ..writeln('name: ${workspaceName}_workspace')
      ..writeln(
        'description: Facetd microfrontend workspace for $workspaceName.',
      )
      ..writeln('publish_to: "none"')
      ..writeln('environment:')
      ..writeln('  sdk: "^3.14.0"')
      ..writeln()
      ..writeln('workspace:');
    for (final member in members) {
      buffer.writeln('  - $member');
    }

    if (localSdkPath != null && localSdkPath.isNotEmpty) {
      final normalized = p.posix.normalize(localSdkPath.replaceAll('\\', '/'));
      const sdkPackages = <String>[
        'facetd_core',
        'facetd_runtime',
        'facetd_flutter',
        'facetd_codegen_core',
        'facetd_codegen',
        'facetd_jaspr',
        'facetd_jaspr_codegen',
        'facetd_concurrency',
        'facetd_lints',
        'facetd_test',
        'facetd_tokens_core',
        'facetd_tokens_flutter',
        'facetd_tokens_jaspr',
      ];
      buffer
        ..writeln()
        ..writeln('dependency_overrides:');
      for (final pkg in sdkPackages) {
        buffer
          ..writeln('  $pkg:')
          ..writeln('    path: $normalized/packages/$pkg');
      }
    }

    return buffer.toString();
  }

  static String analysisOptions() => '''
analyzer:
  exclude:
    - "**/*.g.dart"

linter:
  rules:
    - avoid_print
    - prefer_const_constructors
''';

  static String agentsMd({required String workspaceName}) =>
      '''
# AGENTS.md — $workspaceName

This workspace uses **Facetd** contract-driven microfrontends.

## Architectural Invariants (`INV-01..INV-08`)

- **INV-01**: `features/*_mfe` never imports another `features/*_mfe`. Communicate via `contracts/*_contract` over `MicroContractBus`.
- **INV-02**: `contracts/*_contract` must remain pure Dart (no `package:flutter` or `dart:ui`).
- **INV-03**: `MicroIntent`, `MicroResult`, and `MicroNodeAddress` hierarchies use `sealed class` with `final` leaves; address leaves are `const` with `static const String nodeId`.
- **INV-04**: Feature MFEs never hardcode `Color(0x...)` or `Colors.*`; use ambient `Theme.of(context).colorScheme` or design tokens.
- **INV-05**: Mounted MFE routes wrap subtrees in `MicroBoundary` with per-route child scopes.
- **INV-06**: Contracts declare `@MicroContract(name, version)` and commit `contract.lock.json`.
- **INV-07**: UI MFEs are imported `deferred as` outside their package (managed by `@MicroHost` codegen).
- **INV-08**: Import `package:material_ui/material_ui.dart` instead of `package:flutter/material.dart`.

## Common Commands

```bash
facetd add <feature_name>
facetd check --json
dart analyze --fatal-infos
```
''';

  static String contractPubspec({required String featureName}) =>
      '''
name: ${featureName}_contract
description: Pure Dart contract package for $featureName.
version: 1.0.0
publish_to: "none"
resolution: workspace

environment:
  sdk: "^3.14.0"

dependencies:
  facetd_core: $facetdVersionConstraint
''';

  static String contractLibrary({required String featureName}) {
    final pascal = toPascalCase(featureName);
    final camel = toCamelCase(featureName);
    return '''
@MicroContract('$featureName', version: '1.0.0')
library;

import 'package:facetd_core/facetd_core.dart';

const String ${camel}ContractVersion = '1.0.0';

sealed class ${pascal}Intent implements MicroIntent {
  const ${pascal}Intent();
}

final class Load${pascal}Intent extends ${pascal}Intent {
  const Load${pascal}Intent();
}

sealed class ${pascal}Result implements MicroResult {
  const ${pascal}Result();
}

final class ${pascal}LoadedResult extends ${pascal}Result {
  final String message;

  const ${pascal}LoadedResult(this.message);
}

sealed class ${pascal}Address implements MicroNodeAddress {
  const ${pascal}Address();
}

final class ${pascal}EntryAddress extends ${pascal}Address {
  static const String nodeId = '$featureName.entry';

  const ${pascal}EntryAddress();
}
''';
  }

  static String flutterMfePubspec({
    required String featureName,
    required bool headless,
  }) {
    if (headless) {
      return '''
name: ${featureName}_mfe
description: Headless Facetd microfrontend for $featureName.
version: 0.1.0
publish_to: "none"
resolution: workspace

environment:
  sdk: "^3.14.0"

dependencies:
  facetd_core: $facetdVersionConstraint
  facetd_runtime: $facetdVersionConstraint
  ${featureName}_contract: any
''';
    }
    return '''
name: ${featureName}_mfe
description: Flutter microfrontend for $featureName.
version: 0.1.0
publish_to: "none"
resolution: workspace

environment:
  sdk: "^3.14.0"
  flutter: ">=3.50.0"

dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.13.0
  facetd_core: $facetdVersionConstraint
  facetd_flutter: $facetdVersionConstraint
  facetd_tokens_flutter: $facetdVersionConstraint
  ${featureName}_contract: any

dev_dependencies:
  build_runner: ^2.4.0
  facetd_codegen: $facetdVersionConstraint
  facetd_test: $facetdVersionConstraint
  flutter_test:
    sdk: flutter
''';
  }

  static String flutterMfeModule({
    required String featureName,
    required String routePath,
    required bool headless,
  }) {
    final pascal = toPascalCase(featureName);
    if (headless) {
      return '''
import 'package:${featureName}_contract/${featureName}_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';

/// Headless service for the $featureName feature.
final class ${pascal}Service {
  const ${pascal}Service();

  BusSubscription register(MicroContractBus bus) {
    return bus.registerIntentHandler<Load${pascal}Intent, ${pascal}LoadedResult>(
      (intent) async =>
          const MicroCompleted(${pascal}LoadedResult('$pascal headless ready')),
    );
  }
}
''';
    }
    final normalizedRoute = routePath.startsWith('/')
        ? routePath
        : '/$routePath';
    return '''
import 'package:${featureName}_contract/${featureName}_contract.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:material_ui/material_ui.dart';

part '${featureName}_module.mfe.g.dart';

@MicroFrontend(
  '$featureName',
  requires: <String, String>{'$featureName': '^1.0.0'},
)
class ${pascal}Module {
  const ${pascal}Module();

  static void onRegister(MicroContractBus bus) {
    bus.registerIntentHandler<Load${pascal}Intent, ${pascal}LoadedResult>(
      (intent) async =>
          const MicroCompleted(${pascal}LoadedResult('$pascal MFE ready')),
    );
  }

  @MicroRoute('$normalizedRoute')
  static Widget entry(BuildContext context) {
    return const _${pascal}Page();
  }
}

class _${pascal}Page extends StatelessWidget {
  const _${pascal}Page();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('$pascal')),
      body: Center(
        child: Text(
          '$pascal MFE',
          style: theme.textTheme.headlineSmall,
        ),
      ),
    );
  }
}
''';
  }

  static String jasprMfePubspec({required String featureName}) =>
      '''
name: ${featureName}_jaspr_mfe
description: Jaspr microfrontend for $featureName.
version: 0.1.0
publish_to: "none"
resolution: workspace

environment:
  sdk: "^3.14.0"

dependencies:
  facetd_core: $facetdVersionConstraint
  facetd_jaspr: $facetdVersionConstraint
  jaspr: ^0.23.0
  ${featureName}_contract: any

dev_dependencies:
  build_runner: ^2.4.0
  facetd_jaspr_codegen: $facetdVersionConstraint
''';

  static String jasprMfeModule({
    required String featureName,
    required String routePath,
  }) {
    final pascal = toPascalCase(featureName);
    final normalizedRoute = routePath.startsWith('/')
        ? routePath
        : '/$routePath';
    return '''
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

part '${featureName}_jaspr_module.jaspr.g.dart';

@MicroFrontend(
  '${featureName}_jaspr',
  requires: <String, String>{'$featureName': '^1.0.0'},
)
class ${pascal}JasprModule {
  const ${pascal}JasprModule();

  @MicroRoute('$normalizedRoute')
  static Component entry(BuildContext context) {
    return const section(<Component>[
      h1(<Component>[Component.text('$pascal Jaspr MFE')]),
    ]);
  }
}
''';
  }

  static String flutterHostPubspec({
    required String appName,
    required String featureName,
  }) =>
      '''
name: ${appName}_host
description: Minimal Facetd Flutter host shell for $appName.
version: 0.1.0
publish_to: "none"
resolution: workspace

environment:
  sdk: "^3.14.0"
  flutter: ">=3.50.0"

dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.13.0
  facetd_core: $facetdVersionConstraint
  facetd_flutter: $facetdVersionConstraint
  ${featureName}_contract: any
  ${featureName}_mfe: any

dev_dependencies:
  build_runner: ^2.4.0
  facetd_codegen: $facetdVersionConstraint
  facetd_test: $facetdVersionConstraint
  flutter_test:
    sdk: flutter

flutter:
  uses-material-design: true
''';

  static String flutterHostApp({
    required String appName,
    required String featureName,
  }) {
    final hostPascal = toPascalCase(appName);
    final featurePascal = toPascalCase(featureName);
    return '''
import 'package:${featureName}_contract/${featureName}_contract.dart';
import 'package:${featureName}_mfe/${featureName}_module.descriptor.g.dart';
import 'package:facetd_core/facetd_core.dart';

@MicroHost(
  host: <MicroNodeSpec>[PageNodeSpec(id: 'home', segments: <PathSegment>[])],
  mounts: <Mount>[
    Mount(
      ${featureName}Descriptor,
      under: 'home',
      addressId: ${featurePascal}EntryAddress.nodeId,
    ),
  ],
)
class ${hostPascal}Host {
  const ${hostPascal}Host();
}
''';
  }

  static String flutterHostMain({
    required String appName,
    required String featureName,
    required String routePath,
  }) {
    final hostPascal = toPascalCase(appName);
    final featurePascal = toPascalCase(featureName);
    final featureCamel = toCamelCase(featureName);
    final normalizedRoute = routePath.startsWith('/')
        ? routePath
        : '/$routePath';
    return '''
import 'dart:async';

import 'package:${featureName}_contract/${featureName}_contract.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'app.host.g.dart';

void main() => runApp(const ${hostPascal}App());

class ${hostPascal}App extends StatefulWidget {
  const ${hostPascal}App({super.key, this.initialRoute});

  final String? initialRoute;

  @override
  State<${hostPascal}App> createState() => _${hostPascal}AppState();
}

class _${hostPascal}AppState extends State<${hostPascal}App> {
  final _bus = MicroContractBus();
  late final _host = \$${hostPascal}HostMicroApp(
    bus: _bus,
    homeBuilder: (context, params) => Scaffold(
      appBar: AppBar(title: const Text('$hostPascal')),
      body: Center(
        child: FilledButton(
          onPressed: () => MicroNavigation.of(context).push('$normalizedRoute'),
          child: const Text('Open $featurePascal'),
        ),
      ),
    ),
    providedContracts: <String, String>{
      '$featureName': ${featureCamel}ContractVersion,
    },
  );
  late final _router = MicroRouterConfig(
    registry: _host.app.registry,
    initialRoute: widget.initialRoute,
  );

  @override
  void dispose() {
    _router.dispose();
    unawaited(_host.app.registry.dispose());
    _bus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '$hostPascal',
      theme: ThemeData(useMaterial3: true),
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        FacetdLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}
''';
  }

  static String mountSnippet({required String featureName}) {
    final pascal = toPascalCase(featureName);
    return '''
Mount(
  ${featureName}Descriptor,
  under: 'home',
  addressId: ${pascal}EntryAddress.nodeId,
),''';
  }
}
