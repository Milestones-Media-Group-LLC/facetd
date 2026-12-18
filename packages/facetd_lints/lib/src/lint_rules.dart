import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

import 'graph_descriptor_surface.dart';

/// Represents an architectural lint violation.
class FacetdLintViolation {
  final String ruleId;

  /// Granular machine-readable sub-code (e.g. `INV-07-DANGLING-ADDRESS`).
  final String? subCode;

  final String message;
  final int offset;
  final int line;

  /// 1-based column number in the source file.
  final int column;

  /// Character length of the highlighted span (`0` when point-located).
  final int length;

  /// Structured, actionable remediation guidance for humans and AI agents.
  final String? remediation;

  /// Warnings are reported but do not fail the scan (e.g. INV-06 additive
  /// contract changes without a minor version bump).
  final bool isWarning;

  FacetdLintViolation({
    required this.ruleId,
    this.subCode,
    required this.message,
    required this.offset,
    required this.line,
    this.column = 1,
    this.length = 0,
    this.remediation,
    this.isWarning = false,
  });

  /// Canonical sub-code, falling back to [ruleId] when none was specified.
  String get effectiveSubCode => subCode ?? ruleId;

  /// Serializes this violation into a deterministic JSON object.
  Map<String, Object?> toJson({String? file}) => {
    'file': ?file,
    'ruleId': ruleId,
    'subCode': effectiveSubCode,
    'severity': isWarning ? 'warning' : 'error',
    'message': message,
    'offset': offset,
    'line': line,
    'column': column,
    'length': length,
    'remediation': ?remediation,
  };

  @override
  String toString() =>
      '[$ruleId${isWarning ? ' warning' : ''}] Line $line: $message';
}

/// Enforcement mode for INV-04 (raw `Color(...)` / `Colors.*` checks in
/// feature MFEs).
enum Inv04Mode {
  /// Enforce INV-04 strictly (default), suppressing only usages matched by
  /// [Inv04Config.allowlist].
  strict,

  /// Opt out of INV-04 (for incremental brownfield theme migrations).
  off,
}

/// Configuration for INV-04 (zero raw color literals in feature MFEs).
class Inv04Config {
  /// Whether INV-04 is enforced (`strict`) or opted out (`off`).
  final Inv04Mode mode;

  /// Custom theme-token wrapper names (classes, functions, methods) or file
  /// path globs allowed to reference raw `Color(...)` / `Colors.*`.
  final List<String> allowlist;

  const Inv04Config({this.mode = Inv04Mode.strict, this.allowlist = const []});

  /// `true` when INV-04 diagnostics should be emitted.
  bool get isEnabled => mode != Inv04Mode.off;
}

/// Linter engine enforcing the architectural invariants of the MFE workspace.
///
/// All rules operate on the *unresolved* AST produced by [parseString], so
/// they rely on file paths (root-relative, forward-slash separated) and on
/// syntactic shape rather than on resolved element information.
///
/// * **INV-01** — `features/<pkg>_mfe` never imports another `*_mfe`
///   package. Cross-MFE communication goes through `contracts/*` over the
///   `MicroContractBus`.
/// * **INV-02** — `contracts/*` and `facetd_core` are pure Dart: they
///   must not import `package:flutter` or `dart:ui`.
/// * **INV-03** — contract classes implementing `MicroIntent` / `MicroResult`
///   / `MicroNodeAddress` must be `sealed` or `final`, and subclasses of a
///   `sealed` contract class must be `final` or `sealed`, so switches stay
///   exhaustive. A `final` address leaf must be a `const` class with
///   `static const String nodeId`.
/// * **INV-04** — feature MFEs never use raw `Color(...)` / `Colors.*`;
///   visuals are resolved through `FacetdDesignTokens`.
/// * **INV-05** — every route builder (`buildPage`) in a
///   feature MFE wraps the mounted route in a `MicroBoundary`.
/// * **INV-06** — a `contracts/*` package whose public surface diverges from
///   its committed `contract.lock.json` must bump its `@MicroContract`
///   version: major for breaking changes, minor for additive ones (warning).
///   Address `nodeId` constants and typed constructor params are part of
///   that surface. Checked per package by [FacetdWorkspaceScanner], not per file.
/// * **INV-07** — `*.descriptor.g.dart` is scanner-literal, imports only
///   `facetd_core` and `*_contract`, and has unique node ids. A mount
///   `addressId` must be a contract `nodeId` (DanglingAddress; workspace
///   scan). Outside its own package, a UI MFE (one that ships a descriptor)
///   is imported `deferred as`, except `*.descriptor.g.dart`.
/// * **INV-08** — Flutter packages, features, and apps must import the
///   separated Material/Cupertino UI libraries (`package:material_ui/material_ui.dart`,
///   `package:cupertino_ui/cupertino_ui.dart`) rather than legacy bundled
///   `package:flutter/material.dart` or `package:flutter/cupertino.dart`.
class FacetdLinter {
  /// Rule identifiers enforced by this linter, in canonical order.
  static const List<String> ruleIds = <String>[
    'INV-01',
    'INV-02',
    'INV-03',
    'INV-04',
    'INV-05',
    'INV-06',
    'INV-07',
    'INV-08',
    'INV-09',
  ];

