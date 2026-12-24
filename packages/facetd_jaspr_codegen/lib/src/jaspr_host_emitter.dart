import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_codegen/facetd_codegen.dart';

/// Emits `<app>.jaspr_host.g.dart`.
///
/// Runs [validate] and throws `InvalidGenerationSourceError` listing every
/// [MicroGraphError]. [MicroGraphWarning]s are reported via [onWarning], or
/// `log.warning` when that callback is omitted, and do not fail the build.
/// Deferred `loadLibrary` symbols are the hydration chunks.
String emitJasprHostLibrary(
  HostProgram program, {
  void Function(String message)? onWarning,
}) {
  return _emit(prepareHostProgram(program, onWarning: onWarning));
}

String _emit(PreparedHostProgram prepared) {
  final program = prepared.program;
  final host = prepared.host;
  final modules = prepared.modules;
  final bindings = prepared.bindings;
  final canonical = prepared.canonical;
  final grantsByMount = prepared.grantsByMount;
  final maskCapsByMount = prepared.maskCapsByMount;
  final deniedCapsByMount = prepared.deniedCapsByMount;
  final aliases = prepared.aliases;
  final descriptorImports = prepared.descriptorImports;
  final moduleUris = prepared.moduleUris;

  final buffer = StringBuffer()
    ..writeln('// Generated Jaspr host composition for ${program.className}.')
    ..writeln('// validate() ran at build time; errors fail this build.')
    ..writeln("import 'package:facetd_jaspr/facetd_jaspr.dart';");
  for (final uri in moduleUris) {
    final mount = program.mounts.firstWhere(
      (candidate) => candidate.moduleUri == uri,
    );
    buffer.writeln("import '${mount.moduleUri}' deferred as ${aliases[uri]};");
  }
  for (final uri in descriptorImports) {
    buffer.writeln("import '$uri';");
  }
  buffer
    ..writeln()
    ..writeln('class \$${program.className}JasprMicroApp {')
    ..writeln('  \$${program.className}JasprMicroApp({')
    ..writeln('    required MicroContractBus bus,');
  for (final node in program.hostNodes) {
    if (node is! PageNodeSpec) continue;
    buffer.writeln('    required JasprRouteBuilder ${node.id}Builder,');
  }
  final guardNames = <String, String>{};
  for (final module in modules) {
    final param = '${module.mfeId}Guards';
    guardNames[module.mfeId] = param;
    buffer.writeln('    List<JasprRouteGuard> $param = const [],');
  }
  buffer
    ..writeln('    Map<String, String> providedContracts = const {},')
    ..writeln(
      '    Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},',
    )
    ..writeln(
      '    Map<NodeKey, MicroScopeConfigurator> shellScopes = const {},',
    )
    ..writeln('    MicroScope? rootScope,')
    ..writeln("    String initialLocation = '/',")
    ..writeln('    RuntimeCapabilityGrantController? grantController,')
    ..writeln(
      '    CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),',
    )
    ..writeln('  }) : app = JasprMicroApp(')
    ..writeln('         bus: bus,')
    ..writeln('         host: _hostDescriptor,')
    ..writeln('         modules: [');
  final emittedDescriptors = <String>{};
  for (final mount in program.mounts) {
    if (!emittedDescriptors.add(mount.descriptorName)) continue;
    buffer.writeln('           ${mount.descriptorName},');
  }
  buffer
    ..writeln('         ],')
    ..writeln('         addressBindings: const {');
  final bindingKeys = bindings.keys.toList()..sort();
  for (final key in bindingKeys) {
    buffer.writeln(
      '           ${quoteHostLiteral(key)}: ${quoteHostLiteral(bindings[key]!)},',
    );
  }
  buffer
    ..writeln('         },')
    ..writeln('         canonicalMounts: <NodeKey>{');
  for (final key in canonical) {
    buffer.writeln(
      '           NodeKey(${quoteHostLiteral(key.mountPath)}, ${quoteHostLiteral(key.nodeId)}),',
    );
  }
  buffer
    ..writeln('         },')
    ..writeln('         mountGrants: <NodeKey, Set<String>>{');
  final grantIds = grantsByMount.keys.toList()..sort();
  for (final id in grantIds) {
    buffer.writeln(
      '           NodeKey(${quoteHostLiteral('')}, ${quoteHostLiteral(id)}): ${emitStringSet(grantsByMount[id]!)},',
    );
  }
  buffer.writeln('         },');
  if (maskCapsByMount.isNotEmpty) {
    buffer.writeln('         mountMaskCaps: <NodeKey, Set<String>>{');
    final maskIds = maskCapsByMount.keys.toList()..sort();
    for (final id in maskIds) {
      buffer.writeln(
        '           NodeKey(${quoteHostLiteral('')}, ${quoteHostLiteral(id)}): ${emitStringSet(maskCapsByMount[id]!)},',
      );
    }
    buffer.writeln('         },');
  }
  if (deniedCapsByMount.isNotEmpty) {
    buffer.writeln('         mountDeniedCaps: <NodeKey, Set<String>>{');
    final deniedIds = deniedCapsByMount.keys.toList()..sort();
    for (final id in deniedIds) {
      buffer.writeln(
        '           NodeKey(${quoteHostLiteral('')}, ${quoteHostLiteral(id)}): ${emitStringSet(deniedCapsByMount[id]!)},',
      );
    }
    buffer.writeln('         },');
  }
  buffer
    ..writeln('         mountScopes: mountScopes,')
    ..writeln('         shellScopes: shellScopes,')
    ..writeln('         rootGrants: ${emitStringSet(program.rootGrants)},')
    ..writeln('         hostBuilders: {');
  for (final node in program.hostNodes) {
    if (node is! PageNodeSpec) continue;
    buffer.writeln("           '${node.id}': ${node.id}Builder,");
  }
  buffer
    ..writeln('         },')
    ..writeln('         guards: {');
  for (final module in modules) {
    buffer.writeln(
      "           '${module.mfeId}': ${guardNames[module.mfeId]},",
    );
  }
  buffer
    ..writeln('         },')
    ..writeln('         loaders: {');
  final emittedLoaders = <String>{};
  for (final mount in program.mounts) {
    if (!emittedLoaders.add(mount.descriptor.mfeId)) continue;
    final alias = aliases[mount.moduleUri];
    buffer.writeln(
      "           '${mount.descriptor.mfeId}': $alias.loadLibrary,",
    );
  }
  buffer
    ..writeln('         },')
    ..writeln('         moduleBuilders: {');
  final emittedBuilders = <String>{};
  for (final mount in program.mounts) {
    if (!emittedBuilders.add(mount.descriptor.mfeId)) continue;
    final alias = aliases[mount.moduleUri];
    buffer.writeln(
      "           '${mount.descriptor.mfeId}': (scope) => "
      '$alias.\$${mount.federationClass}Federation(scope),',
    );
  }
  buffer
    ..writeln('         },')
    ..writeln('         loadedRequires: {');
  final emittedRequires = <String>{};
  for (final mount in program.mounts) {
    if (!emittedRequires.add(mount.descriptor.mfeId)) continue;
    final alias = aliases[mount.moduleUri];
    buffer.writeln(
      "           '${mount.descriptor.mfeId}': () => "
      '$alias.\$${mount.federationClass}Federation.contractRequirements,',
    );
  }
  buffer
    ..writeln('         },')
    ..writeln('         providedContracts: providedContracts,')
    ..writeln('         rootScope: rootScope,')
    ..writeln('         initialLocation: initialLocation,')
    ..writeln('         grantController: grantController,')
    ..writeln('         revocationStrategy: revocationStrategy,')
    ..writeln('       );')
    ..writeln()
    ..writeln('  final JasprMicroApp app;')
    ..writeln()
    ..writeln('  JasprFederationRegistry get registry => app.registry;')
    ..writeln('}')
    ..writeln()
    ..writeln(
      'const FacetdGraphDescriptor _hostDescriptor = FacetdGraphDescriptor(',
    )
    ..writeln("  mfeId: 'host',")
    ..writeln('  moduleUri: ${quoteHostLiteral(host.moduleUri)},')
    ..writeln('  nodes: [');
  for (final node in host.nodes) {
    buffer.writeln('    ${emitNodeSpec(node)},');
  }
  buffer
    ..writeln('  ],')
    ..writeln(');')
    ..writeln()
    ..writeln('Future<void> warmUpJasprFederatedLibraries() async {');
  final warmed = <String>{};
  for (final mount in program.mounts) {
    if (!warmed.add(mount.moduleUri)) continue;
    buffer.writeln('  await ${aliases[mount.moduleUri]}.loadLibrary();');
  }
  buffer.writeln('}');
  return buffer.toString();
}
