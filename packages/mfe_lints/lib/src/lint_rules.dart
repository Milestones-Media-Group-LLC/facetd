import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// Represents an architectural lint violation.
class MfeLintViolation {
  final String ruleId;
  final String message;
  final int offset;
  final int line;

  MfeLintViolation({
    required this.ruleId,
    required this.message,
    required this.offset,
    required this.line,
  });

  @override
  String toString() => '[$ruleId] Line $line: $message';
}

/// Linter engine enforcing architectural invariants (INV-01, INV-02, INV-04).
class MfeLinter {
  /// Analyzes a Dart source file and returns any architectural violations found.
  static List<MfeLintViolation> analyzeSource({
    required String filePath,
    required String sourceCode,
  }) {
    final violations = <MfeLintViolation>[];
    final parseResult = parseString(content: sourceCode, throwIfDiagnostics: false);
    final unit = parseResult.unit;
    final lineInfo = parseResult.lineInfo;

    final visitor = _MfeAstVisitor(
      filePath: filePath,
      lineInfo: lineInfo,
      violations: violations,
    );
    unit.accept(visitor);

    return violations;
  }
}

class _MfeAstVisitor extends RecursiveAstVisitor<void> {
  final String filePath;
  final dynamic lineInfo;
  final List<MfeLintViolation> violations;

  _MfeAstVisitor({
    required this.filePath,
    required this.lineInfo,
    required this.violations,
  });

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = node.uri.stringValue ?? '';

    // INV-01: Zero cross-MFE imports
    // If this file is inside features/ or is an MFE, it must never import another feature MFE.
    final isFeatureFile = filePath.contains('features/') || filePath.endsWith('_mfe');
    if (isFeatureFile) {
      if (uri.startsWith('package:') && uri.endsWith('_mfe.dart') && !filePath.contains(uri.split('/')[0].replaceAll('package:', ''))) {
        final line = lineInfo.getLocation(node.offset).lineNumber as int;
        violations.add(MfeLintViolation(
          ruleId: 'INV-01',
          message: 'Cross-MFE import detected: "$uri". Communication must occur strictly via contracts.',
          offset: node.offset,
          line: line,
        ));
      }
    }

    // INV-02: Pure Dart contracts
    // Contracts and mfe_annotations must never import package:flutter or dart:ui
    final isContract = filePath.contains('contracts/') || filePath.contains('mfe_annotations');
    if (isContract) {
      if (uri.startsWith('package:flutter') || uri.startsWith('dart:ui')) {
        final line = lineInfo.getLocation(node.offset).lineNumber as int;
        violations.add(MfeLintViolation(
          ruleId: 'INV-02',
          message: 'Pure Dart contract violated: contracts must not import "$uri".',
          offset: node.offset,
          line: line,
        ));
      }
    }

    super.visitImportDirective(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    // INV-04: Zero raw color literals in MFEs
    final isFeatureFile = filePath.contains('features/');
    if (isFeatureFile) {
      final typeName = node.constructorName.type.toSource();
      if (typeName == 'Color' && !filePath.contains('.tokens.')) {
        final line = lineInfo.getLocation(node.offset).lineNumber as int;
        violations.add(MfeLintViolation(
          ruleId: 'INV-04',
          message: 'Raw Color literal detected in feature MFE. State must be projected onto MfeDesignTokens.',
          offset: node.offset,
          line: line,
        ));
      }
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    // INV-04: Zero raw color literals in MFEs (unresolved AST)
    final isFeatureFile = filePath.contains('features/');
    if (isFeatureFile) {
      if (node.methodName.name == 'Color' && !filePath.contains('.tokens.')) {
        final line = lineInfo.getLocation(node.offset).lineNumber as int;
        violations.add(MfeLintViolation(
          ruleId: 'INV-04',
          message: 'Raw Color literal detected in feature MFE. State must be projected onto MfeDesignTokens.',
          offset: node.offset,
          line: line,
        ));
      }
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    // INV-04: Zero raw Colors.* in MFEs
    final isFeatureFile = filePath.contains('features/');
    if (isFeatureFile) {
      if (node.prefix.name == 'Colors' && !filePath.contains('.tokens.')) {
        final line = lineInfo.getLocation(node.offset).lineNumber as int;
        violations.add(MfeLintViolation(
          ruleId: 'INV-04',
          message: 'Raw Colors.* constant detected in feature MFE. State must be projected onto MfeDesignTokens.',
          offset: node.offset,
          line: line,
        ));
      }
    }
    super.visitPrefixedIdentifier(node);
  }
}
