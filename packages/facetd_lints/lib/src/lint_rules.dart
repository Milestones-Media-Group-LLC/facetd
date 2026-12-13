import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

import 'graph_descriptor_surface.dart';

/// Represents an architectural lint violation.
class FacetdLintViolation {
  final String ruleId;
  final String message;
  final int offset;
  final int line;

  /// Warnings are reported but do not fail the scan (e.g. INV-06 additive
  /// contract changes without a minor version bump).
  final bool isWarning;

  FacetdLintViolation({
    required this.ruleId,
    required this.message,
    required this.offset,
    required this.line,
    this.isWarning = false,
  });

  @override
  String toString() =>
      '[$ruleId${isWarning ? ' warning' : ''}] Line $line: $message';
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
/// * **INV-02** — `contracts/*` and `facetd_annotations` are pure Dart: they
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
///   `facetd_annotations` and `*_contract`, and has unique node ids. A mount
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
  ];

  /// Analyzes a Dart source file and returns any architectural violations found.
  ///
  /// [filePath] should be the workspace-root-relative path using forward
  /// slashes (e.g. `features/checkout_mfe/lib/checkout_module.dart`).
  ///
  /// [deferredMfePackages] names `*_mfe` packages that ship a
  /// `*.descriptor.g.dart`. The workspace scanner fills this in. An import of
  /// one of those packages must be `deferred` unless it is the descriptor
  /// library, a same-package import, or a test/sandbox file.
  static List<FacetdLintViolation> analyzeSource({
    required String filePath,
    required String sourceCode,
    Set<String> deferredMfePackages = const {},
  }) {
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
    );
    unit.accept(visitor);

    if (GraphDescriptorSurface.isDescriptorPath(normalized)) {
      violations.addAll(_descriptorShapeViolations(sourceCode));
    }

    violations.sort((a, b) => a.offset.compareTo(b.offset));
    return violations;
  }

  static String _normalizePath(String path) => path.replaceAll('\\', '/');
}

/// `true` when [uri] may appear in a `*.descriptor.g.dart` library.
///
/// Allowed: `package:facetd_annotations/...` and `package:<name>_contract/...`.
bool descriptorImportAllowed(String uri) {
  if (uri.startsWith('package:facetd_annotations/')) return true;
  if (!uri.startsWith('package:')) return false;
  return _packageNameOf(uri).endsWith('_contract');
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
          message: 'Non-literal descriptor: $problem',
          offset: 0,
          line: 1,
        ),
  ];

  final seen = <String>{};
  for (final node in surface.nodes) {
    final id = node.id;
    if (id == null || seen.add(id)) continue;
    violations.add(
      FacetdLintViolation(
        ruleId: 'INV-07',
        message: 'IdClash: node "$id" is declared more than once.',
        offset: 0,
        line: _lineOf(sourceCode, "id: '$id'"),
      ),
    );
  }
  return violations;
}

int _lineOf(String source, String needle) {
  final index = source.indexOf(needle);
  if (index < 0) return 1;
  var line = 1;
  for (var i = 0; i < index; i++) {
    if (source.codeUnitAt(i) == 10) line++;
  }
  return line;
}

/// Describes where a file sits in the workspace layout.
class _FileContext {
  final String filePath;

  _FileContext(this.filePath);

  static const Set<String> _pureDartPackages = <String>{
    'facetd_annotations',
    'facetd',
    'facetd_tokens_core',
    'facetd_tokens_jaspr',
    'facetd_ui',
    'facetd_ui_jaspr',
    'facetd_jaspr',
    'facetd_jaspr_codegen',
  };

  late final bool isFeatureFile = _segmentIndex('features') != -1;

  /// Under `contracts/` — subject to INV-02 and INV-03.
  late final bool isContractFile = _segmentIndex('contracts') != -1;

  /// Package directory name immediately under `contracts/`, `features/`,
  /// `packages/`, or `apps/`.
  late final String? workspacePackage = _resolveWorkspacePackage();

  /// Must stay pure Dart (INV-02): `contracts/*`, pure-Dart packages,
  /// `*_feature`, `*_jaspr_mfe`, and `*_jaspr`. Excludes Flutter packages
  /// (`facetd_ui_flutter`, `*_flutter_mfe`, `*_flutter`).
  late final bool isPureDartFile =
      isContractFile || _isPureDartPackage(workspacePackage);

