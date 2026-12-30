import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:pub_semver/pub_semver.dart';

/// Name of the committed snapshot written next to a contract's `pubspec.yaml`.
const String contractLockFileName = 'contract.lock.json';

/// Source location of a symbol or problem inside a contract package.
class ContractSourceSpan {
  /// Package-relative forward-slash path (e.g. `pubspec.yaml` or `lib/foo.dart`).
  final String file;
  final int offset;
  final int line;
  final int column;
  final int length;

  const ContractSourceSpan({
    required this.file,
    required this.offset,
    required this.line,
    required this.column,
    required this.length,
  });
}

/// Structured extraction problem discovered in a contract package.
class ContractProblem {
  final String subCode;
  final String message;
  final ContractSourceSpan span;
  final String? remediation;

  const ContractProblem({
    required this.subCode,
    required this.message,
    required this.span,
    this.remediation,
  });
}

/// The public, compatibility-relevant surface of a `contracts/*` package,
/// rebuilt from the unresolved AST of its `lib/` sources.
///
/// Only syntactic shape is captured: the `@MicroContract(name, version:)`
/// library annotation, `sealed` roots with the leaves that extend them, the
/// unnamed constructor parameters of every `final` leaf class, the
/// `static const String` route constants (keyed `Class.field`), public
/// `typedef` aliases, and `export` directives. Types are compared as
/// normalized source text.
class ContractSurface {
  /// Contract name from `@MicroContract`, or `null` when unannotated.
  final String? name;

  /// Semantic version from `@MicroContract(version:)`.
  final String? version;

  /// Semantic version read from the contract's `pubspec.yaml`, when present.
  final String? pubspecVersion;

  /// Sealed root class → sorted names of the classes that extend/implement it.
  final Map<String, List<String>> sealedRoots;

  /// Final leaf class → its unnamed constructor parameters in declaration
  /// order, rendered as e.g. `{required String cartId}` or `[int count]`.
  final Map<String, List<String>> leaves;

  /// `Class.field` → value of every `static const String` constant.
  final Map<String, String> routes;

  /// Public `typedef` name → normalized aliased signature/type source.
  final Map<String, String> typedefs;

  /// Sorted list of URIs re-exported via `export '...'` directives.
  final List<String> exports;

  /// Source span of the `@MicroContract` annotation (if found in a named file).
  final ContractSourceSpan? annotationSpan;

  /// Problems found while extracting (e.g. a `*ContractVersion` constant or
  /// `pubspec.yaml` version that disagrees with `@MicroContract`).
  final List<String> problems;

  /// Structured source-located versions of [problems].
  final List<ContractProblem> locatedProblems;

  const ContractSurface({
    required this.name,
    required this.version,
    this.pubspecVersion,
    required this.sealedRoots,
    required this.leaves,
    required this.routes,
    this.typedefs = const {},
    this.exports = const [],
    this.annotationSpan,
    this.problems = const [],
    this.locatedProblems = const [],
  });

  /// Whether the package declares a `@MicroContract` library annotation.
  bool get isVersioned => name != null && version != null;