  static const Set<String> _defaultScanRoots = <String>{
    'apps',
    'packages',
    'contracts',
    'features',
  };

  /// Analyzes a Dart source file and returns any architectural violations found.
  ///
  /// [filePath] should be the workspace-root-relative path using forward
  /// slashes (e.g. `features/checkout_mfe/lib/checkout_module.dart`).
  ///
  /// [deferredMfePackages] names `*_mfe` packages that ship a
  /// `*.descriptor.g.dart`. The workspace scanner fills this in. An import of
  /// one of those packages must be `deferred` unless it is the descriptor
  /// library, a same-package import, or a test/sandbox file.
  ///
  /// [featureMfePackages] names additional packages configured as feature MFEs
  /// (e.g. via `facetd.yaml` `mfe_packages` or `deferred_packages`) so INV-01,
  /// INV-04, INV-05, and INV-09 apply even outside `features/*_mfe`.
  ///
  /// [contractPackages] names additional packages configured as contracts
  /// (e.g. via `facetd.yaml` `contract_packages`) so INV-02, INV-03, and
  /// descriptor import checks apply outside `contracts/*_contract`.
  ///
  /// [inv04Config] controls INV-04 opt-out mode and custom token wrapper
  /// allowlists.
  ///
  /// Rules whose IDs appear in [disabledRules] (case-insensitive) are omitted
  /// from the returned violations. [scanRoots] overrides the top-level
  /// directories used to resolve package boundaries.
  static List<FacetdLintViolation> analyzeSource({
    required String filePath,
    required String sourceCode,
    Set<String> deferredMfePackages = const {},
    Set<String> featureMfePackages = const {},
    Set<String> contractPackages = const {},
    Inv04Config inv04Config = const Inv04Config(),
    Set<String> disabledRules = const {},
    Set<String> scanRoots = _defaultScanRoots,
  }) {
    final normalizedDisabled = <String>{
      for (final rule in disabledRules) rule.trim().toUpperCase(),
    };
    final violations = <FacetdLintViolation>[];
    final parseResult = parseString(
      content: sourceCode,
      throwIfDiagnostics: false,
    );
    final unit = parseResult.unit;
    final lineInfo = parseResult.lineInfo;
    final normalized = _normalizePath(filePath);

    final visitor = _FacetdAstVisitor(
      filePath: normalized,
      lineInfo: lineInfo,
      violations: violations,
      deferredMfePackages: deferredMfePackages,
      featureMfePackages: featureMfePackages,
      contractPackages: contractPackages,
      inv04Config: inv04Config,
      scanRoots: scanRoots,
    );
    unit.accept(visitor);

    if (GraphDescriptorSurface.isDescriptorPath(normalized)) {
      violations.addAll(_descriptorShapeViolations(sourceCode));
    }

    if (normalizedDisabled.isNotEmpty) {
      violations.removeWhere((v) => normalizedDisabled.contains(v.ruleId));
    }

    violations.sort((a, b) => a.offset.compareTo(b.offset));
    return violations;
  }

  static String _normalizePath(String path) => path.replaceAll('\\', '/');
}

/// `true` when [uri] may appear in a `*.descriptor.g.dart` library.
///
/// Allowed: `package:facetd_core/...`, `package:<name>_contract/...`, and any
/// package listed in [contractPackages].
bool descriptorImportAllowed(
  String uri, {
  Set<String> contractPackages = const {},
}) {
  if (uri.startsWith('package:facetd_core/')) return true;
  if (!uri.startsWith('package:')) return false;
  final pkg = _packageNameOf(uri);
  return pkg.endsWith('_contract') || contractPackages.contains(pkg);
}

/// Problems the import visitor already reports, so the shape pass skips them.
const _importProblemPrefixes = <String>[
  'Deferred imports',
  'Import combinators',
  'Import URI',
];

