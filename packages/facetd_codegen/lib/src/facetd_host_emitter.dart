import 'package:build/build.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:source_gen/source_gen.dart';

/// One mount edge resolved from a [@MicroHost] annotation.
class HostMount {
  final String descriptorName;
  final String descriptorImport;
  final FacetdGraphDescriptor descriptor;
  final String under;
  final String addressId;
  final bool canonical;
  final Set<String> grants;
  final Set<String> maskCaps;
  final Set<String> deniedCaps;
  final String deferredPrefix;
  final String federationClass;
  final String moduleUri;

  const HostMount({
    required this.descriptorName,
    required this.descriptorImport,
    required this.descriptor,
    required this.under,
    required this.addressId,
    required this.canonical,
    required this.grants,
    this.maskCaps = const {},
    this.deniedCaps = const {},
    required this.deferredPrefix,
    required this.federationClass,
    required this.moduleUri,
  });
}

/// Pure input to [emitHostLibrary].
class HostProgram {
  final String className;
  final String libraryUri;
  final List<MicroNodeSpec> hostNodes;
  final List<HostMount> mounts;
  final Set<String> rootGrants;
  final Map<String, Set<String>> addressParams;

  const HostProgram({
    required this.className,
    required this.libraryUri,
    required this.hostNodes,
    this.mounts = const [],
    this.rootGrants = const {},
    this.addressParams = const {},
  });
}

final _identifier = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

/// Validated and normalized data produced by [prepareHostProgram] for host
/// library emission.
class PreparedHostProgram {
  final HostProgram program;
  final FacetdGraphDescriptor host;
  final List<MountNodeSpec> mountNodes;
  final List<FacetdGraphDescriptor> modules;
  final Map<String, String> bindings;
  final Set<NodeKey> canonical;
  final Map<String, Set<String>> grantsByMount;
  final Map<String, Set<String>> maskCapsByMount;
  final Map<String, Set<String>> deniedCapsByMount;
  final Map<String, String> aliases;
  final List<String> descriptorImports;
  final List<String> moduleUris;

  const PreparedHostProgram({
    required this.program,
    required this.host,
    required this.mountNodes,
    required this.modules,
    required this.bindings,
    required this.canonical,
    required this.grantsByMount,
    required this.maskCapsByMount,
    required this.deniedCapsByMount,
    required this.aliases,
    required this.descriptorImports,
    required this.moduleUris,
  });
}

/// Validates [program], runs [validate], reports warnings via
/// `onWarning ?? log.warning`, and prepares mount/import/alias tables shared
/// across Flutter and Jaspr host emitters.
PreparedHostProgram prepareHostProgram(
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
  final warn = onWarning ?? log.warning;
  for (final warning in validation.warnings) {
    warn(warning.toString());
  }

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

  return PreparedHostProgram(
    program: program,
    host: host,
    mountNodes: mountNodes,
    modules: modules,
    bindings: bindings,
    canonical: canonical,
    grantsByMount: grantsByMount,
    maskCapsByMount: maskCapsByMount,
    deniedCapsByMount: deniedCapsByMount,
    aliases: aliases,
    descriptorImports: descriptorImports,
    moduleUris: moduleUris,
  );
}

/// Emits `<app>.host.g.dart`.
///
/// Runs [validate] and throws [InvalidGenerationSourceError] listing every
/// [MicroGraphError]. [MicroGraphWarning]s are reported via [onWarning], or
/// `log.warning` when that callback is omitted, and do not fail the build.
String emitHostLibrary(
  HostProgram program, {
  void Function(String message)? onWarning,
}) {
  return _emit(prepareHostProgram(program, onWarning: onWarning));
}

