import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:pub_semver/pub_semver.dart';

/// Name of the committed snapshot written next to a contract's `pubspec.yaml`.
const String contractLockFileName = 'contract.lock.json';

/// The public, compatibility-relevant surface of a `contracts/*` package,
/// rebuilt from the unresolved AST of its `lib/` sources.
///
/// Only syntactic shape is captured: the `@MicroContract(name, version:)`
/// library annotation, `sealed` roots with the leaves that extend them, the
/// unnamed constructor parameters of every `final` leaf class and the
/// `static const String` route constants (keyed `Class.field`). Types are
/// compared as normalized source text.
class ContractSurface {
  /// Contract name from `@MicroContract`, or `null` when unannotated.
  final String? name;

  /// Semantic version from `@MicroContract(version:)`.
  final String? version;

  /// Sealed root class → sorted names of the classes that extend/implement it.
  final Map<String, List<String>> sealedRoots;

  /// Final leaf class → its unnamed constructor parameters in declaration
  /// order, rendered as e.g. `{required String cartId}` or `[int count]`.
  final Map<String, List<String>> leaves;

  /// `Class.field` → value of every `static const String` constant.
  final Map<String, String> routes;

  /// Problems found while extracting (e.g. a `*ContractVersion` constant that
  /// disagrees with the annotation).
  final List<String> problems;

  const ContractSurface({
    required this.name,
    required this.version,
    required this.sealedRoots,
    required this.leaves,
    required this.routes,
    this.problems = const [],
  });

  /// Whether the package declares a `@MicroContract` library annotation.
  bool get isVersioned => name != null && version != null;

  /// Extracts the surface of the contract package at [packagePath] from every
  /// non-generated `.dart` file under its `lib/`.
  static ContractSurface extract(Directory packagePath) {
    final libDir = Directory('${packagePath.path}/lib');
    final sources = <String>[];
    if (libDir.existsSync()) {
      final files =
          libDir
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()
              .where(
                (f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'),
              )
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      sources.addAll(files.map((f) => f.readAsStringSync()));
    }
    return fromSources(sources);
  }

  /// Builds a surface from raw Dart [sources] (one string per library file).
  static ContractSurface fromSources(Iterable<String> sources) {
    String? name;
    String? version;
    final versionConstants = <String, String>{};
    final sealedRoots = <String, List<String>>{};
    final leaves = <String, List<String>>{};
    final routes = <String, String>{};
    final supertypesByClass = <String, List<String>>{};

    for (final source in sources) {
      final unit = parseString(content: source, throwIfDiagnostics: false).unit;

      for (final directive in unit.directives.whereType<LibraryDirective>()) {
        for (final annotation in directive.metadata) {
          if (annotation.name.name != 'MicroContract') continue;
          final args = annotation.arguments?.arguments ?? const <Expression>[];
          for (final arg in args) {
            if (arg is NamedExpression && arg.name.label.name == 'version') {
              version = _stringValue(arg.expression) ?? version;
            } else if (arg is! NamedExpression) {
              name = _stringValue(arg) ?? name;
            }
          }
        }
      }

      for (final declaration in unit.declarations) {
        if (declaration is TopLevelVariableDeclaration &&
            declaration.variables.isConst) {
          for (final variable in declaration.variables.variables) {
            final value = _stringValue(variable.initializer);
            if (value != null &&
                variable.name.lexeme.endsWith('ContractVersion')) {
              versionConstants[variable.name.lexeme] = value;
            }
          }
        }
        if (declaration is! ClassDeclaration) continue;
        final className = declaration.name.lexeme;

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
            in declaration.members.whereType<FieldDeclaration>()) {
          if (!member.isStatic || !member.fields.isConst) continue;
          for (final variable in member.fields.variables) {
            final value = _stringValue(variable.initializer);
            if (value != null)
              routes['$className.${variable.name.lexeme}'] = value;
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

    final problems = <String>[
      for (final entry in versionConstants.entries)
        if (version != null && entry.value != version)
          '${entry.key} is "${entry.value}" but @MicroContract declares '
              'version "$version".',
    ];

    return ContractSurface(
      name: name,
      version: version,
      sealedRoots: _sortedKeys(sealedRoots),
      leaves: _sortedKeys(leaves),
      routes: _sortedKeys(routes),
      problems: problems,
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
      sealedRoots: listMap(json['sealedRoots']),
      leaves: listMap(json['leaves']),
      routes: (json['routes'] as Map<String, Object?>? ?? const {})
          .cast<String, String>(),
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
    'sealedRoots': sealedRoots,
    'leaves': leaves,
    'routes': routes,
  };

  static List<String> _constructorParams(ClassDeclaration declaration) {
    final constructor = declaration.members
        .whereType<ConstructorDeclaration>()
        .where((c) => c.name == null)
        .firstOrNull;
    if (constructor == null) return const [];

    final fieldTypes = <String, String>{
      for (final field in declaration.members.whereType<FieldDeclaration>())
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
    final inner = param is DefaultFormalParameter ? param.parameter : param;
    final paramName = inner.name?.lexeme ?? '';
    final String type = switch (inner) {
      SimpleFormalParameter(:final type) => type?.toSource() ?? 'dynamic',
      FieldFormalParameter(:final type) =>
        type?.toSource() ?? fieldTypes[paramName] ?? 'dynamic',
      SuperFormalParameter(:final type) => type?.toSource() ?? 'dynamic',
      _ => inner.toSource(),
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