List<FacetdLintViolation> _descriptorShapeViolations(String sourceCode) {
  final surface = GraphDescriptorSurface.fromSources([sourceCode]);
  final violations = <FacetdLintViolation>[
    for (final problem in surface.problems)
      if (!_importProblemPrefixes.any(problem.startsWith))
        FacetdLintViolation(
          ruleId: 'INV-07',
          subCode: 'INV-07-NON-LITERAL-DESCRIPTOR',
          message: 'Non-literal descriptor: $problem',
          offset: 0,
          line: 1,
          column: 1,
          length: 0,
          remediation:
              'Keep *.descriptor.g.dart generated from build_runner using only '
              'const literals, dotted enums, and spec constructors.',
        ),
  ];

  final seen = <String>{};
  for (final node in surface.nodes) {
    final id = node.id;
    if (id == null || seen.add(id)) continue;
    final needle = "id: '$id'";
    final firstIndex = sourceCode.indexOf(needle);
    final span = _spanOf(
      sourceCode,
      needle,
      startFrom: firstIndex >= 0 ? firstIndex + needle.length : 0,
    );
    violations.add(
      FacetdLintViolation(
        ruleId: 'INV-07',
        subCode: 'INV-07-ID-CLASH',
        message: 'IdClash: node "$id" is declared more than once.',
        offset: span.offset,
        line: span.line,
        column: span.column,
        length: span.length,
        remediation:
            'Assign a unique `@MicroRoute(..., id: ...)` to each route node in '
            'this descriptor and re-run `dart run melos run codegen`.',
      ),
    );
  }
  return violations;
}

({int offset, int line, int column, int length}) _spanOf(
  String source,
  String needle, {
  int startFrom = 0,
}) {
  var index = source.indexOf(needle, startFrom);
  if (index < 0 && startFrom > 0) {
    index = source.indexOf(needle);
  }
  if (index < 0) return (offset: 0, line: 1, column: 1, length: 0);
  var line = 1;
  var lastNewline = -1;
  for (var i = 0; i < index; i++) {
    if (source.codeUnitAt(i) == 10) {
      line++;
      lastNewline = i;
    }
  }
  final column = index - lastNewline;
  return (offset: index, line: line, column: column, length: needle.length);
}

/// Describes where a file sits in the workspace layout.
class _FileContext {
  final String filePath;
  final Set<String> scanRoots;
  final Set<String> featureMfePackages;
  final Set<String> contractPackages;

  _FileContext(
    this.filePath, {
    this.scanRoots = FacetdLinter._defaultScanRoots,
    this.featureMfePackages = const {},
    this.contractPackages = const {},
  });

  static const Set<String> _pureDartPackages = <String>{
    'facetd_core',
    'facetd_runtime',
    'facetd_tokens_core',
    'facetd_tokens_jaspr',
    'facetd_ui',
    'facetd_ui_jaspr',
    'facetd_jaspr',
    'facetd_jaspr_codegen',
  };

  late final bool isFeatureFile =
      _segmentIndex('features') != -1 ||
      (workspacePackage?.endsWith('_mfe') ?? false) ||
      (workspacePackage != null &&
          featureMfePackages.contains(workspacePackage));

  /// Under `contracts/` (or a `*_contract` / configured contract package
  /// under custom roots) — subject to INV-02 and INV-03.
  late final bool isContractFile =
      _segmentIndex('contracts') != -1 ||
      (workspacePackage?.endsWith('_contract') ?? false) ||
      (workspacePackage != null && contractPackages.contains(workspacePackage));

  /// Package directory name immediately under any configured scan root.
  late final String? workspacePackage = _resolveWorkspacePackage();

  /// Must stay pure Dart (INV-02): `contracts/*`, pure-Dart packages,
  /// `*_feature`, `*_jaspr_mfe`, and `*_jaspr`. Excludes Flutter packages
  /// (`facetd_ui_flutter`, `*_flutter_mfe`, `*_flutter`).
  late final bool isPureDartFile =
      isContractFile || _isPureDartPackage(workspacePackage);

  /// The package name of the enclosing feature, e.g. `catalog_mfe` for
  /// `features/catalog_mfe/lib/x.dart`. Null when not in a feature package.
  late final String? featurePackage =
      _featurePackage() ?? (isFeatureFile ? workspacePackage : null);

  late final bool isTokensFile = filePath.contains('.tokens.');

  late final bool isDescriptorFile = GraphDescriptorSurface.isDescriptorPath(
    filePath,
  );

  /// Tests and sandboxes load an MFE on purpose. The shipping graph does not.
  late final bool allowsEagerMfeImport =
      filePath.split('/').contains('test') ||
      filePath.endsWith('.sandbox.g.dart');

  int _segmentIndex(String segment) {
    final segments = filePath.split('/');
    return segments.indexOf(segment);
  }

