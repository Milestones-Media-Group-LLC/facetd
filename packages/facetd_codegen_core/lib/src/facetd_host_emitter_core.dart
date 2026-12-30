import 'package:build/build.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:source_gen/source_gen.dart';

/// One mount edge resolved from a `@MicroHost` annotation.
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

/// Pure input to target host library emitters.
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

/// Target-specific configuration for [emitTargetHostLibrary].
class HostEmitConfig {
  /// Header comment prefix before `for <className>.`, e.g.
  /// `'Generated host composition'` or `'Generated Jaspr host composition'`.
  final String headerPrefix;

  /// Runtime package imports emitted at the top of the generated library.
  final List<String> runtimeImports;

  /// Suffix appended to `$<className>`, e.g. `'MicroApp'` or `'JasprMicroApp'`.
  final String generatedClassSuffix;

  /// Runtime app class name, e.g. `'MicroApp'` or `'JasprMicroApp'`.
  final String appTypeName;

  /// Route builder callback type, e.g. `'MicroRouteBuilder'` or `'JasprRouteBuilder'`.
  final String routeBuilderTypeName;

  /// Route guard type, e.g. `'MicroRouteGuard'` or `'JasprRouteGuard'`.
  final String routeGuardTypeName;

  /// Grant controller parameter type, e.g. `'CapabilityGrantController'` or
  /// `'RuntimeCapabilityGrantController'`.
  final String grantControllerTypeName;

  /// Registry getter return type, e.g. `'MicroFederationRegistry'` or
  /// `'JasprFederationRegistry'`.
  final String registryTypeName;

  /// Top-level warm-up function name, e.g. `'warmUpFederatedLibraries'` or
  /// `'warmUpJasprFederatedLibraries'`.
  final String warmUpFunctionName;

  /// Whether to emit `MicroShellBuilder? <id>ShellBuilder` parameters and the
  /// `shellBuilders:` map for `ShellNodeSpec` host nodes.
  final bool supportsShellBuilders;

  /// Optional extra constructor parameter lines emitted before
  /// `String initialLocation = '/',`.
  final List<String> extraParamsBeforeInitialLocation;

  /// Optional extra constructor parameter lines emitted after
  /// `CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),`.
  final List<String> extraParamsAfterRevocation;

  /// Optional extra named argument names forwarded to the app constructor
  /// right before `initialLocation: initialLocation,`.
  final List<String> extraAppArgsBeforeInitialLocation;

  /// Optional extra named argument names forwarded to the app constructor
  /// right after `revocationStrategy: revocationStrategy,`.
  final List<String> extraAppArgsAfterRevocation;

  /// Optional extra member lines emitted inside the generated class after the
  /// `registry` getter.
  final List<String> extraClassMembers;

  const HostEmitConfig({
    required this.headerPrefix,
    required this.runtimeImports,
    required this.generatedClassSuffix,
    required this.appTypeName,
    required this.routeBuilderTypeName,
    required this.routeGuardTypeName,
    required this.grantControllerTypeName,
    required this.registryTypeName,
    required this.warmUpFunctionName,
    this.supportsShellBuilders = false,
    this.extraParamsBeforeInitialLocation = const [],
    this.extraParamsAfterRevocation = const [],
    this.extraAppArgsBeforeInitialLocation = const [],
    this.extraAppArgsAfterRevocation = const [],
    this.extraClassMembers = const [],
  });
}

final _identifier = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

