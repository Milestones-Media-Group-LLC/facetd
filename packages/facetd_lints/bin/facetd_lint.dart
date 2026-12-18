/// Command-line entry point for the MFE architectural linter.
///
/// Usage:
///
/// ```sh
/// dart run facetd_lints:facetd_lint [root-dir] [--quiet] [--disable=<rules>] [--roots=<dirs>] [--json | --sarif | --introspect]
/// dart run facetd_lints:facetd_lint [root-dir] [--roots=<dirs>] --update-contract-locks
/// ```
///
/// `--disable` omits comma-separated invariant IDs (e.g. `INV-04,INV-08`).
/// `--roots` overrides the top-level directories scanned (defaults to
/// `apps,packages,contracts,features`).
/// `--update-contract-locks` rewrites `contract.lock.json` from the current
/// contract sources (INV-06 baseline) instead of linting.
/// `--json` emits deterministic machine-readable JSON diagnostics.
/// `--sarif` emits SARIF v2.1.0 for GitHub Code Scanning / IDE integration.
/// `--introspect` emits the unified AST introspection JSON schema over
/// contracts, graph descriptors, and Mermaid topology.
///
/// Exit codes: `0` when the workspace is clean, `1` when violations exist,
/// `2` when the workspace root cannot be located or arguments are invalid.
library;

import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';

const int exitClean = 0;
const int exitViolations = 1;
const int exitNoRoot = 2;

const String _usage =
    'Usage: facetd_lint [root-dir] [--quiet] '
    '[--disable=<rules>] [--roots=<dirs>] [--deferred-packages=<patterns>] '
    '[--json | --sarif | --introspect | --update-contract-locks]';

const Set<String> _coreInvariants = <String>{'INV-01', 'INV-02', 'INV-07'};