  String? _resolveWorkspacePackage() {
    final normalized = filePath.replaceAll('\\', '/');
    for (final rootName in scanRoots) {
      final prefix = '$rootName/';
      if (normalized.startsWith(prefix)) {
        final rest = normalized.substring(prefix.length);
        final slash = rest.indexOf('/');
        final candidate = slash == -1 ? rest : rest.substring(0, slash);
        if (candidate.isNotEmpty) return candidate;
      }
    }
    final segments = normalized.split('/');
    for (var i = segments.length - 2; i >= 0; i--) {
      if (scanRoots.contains(segments[i])) {
        final candidate = segments[i + 1];
        return candidate.isEmpty ? null : candidate;
      }
    }
    return null;
  }

  static bool _isPureDartPackage(String? pkg) {
    if (pkg == null) return false;
    if (_pureDartPackages.contains(pkg)) return true;
    return pkg.endsWith('_jaspr_mfe') ||
        pkg.endsWith('_feature') ||
        pkg.endsWith('_jaspr');
  }

  String? _featurePackage() {
    final segments = filePath.split('/');
    final index = segments.indexOf('features');
    if (index == -1 || index + 1 >= segments.length) return null;
    return segments[index + 1];
  }
}

class _FacetdAstVisitor extends RecursiveAstVisitor<void> {
  final String filePath;
  final LineInfo lineInfo;
  final List<FacetdLintViolation> violations;
  final Set<String> deferredMfePackages;
  final Set<String> featureMfePackages;
  final Set<String> contractPackages;
  final Inv04Config inv04Config;
  final _FileContext _context;
  late final List<RegExp> _inv04AllowlistPatterns = [
    for (final raw in inv04Config.allowlist)
      if (raw.trim().isNotEmpty)
        _globToRegExp(raw.trim().replaceAll('\\', '/')),
  ];

  _FacetdAstVisitor({
    required this.filePath,
    required this.lineInfo,
    required this.violations,
    required this.deferredMfePackages,
    required this.featureMfePackages,
    required this.contractPackages,
    required this.inv04Config,
    required Set<String> scanRoots,
  }) : _context = _FileContext(
         filePath,
         scanRoots: scanRoots,
         featureMfePackages: featureMfePackages,
         contractPackages: contractPackages,
       );

  /// Sealed class names declared in the current compilation unit (INV-03 b).
  final Set<String> _sealedClassNames = <String>{};

  /// Sealed classes that are a `MicroNodeAddress` root, or extend one.
  final Set<String> _addressRoots = <String>{};