/// Validates [program] and emits a target-specific host library using [config].
///
/// Runs [validate] and throws [InvalidGenerationSourceError] listing every
/// [MicroGraphError]. [MicroGraphWarning]s are reported via [onWarning], or
/// `log.warning` when that callback is omitted, and do not fail the build.
String emitTargetHostLibrary(
  HostProgram program,
  HostEmitConfig config, {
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
  return _emit(program, config, host, mountNodes, modules, bindings, canonical);
}

/// `mount_<index>_<address>` with non-identifier characters replaced.
String mountId(int index, String addressId) {
  final sanitized = addressId.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
  return 'mount_${index}_$sanitized';
}

String _emit(
  HostProgram program,
  HostEmitConfig config,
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
    ..writeln('// ${config.headerPrefix} for ${program.className}.')
    ..writeln('// validate() ran at build time; errors fail this build.');
  for (final importUri in config.runtimeImports) {
    buffer.writeln("import '$importUri';");
  }
  for (final uri in moduleUris) {
    final mount = program.mounts.firstWhere(
      (candidate) => candidate.moduleUri == uri,
    );
    buffer.writeln("import '${mount.moduleUri}' deferred as ${aliases[uri]};");
  }
  for (final uri in descriptorImports) {
    buffer.writeln("import '$uri';");
  }
  final generatedClass = '\$${program.className}${config.generatedClassSuffix}';
  buffer
    ..writeln()
    ..writeln('class $generatedClass {')
    ..writeln('  $generatedClass({')
    ..writeln('    required MicroContractBus bus,');
  for (final node in program.hostNodes) {
    if (node is! PageNodeSpec) continue;
    buffer.writeln(
      '    required ${config.routeBuilderTypeName} ${node.id}Builder,',
    );
  }
  final shellNodes = config.supportsShellBuilders
      ? [
          for (final node in program.hostNodes)
            if (node is ShellNodeSpec && _identifier.hasMatch(node.id)) node,
        ]
      : const <ShellNodeSpec>[];
  for (final node in shellNodes) {
    buffer.writeln('    MicroShellBuilder? ${node.id}ShellBuilder,');
  }
  final guardNames = <String, String>{};
  for (final module in modules) {
    final param = '${module.mfeId}Guards';
    guardNames[module.mfeId] = param;
    buffer.writeln('    List<${config.routeGuardTypeName}> $param = const [],');
  }
  buffer
    ..writeln('    Map<String, String> providedContracts = const {},')
    ..writeln(
      '    Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},',
    )
    ..writeln(
      '    Map<NodeKey, MicroScopeConfigurator> shellScopes = const {},',
    )
    ..writeln('    MicroScope? rootScope,');
  for (final line in config.extraParamsBeforeInitialLocation) {
    buffer.writeln('    $line');
  }
  buffer
    ..writeln("    String initialLocation = '/',")
    ..writeln('    ${config.grantControllerTypeName}? grantController,')
    ..writeln(
      '    CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),',
    );
  for (final line in config.extraParamsAfterRevocation) {
    buffer.writeln('    $line');
  }
  buffer
    ..writeln('  }) : app = ${config.appTypeName}(')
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
      '           NodeKey(${quoteHostLiteral('')}, ${quoteHostLiteral(id)}): ${serializeStringSet(grantsByMount[id]!)},',
    );
  }
  buffer.writeln('         },');
  if (maskCapsByMount.isNotEmpty) {
    buffer.writeln('         mountMaskCaps: <NodeKey, Set<String>>{');
    final maskIds = maskCapsByMount.keys.toList()..sort();
    for (final id in maskIds) {
      buffer.writeln(
        '           NodeKey(${quoteHostLiteral('')}, ${quoteHostLiteral(id)}): ${serializeStringSet(maskCapsByMount[id]!)},',
      );
    }
    buffer.writeln('         },');
  }
  if (deniedCapsByMount.isNotEmpty) {
    buffer.writeln('         mountDeniedCaps: <NodeKey, Set<String>>{');
    final deniedIds = deniedCapsByMount.keys.toList()..sort();
    for (final id in deniedIds) {
      buffer.writeln(
        '           NodeKey(${quoteHostLiteral('')}, ${quoteHostLiteral(id)}): ${serializeStringSet(deniedCapsByMount[id]!)},',
      );
    }
    buffer.writeln('         },');
  }
  buffer
    ..writeln('         mountScopes: mountScopes,')
    ..writeln('         shellScopes: shellScopes,')
    ..writeln('         rootGrants: ${serializeStringSet(program.rootGrants)},')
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
    ..writeln('         rootScope: rootScope,');
  for (final arg in config.extraAppArgsBeforeInitialLocation) {
    buffer.writeln('         $arg: $arg,');
  }
  buffer
    ..writeln('         initialLocation: initialLocation,')
    ..writeln('         grantController: grantController,')
    ..writeln('         revocationStrategy: revocationStrategy,');
  for (final arg in config.extraAppArgsAfterRevocation) {
    buffer.writeln('         $arg: $arg,');
  }
  buffer
    ..writeln('       );')
    ..writeln()
    ..writeln('  final ${config.appTypeName} app;')
    ..writeln()
    ..writeln('  ${config.registryTypeName} get registry => app.registry;');
  if (config.extraClassMembers.isNotEmpty) {
    buffer.writeln();
    for (final line in config.extraClassMembers) {
      buffer.writeln(line);
    }
  }
  buffer
    ..writeln('}')
    ..writeln()
    ..writeln(
      'const FacetdGraphDescriptor _hostDescriptor = FacetdGraphDescriptor(',
    )
    ..writeln("  mfeId: 'host',")
    ..writeln('  moduleUri: ${quoteHostLiteral(host.moduleUri)},')
    ..writeln('  nodes: [');
  for (final node in host.nodes) {
    buffer.writeln('    ${serializeHostNode(node)},');
  }
  buffer
    ..writeln('  ],')
    ..writeln(');')
    ..writeln()
    ..writeln('Future<void> ${config.warmUpFunctionName}() async {');
  final warmed = <String>{};
  for (final mount in program.mounts) {
    if (!warmed.add(mount.moduleUri)) continue;
    buffer.writeln('  await ${aliases[mount.moduleUri]}.loadLibrary();');
  }
  buffer.writeln('}');
  return buffer.toString();
}

