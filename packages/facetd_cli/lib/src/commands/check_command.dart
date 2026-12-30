import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:facetd_lints/facetd_lints.dart';

/// `facetd check [dir] [--json] [--sarif] [--update-locks]`
///
/// Delegates directly to [FacetdWorkspaceScanner] in `packages/facetd_lints`
/// with zero duplicated AST logic.
final class CheckCommand extends Command<int> {
  final StringSink out;
  final StringSink err;

  @override
  String get name => 'check';

  @override
  String get description =>
      'Verify Facetd architectural invariants (INV-01..INV-08) or update contract locks.';

  @override
  String get invocation => 'facetd check [dir] [options]';

  CheckCommand({required this.out, required this.err}) {
    argParser
      ..addFlag(
        'json',
        negatable: false,
        help: 'Emit machine-readable JSON diagnostics.',
      )
      ..addFlag(
        'sarif',
        negatable: false,
        help: 'Emit SARIF v2.1.0 diagnostics.',
      )
      ..addFlag(
        'update-locks',
        negatable: false,
        help: 'Regenerate contract.lock.json files from current contract sources.',
      )
      ..addFlag(
        'quiet',
        abbr: 'q',
        negatable: false,
        help: 'Suppress non-essential output.',
      )
      ..addOption(
        'disable',
        help: 'Comma-separated invariant IDs to disable (e.g. INV-04,INV-08).',
      )
      ..addOption(
        'roots',
        help: 'Comma-separated top-level directories to scan.',
      )
      ..addOption(
        'deferred-packages',
        help: 'Comma-separated package patterns requiring deferred imports.',
      );
  }

  @override
  Future<int> run() async {
    final results = argResults!;
    final jsonOutput = results.flag('json');
    final sarifOutput = results.flag('sarif');
    final updateLocks = results.flag('update-locks');
    final quiet = results.flag('quiet');

    final modeCount = [
      jsonOutput,
      sarifOutput,
      updateLocks,
    ].where((enabled) => enabled).length;
    if (modeCount > 1) {
      err.writeln(
        'facetd check: --json, --sarif, and --update-locks are mutually exclusive.',
      );
      return 2;
    }

    final positional = results.rest;
    if (positional.length > 1) {
      err.writeln('facetd check: expected at most one workspace directory.');
      return 2;
    }

    final disabledRules = <String>{};
    final rawDisable = results.option('disable');
    if (rawDisable != null && rawDisable.trim().isNotEmpty) {
      for (final item in rawDisable.split(',')) {
        final trimmed = item.trim().toUpperCase();
        if (trimmed.isNotEmpty) disabledRules.add(trimmed);
      }
    }
    final validRules = FacetdLinter.ruleIds.toSet();
    final invalid = disabledRules.where((r) => !validRules.contains(r)).toList()
      ..sort();
    if (invalid.isNotEmpty) {
      err.writeln(
        'facetd check: unknown rule id(s): ${invalid.join(', ')}. '
        'Valid rules: ${FacetdLinter.ruleIds.join(', ')}.',
      );
      return 2;
    }

    final rawRoots = results.option('roots');
    final roots = (rawRoots != null && rawRoots.trim().isNotEmpty)
        ? rawRoots
              .split(',')
              .map((r) => r.trim().replaceAll('\\', '/'))
              .where((r) => r.isNotEmpty)
              .toList()
        : FacetdWorkspaceScanner.defaultRoots;

    final rawDeferred = results.option('deferred-packages');
    final deferredPatterns =
        (rawDeferred != null && rawDeferred.trim().isNotEmpty)
        ? rawDeferred
              .split(',')
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .toList()
        : const <String>[];

    final Directory root;
    if (positional.isNotEmpty) {
      root = Directory(positional.single);
      if (!root.existsSync()) {
        err.writeln('facetd check: directory not found: ${root.path}');
        return 2;
      }
    } else {
      root =
          FacetdWorkspaceScanner.locateWorkspaceRoot(Directory.current) ??
          Directory.current;
    }

    if (updateLocks) {
      for (final path in FacetdWorkspaceScanner.updateContractLocks(
        root,
        roots: roots,
      )) {
        if (!quiet) out.writeln('Updated $path/$contractLockFileName');
      }
      return 0;
    }

    final report = FacetdWorkspaceScanner.scan(
      root,
      roots: roots,
      disabledRules: disabledRules,
      deferredPackagePatterns: deferredPatterns,
    );

    if (jsonOutput) {
      out.write(report.renderJson());
      return report.isClean ? 0 : 1;
    }

    if (sarifOutput) {
      out.write(report.renderSarif());
      return report.isClean ? 0 : 1;
    }

    if (!quiet) {
      out.writeln('Scanning ${report.rootPath}');
      out.writeln();
      if (!report.isClean) {
        out.write(report.renderViolations());
        out.writeln();
      }
    }
    out.write(report.renderSummaryTable());
    return report.isClean ? 0 : 1;
  }
}