  /// Extracts the surface of the contract package at [packagePath] from every
  /// non-generated `.dart` file under its `lib/` plus `pubspec.yaml`.
  static ContractSurface extract(Directory packagePath) {
    final libDir = Directory('${packagePath.path}/lib');
    final namedSources = <String, String>{};
    if (libDir.existsSync()) {
      final prefix = '${packagePath.path}/';
      final files =
          libDir
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()
              .where(
                (f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'),
              )
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      for (final file in files) {
        final rel = file.path.startsWith(prefix)
            ? file.path.substring(prefix.length).replaceAll('\\', '/')
            : file.path.replaceAll('\\', '/');
        namedSources[rel] = file.readAsStringSync();
      }
    }

    String? pubspecSource;
    final pubspecFile = File('${packagePath.path}/pubspec.yaml');
    if (pubspecFile.existsSync()) {
      pubspecSource = pubspecFile.readAsStringSync();
    }

    return fromNamedSources(namedSources, pubspecSource: pubspecSource);
  }

  /// Builds a surface from raw Dart [sources] (one string per library file).
  static ContractSurface fromSources(
    Iterable<String> sources, {
    String? pubspecSource,
  }) {
    final named = <String, String>{};
    var index = 0;
    for (final source in sources) {
      named['lib/source_${index++}.dart'] = source;
    }
    return fromNamedSources(named, pubspecSource: pubspecSource);
  }

  /// Builds a surface from package-relative file paths mapped to Dart source
  /// strings, optionally checking [pubspecSource] for version sync.
  static ContractSurface fromNamedSources(
    Map<String, String> namedSources, {
    String? pubspecSource,
  }) {
    String? name;
    String? version;
    ContractSourceSpan? annotationSpan;
    final versionConstants =
        <String, ({String value, ContractSourceSpan span})>{};
    final sealedRoots = <String, List<String>>{};
    final leaves = <String, List<String>>{};
    final routes = <String, String>{};
    final typedefs = <String, String>{};
    final exports = <String>{};
    final supertypesByClass = <String, List<String>>{};

    final sortedPaths = namedSources.keys.toList()..sort();
    for (final filePath in sortedPaths) {
      final source = namedSources[filePath]!;
      final parsed = parseString(content: source, throwIfDiagnostics: false);
      final unit = parsed.unit;
      final lineInfo = parsed.lineInfo;

      ContractSourceSpan spanFor(AstNode node) {
        final loc = lineInfo.getLocation(node.offset);
        return ContractSourceSpan(
          file: filePath,
          offset: node.offset,
          line: loc.lineNumber,
          column: loc.columnNumber,
          length: node.length,
        );
      }

      for (final directive in unit.directives) {
        if (directive is ExportDirective) {
          final uri = directive.uri.stringValue;
          if (uri != null && uri.isNotEmpty) {
            exports.add(uri);
          }
          continue;
        }
        if (directive is! LibraryDirective) continue;
        for (final annotation in directive.metadata) {
          if (annotation.name.name != 'MicroContract') continue;
          annotationSpan ??= spanFor(annotation);
          final args = annotation.arguments?.arguments ?? const <Argument>[];
          for (final arg in args) {
            if (arg is NamedArgument && arg.name.lexeme == 'version') {
              version = _stringValue(arg.argumentExpression) ?? version;
            } else if (arg is! NamedArgument) {
              name = _stringValue(arg.argumentExpression) ?? name;
            }
          }
        }
      }

      for (final declaration in unit.declarations) {
        if (declaration is GenericTypeAlias) {
          final aliasName = declaration.name.lexeme;
          if (!aliasName.startsWith('_')) {
            final typeParams = declaration.typeParameters?.toSource() ?? '';
            final target = declaration.type.toSource();
            typedefs['$aliasName$typeParams'] = target
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();
          }
          continue;
        }
        if (declaration is FunctionTypeAlias) {
          final aliasName = declaration.name.lexeme;
          if (!aliasName.startsWith('_')) {
            final ret = declaration.returnType?.toSource() ?? 'dynamic';
            final typeParams = declaration.typeParameters?.toSource() ?? '';
            final params = declaration.parameters.toSource();
            typedefs['$aliasName$typeParams'] = '$ret Function$params'
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();
          }
          continue;
        }
        if (declaration is TopLevelVariableDeclaration &&
            declaration.variables.isConst) {
          for (final variable in declaration.variables.variables) {
            final value = _stringValue(variable.initializer);
            if (value != null &&
                variable.name.lexeme.endsWith('ContractVersion')) {
              versionConstants[variable.name.lexeme] = (
                value: value,
                span: spanFor(variable),
              );
            }
          }
        }
        if (declaration is! ClassDeclaration) continue;
        final className = declaration.namePart.typeName.lexeme;

        supertypesByClass[className] = [
          ?declaration.extendsClause?.superclass.name.lexeme,
          ...?declaration.implementsClause?.interfaces.map(
            (t) => t.name.lexeme,
          ),
        ];

        if (declaration.sealedKeyword != null) {
          sealedRoots[className] = <String>[];
        } else if (declaration.finalKeyword != null &&
            declaration.abstractKeyword == null) {
          leaves[className] = _constructorParams(declaration);
        }

        for (final member
            in declaration.body.members.whereType<FieldDeclaration>()) {
          if (!member.isStatic || !member.fields.isConst) continue;
          for (final variable in member.fields.variables) {
            final value = _stringValue(variable.initializer);
            if (value != null) {
              routes['$className.${variable.name.lexeme}'] = value;
            }
          }
        }
      }
    }

    supertypesByClass.forEach((className, supertypes) {
      for (final supertype in supertypes) {
        sealedRoots[supertype]?.add(className);
      }
    });
    for (final members in sealedRoots.values) {
      members.sort();
    }

    final locatedProblems = <ContractProblem>[];
    for (final entry in versionConstants.entries) {
      if (version != null && entry.value.value != version) {
        locatedProblems.add(
          ContractProblem(
            subCode: 'INV-06-VERSION-MISMATCH',
            message:
                '${entry.key} is "${entry.value.value}" but @MicroContract '
                'declares version "$version".',
            span: entry.value.span,
            remediation:
                'Update `${entry.key}` to \'$version\' so it matches '
                '@MicroContract(version: \'$version\').',
          ),
        );
      }
    }

    String? pubspecVersion;
    if (pubspecSource != null) {
      final parsedPubspec = _parsePubspecVersion(pubspecSource);
      if (parsedPubspec != null) {
        pubspecVersion = parsedPubspec.version;
        if (version != null && pubspecVersion != version) {
          locatedProblems.add(
            ContractProblem(
              subCode: 'INV-06-PUBSPEC-VERSION-MISMATCH',
              message:
                  'pubspec.yaml declares version "$pubspecVersion" but '
                  '@MicroContract declares version "$version".',
              span: parsedPubspec.span,
              remediation:
                  'Set `version: $version` in pubspec.yaml (or update '
                  '@MicroContract to match) so pubspec.yaml and @MicroContract stay in sync.',
            ),
          );
        }
      }
    }

    final sortedExports = exports.toList()..sort();

    return ContractSurface(
      name: name,
      version: version,
      pubspecVersion: pubspecVersion,
      sealedRoots: _sortedKeys(sealedRoots),
      leaves: _sortedKeys(leaves),
      routes: _sortedKeys(routes),
      typedefs: _sortedKeys(typedefs),
      exports: sortedExports,
      annotationSpan: annotationSpan,
      problems: [for (final p in locatedProblems) p.message],
      locatedProblems: locatedProblems,
    );
  }

  static ({String version, ContractSourceSpan span})? _parsePubspecVersion(
    String pubspecSource,
  ) {
    final match = RegExp(
      r'^version\s*:\s*["\x27]?([^\s"#\x27]+)["\x27]?',
      multiLine: true,
    ).firstMatch(pubspecSource);
    if (match == null) return null;
    final value = match.group(1);
    if (value == null || value.isEmpty) return null;
    final offset = match.start;
    var line = 1;
    var lastNewline = -1;
    for (var i = 0; i < offset; i++) {
      if (pubspecSource.codeUnitAt(i) == 10) {
        line++;
        lastNewline = i;
      }
    }
    return (
      version: value,
      span: ContractSourceSpan(
        file: 'pubspec.yaml',
        offset: offset,
        line: line,
        column: offset - lastNewline,
        length: match.end - match.start,
      ),
    );
  }

  /// Parses a surface previously written by [toJson].
  factory ContractSurface.fromJson(Map<String, Object?> json) {
    Map<String, List<String>> listMap(Object? raw) => {
      for (final entry in (raw as Map<String, Object?>? ?? const {}).entries)
        entry.key: (entry.value! as List<Object?>).cast<String>(),
    };
    return ContractSurface(
      name: json['name'] as String?,
      version: json['version'] as String?,
      pubspecVersion: json['pubspecVersion'] as String?,
      sealedRoots: listMap(json['sealedRoots']),
      leaves: listMap(json['leaves']),
      routes: (json['routes'] as Map<String, Object?>? ?? const {})
          .cast<String, String>(),
      typedefs: (json['typedefs'] as Map<String, Object?>? ?? const {})
          .cast<String, String>(),
      exports: (json['exports'] as List<Object?>? ?? const []).cast<String>(),
    );
  }

  /// Reads the lock file in [packagePath], or `null` if there is none.
  static ContractSurface? readLock(Directory packagePath) {
    final file = File('${packagePath.path}/$contractLockFileName');
    if (!file.existsSync()) return null;
    final decoded = jsonDecode(file.readAsStringSync());
    return ContractSurface.fromJson(decoded as Map<String, Object?>);
  }

  /// Writes this surface as the lock file of [packagePath].
  void writeLock(Directory packagePath) {
    File('${packagePath.path}/$contractLockFileName').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n',
    );
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'version': version,
    if (pubspecVersion != null) 'pubspecVersion': pubspecVersion,
    'sealedRoots': sealedRoots,
    'leaves': leaves,
    'routes': routes,
    if (typedefs.isNotEmpty) 'typedefs': typedefs,
    if (exports.isNotEmpty) 'exports': exports,
  };