/// Serializes a [MicroNodeSpec] into a const constructor invocation literal.
String serializeHostNode(MicroNodeSpec node) {
  final common = StringBuffer()
    ..write('id: ${quoteHostLiteral(node.id)}, ')
    ..write(
      node.parent == null ? '' : 'parent: ${quoteHostLiteral(node.parent!)}, ',
    )
    ..write(
      node.requiredCaps.isEmpty
          ? ''
          : 'requiredCaps: ${serializeStringSet(node.requiredCaps)}, ',
    );
  switch (node) {
    case PageNodeSpec():
      return 'PageNodeSpec(${common}segments: ${serializePathSegments(node.segments)}, '
          'transition: MicroTransition.${node.transition.name})';
    case MountNodeSpec():
      final mask = node.maskCaps.isEmpty
          ? ''
          : ', maskCaps: ${serializeStringSet(node.maskCaps)}';
      final denied = node.deniedCaps.isEmpty
          ? ''
          : ', deniedCaps: ${serializeStringSet(node.deniedCaps)}';
      return 'MountNodeSpec(${common}addressId: ${quoteHostLiteral(node.addressId)}$mask$denied)';
    case GroupNodeSpec():
      return 'GroupNodeSpec(${common}segments: ${serializePathSegments(node.segments)})';
    case RedirectNodeSpec():
      return 'RedirectNodeSpec(${common}segments: ${serializePathSegments(node.segments)}, '
          'toNodeId: ${quoteHostLiteral(node.toNodeId)})';
    case ShellNodeSpec():
      return 'ShellNodeSpec(${common}segments: ${serializePathSegments(node.segments)})';
  }
}

/// Serializes a list of [PathSegment]s into a const Dart list literal.
String serializePathSegments(List<PathSegment> segments) {
  if (segments.isEmpty) return 'const []';
  return '[${segments.map(serializePathSegment).join(', ')}]';
}

/// Serializes a single [PathSegment] into a const constructor invocation.
String serializePathSegment(PathSegment segment) => switch (segment) {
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
String serializeStringSet(Set<String> values) {
  if (values.isEmpty) return 'const <String>{}';
  final sorted = values.toList()..sort();
  return '{${sorted.map(quoteHostLiteral).join(', ')}}';
}

/// Wraps [value] in single quotes after rejecting quotes, `$`, and backslashes.
String quoteHostLiteral(String value) {
  if (value.contains("'") || value.contains(r'$') || value.contains(r'\')) {
    throw InvalidGenerationSourceError(
      'Cannot emit a host literal containing quotes or escapes: $value',
    );
  }
  return "'$value'";
}