void main(List<String> arguments) {
  var quiet = false;
  var updateLocks = false;
  var jsonOutput = false;
  var sarifOutput = false;
  var introspectOutput = false;
  final disabledRules = <String>{};
  final customRoots = <String>{};
  final deferredPatterns = <String>[];
  final positional = <String>[];

  Never failUsage(String message) {
    stderr.writeln('facetd_lint: $message');
    stderr.writeln(_usage);
    exit(exitNoRoot);
  }

  List<String> parseCommaList(String flag, String rawValue) {
    final items = rawValue
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (items.isEmpty) {
      failUsage('$flag requires a non-empty comma-separated value.');
    }
    return items;
  }

  String normalizeRoot(String raw) {
    var value = raw.replaceAll('\\', '/').trim();
    while (value.startsWith('/')) {
      value = value.substring(1);
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  for (var i = 0; i < arguments.length; i++) {
    final arg = arguments[i];
    if (arg == '--quiet') {
      quiet = true;
    } else if (arg == '--update-contract-locks') {
      updateLocks = true;
    } else if (arg == '--json') {
      jsonOutput = true;
    } else if (arg == '--sarif') {
      sarifOutput = true;
    } else if (arg == '--introspect') {
      introspectOutput = true;
    } else if (arg == '--disable') {
      if (i + 1 >= arguments.length || arguments[i + 1].startsWith('--')) {
        failUsage(
          '--disable requires a rule list (e.g. --disable=INV-04,INV-08).',
        );
      }
      for (final rule in parseCommaList('--disable', arguments[++i])) {
        disabledRules.add(rule.toUpperCase());
      }
    } else if (arg.startsWith('--disable=')) {
      final raw = arg.substring('--disable='.length);
      for (final rule in parseCommaList('--disable', raw)) {
        disabledRules.add(rule.toUpperCase());
      }
    } else if (arg == '--roots') {
      if (i + 1 >= arguments.length || arguments[i + 1].startsWith('--')) {
        failUsage(
          '--roots requires a directory list (e.g. --roots=packages,apps).',
        );
      }
      final roots = parseCommaList(
        '--roots',
        arguments[++i],
      ).map(normalizeRoot).where((r) => r.isNotEmpty).toList();
      if (roots.isEmpty) {
        failUsage('--roots requires at least one non-empty directory name.');
      }
      customRoots.addAll(roots);
    } else if (arg.startsWith('--roots=')) {
      final raw = arg.substring('--roots='.length);
      final roots = parseCommaList(
        '--roots',
        raw,
      ).map(normalizeRoot).where((r) => r.isNotEmpty).toList();
      if (roots.isEmpty) {
        failUsage('--roots requires at least one non-empty directory name.');
      }
      customRoots.addAll(roots);
    } else if (arg == '--deferred-packages') {
      if (i + 1 >= arguments.length || arguments[i + 1].startsWith('--')) {
        failUsage(
          '--deferred-packages requires a pattern list '
          '(e.g. --deferred-packages=mfe_*).',
        );
      }
      deferredPatterns.addAll(
        parseCommaList('--deferred-packages', arguments[++i]),
      );
    } else if (arg.startsWith('--deferred-packages=')) {
      final raw = arg.substring('--deferred-packages='.length);
      deferredPatterns.addAll(parseCommaList('--deferred-packages', raw));
    } else if (arg.startsWith('-')) {
      failUsage('unknown option: $arg');
    } else {
      positional.add(arg);
    }
  }

  final validRules = FacetdLinter.ruleIds.toSet();
  final invalidRules =
      disabledRules.where((rule) => !validRules.contains(rule)).toList()
        ..sort();
  if (invalidRules.isNotEmpty) {
    failUsage(
      'unknown rule id(s): ${invalidRules.join(', ')}. '
      'Valid rules: ${FacetdLinter.ruleIds.join(', ')}.',
    );
  }

  final modeCount = [
    updateLocks,
    jsonOutput,
    sarifOutput,
    introspectOutput,
  ].where((enabled) => enabled).length;
  if (positional.length > 1 || modeCount > 1) {
    stderr.writeln(_usage);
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
    if (located == null && !jsonOutput && !sarifOutput && !introspectOutput) {
      stderr.writeln(
        'facetd_lint: could not locate a workspace root (pubspec.yaml with a '
        '`workspace:` key) above ${Directory.current.path}; '
        'falling back to the current directory.',
      );
    }
    root = located ?? Directory.current;
  }

  final config = FacetdWorkspaceScanner.loadWorkspaceConfig(root);
  final configuredRoots = config.roots
      .map(normalizeRoot)
      .where((r) => r.isNotEmpty)
      .toList();
  final roots = customRoots.isNotEmpty
      ? customRoots.toList()
      : (configuredRoots.isNotEmpty
            ? configuredRoots
            : FacetdWorkspaceScanner.defaultRoots);

  if (!_looksLikeWorkspace(root, roots)) {
    stderr.writeln(
      'facetd_lint: ${root.absolute.path} does not contain any of '
      '${roots.join(', ')}.',
    );
    exit(exitNoRoot);
  }

  final disabledCore = disabledRules.where(_coreInvariants.contains).toList()
    ..sort();
  if (disabledCore.isNotEmpty &&
      !quiet &&
      !jsonOutput &&
      !sarifOutput &&
      !introspectOutput) {
    stderr.writeln(
      'Warning: disabling ${disabledCore.join(', ')} weakens core '
      'MFE isolation or deferred-loading guarantees.',
    );
  }

  if (updateLocks) {
    for (final path in FacetdWorkspaceScanner.updateContractLocks(
      root,
      roots: roots,
    )) {
      if (!quiet) stdout.writeln('Updated $path/$contractLockFileName');
    }
    exit(exitClean);
  }

  if (introspectOutput) {
    final snapshot = FacetdWorkspaceIntrospection.scan(root, roots: roots);
    stdout.write(snapshot.renderJson());
    exit(exitClean);
  }

  final report = FacetdWorkspaceScanner.scan(
    root,
    roots: roots,
    disabledRules: disabledRules,
    deferredPackagePatterns: deferredPatterns,
  );

  if (jsonOutput) {
    stdout.write(report.renderJson());
    exit(report.isClean ? exitClean : exitViolations);
  }

  if (sarifOutput) {
    stdout.write(report.renderSarif());
    exit(report.isClean ? exitClean : exitViolations);
  }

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

bool _looksLikeWorkspace(Directory root, List<String> roots) => roots.any(
  (name) =>
      Directory('${root.path}${Platform.pathSeparator}$name').existsSync(),
);
