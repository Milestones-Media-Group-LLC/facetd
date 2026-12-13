import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_codegen/facetd_codegen.dart';
import 'package:source_gen/source_gen.dart';

final _identifier = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

/// Emits `<app>.jaspr_host.g.dart`.
///
/// Runs [validate] and throws [InvalidGenerationSourceError] listing every
/// [MicroGraphError]. Deferred `loadLibrary` symbols are the hydration chunks.
String emitJasprHostLibrary(
  HostProgram program, {
  void Function(String message)? onWarning,
}) {
  if (!_identifier.hasMatch(program.className)) {
    throw InvalidGenerationSourceError(
      'Host class "${program.className}" is not a Dart identifier.',
    );
  }
  final hostIds = <String>{for (final node in program.hostNodes) node.id};
  for (final node in program.hostNodes) {
    if (node is PageNodeSpec && !_identifier.hasMatch(node.id)) {
      throw InvalidGenerationSourceError(
        "Host page id '${node.id}' is not a Dart identifier, so "
        '${node.id}Builder cannot be a constructor parameter.',
      );
    }
  }
  for (final mount in program.mounts) {
    if (!hostIds.contains(mount.under)) {
      throw InvalidGenerationSourceError(
        "Mount under '${mount.under}' is not a host node. "
        'Use a host GroupNodeSpec to mount at a path.',
      );
    }
    if (!_identifier.hasMatch(mount.descriptor.mfeId)) {
      throw InvalidGenerationSourceError(
        "MFE id '${mount.descriptor.mfeId}' is not a Dart identifier.",
      );
    }
    if (!_identifier.hasMatch(mount.deferredPrefix)) {
      throw InvalidGenerationSourceError(
        "Deferred prefix '${mount.deferredPrefix}' is not a Dart identifier.",
      );
    }
  }

  final mountNodes = <MountNodeSpec>[
    for (var i = 0; i < program.mounts.length; i++)
      MountNodeSpec(
        id: mountId(i, program.mounts[i].addressId),
        parent: program.mounts[i].under,
        addressId: program.mounts[i].addressId,
        maskCaps: program.mounts[i].maskCaps,
        deniedCaps: program.mounts[i].deniedCaps,
      ),
  ];
  final host = FacetdGraphDescriptor(
    mfeId: 'host',
    moduleUri: program.libraryUri,
    nodes: [...program.hostNodes, ...mountNodes],
  );
  final modules = <FacetdGraphDescriptor>[];
  final seenMfe = <String>{};
  for (final mount in program.mounts) {
    if (seenMfe.add(mount.descriptor.mfeId)) modules.add(mount.descriptor);
  }
  final bindings = <String, String>{};
  for (final mount in program.mounts) {
    final previous = bindings[mount.addressId];
    if (previous != null && previous != mount.descriptor.mfeId) {
      throw InvalidGenerationSourceError(
        "Address '${mount.addressId}' is bound to both '$previous' and "
        "'${mount.descriptor.mfeId}'.",
      );
    }
    bindings[mount.addressId] = mount.descriptor.mfeId;
  }
  final canonical = <NodeKey>{
    for (var i = 0; i < program.mounts.length; i++)
      if (program.mounts[i].canonical) NodeKey('', mountNodes[i].id),
  };
  final validation = validate(
    [host, ...modules],
    addressBindings: bindings,
    canonicalMounts: canonical,
    addressParams: program.addressParams,
  );
  if (validation.errors.isNotEmpty) {
    throw InvalidGenerationSourceError(
      'MicroHost composition is unsound:\n'
      '${validation.errors.map((error) => '  - $error').join('\n')}',
    );
  }
  final warn = onWarning;
  if (warn != null) {
    for (final warning in validation.warnings) {
      warn(warning.toString());
    }
  }
  return _emit(program, host, mountNodes, modules, bindings, canonical);
}

