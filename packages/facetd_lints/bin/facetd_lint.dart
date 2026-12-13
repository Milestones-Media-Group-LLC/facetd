/// Command-line entry point for the MFE architectural linter.
///
/// Usage:
///
/// ```sh
/// dart run packages/facetd_lints/bin/facetd_lint.dart [root-dir] [--quiet]
/// dart run packages/facetd_lints/bin/facetd_lint.dart --update-contract-locks
/// ```
///
/// `--update-contract-locks` rewrites `contracts/*/contract.lock.json` from
/// the current contract sources (INV-06 baseline) instead of linting.
///
/// Exit codes: `0` when the workspace is clean, `1` when violations exist,
/// `2` when the workspace root cannot be located.
library;

import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';

const int exitClean = 0;
const int exitViolations = 1;
const int exitNoRoot = 2;

void main(List<String> arguments) {
  final quiet = arguments.contains('--quiet');
  final updateLocks = arguments.contains('--update-contract-locks');
  final positional = arguments.where((a) => !a.startsWith('--')).toList();

  if (positional.length > 1) {
    stderr.writeln(
      'Usage: facetd_lint [root-dir] [--quiet] [--update-contract-locks]',
    );
    exit(exitNoRoot);
  }

  final Directory root;
  if (positional.isNotEmpty) {
    root = Directory(positional.single);
    if (!root.existsSync()) {
      stderr.writeln('facetd_lint: directory not found: ${root.path}');
      exit(exitNoRoot);
    }
  } else {
    final located = FacetdWorkspaceScanner.locateWorkspaceRoot(
      Directory.current,
    );
    if (located == null) {
      stderr.writeln(
        'facetd_lint: could not locate a workspace root (pubspec.yaml with a '
        '`workspace:` key) above ${Directory.current.path}; '
        'falling back to the current directory.',
      );
    }
    root = located ?? Directory.current;
  }

  if (!_looksLikeWorkspace(root)) {
    stderr.writeln(
      'facetd_lint: ${root.absolute.path} does not contain any of '
      '${FacetdWorkspaceScanner.defaultRoots.join(', ')}.',
    );
    exit(exitNoRoot);
  }

  if (updateLocks) {
    for (final path in FacetdWorkspaceScanner.updateContractLocks(root)) {
      if (!quiet) stdout.writeln('Updated $path/$contractLockFileName');
    }
    exit(exitClean);
  }

  final report = FacetdWorkspaceScanner.scan(root);

  if (!quiet) {
    stdout.writeln('Scanning ${report.rootPath}');
    stdout.writeln();
    if (!report.isClean) {
      stdout.write(report.renderViolations());
      stdout.writeln();
    }
  }
  stdout.write(report.renderSummaryTable());

  exit(report.isClean ? exitClean : exitViolations);
}

bool _looksLikeWorkspace(Directory root) => FacetdWorkspaceScanner.defaultRoots
    .any((name) => Directory('${root.path}/$name').existsSync());