/// `mount_<index>_<address>` with non-identifier characters replaced.
String mountId(int index, String addressId) {
  final sanitized = addressId.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
  return 'mount_${index}_$sanitized';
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
    ..writeln('// Generated host composition for ${program.className}.')
    ..writeln('// validate() ran at build time; errors fail this build.')
    ..writeln("import 'package:flutter/widgets.dart';")
    ..writeln("import 'package:facetd_flutter/facetd_flutter.dart';");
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
    ..writeln('class \$${program.className}MicroApp {')
    ..writeln('  \$${program.className}MicroApp({')
    ..writeln('    required MicroContractBus bus,');
  for (final node in program.hostNodes) {
    if (node is! PageNodeSpec) continue;
    buffer.writeln('    required MicroRouteBuilder ${node.id}Builder,');
  }
  final shellNodes = [
    for (final node in program.hostNodes)
      if (node is ShellNodeSpec && _identifier.hasMatch(node.id)) node,
  ];
  for (final node in shellNodes) {
    buffer.writeln('    MicroShellBuilder? ${node.id}ShellBuilder,');
  }
  final guardNames = <String, String>{};
  for (final module in modules) {
    final param = '${module.mfeId}Guards';
    guardNames[module.mfeId] = param;
    buffer.writeln('    List<MicroRouteGuard> $param = const [],');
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
    ..writeln('    FacetdChunkInstaller? chunkInstaller,')
    ..writeln("    String initialLocation = '/',")
    ..writeln('    CapabilityGrantController? grantController,')
    ..writeln(
      '    CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),',
    )
    ..writeln('    MicroBoundaryErrorBuilder? errorBuilder,')
    ..writeln('    MicroCapabilityDeniedBuilder? deniedBuilder,')
    ..writeln('    Locale? localeOverride,')
    ..writeln('  }) : app = MicroApp(')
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
  buffer.writeln('         },');
  buffer.writeln('         canonicalMounts: <NodeKey>{');
  for (final key in canonical) {
    buffer.writeln(
      '           NodeKey(${quoteHostLiteral(key.mountPath)}, ${quoteHostLiteral(key.nodeId)}),',
    );
  }
  buffer.writeln('         },');
  buffer.writeln('         mountGrants: <NodeKey, Set<String>>{');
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
  buffer.writeln('         },');
  if (shellNodes.isNotEmpty) {
    buffer.writeln('         shellBuilders: {');
    for (final node in shellNodes) {
      buffer.writeln(
        "           if (${node.id}ShellBuilder != null) '${node.id}': ${node.id}ShellBuilder,",
      );
    }
    buffer.writeln('         },');
  }
  buffer.writeln('         guards: {');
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
    ..writeln('         chunkInstaller: chunkInstaller,')
    ..writeln('         initialLocation: initialLocation,')
    ..writeln('         grantController: grantController,')
    ..writeln('         revocationStrategy: revocationStrategy,')
    ..writeln('         errorBuilder: errorBuilder,')
    ..writeln('         deniedBuilder: deniedBuilder,')
    ..writeln('         localeOverride: localeOverride,')
    ..writeln('       );')
    ..writeln()
    ..writeln('  final MicroApp app;')
    ..writeln()
    ..writeln('  MicroFederationRegistry get registry => app.registry;')
    ..writeln()
    ..writeln('  List<MicroRouteConfiguration> stackFor(Uri uri) => [')
    ..writeln('    for (final location in app.stackFor(uri))')
    ..writeln('      MicroRouteConfiguration.parse(location),')
    ..writeln('  ];')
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
    ..writeln('Future<void> warmUpFederatedLibraries() async {');
  final warmed = <String>{};
  for (final mount in program.mounts) {
    if (!warmed.add(mount.moduleUri)) continue;
    buffer.writeln('  await ${aliases[mount.moduleUri]}.loadLibrary();');
  }
  buffer.writeln('}');
  return buffer.toString();
}

/// Serializes a [MicroNodeSpec] into a const Dart constructor invocation.
String emitNodeSpec(MicroNodeSpec node) {
  final common = StringBuffer()
    ..write('id: ${quoteHostLiteral(node.id)}, ')
    ..write(
      node.parent == null ? '' : 'parent: ${quoteHostLiteral(node.parent!)}, ',
    )
    ..write(
      node.requiredCaps.isEmpty
          ? ''
          : 'requiredCaps: ${emitStringSet(node.requiredCaps)}, ',
    );
  switch (node) {
    case PageNodeSpec():
      return 'PageNodeSpec(${common}segments: ${emitPathSegments(node.segments)}, '
          'transition: MicroTransition.${node.transition.name})';
    case MountNodeSpec():
      final mask = node.maskCaps.isEmpty
          ? ''
          : ', maskCaps: ${emitStringSet(node.maskCaps)}';
      final denied = node.deniedCaps.isEmpty
          ? ''
          : ', deniedCaps: ${emitStringSet(node.deniedCaps)}';
      return 'MountNodeSpec(${common}addressId: ${quoteHostLiteral(node.addressId)}$mask$denied)';
    case GroupNodeSpec():
      return 'GroupNodeSpec(${common}segments: ${emitPathSegments(node.segments)})';
    case RedirectNodeSpec():
      return 'RedirectNodeSpec(${common}segments: ${emitPathSegments(node.segments)}, '
          'toNodeId: ${quoteHostLiteral(node.toNodeId)})';
    case ShellNodeSpec():
      return 'ShellNodeSpec(${common}segments: ${emitPathSegments(node.segments)})';
  }
}

/// Serializes a list of [PathSegment]s into a Dart list literal.
String emitPathSegments(List<PathSegment> segments) {
  if (segments.isEmpty) return 'const []';
  return '[${segments.map(emitPathSegment).join(', ')}]';
}

/// Serializes a single [PathSegment] into a Dart constructor invocation.
String emitPathSegment(PathSegment segment) => switch (segment) {
  LiteralSegment(:final value) => 'LiteralSegment(${quoteHostLiteral(value)})',
  ParamSegment(:final name, :final type) => switch (type) {
    StringParam() => 'ParamSegment(${quoteHostLiteral(name)})',
    IntegerParam() =>
      'ParamSegment(${quoteHostLiteral(name)}, type: ParamType.integer)',
    UuidParam() =>
      'ParamSegment(${quoteHostLiteral(name)}, type: ParamType.uuid)',
    RegexParam(:final pattern) =>
      'ParamSegment(${quoteHostLiteral(name)}, type: RegexParam(${quoteHostLiteral(pattern)}))',
  },
};

/// Serializes a set of strings into a deterministically sorted Dart set literal.
String emitStringSet(Set<String> values) {
  if (values.isEmpty) return 'const <String>{}';
  final sorted = values.toList()..sort();
  return '{${sorted.map(quoteHostLiteral).join(', ')}}';
}

/// Quotes [value] as a single-quoted Dart string literal, rejecting quotes or
/// escape/interpolation characters.
String quoteHostLiteral(String value) {
  if (value.contains("'") || value.contains(r'$') || value.contains(r'\')) {
    throw InvalidGenerationSourceError(
      'Cannot emit a host literal containing quotes or escapes: $value',
    );
  }
  return "'$value'";
}