String _emit(
  HostProgram program,
  FacetdGraphDescriptor host,
  List<MountNodeSpec> mountNodes,
  List<FacetdGraphDescriptor> modules,
  Map<String, String> bindings,
  Set<NodeKey> canonical,
) {
  final grantsByMount = <String, Set<String>>{};
  final maskCapsByMount = <String, Set<String>>{};
  final deniedCapsByMount = <String, Set<String>>{};
  for (var i = 0; i < program.mounts.length; i++) {
    if (program.mounts[i].grants.isNotEmpty) {
      grantsByMount[mountNodes[i].id] = program.mounts[i].grants;
    }
    if (program.mounts[i].maskCaps.isNotEmpty) {
      maskCapsByMount[mountNodes[i].id] = program.mounts[i].maskCaps;
    }
    if (program.mounts[i].deniedCaps.isNotEmpty) {
      deniedCapsByMount[mountNodes[i].id] = program.mounts[i].deniedCaps;
    }
  }
  final aliases = <String, String>{};
  for (final mount in program.mounts) {
    aliases.putIfAbsent(mount.moduleUri, () {
      final taken = aliases.values.toSet();
      var alias = mount.deferredPrefix;
      var n = 2;
      while (taken.contains(alias)) {
        alias = '${mount.deferredPrefix}_$n';
        n++;
      }
      return alias;
    });
  }
  final descriptorImports = <String>{
    for (final mount in program.mounts) mount.descriptorImport,
  }.toList()..sort();
  final moduleUris = aliases.keys.toList()..sort();

  final buffer = StringBuffer()
    ..writeln('// Generated Jaspr host composition for ${program.className}.')
    ..writeln('// validate() ran at build time; errors fail this build.')
    ..writeln("import 'package:facetd_annotations/facetd_annotations.dart';")
    ..writeln("import 'package:facetd_jaspr/facetd_jaspr.dart';")
    ..writeln("import 'package:facetd/facetd.dart';");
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
    buffer.writeln('           ${_quote(key)}: ${_quote(bindings[key]!)},');
  }
  buffer
    ..writeln('         },')
    ..writeln('         canonicalMounts: <NodeKey>{');
  for (final key in canonical) {
    buffer.writeln(
      '           NodeKey(${_quote(key.mountPath)}, ${_quote(key.nodeId)}),',
    );
  }
  buffer
    ..writeln('         },')
    ..writeln('         mountGrants: <NodeKey, Set<String>>{');
  final grantIds = grantsByMount.keys.toList()..sort();
  for (final id in grantIds) {
    buffer.writeln(
      '           NodeKey(${_quote('')}, ${_quote(id)}): ${_set(grantsByMount[id]!)},',
    );
  }
  buffer.writeln('         },');
  if (maskCapsByMount.isNotEmpty) {
    buffer.writeln('         mountMaskCaps: <NodeKey, Set<String>>{');
    final maskIds = maskCapsByMount.keys.toList()..sort();
    for (final id in maskIds) {
      buffer.writeln(
        '           NodeKey(${_quote('')}, ${_quote(id)}): ${_set(maskCapsByMount[id]!)},',
      );
    }
    buffer.writeln('         },');
  }
  if (deniedCapsByMount.isNotEmpty) {
    buffer.writeln('         mountDeniedCaps: <NodeKey, Set<String>>{');
    final deniedIds = deniedCapsByMount.keys.toList()..sort();
    for (final id in deniedIds) {
      buffer.writeln(
        '           NodeKey(${_quote('')}, ${_quote(id)}): ${_set(deniedCapsByMount[id]!)},',
      );
    }
    buffer.writeln('         },');
  }
  buffer
    ..writeln('         mountScopes: mountScopes,')
    ..writeln('         shellScopes: shellScopes,')
    ..writeln('         rootGrants: ${_set(program.rootGrants)},')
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
    ..writeln('  moduleUri: ${_quote(host.moduleUri)},')
    ..writeln('  nodes: [');
  for (final node in host.nodes) {
    buffer.writeln('    ${_node(node)},');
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

String _node(MicroNodeSpec node) {
  final common = StringBuffer()
    ..write('id: ${_quote(node.id)}, ')
    ..write(node.parent == null ? '' : 'parent: ${_quote(node.parent!)}, ')
    ..write(
      node.requiredCaps.isEmpty
          ? ''
          : 'requiredCaps: ${_set(node.requiredCaps)}, ',
    );
  switch (node) {
    case PageNodeSpec():
      return 'PageNodeSpec(${common}segments: ${_segments(node.segments)}, '
          'transition: MicroTransition.${node.transition.name})';
    case MountNodeSpec():
      final mask = node.maskCaps.isEmpty
          ? ''
          : ', maskCaps: ${_set(node.maskCaps)}';
      final denied = node.deniedCaps.isEmpty
          ? ''
          : ', deniedCaps: ${_set(node.deniedCaps)}';
      return 'MountNodeSpec(${common}addressId: ${_quote(node.addressId)}$mask$denied)';
    case GroupNodeSpec():
      return 'GroupNodeSpec(${common}segments: ${_segments(node.segments)})';
    case RedirectNodeSpec():
      return 'RedirectNodeSpec(${common}segments: ${_segments(node.segments)}, '
          'toNodeId: ${_quote(node.toNodeId)})';
    case ShellNodeSpec():
      return 'ShellNodeSpec(${common}segments: ${_segments(node.segments)})';
  }
}

String _segments(List<PathSegment> segments) {
  if (segments.isEmpty) return 'const []';
  return '[${segments.map(_segment).join(', ')}]';
}

String _segment(PathSegment segment) => switch (segment) {
  LiteralSegment(:final value) => 'LiteralSegment(${_quote(value)})',
  ParamSegment(:final name, :final type) => switch (type) {
    StringParam() => 'ParamSegment(${_quote(name)})',
    IntegerParam() => 'ParamSegment(${_quote(name)}, type: ParamType.integer)',
    UuidParam() => 'ParamSegment(${_quote(name)}, type: ParamType.uuid)',
    RegexParam(:final pattern) =>
      'ParamSegment(${_quote(name)}, type: RegexParam(${_quote(pattern)}))',
  },
};

String _set(Set<String> values) {
  if (values.isEmpty) return 'const <String>{}';
  final sorted = values.toList()..sort();
  return '{${sorted.map(_quote).join(', ')}}';
}

String _quote(String value) {
  if (value.contains("'") || value.contains(r'$') || value.contains(r'\')) {
    throw InvalidGenerationSourceError(
      'Cannot emit a host literal containing quotes or escapes: $value',
    );
  }
  return "'$value'";
}