  static List<String> _constructorParams(ClassDeclaration declaration) {
    final constructor = declaration.body.members
        .whereType<ConstructorDeclaration>()
        .where((c) => c.name == null)
        .firstOrNull;
    if (constructor == null) return const [];

    final fieldTypes = <String, String>{
      for (final field
          in declaration.body.members.whereType<FieldDeclaration>())
        if (!field.isStatic)
          for (final variable in field.fields.variables)
            variable.name.lexeme: field.fields.type?.toSource() ?? 'dynamic',
    };

    return [
      for (final param in constructor.parameters.parameters)
        _renderParam(param, fieldTypes),
    ];
  }

  static String _renderParam(
    FormalParameter param,
    Map<String, String> fieldTypes,
  ) {
    final paramName = param.name?.lexeme ?? '';
    final String type = switch (param) {
      RegularFormalParameter(:final type) => type?.toSource() ?? 'dynamic',
      FieldFormalParameter(:final type) =>
        type?.toSource() ?? fieldTypes[paramName] ?? 'dynamic',
      SuperFormalParameter(:final type) => type?.toSource() ?? 'dynamic',
    };
    final signature = '$type $paramName'.replaceAll(RegExp(r'\s+'), ' ');
    if (param.isNamed) {
      return param.isRequired ? '{required $signature}' : '{$signature}';
    }
    return param.isOptional ? '[$signature]' : signature;
  }