  void _report(
    String ruleId,
    String message,
    AstNode node, {
    String? subCode,
    String? remediation,
  }) {
    final loc = lineInfo.getLocation(node.offset);
    violations.add(
      FacetdLintViolation(
        ruleId: ruleId,
        subCode: subCode,
        message: message,
        offset: node.offset,
        line: loc.lineNumber,
        column: loc.columnNumber,
        length: node.length,
        remediation: remediation,
      ),
    );
  }

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (_context.isContractFile) {
      for (final declaration in node.declarations) {
        if (declaration is ClassDeclaration &&
            declaration.sealedKeyword != null) {
          _sealedClassNames.add(declaration.namePart.typeName.lexeme);
        }
      }
      _addressRoots.addAll(_addressRootsIn(node));
    }
    super.visitCompilationUnit(node);
  }

  Set<String> _addressRootsIn(CompilationUnit node) {
    final classes = node.declarations.whereType<ClassDeclaration>().toList();
    final roots = <String>{};
    var changed = true;
    while (changed) {
      changed = false;
      for (final declaration in classes) {
        if (declaration.sealedKeyword == null) continue;
        final name = declaration.namePart.typeName.lexeme;
        if (roots.contains(name)) continue;
        final implementsAddress =
            declaration.implementsClause?.interfaces.any(
              (type) => type.name.lexeme == 'MicroNodeAddress',
            ) ??
            false;
        final parent = declaration.extendsClause?.superclass.name.lexeme;
        if (implementsAddress || (parent != null && roots.contains(parent))) {
          roots.add(name);
          changed = true;
        }
      }
    }
    return roots;
  }

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = node.uri.stringValue ?? '';

    // INV-01: Zero cross-MFE imports.
    final featurePackage = _context.featurePackage;
    if (featurePackage != null && uri.startsWith('package:')) {
      final importedPackage = _packageNameOf(uri);
      final isTargetMfe =
          importedPackage.endsWith('_mfe') ||
          featureMfePackages.contains(importedPackage);
      if (isTargetMfe && importedPackage != featurePackage) {
        _report(
          'INV-01',
          'Cross-MFE import detected: "$uri". Communication must occur '
              'strictly via contracts over MicroContractBus.',
          node,
          subCode: 'INV-01-CROSS-MFE-IMPORT',
          remediation:
              'Remove the import of "$importedPackage" and communicate through '
              'a pure-Dart `contracts/*_contract` package over MicroContractBus.',
        );
      }
    }

    // INV-02: Pure Dart contracts & packages.
    if (_context.isPureDartFile) {
      if (_isDisallowedInPureDart(uri)) {
        _report(
          'INV-02',
          'Pure Dart contract violated: contracts must not import "$uri".',
          node,
          subCode: 'INV-02-FLUTTER-IMPORT',
          remediation:
              'Remove the Flutter/UI import "$uri" from this pure-Dart package '
              'and move Flutter-specific code to a Flutter adapter package.',
        );
      }
    } else if (_isLegacyBundledUiUri(uri)) {
      // INV-08: Use separated UI libraries (material_ui / cupertino_ui).
      _report(
        'INV-08',
        'Legacy bundled Material/Cupertino import "$uri" is disallowed. '
            'Use package:material_ui/material_ui.dart or '
            'package:cupertino_ui/cupertino_ui.dart instead.',
        node,
        subCode: 'INV-08-LEGACY-UI-IMPORT',
        remediation: uri.contains('cupertino')
            ? "Replace with `import 'package:cupertino_ui/cupertino_ui.dart';`."
            : "Replace with `import 'package:material_ui/material_ui.dart';`.",
      );
    }

    if (_context.isDescriptorFile) {
      if (node.deferredKeyword != null || node.combinators.isNotEmpty) {
        _report(
          'INV-07',
          'Descriptor import whitelist: "$uri" must be a plain import of '
              'facetd_core or a *_contract library.',
          node,
          subCode: 'INV-07-DISALLOWED-DESCRIPTOR-IMPORT',
          remediation:
              'Remove `deferred`/combinators from this descriptor import and '
              'regenerate via `dart run melos run codegen`.',
        );
      } else if (uri.isEmpty ||
          !descriptorImportAllowed(uri, contractPackages: contractPackages)) {
        _report(
          'INV-07',
          'Descriptor import whitelist: "$uri" is not package:facetd_core '
              'or a *_contract library.',
          node,
          subCode: 'INV-07-DISALLOWED-DESCRIPTOR-IMPORT',
          remediation:
              'Only import `package:facetd_core/...` or `package:*_contract/...` '
              'inside `*.descriptor.g.dart`.',
        );
      }
    } else if (uri.startsWith('package:')) {
      final importedPackage = _packageNameOf(uri);
      final eagerChunk =
          deferredMfePackages.contains(importedPackage) &&
          !uri.endsWith('.descriptor.g.dart') &&
          node.deferredKeyword == null &&
          !_context.allowsEagerMfeImport &&
          importedPackage != featurePackage &&
          importedPackage != _context.workspacePackage;
      if (eagerChunk) {
        _report(
          'INV-07',
          'Non-deferred MFE import: "$uri". UI MFE libraries are loaded with '
              '`deferred as`; only *.descriptor.g.dart is imported eagerly.',
          node,
          subCode: 'INV-07-NON-DEFERRED-IMPORT',
          remediation:
              "Change to `import '$uri' deferred as $importedPackage;` or "
              'import its `*.descriptor.g.dart` file if only metadata is needed.',
        );
      }
    }

    super.visitImportDirective(node);
  }

  @override
  void visitExportDirective(ExportDirective node) {
    final uri = node.uri.stringValue ?? '';
    if (_context.isPureDartFile) {
      if (_isDisallowedInPureDart(uri)) {
        _report(
          'INV-02',
          'Pure Dart contract violated: contracts must not export "$uri".',
          node,
          subCode: 'INV-02-FLUTTER-EXPORT',
          remediation:
              'Remove the Flutter/UI export "$uri" from this pure-Dart package.',
        );
      }
    } else if (_isLegacyBundledUiUri(uri)) {
      _report(
        'INV-08',
        'Legacy bundled Material/Cupertino export "$uri" is disallowed. '
            'Use package:material_ui/material_ui.dart or '
            'package:cupertino_ui/cupertino_ui.dart instead.',
        node,
        subCode: 'INV-08-LEGACY-UI-EXPORT',
        remediation: uri.contains('cupertino')
            ? "Replace with `export 'package:cupertino_ui/cupertino_ui.dart';`."
            : "Replace with `export 'package:material_ui/material_ui.dart';`.",
      );
    }
    super.visitExportDirective(node);
  }

  static bool _isDisallowedInPureDart(String uri) =>
      uri.startsWith('package:flutter') ||
      uri.startsWith('package:material_ui') ||
      uri.startsWith('package:cupertino_ui') ||
      uri.startsWith('dart:ui');

  static bool _isLegacyBundledUiUri(String uri) =>
      uri == 'package:flutter/material.dart' ||
      uri == 'package:flutter/cupertino.dart' ||
      uri.startsWith('package:flutter/src/material/') ||
      uri.startsWith('package:flutter/src/cupertino/');

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    // INV-03: Sealed contract hierarchies.
    if (_context.isContractFile) {
      final className = node.namePart.typeName.lexeme;
      final isSealedOrFinal =
          node.sealedKeyword != null || node.finalKeyword != null;

      if (!isSealedOrFinal) {
        final implementsContractMarker =
            node.implementsClause?.interfaces.any(
              (type) => _isContractMarker(type.name.lexeme),
            ) ??
            false;
        final extendsSealedClass =
            node.extendsClause != null &&
            _sealedClassNames.contains(
              node.extendsClause!.superclass.name.lexeme,
            );

        if (implementsContractMarker || extendsSealedClass) {
          _report(
            'INV-03',
            "Contract class '$className' must be sealed or final so "
                'MicroContractBus switches stay exhaustive.',
            node,
            subCode: 'INV-03-UNSEALED-CONTRACT',
            remediation:
                "Mark `$className` as `sealed class` (for roots) or `final class` (for leaves).",
          );
        }
      }

      final implementsAddress =
          node.implementsClause?.interfaces.any(
            (type) => type.name.lexeme == 'MicroNodeAddress',
          ) ??
          false;
      if (implementsAddress && node.sealedKeyword == null) {
        _report(
          'INV-03',
          "Address class '$className' must be a sealed root. Final leaves "
              'extend that root.',
          node,
          subCode: 'INV-03-UNSEALED-ADDRESS-ROOT',
          remediation:
              "Change `$className` to `sealed class $className implements MicroNodeAddress`.",
        );
      }

      final parent = node.extendsClause?.superclass.name.lexeme;
      if (node.finalKeyword != null &&
          parent != null &&
          _addressRoots.contains(parent)) {
        if (!_hasConstConstructor(node)) {
          _report(
            'INV-03',
            "Address leaf '$className' must have a const constructor.",
            node,
            subCode: 'INV-03-NON-CONST-ADDRESS',
            remediation: "Add a `const $className(...)` constructor.",
          );
        }
        if (!_hasNodeId(node)) {
          _report(
            'INV-03',
            "Address leaf '$className' must declare static const String nodeId.",
            node,
            subCode: 'INV-03-MISSING-NODE-ID',
            remediation:
                "Add `static const String nodeId = '<contract>.<route>';` to `$className`.",
          );
        }
      }
    }
    super.visitClassDeclaration(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    // INV-05: Route builders must wrap routes in MicroBoundary.
    if (_context.isFeatureFile) {
      final name = node.name.lexeme;
      if (name == 'buildPage') {
        final finder = _MicroBoundaryFinder();
        node.body.accept(finder);
        if (!finder.found) {
          _report(
            'INV-05',
            "Route builder '$name' must wrap every mounted MFE route in "
                'MicroBoundary.',
            node,
            subCode: 'INV-05-MISSING-MICRO-BOUNDARY',
            remediation: 'Wrap the returned route subtree in `MicroBoundary(scope: scope.createChildScope(), child: ...)`.',
          );
        }
      } else if (name == 'builders' && node.isGetter) {
        _checkBuildersBody(node.body, node);
      }
    }
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    // INV-05: Route builders map must wrap every route entry in MicroBoundary.
    if (_context.isFeatureFile) {
      for (final variable in node.fields.variables) {
        if (variable.name.lexeme == 'builders') {
          final initializer = variable.initializer;
          if (initializer != null) {
            _checkBuildersExpression(initializer, variable);
          }
        }
      }
    }
    super.visitFieldDeclaration(node);
  }

  void _checkBuildersBody(FunctionBody body, AstNode reportTarget) {
    if (body is ExpressionFunctionBody) {
      _checkBuildersExpression(body.expression, reportTarget);
      return;
    }
    if (body is BlockFunctionBody) {
      final returnFinder = _ReturnExpressionFinder();
      body.accept(returnFinder);
      if (returnFinder.expressions.isNotEmpty) {
        for (final expr in returnFinder.expressions) {
          _checkBuildersExpression(expr, reportTarget);
        }
        return;
      }
    }
    final finder = _MicroBoundaryFinder();
    body.accept(finder);
    if (!finder.found) {
      _report(
        'INV-05',
        "Route builder 'builders' must wrap every mounted MFE route in "
            'MicroBoundary.',
        reportTarget,
        subCode: 'INV-05-MISSING-MICRO-BOUNDARY',
        remediation: 'Wrap every route in `builders` with `MicroBoundary(scope: scope.createChildScope(), child: ...)`.',
      );
    }
  }

  void _checkBuildersExpression(Expression expression, AstNode reportTarget) {
    if (expression is SetOrMapLiteral) {
      if (expression.elements.isEmpty) return;
      for (final element in expression.elements) {
        if (element is MapLiteralEntry) {
          final finder = _MicroBoundaryFinder();
          element.value.accept(finder);
          if (!finder.found) {
            _report(
              'INV-05',
              "Route builder 'builders' entry must wrap every mounted MFE "
                  'route in MicroBoundary.',
              element,
              subCode: 'INV-05-MISSING-MICRO-BOUNDARY',
              remediation: 'Wrap this `builders` map entry in `MicroBoundary(scope: scope.createChildScope(), child: ...)`.',
            );
          }
        }
      }
      return;
    }
    final finder = _MicroBoundaryFinder();
    expression.accept(finder);
    if (!finder.found) {
      _report(
        'INV-05',
        "Route builder 'builders' must wrap every mounted MFE route in "
            'MicroBoundary.',
        reportTarget,
        subCode: 'INV-05-MISSING-MICRO-BOUNDARY',
        remediation: 'Wrap every route in `builders` with `MicroBoundary(scope: scope.createChildScope(), child: ...)`.',
      );
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    // INV-04: Zero raw color literals in MFEs.
    if (_shouldCheckInv04(node)) {
      final typeName = node.constructorName.type.name.lexeme;
      if (typeName == 'Color') {
        _report(
          'INV-04',
          'Raw Color literal detected in feature MFE. State must be '
              'projected onto FacetdDesignTokens.',
          node,
          subCode: 'INV-04-RAW-COLOR-LITERAL',
          remediation: 'Replace raw `Color(...)` with `context.tokens.resolveSurface(SurfaceToken.<role>)`.',
        );
      }
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // INV-04: Zero raw color literals in MFEs (unresolved AST, no `new`/`const`).
    if (_shouldCheckInv04(node)) {
      if (node.methodName.name == 'Color') {
        _report(
          'INV-04',
          'Raw Color literal detected in feature MFE. State must be '
              'projected onto FacetdDesignTokens.',
          node,
          subCode: 'INV-04-RAW-COLOR-LITERAL',
          remediation: 'Replace raw `Color(...)` with `context.tokens.resolveSurface(SurfaceToken.<role>)`.',
        );
      }
    }

    // INV-09: Disallow direct Navigator.pushNamed calls inside feature MFEs.
    if (_context.isFeatureFile &&
        !_context.allowsEagerMfeImport &&
        _isNavigatorPushNamed(node)) {
      _report(
        'INV-09',
        'Direct Navigator.pushNamed call detected in feature MFE. '
            'Route navigation must go through MicroNavigation / MicroRouterDelegate.',
        node,
        subCode: 'INV-09-NAVIGATOR-PUSH-NAMED',
        remediation:
            'Replace `Navigator.pushNamed(...)` with `MicroNavigation.of(context).push(...)` '
            'using typed contract route constants or addresses.',
      );
    }

    super.visitMethodInvocation(node);
  }

  static bool _isNavigatorPushNamed(MethodInvocation node) {
    if (node.methodName.name != 'pushNamed') return false;
    final target = node.target;
    if (target is SimpleIdentifier && target.name == 'Navigator') {
      return true;
    }
    if (target is MethodInvocation &&
        target.target is SimpleIdentifier &&
        (target.target! as SimpleIdentifier).name == 'Navigator' &&
        (target.methodName.name == 'of' ||
            target.methodName.name == 'maybeOf')) {
      return true;
    }
    return false;
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    // INV-04: Zero raw Colors.* in MFEs.
    if (_shouldCheckInv04(node)) {
      if (node.prefix.name == 'Colors') {
        _report(
          'INV-04',
          'Raw Colors.* constant detected in feature MFE. State must be '
              'projected onto FacetdDesignTokens.',
          node,
          subCode: 'INV-04-RAW-COLORS-CONST',
          remediation: 'Replace `Colors.*` with `context.tokens.resolveSurface(SurfaceToken.<role>)`.',
        );
      }
    }
    super.visitPrefixedIdentifier(node);
  }

  bool _shouldCheckInv04(AstNode node) =>
      _context.isFeatureFile &&
      !_context.isTokensFile &&
      inv04Config.isEnabled &&
      !_isAllowedByInv04(node);

  bool _isAllowedByInv04(AstNode node) {
    if (_inv04AllowlistPatterns.isEmpty) return false;
    final slash = filePath.lastIndexOf('/');
    final baseName = slash == -1 ? filePath : filePath.substring(slash + 1);
    if (_matchesInv04Allowlist(filePath) || _matchesInv04Allowlist(baseName)) {
      return true;
    }

    AstNode? current = node.parent;
    while (current != null) {
      if (current is InstanceCreationExpression) {
        final typeName = current.constructorName.type.name.lexeme;
        final ctorName = current.constructorName.name?.name;
        if (_matchesInv04Allowlist(typeName) ||
            (ctorName != null &&
                _matchesInv04Allowlist('$typeName.$ctorName'))) {
          return true;
        }
      } else if (current is MethodInvocation) {
        final methodName = current.methodName.name;
        final target = current.target?.toSource();
        if (_matchesInv04Allowlist(methodName) ||
            (target != null &&
                (_matchesInv04Allowlist(target) ||
                    _matchesInv04Allowlist('$target.$methodName')))) {
          return true;
        }
      } else if (current is ClassDeclaration) {
        if (_matchesInv04Allowlist(current.namePart.typeName.lexeme)) {
          return true;
        }
      } else if (current is MixinDeclaration) {
        if (_matchesInv04Allowlist(current.name.lexeme)) return true;
      } else if (current is ExtensionDeclaration) {
        final extName = current.name?.lexeme;
        if (extName != null && _matchesInv04Allowlist(extName)) return true;
      } else if (current is FunctionDeclaration) {
        if (_matchesInv04Allowlist(current.name.lexeme)) return true;
      } else if (current is MethodDeclaration) {
        if (_matchesInv04Allowlist(current.name.lexeme)) return true;
      }
      current = current.parent;
    }
    return false;
  }

  bool _matchesInv04Allowlist(String candidate) =>
      _inv04AllowlistPatterns.any((pattern) => pattern.hasMatch(candidate));

  static RegExp _globToRegExp(String pattern) {
    final buffer = StringBuffer('^');
    for (var i = 0; i < pattern.length; i++) {
      final ch = pattern[i];
      if (ch == '*') {
        buffer.write('.*');
      } else if (ch == '?') {
        buffer.write('.');
      } else {
        buffer.write(RegExp.escape(ch));
      }
    }
    buffer.write(r'$');
    return RegExp(buffer.toString());
  }

  static bool _isContractMarker(String name) =>
      name == 'MicroIntent' ||
      name == 'MicroResult' ||
      name == 'MicroNodeAddress';

  static bool _hasConstConstructor(ClassDeclaration node) => node.body.members
      .whereType<ConstructorDeclaration>()
      .any((constructor) => constructor.constKeyword != null);

  static bool _hasNodeId(ClassDeclaration node) {
    for (final member in node.body.members.whereType<FieldDeclaration>()) {
      if (!member.isStatic || !member.fields.isConst) continue;
      for (final variable in member.fields.variables) {
        if (variable.name.lexeme == 'nodeId') return true;
      }
    }
    return false;
  }
}

String _packageNameOf(String packageUri) {
  final withoutScheme = packageUri.substring('package:'.length);
  final slash = withoutScheme.indexOf('/');
  return slash == -1 ? withoutScheme : withoutScheme.substring(0, slash);
}

/// Visits a route-builder body looking for any `MicroBoundary` or
/// `JasprMicroBoundary` construction.
class _MicroBoundaryFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  static bool _isBoundaryName(String name) =>
      name == 'MicroBoundary' || name == 'JasprMicroBoundary';

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (_isBoundaryName(node.constructorName.type.name.lexeme)) {
      found = true;
      return;
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // Unresolved AST: `MicroBoundary(...)` without `new`/`const` parses as a
    // method invocation; `MicroBoundary<I, R>(...)` carries type arguments.
    if (_isBoundaryName(node.methodName.name)) {
      found = true;
      return;
    }
    super.visitMethodInvocation(node);
  }
}

/// Collects return expressions directly belonging to a getter body without
/// descending into nested closures or local functions.
class _ReturnExpressionFinder extends RecursiveAstVisitor<void> {
  final List<Expression> expressions = <Expression>[];

  @override
  void visitReturnStatement(ReturnStatement node) {
    final expr = node.expression;
    if (expr != null) expressions.add(expr);
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {}
}
