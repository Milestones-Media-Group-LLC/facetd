import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

/// Represents an architectural lint violation.
class MfeLintViolation {
  final String ruleId;
  final String message;
  final int offset;
  final int line;

  /// Warnings are reported but do not fail the scan (e.g. INV-06 additive
  /// contract changes without a minor version bump).
  final bool isWarning;

  MfeLintViolation({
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
/// * **INV-02** — `contracts/*` and `mfe_annotations` are pure Dart: they
///   must not import `package:flutter` or `dart:ui`.
/// * **INV-03** — contract classes implementing `MicroIntent` / `MicroResult`
///   must be `sealed` or `final`, and subclasses of a `sealed` contract class
///   must be `final` or `sealed`, so bus switches stay exhaustive.
/// * **INV-04** — feature MFEs never use raw `Color(...)` / `Colors.*`;
///   visuals are resolved through `MfeDesignTokens`.
/// * **INV-05** — every route builder (`handleRoute` / `onGenerateRoute`) in a
///   feature MFE wraps the mounted route in a `MicroBoundary`.
/// * **INV-06** — a `contracts/*` package whose public surface diverges from
///   its committed `contract.lock.json` must bump its `@MicroContract`
///   version: major for breaking changes, minor for additive ones (warning).
///   Checked per package by [MfeWorkspaceScanner], not per file.
class MfeLinter {
  /// Rule identifiers enforced by this linter, in canonical order.
  static const List<String> ruleIds = <String>[
    'INV-01',
    'INV-02',
    'INV-03',
    'INV-04',
    'INV-05',
    'INV-06',
  ];

  /// Analyzes a Dart source file and returns any architectural violations found.
  ///
  /// [filePath] should be the workspace-root-relative path using forward
  /// slashes (e.g. `features/checkout_mfe/lib/checkout_module.dart`).
  static List<MfeLintViolation> analyzeSource({
    required String filePath,
    required String sourceCode,
  }) {
    final violations = <MfeLintViolation>[];
    final parseResult = parseString(
      content: sourceCode,
      throwIfDiagnostics: false,
    );
    final unit = parseResult.unit;
    final lineInfo = parseResult.lineInfo;

    final visitor = _MfeAstVisitor(
      filePath: _normalizePath(filePath),
      lineInfo: lineInfo,
      violations: violations,
    );
    unit.accept(visitor);

    violations.sort((a, b) => a.offset.compareTo(b.offset));
    return violations;
  }

  static String _normalizePath(String path) => path.replaceAll('\\', '/');
}

/// Describes where a file sits in the workspace layout.
class _FileContext {
  final String filePath;

  _FileContext(this.filePath);

  late final bool isFeatureFile = _segmentIndex('features') != -1;

  /// Under `contracts/` — subject to INV-02 and INV-03.
  late final bool isContractFile = _segmentIndex('contracts') != -1;

  /// Must stay pure Dart (INV-02): `contracts/*` plus `mfe_annotations`.
  late final bool isPureDartFile =
      isContractFile || filePath.contains('mfe_annotations');

  /// The package name of the enclosing feature, e.g. `catalog_mfe` for
  /// `features/catalog_mfe/lib/x.dart`. Null when not under `features/`.
  late final String? featurePackage = _featurePackage();

  late final bool isTokensFile = filePath.contains('.tokens.');

  int _segmentIndex(String segment) {
    final segments = filePath.split('/');
    return segments.indexOf(segment);
  }

  String? _featurePackage() {
    final segments = filePath.split('/');
    final index = segments.indexOf('features');
    if (index == -1 || index + 1 >= segments.length) return null;
    return segments[index + 1];
  }
}

class _MfeAstVisitor extends RecursiveAstVisitor<void> {
  final String filePath;
  final LineInfo lineInfo;
  final List<MfeLintViolation> violations;
  final _FileContext _context;

  _MfeAstVisitor({
    required this.filePath,
    required this.lineInfo,
    required this.violations,
  }) : _context = _FileContext(filePath);

  /// Sealed class names declared in the current compilation unit (INV-03 b).
  final Set<String> _sealedClassNames = <String>{};

  void _report(String ruleId, String message, AstNode node) {
    violations.add(
      MfeLintViolation(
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
          _sealedClassNames.add(declaration.name.lexeme);
        }
      }
    }
    super.visitCompilationUnit(node);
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

    // INV-02: Pure Dart contracts.
    if (_context.isPureDartFile) {
      if (uri.startsWith('package:flutter') || uri.startsWith('dart:ui')) {
        _report(
          'INV-02',
          'Pure Dart contract violated: contracts must not import "$uri".',
          node,
        );
      }
    }

    super.visitImportDirective(node);
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    // INV-03: Sealed contract hierarchies.
    if (_context.isContractFile) {
      final className = node.name.lexeme;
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
    }
    super.visitClassDeclaration(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    // INV-05: Route builders must wrap routes in MicroBoundary.
    if (_context.isFeatureFile) {
      final name = node.name.lexeme;
      if (name == 'handleRoute' || name == 'onGenerateRoute') {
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
      }
    }
    super.visitMethodDeclaration(node);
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
              'projected onto MfeDesignTokens.',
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
              'projected onto MfeDesignTokens.',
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
              'projected onto MfeDesignTokens.',
          node,
        );
      }
    }
    super.visitPrefixedIdentifier(node);
  }

  static bool _isContractMarker(String name) =>
      name == 'MicroIntent' || name == 'MicroResult';

  static String _packageNameOf(String packageUri) {
    final withoutScheme = packageUri.substring('package:'.length);
    final slash = withoutScheme.indexOf('/');
    return slash == -1 ? withoutScheme : withoutScheme.substring(0, slash);
  }
}

/// Visits a route-builder body looking for any `MicroBoundary` construction.
class _MicroBoundaryFinder extends RecursiveAstVisitor<void> {
  bool found = false;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.constructorName.type.name.lexeme == 'MicroBoundary') {
      found = true;
      return;
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // Unresolved AST: `MicroBoundary(...)` without `new`/`const` parses as a
    // method invocation; `MicroBoundary<I, R>(...)` carries type arguments.
    if (node.methodName.name == 'MicroBoundary') {
      found = true;
      return;
    }
    super.visitMethodInvocation(node);
  }
}