  /// The package name of the enclosing feature, e.g. `catalog_mfe` for
  /// `features/catalog_mfe/lib/x.dart`. Null when not under `features/`.
  late final String? featurePackage = _featurePackage();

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
    final segments = filePath.replaceAll('\\', '/').split('/');
    const roots = <String>{'contracts', 'features', 'packages', 'apps'};
    for (var i = segments.length - 2; i >= 0; i--) {
      if (roots.contains(segments[i])) {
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
  final _FileContext _context;

  _FacetdAstVisitor({
    required this.filePath,
    required this.lineInfo,
    required this.violations,
    required this.deferredMfePackages,
  }) : _context = _FileContext(filePath);

  /// Sealed class names declared in the current compilation unit (INV-03 b).
  final Set<String> _sealedClassNames = <String>{};

  /// Sealed classes that are a `MicroNodeAddress` root, or extend one.
  final Set<String> _addressRoots = <String>{};

  void _report(String ruleId, String message, AstNode node) {
    violations.add(
      FacetdLintViolation(
        ruleId: ruleId,
        message: message,
        offset: node.offset,
        line: lineInfo.getLocation(node.offset).lineNumber,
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
      if (importedPackage.endsWith('_mfe') &&
          importedPackage != featurePackage) {
        _report(
          'INV-01',
          'Cross-MFE import detected: "$uri". Communication must occur '
              'strictly via contracts over MicroContractBus.',
          node,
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
      );
    }

    if (_context.isDescriptorFile) {
      if (node.deferredKeyword != null || node.combinators.isNotEmpty) {
        _report(
          'INV-07',
          'Descriptor import whitelist: "$uri" must be a plain import of '
              'facetd_annotations or a *_contract library.',
          node,
        );
      } else if (uri.isEmpty || !descriptorImportAllowed(uri)) {
        _report(
          'INV-07',
          'Descriptor import whitelist: "$uri" is not package:facetd_annotations '
              'or a *_contract library.',
          node,
        );
      }
    } else if (uri.startsWith('package:')) {
      final importedPackage = _packageNameOf(uri);
      final eagerChunk =
          deferredMfePackages.contains(importedPackage) &&
          !uri.endsWith('.descriptor.g.dart') &&
          node.deferredKeyword == null &&
          !_context.allowsEagerMfeImport &&
          importedPackage != featurePackage;
      if (eagerChunk) {
        _report(
          'INV-07',
          'Non-deferred MFE import: "$uri". UI MFE libraries are loaded with '
              '`deferred as`; only *.descriptor.g.dart is imported eagerly.',
          node,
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
        );
      }
    } else if (_isLegacyBundledUiUri(uri)) {
      _report(
        'INV-08',
        'Legacy bundled Material/Cupertino export "$uri" is disallowed. '
            'Use package:material_ui/material_ui.dart or '
            'package:cupertino_ui/cupertino_ui.dart instead.',
        node,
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
          );
        }
        if (!_hasNodeId(node)) {
          _report(
            'INV-03',
            "Address leaf '$className' must declare static const String nodeId.",
            node,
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
      );
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    // INV-04: Zero raw color literals in MFEs.
    if (_context.isFeatureFile && !_context.isTokensFile) {
      final typeName = node.constructorName.type.name.lexeme;
      if (typeName == 'Color') {
        _report(
          'INV-04',
          'Raw Color literal detected in feature MFE. State must be '
              'projected onto FacetdDesignTokens.',
          node,
        );
      }
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // INV-04: Zero raw color literals in MFEs (unresolved AST, no `new`/`const`).
    if (_context.isFeatureFile && !_context.isTokensFile) {
      if (node.methodName.name == 'Color') {
        _report(
          'INV-04',
          'Raw Color literal detected in feature MFE. State must be '
              'projected onto FacetdDesignTokens.',
          node,
        );
      }
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    // INV-04: Zero raw Colors.* in MFEs.
    if (_context.isFeatureFile && !_context.isTokensFile) {
      if (node.prefix.name == 'Colors') {
        _report(
          'INV-04',
          'Raw Colors.* constant detected in feature MFE. State must be '
              'projected onto FacetdDesignTokens.',
          node,
        );
      }
    }
    super.visitPrefixedIdentifier(node);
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