  static String? _stringValue(Expression? expression) =>
      expression is SimpleStringLiteral ? expression.value : null;

  static Map<String, V> _sortedKeys<V>(Map<String, V> map) => {
    for (final key in map.keys.toList()..sort()) key: map[key] as V,
  };
}

/// One compatibility-relevant difference between a lock and the current
/// surface.
class ContractChange {
  /// `true` for removals/changes that break consumers (require a major bump),
  /// `false` for additive changes (require at least a minor bump).
  final bool isBreaking;
  final String description;

  const ContractChange.breaking(this.description) : isBreaking = true;
  const ContractChange.additive(this.description) : isBreaking = false;

  @override
  String toString() => description;
}

/// Outcome of comparing a contract against its lock (INV-06).
class ContractDiff {
  final List<ContractChange> changes;

  /// Breaking changes not covered by a major version bump.
  final List<ContractChange> unversionedBreaking;

  /// Additive changes not covered by a minor (or major) version bump.
  final List<ContractChange> unversionedAdditive;

  const ContractDiff._(
    this.changes,
    this.unversionedBreaking,
    this.unversionedAdditive,
  );

  /// Compares [current] against [lock]. A bump to or past
  /// `lockVersion.nextBreaking` (pub semantics, so `0.x` minor bumps count as
  /// breaking) covers every change; a bump to or past `nextMinor` covers
  /// additive changes only.
  factory ContractDiff.compare(ContractSurface lock, ContractSurface current) {
    final changes = <ContractChange>[
      for (final root in lock.sealedRoots.keys)
        if (!current.sealedRoots.containsKey(root))
          ContractChange.breaking('Sealed root $root was removed or unsealed.'),
      for (final root in current.sealedRoots.keys)
        if (!lock.sealedRoots.containsKey(root))
          ContractChange.additive('Sealed root $root was added.'),
      for (final entry in current.sealedRoots.entries)
        for (final leaf in entry.value)
          if (lock.sealedRoots.containsKey(entry.key) &&
              !lock.sealedRoots[entry.key]!.contains(leaf))
            // A new case breaks exhaustive switches in consumers.
            ContractChange.breaking(
              'Sealed root ${entry.key} gained case $leaf.',
            ),
      for (final entry in lock.leaves.entries)
        if (!current.leaves.containsKey(entry.key))
          ContractChange.breaking('Leaf ${entry.key} was removed or renamed.')
        else
          ..._paramChanges(entry.key, entry.value, current.leaves[entry.key]!),
      for (final leaf in current.leaves.keys)
        if (!lock.leaves.containsKey(leaf))
          ContractChange.additive('Leaf $leaf was added.'),
      for (final entry in lock.routes.entries)
        if (!current.routes.containsKey(entry.key))
          ContractChange.breaking('Route constant ${entry.key} was removed.')
        else if (current.routes[entry.key] != entry.value)
          ContractChange.breaking(
            'Route constant ${entry.key} changed from "${entry.value}" to '
            '"${current.routes[entry.key]}".',
          ),
      for (final route in current.routes.keys)
        if (!lock.routes.containsKey(route))
          ContractChange.additive('Route constant $route was added.'),
      for (final entry in lock.typedefs.entries)
        if (!current.typedefs.containsKey(entry.key))
          ContractChange.breaking('Typedef ${entry.key} was removed.')
        else if (current.typedefs[entry.key] != entry.value)
          ContractChange.breaking(
            'Typedef ${entry.key} changed from "${entry.value}" to '
            '"${current.typedefs[entry.key]}".',
          ),
      for (final alias in current.typedefs.keys)
        if (!lock.typedefs.containsKey(alias))
          ContractChange.additive('Typedef $alias was added.'),
      for (final exported in lock.exports)
        if (!current.exports.contains(exported))
          ContractChange.breaking('Export "$exported" was removed.'),
      for (final exported in current.exports)
        if (!lock.exports.contains(exported))
          ContractChange.additive('Export "$exported" was added.'),
    ];

    final lockVersion = _parse(lock.version);
    final currentVersion = _parse(current.version);
    final majorBump =
        lockVersion != null &&
        currentVersion != null &&
        currentVersion >= lockVersion.nextBreaking;
    final minorBump =
        majorBump ||
        (lockVersion != null &&
            currentVersion != null &&
            currentVersion >= lockVersion.nextMinor);

    return ContractDiff._(
      changes,
      [if (!majorBump) ...changes.where((c) => c.isBreaking)],
      [if (!minorBump) ...changes.where((c) => !c.isBreaking)],
    );
  }

  static Iterable<ContractChange> _paramChanges(
    String leaf,
    List<String> before,
    List<String> after,
  ) sync* {
    for (final param in before) {
      if (!after.contains(param)) {
        yield ContractChange.breaking(
          'Leaf $leaf constructor parameter `$param` was removed or changed.',
        );
      }
    }
    for (final param in after) {
      if (before.contains(param)) continue;
      // Optional parameters are source compatible; required ones are not.
      final optional =
          param.startsWith('[') ||
          (param.startsWith('{') && !param.startsWith('{required '));
      yield optional
          ? ContractChange.additive(
              'Leaf $leaf gained optional constructor parameter `$param`.',
            )
          : ContractChange.breaking(
              'Leaf $leaf gained required constructor parameter `$param`.',
            );
    }
  }

  static Version? _parse(String? version) {
    if (version == null) return null;
    try {
      return Version.parse(version);
    } on FormatException {
      return null;
    }
  }
}
