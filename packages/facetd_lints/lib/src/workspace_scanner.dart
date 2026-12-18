import 'dart:convert';
import 'dart:io';

import 'contract_surface.dart';
import 'graph_descriptor_surface.dart';
import 'lint_rules.dart';

/// Lint results for a single file that contains at least one violation.
class FacetdLintFileResult {
  /// Path relative to the workspace root, using forward slashes.
  final String path;

  /// Violations found in [path], sorted by source offset.
  final List<FacetdLintViolation> violations;

  const FacetdLintFileResult({required this.path, required this.violations});
}

/// Aggregated result of an [FacetdWorkspaceScanner.scan] run.
class FacetdLintReport {
  /// Absolute path of the scanned workspace root.
  final String rootPath;

  /// Number of `.dart` files that were parsed and analyzed.
  final int filesScanned;

  /// Only the files that produced at least one violation.
  final List<FacetdLintFileResult> files;

  /// Wall-clock time taken by the scan.
  final Duration elapsed;

  /// Rules disabled for this scan (uppercase IDs such as `INV-04`).
  final Set<String> disabledRules;

  const FacetdLintReport({
    required this.rootPath,
    required this.filesScanned,
    required this.files,
    required this.elapsed,
    this.disabledRules = const {},
  });

  List<String> get _activeRuleIds => [
    for (final id in FacetdLinter.ruleIds)
      if (!disabledRules.contains(id)) id,
  ];

  /// Violation counts (warnings excluded) keyed by active rule id.
  Map<String, int> get countsByRule {
    final counts = <String, int>{for (final id in _activeRuleIds) id: 0};
    for (final file in files) {
      for (final violation in file.violations) {
        if (violation.isWarning) continue;
        counts.update(violation.ruleId, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return counts;
  }

  /// Total number of violations (warnings excluded) across all files.
  int get totalViolations => files.fold(
    0,
    (sum, file) => sum + file.violations.where((v) => !v.isWarning).length,
  );

  /// Total number of warnings across all files; they never fail the scan.
  int get totalWarnings => files.fold(
    0,
    (sum, file) => sum + file.violations.where((v) => v.isWarning).length,
  );

  /// Whether the scan produced zero violations.
  bool get isClean => totalViolations == 0;

  /// Renders every violation as `<path>:<line> [INV-0X] <message>` (warnings
  /// as `[INV-0X warning]`), one per line, in file order.
  String renderViolations() {
    final buffer = StringBuffer();
    for (final file in files) {
      for (final violation in file.violations) {
        final tag = violation.isWarning
            ? '${violation.ruleId} warning'
            : violation.ruleId;
        buffer.writeln(
          '${file.path}:${violation.line} [$tag] ${violation.message}',
        );
      }
    }
    return buffer.toString();
  }

  /// Renders a plain-text summary table of violations per invariant followed
  /// by the files-scanned / elapsed footer.
  String renderSummaryTable() {
    const ruleHeader = 'Invariant';
    const countHeader = 'Violations';
    final counts = countsByRule;

    final ruleWidth = [
      ruleHeader,
      ...counts.keys,
    ].map((s) => s.length).reduce((a, b) => a > b ? a : b);
    final countWidth = [
      countHeader,
      ...counts.values.map((v) => '$v'),
    ].map((s) => s.length).reduce((a, b) => a > b ? a : b);

    String row(String rule, String count) =>
        '${rule.padRight(ruleWidth)} | ${count.padLeft(countWidth)}';

    final buffer = StringBuffer()
      ..writeln(row(ruleHeader, countHeader))
      ..writeln('${'-' * ruleWidth}-+-${'-' * countWidth}');
    for (final entry in counts.entries) {
      buffer.writeln(row(entry.key, '${entry.value}'));
    }
    buffer
      ..writeln('${'-' * ruleWidth}-+-${'-' * countWidth}')
      ..writeln(row('Total', '$totalViolations'));
    if (totalWarnings > 0) buffer.writeln(row('Warnings', '$totalWarnings'));
    buffer.writeln();
    if (disabledRules.isNotEmpty) {
      final sorted = disabledRules.toList()..sort();
      buffer.writeln('Disabled: ${sorted.join(', ')}');
    }
    buffer.writeln(
      'Files scanned: $filesScanned  Elapsed: ${elapsed.inMilliseconds}ms',
    );
    return buffer.toString();
  }

  /// Machine-readable JSON representation of this lint report.
  Map<String, Object?> toJson() => {
    'schemaVersion': '1.0.0',
    'rootPath': rootPath,
    'filesScanned': filesScanned,
    'elapsedMs': elapsed.inMilliseconds,
    'totalViolations': totalViolations,
    'totalWarnings': totalWarnings,
    'isClean': isClean,
    if (disabledRules.isNotEmpty)
      'disabledRules': disabledRules.toList()..sort(),
    'countsByRule': countsByRule,
    'violations': [
      for (final file in files)
        for (final violation in file.violations)
          violation.toJson(file: file.path),
    ],
  };

  /// Pretty-printed JSON representation of this lint report.
  String renderJson() =>
      '${const JsonEncoder.withIndent('  ').convert(toJson())}\n';

  /// SARIF v2.1.0 representation of this lint report for GitHub Code Scanning
  /// and IDE diagnostics.
  Map<String, Object?> toSarif() => {
    r'$schema': 'https://json.schemastore.org/sarif-2.1.0.json',
    'version': '2.1.0',
    'runs': [
      {
        'tool': {
          'driver': {
            'name': 'facetd_lint',
            'informationUri':
                'https://github.com/Milestones-Media-Group-LLC/facetd',
            'rules': [
              for (final id in _activeRuleIds)
                {
                  'id': id,
                  'shortDescription': {
                    'text': _ruleDescriptions[id] ?? 'Facetd invariant $id',
                  },
                },
            ],
          },
        },
        'results': [
          for (final file in files)
            for (final violation in file.violations)
              {
                'ruleId': violation.ruleId,
                'level': violation.isWarning ? 'warning' : 'error',
                'message': {'text': violation.message},
                'locations': [
                  {
                    'physicalLocation': {
                      'artifactLocation': {'uri': file.path},
                      'region': {
                        'startLine': violation.line,
                        'startColumn': violation.column,
                        'charOffset': violation.offset,
                        if (violation.length > 0)
                          'charLength': violation.length,
                      },
                    },
                  },
                ],
                'properties': {
                  'subCode': violation.effectiveSubCode,
                  if (violation.remediation != null)
                    'remediation': violation.remediation,
                },
              },
        ],
      },
    ],
  };

  /// Pretty-printed SARIF v2.1.0 JSON representation of this lint report.
  String renderSarif() =>
      '${const JsonEncoder.withIndent('  ').convert(toSarif())}\n';

  static const Map<String, String> _ruleDescriptions = <String, String>{
    'INV-01': 'Feature MFEs must not import other feature MFEs directly.',
    'INV-02': 'Contracts and facetd_core must remain pure Dart.',
    'INV-03': 'Contract types must be sealed/final with const address leaves.',
    'INV-04': 'Feature MFEs must use FacetdDesignTokens instead of raw Colors.',
    'INV-05': 'MFE route builders must wrap mounted routes in MicroBoundary.',
    'INV-06': 'Contract surface changes must follow semantic versioning.',
    'INV-07': 'Graph descriptors must be literal, deferred, and clash-free.',
    'INV-08': 'Use separated material_ui/cupertino_ui instead of bundled UI.',
    'INV-09': 'Feature MFEs must not call Navigator.pushNamed directly.',
  };
}

/// Structured workspace configuration loaded from `<root>/facetd.yaml`.
class FacetdWorkspaceConfig {
  /// Top-level scan roots declared in `facetd.yaml` (empty when omitted).
  final List<String> roots;

  /// Glob patterns matching feature MFE packages (subject to INV-01, INV-04,
  /// INV-05, INV-07, and INV-09).
  final List<String> mfePackages;

  /// Legacy/explicit glob patterns matching deferred MFE packages. Kept
  /// backward-compatible: also populates the feature MFE package set.
  final List<String> deferredPackages;

  /// Glob patterns matching contract packages (subject to INV-02, INV-03,
  /// INV-06, and descriptor import checks).
  final List<String> contractPackages;

  /// INV-04 enforcement mode and custom theme-token allowlist.
  final Inv04Config inv04;

  const FacetdWorkspaceConfig({
    this.roots = const [],
    this.mfePackages = const [],
    this.deferredPackages = const [],
    this.contractPackages = const [],
    this.inv04 = const Inv04Config(),
  });

  /// Unified MFE package patterns (`mfe_packages` + `deferred_packages`).
  List<String> get allMfePatterns => <String>[
    ...mfePackages,
    ...deferredPackages,
  ];
}

/// Walks the workspace and runs [FacetdLinter] over every Dart file.
class FacetdWorkspaceScanner {
  FacetdWorkspaceScanner._();

  /// Top-level directories (relative to the workspace root) that are scanned.
  static const List<String> defaultRoots = <String>[
    'apps',
    'packages',
    'contracts',
    'features',
  ];

  /// Directory names that are never descended into.
  static const Set<String> skippedDirectoryNames = <String>{
    '.dart_tool',
    'build',
    '.git',
    '.plugin_symlinks',
    'ephemeral',
    '.idea',
    'node_modules',
  };

  /// Walks up from [start] until it finds a directory that looks like the
  /// workspace root: one containing a `pubspec.yaml` with a top-level
  /// `workspace:` key, or one that contains both an `apps` and a `features`
  /// directory. Returns `null` when no such ancestor exists.
  static Directory? locateWorkspaceRoot(Directory start) {
    var current = start.absolute;
    while (true) {
      if (_isWorkspaceRoot(current)) return current;
      final parent = current.parent;
      if (parent.path == current.path) return null;
      current = parent;
    }
  }

  static bool _isWorkspaceRoot(Directory dir) {
    final sep = Platform.pathSeparator;
    if (File('${dir.path}${sep}facetd.yaml').existsSync()) return true;
    final pubspec = File('${dir.path}${sep}pubspec.yaml');
    if (pubspec.existsSync()) {
      final hasWorkspaceKey = pubspec.readAsLinesSync().any(
        (line) => RegExp(r'^workspace\s*:').hasMatch(line),
      );
      if (hasWorkspaceKey) return true;
    }
    return Directory('${dir.path}${sep}apps').existsSync() &&
        Directory('${dir.path}${sep}features').existsSync();
  }

  /// Scans every `*.dart` file under `root/<roots>` recursively (skipping
  /// [skippedDirectoryNames]) and runs [FacetdLinter.analyzeSource] with the
  /// root-relative forward-slash path as `filePath`.
  ///
  /// When [roots] is omitted, `roots` from `<root>/facetd.yaml` are used if
  /// declared, falling back to [defaultRoots].
  ///
  /// `*.descriptor.g.dart` is opted in (other generated Dart is still scanned
  /// by the per-file rules). After the file walk, INV-07 checks mount
  /// addresses against contract `nodeId`s and reports duplicate address ids.
  /// Rules named in [disabledRules] (case-insensitive) are skipped.
  ///
  /// Packages matching `mfe_packages`, `deferred_packages` in
  /// `<root>/facetd.yaml`, or [deferredPackagePatterns] populate both the
  /// feature MFE set (INV-01, INV-04, INV-05, INV-09) and the INV-07
  /// deferred-import set in addition to packages shipping
  /// `*.descriptor.g.dart` descriptors.
  static FacetdLintReport scan(
    Directory root, {
    List<String>? roots,
    Set<String> disabledRules = const {},
    List<String> deferredPackagePatterns = const [],
  }) {
    final stopwatch = Stopwatch()..start();
    final absoluteRoot = root.absolute;
    final rootPrefix = _withTrailingSeparator(absoluteRoot.path);
    final config = loadWorkspaceConfig(absoluteRoot);
    final effectiveRoots = _resolveRoots(roots, config);
    final rootSet = effectiveRoots.toSet();
    final normalizedDisabled = Set<String>.unmodifiable(<String>{
      for (final rule in disabledRules) rule.trim().toUpperCase(),
      if (!config.inv04.isEnabled) 'INV-04',
    });
    final effectiveMfePatterns = <String>[
      ...config.allMfePatterns,
      ...deferredPackagePatterns,
    ];

    final sources = <_SourceFile>[];
    for (final rootName in effectiveRoots) {
      final dir = Directory(
        '${absoluteRoot.path}${Platform.pathSeparator}$rootName',
      );
      if (!dir.existsSync()) continue;
      for (final file in _dartFiles(dir)) {
        sources.add(
          _SourceFile(
            relativePath: _relativePath(file.path, rootPrefix),
            source: file.readAsStringSync(),
          ),
        );
      }
    }

    final configuredMfePackages = _discoverMatchingPackages(
      absoluteRoot,
      roots: effectiveRoots,
      sources: sources,
      patterns: effectiveMfePatterns,
    );
    final configuredContractPackages = _discoverMatchingPackages(
      absoluteRoot,
      roots: effectiveRoots,
      sources: sources,
      patterns: config.contractPackages,
    );

    final descriptorMfePackages = <String>{
      for (final file in sources)
        if (GraphDescriptorSurface.isDescriptorPath(file.relativePath))
          ?_featurePackage(
            file.relativePath,
            roots: rootSet,
            configuredMfePackages: configuredMfePackages,
          ),
    };
    final featureMfePackages = <String>{
      ...descriptorMfePackages,
      ...configuredMfePackages,
    };
    final deferredMfePackages = <String>{
      ...descriptorMfePackages,
      ...configuredMfePackages,
    };

    final results = <FacetdLintFileResult>[];
    for (final file in sources) {
      final violations = FacetdLinter.analyzeSource(
        filePath: file.relativePath,
        sourceCode: file.source,
        deferredMfePackages: deferredMfePackages,
        featureMfePackages: featureMfePackages,
        contractPackages: configuredContractPackages,
        inv04Config: config.inv04,
        disabledRules: normalizedDisabled,
        scanRoots: rootSet,
      );
      if (violations.isNotEmpty) {
        results.add(
          FacetdLintFileResult(path: file.relativePath, violations: violations),
        );
      }
    }

    if (!normalizedDisabled.contains('INV-07')) {
      _merge(
        results,
        _graphWorkspaceViolations(
          sources,
          roots: rootSet,
          contractPackages: configuredContractPackages,
        ),
      );
    }

    if (!normalizedDisabled.contains('INV-06')) {
      for (final package in discoverContractPackages(
        absoluteRoot,
        roots: effectiveRoots,
        contractPackagePatterns: config.contractPackages,
      )) {
        _merge(results, _checkContractPackageLocated(package, rootPrefix));
      }
    }

    results.sort((a, b) => a.path.compareTo(b.path));
    stopwatch.stop();

    return FacetdLintReport(
      rootPath: absoluteRoot.path,
      filesScanned: sources.length,
      files: results,
      elapsed: stopwatch.elapsed,
      disabledRules: normalizedDisabled,
    );
  }

  /// Loads structured workspace configuration from `<root>/facetd.yaml` when
  /// present. Supports `roots`, `mfe_packages`, `deferred_packages`,
  /// `contract_packages`, and `rules.INV-04` (`enabled`/`mode` and
  /// `allowlist`).
  static FacetdWorkspaceConfig loadWorkspaceConfig(Directory root) {
    final config = File('${root.path}${Platform.pathSeparator}facetd.yaml');
    if (!config.existsSync()) return const FacetdWorkspaceConfig();

    final roots = <String>[];
    final mfePackages = <String>[];
    final deferredPackages = <String>[];
    final contractPackages = <String>[];
    final inv04Allowlist = <String>[];
    var inv04Mode = Inv04Mode.strict;

    String? topKey;
    int? ruleIndent;
    String? activeRule;
    String? activeRuleProp;

    void appendToTopList(String key, Iterable<String> values) {
      switch (key) {
        case 'roots':
          for (final value in values) {
            final normalized = _normalizeRootName(value);
            if (normalized.isNotEmpty) roots.add(normalized);
          }
        case 'mfe_packages':
          mfePackages.addAll(values);
        case 'deferred_packages':
          deferredPackages.addAll(values);
        case 'contract_packages':
          contractPackages.addAll(values);
      }
    }

    for (final rawLine in config.readAsLinesSync()) {
      final withoutComment = _stripYamlComment(rawLine);
      final trimmed = withoutComment.trim();
      if (trimmed.isEmpty) continue;
      final indent = _leadingIndent(withoutComment);

      if (indent == 0) {
        topKey = null;
        ruleIndent = null;
        activeRule = null;
        activeRuleProp = null;

        final match = RegExp(r'^([A-Za-z0-9_-]+)\s*:(.*)$').firstMatch(trimmed);
        if (match == null) continue;
        final rawKey = match.group(1)!;
        final rest = match.group(2)!.trim();
        final canonicalTop = switch (rawKey) {
          'roots' => 'roots',
          'mfe_packages' || 'mfePackages' => 'mfe_packages',
          'deferred_packages' ||
          'deferredPackagePatterns' => 'deferred_packages',
          'contract_packages' || 'contractPackages' => 'contract_packages',
          'rules' => 'rules',
          _ => null,
        };

        if (canonicalTop == 'rules') {
          topKey = 'rules';
          continue;
        }
        if (canonicalTop != null) {
          final parsed = _parseYamlValueOrList(rest);
          appendToTopList(canonicalTop, parsed.items);
          if (parsed.expectsBlock) topKey = canonicalTop;
          continue;
        }

        if (_normalizeRuleId(rawKey) == 'INV-04') {
          topKey = 'rules';
          ruleIndent = 0;
          activeRule = 'INV-04';
          if (rest.isNotEmpty) {
            final parsedMode = _parseInv04Mode(_unquoteYamlScalar(rest));
            if (parsedMode != null) inv04Mode = parsedMode;
          }
        }
        continue;
      }

      if (topKey == null) continue;

      if (topKey != 'rules') {
        if (trimmed.startsWith('-')) {
          final item = _unquoteYamlScalar(trimmed.substring(1));
          if (item.isNotEmpty) appendToTopList(topKey, [item]);
        }
        continue;
      }

      if (activeRule == 'INV-04' &&
          activeRuleProp == 'allowlist' &&
          trimmed.startsWith('-')) {
        final item = _unquoteYamlScalar(trimmed.substring(1));
        if (item.isNotEmpty) inv04Allowlist.add(item);
        continue;
      }

      final match = RegExp(r'^([A-Za-z0-9_-]+)\s*:(.*)$').firstMatch(trimmed);
      if (match == null) continue;
      final key = match.group(1)!;
      final rest = match.group(2)!.trim();

      if (ruleIndent == null || indent <= ruleIndent) {
        ruleIndent = indent;
        activeRule = _normalizeRuleId(key);
        activeRuleProp = null;
        if (activeRule == 'INV-04' && rest.isNotEmpty) {
          final parsedMode = _parseInv04Mode(_unquoteYamlScalar(rest));
          if (parsedMode != null) inv04Mode = parsedMode;
        }
      } else if (activeRule == 'INV-04') {
        final prop = key.toLowerCase();
        if (prop == 'enabled' || prop == 'mode') {
          activeRuleProp = null;
          final parsedMode = _parseInv04Mode(_unquoteYamlScalar(rest));
          if (parsedMode != null) inv04Mode = parsedMode;
        } else if (prop == 'allowlist' ||
            prop == 'allow_wrappers' ||
            prop == 'token_allowlist') {
          final parsed = _parseYamlValueOrList(rest);
          inv04Allowlist.addAll(parsed.items);
          activeRuleProp = parsed.expectsBlock ? 'allowlist' : null;
        } else {
          activeRuleProp = null;
        }
      }
    }

    return FacetdWorkspaceConfig(
      roots: roots,
      mfePackages: mfePackages,
      deferredPackages: deferredPackages,
      contractPackages: contractPackages,
      inv04: Inv04Config(mode: inv04Mode, allowlist: inv04Allowlist),
    );
  }

  /// Reads MFE / deferred package glob patterns (`mfe_packages` and
  /// `deferred_packages`) from `<root>/facetd.yaml` when present.
  static List<String> loadConfiguredDeferredPatterns(Directory root) =>
      loadWorkspaceConfig(root).allMfePatterns;

  static List<String> _resolveRoots(
    List<String>? explicitRoots,
    FacetdWorkspaceConfig config,
  ) {
    final chosen = (explicitRoots != null && explicitRoots.isNotEmpty)
        ? explicitRoots
        : (config.roots.isNotEmpty ? config.roots : defaultRoots);
    return [
      for (final r in chosen)
        if (_normalizeRootName(r).isNotEmpty) _normalizeRootName(r),
    ];
  }

  static String _normalizeRootName(String raw) {
    var value = raw.replaceAll('\\', '/').trim();
    while (value.startsWith('/')) {
      value = value.substring(1);
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }

  static int _leadingIndent(String line) {
    var count = 0;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == ' ') {
        count++;
      } else if (ch == '\t') {
        count += 2;
      } else {
        break;
      }
    }
    return count;
  }

  static ({List<String> items, bool expectsBlock}) _parseYamlValueOrList(
    String rest,
  ) {
    if (rest.isEmpty) return (items: const [], expectsBlock: true);
    if (rest.startsWith('[') && rest.endsWith(']')) {
      final inner = rest.substring(1, rest.length - 1);
      final items = <String>[];
      for (final item in inner.split(',')) {
        final cleaned = _unquoteYamlScalar(item);
        if (cleaned.isNotEmpty) items.add(cleaned);
      }
      return (items: items, expectsBlock: false);
    }
    final cleaned = _unquoteYamlScalar(rest);
    return (items: cleaned.isEmpty ? const [] : [cleaned], expectsBlock: false);
  }

  static String _normalizeRuleId(String raw) =>
      raw.trim().toUpperCase().replaceAll('_', '-');

  static Inv04Mode? _parseInv04Mode(String raw) =>
      switch (raw.trim().toLowerCase()) {
        'false' ||
        'off' ||
        'disabled' ||
        'opt-out' ||
        'opt_out' ||
        'none' => Inv04Mode.off,
        'true' || 'on' || 'strict' || 'enabled' || 'error' => Inv04Mode.strict,
        _ => null,
      };

  static Set<String> _discoverMatchingPackages(
    Directory root, {
    required List<String> roots,
    required List<_SourceFile> sources,
    required List<String> patterns,
  }) {
    if (patterns.isEmpty) return const {};
    final compiled = [
      for (final raw in patterns)
        if (raw.trim().isNotEmpty)
          (
            hasSlash: raw.trim().contains('/'),
            regex: _globToRegExp(raw.trim().replaceAll('\\', '/')),
          ),
    ];
    if (compiled.isEmpty) return const {};

    bool matches(String rootName, String pkgName) {
      final relPath = '$rootName/$pkgName';
      for (final pattern in compiled) {
        final target = pattern.hasSlash ? relPath : pkgName;
        if (pattern.regex.hasMatch(target)) return true;
      }
      return false;
    }

    final matched = <String>{};
    for (final rootName in roots) {
      final dir = Directory('${root.path}${Platform.pathSeparator}$rootName');
      if (!dir.existsSync()) continue;
      for (final candidate in dir.listSync().whereType<Directory>()) {
        final pkgName = _baseName(candidate.path);
        if (skippedDirectoryNames.contains(pkgName)) continue;
        if (matches(rootName, pkgName)) {
          matched.add(pkgName);
        }
      }
    }

    final rootSet = roots.toSet();
    for (final file in sources) {
      final pkgName = _packageAfterRoot(file.relativePath, rootSet);
      if (pkgName == null || matched.contains(pkgName)) continue;
      final normalized = file.relativePath.replaceAll('\\', '/');
      final rootName = roots.firstWhere(
        (r) => normalized.startsWith('$r/'),
        orElse: () => '',
      );
      if (rootName.isNotEmpty && matches(rootName, pkgName)) {
        matched.add(pkgName);
      }
    }
    return matched;
  }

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

  static String _stripYamlComment(String line) {
    var inSingle = false;
    var inDouble = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == "'" && !inDouble) {
        inSingle = !inSingle;
      } else if (ch == '"' && !inSingle) {
        inDouble = !inDouble;
      } else if (ch == '#' && !inSingle && !inDouble) {
        return line.substring(0, i);
      }
    }
    return line;
  }

  static String _unquoteYamlScalar(String raw) {
    var value = raw.trim();
    if (value.length >= 2 &&
        ((value.startsWith("'") && value.endsWith("'")) ||
            (value.startsWith('"') && value.endsWith('"')))) {
      value = value.substring(1, value.length - 1).trim();
    }
    return value;
  }

  /// Discovers contract package directories under [roots].
  ///
  /// Every subdirectory under a `'contracts'` root is treated as a contract
  /// package; under any other root, subdirectories ending in `_contract` or
  /// matching [contractPackagePatterns] (or `contract_packages` in
  /// `<root>/facetd.yaml`) are included. Results are deduplicated and sorted
  /// by path.
  static List<Directory> discoverContractPackages(
    Directory root, {
    List<String>? roots,
    List<String>? contractPackagePatterns,
  }) {
    final absoluteRoot = root.absolute;
    final config = loadWorkspaceConfig(absoluteRoot);
    final effectiveRoots = _resolveRoots(roots, config);
    final effectivePatterns =
        contractPackagePatterns ?? config.contractPackages;
    final compiledPatterns = [
      for (final raw in effectivePatterns)
        if (raw.trim().isNotEmpty)
          (
            hasSlash: raw.trim().contains('/'),
            regex: _globToRegExp(raw.trim().replaceAll('\\', '/')),
          ),
    ];
    bool matchesPattern(String rootName, String pkgName) {
      if (compiledPatterns.isEmpty) return false;
      final relPath = '$rootName/$pkgName';
      for (final pattern in compiledPatterns) {
        final target = pattern.hasSlash ? relPath : pkgName;
        if (pattern.regex.hasMatch(target)) return true;
      }
      return false;
    }

    final seen = <String>{};
    final packages = <Directory>[];
    for (final rootName in effectiveRoots) {
      final dir = Directory(
        '${absoluteRoot.path}${Platform.pathSeparator}$rootName',
      );
      if (!dir.existsSync()) continue;
      for (final candidate in dir.listSync().whereType<Directory>()) {
        final name = _baseName(candidate.path);
        if (rootName != 'contracts' &&
            !name.endsWith('_contract') &&
            !matchesPattern(rootName, name)) {
          continue;
        }
        final key = candidate.absolute.path.replaceAll('\\', '/');
        if (seen.add(key)) packages.add(candidate);
      }
    }
    packages.sort((a, b) => a.path.compareTo(b.path));
    return packages;
  }

  /// INV-07 across files: duplicate contract `nodeId`s (sibling addresses)
  /// and mount `addressId`s that no contract declares (DanglingAddress).
  static List<FacetdLintFileResult> _graphWorkspaceViolations(
    List<_SourceFile> sources, {
    required Set<String> roots,
    Set<String> contractPackages = const {},
  }) {
    final byPackage = <String, List<_SourceFile>>{};
    for (final file in sources) {
      final package = _contractPackage(
        file.relativePath,
        roots: roots,
        contractPackages: contractPackages,
      );
      if (package == null) continue;
      byPackage.putIfAbsent(package, () => []).add(file);
    }

    final nodeIds = <String>{};
    final seenPackage = <String, String>{};
    final results = <FacetdLintFileResult>[];
    for (final entry in byPackage.entries) {
      final files = entry.value
        ..sort((a, b) => a.relativePath.compareTo(b.relativePath));
      final surface = ContractSurface.fromSources(
        files.map((file) => file.source),
      );
      final owners = <String, List<String>>{};
      for (final route in surface.routes.entries) {
        if (!route.key.endsWith('.nodeId')) continue;
        nodeIds.add(route.value);
        owners.putIfAbsent(route.value, () => []).add(route.key);
        final previous = seenPackage[route.value];
        if (previous != null && previous != entry.key) {
          owners[route.value]!.add('$previous (other contract)');
        } else {
          seenPackage[route.value] = entry.key;
        }
      }
      for (final owner in owners.entries) {
        if (owner.value.length < 2) continue;
        final located = _locateNodeId(files, owner.key);
        results.add(
          FacetdLintFileResult(
            path: located.path,
            violations: [
              FacetdLintViolation(
                ruleId: 'INV-07',
                subCode: 'INV-07-ID-CLASH',
                message:
                    'IdClash: address nodeId "${owner.key}" is declared by '
                    '${owner.value.join(' and ')}.',
                offset: located.span.offset,
                line: located.span.line,
                column: located.span.column,
                length: located.span.length,
                remediation:
                    'Give each MicroNodeAddress subclass a globally unique '
                    'static const String nodeId.',
              ),
            ],
          ),
        );
      }
    }

    final sortedNodeIds = nodeIds.toList()..sort();
    for (final file in sources) {
      if (!GraphDescriptorSurface.isDescriptorPath(file.relativePath)) continue;
      final surface = GraphDescriptorSurface.fromSources([file.source]);
      final dangling = <FacetdLintViolation>[];
      for (final node in surface.nodes) {
        if (node.kind != 'mount') continue;
        final addressId = node.addressId;
        if (addressId != null && nodeIds.contains(addressId)) continue;
        final span = addressId == null
            ? _spanOf(file.source, "id: '${node.id}'")
            : _spanOf(file.source, "addressId: '$addressId'");
        final availableHint = sortedNodeIds.isEmpty
            ? 'Declare a MicroNodeAddress subclass with static const String nodeId in a contracts/* package.'
            : 'Use a declared contract nodeId (${sortedNodeIds.join(', ')}) or add a matching MicroNodeAddress.';
        dangling.add(
          FacetdLintViolation(
            ruleId: 'INV-07',
            subCode: 'INV-07-DANGLING-ADDRESS',
            message: addressId == null
                ? 'DanglingAddress: mount "${node.id}" has no addressId.'
                : 'DanglingAddress: mount "${node.id}" references "$addressId", '
                      'which is not a contract nodeId.',
            offset: span.offset,
            line: span.line,
            column: span.column,
            length: span.length,
            remediation: availableHint,
          ),
        );
      }
      if (dangling.isNotEmpty) {
        results.add(
          FacetdLintFileResult(path: file.relativePath, violations: dangling),
        );
      }
    }
    return results;
  }

  static void _merge(
    List<FacetdLintFileResult> results,
    List<FacetdLintFileResult> extra,
  ) {
    for (final addition in extra) {
      final existing = results.where((file) => file.path == addition.path);
      if (existing.isEmpty) {
        results.add(addition);
        continue;
      }
      final file = existing.first;
      final index = results.indexOf(file);
      final violations = [...file.violations, ...addition.violations]
        ..sort((a, b) => a.offset.compareTo(b.offset));
      results[index] = FacetdLintFileResult(
        path: file.path,
        violations: violations,
      );
    }
  }

  static String? _packageAfterRoot(String relativePath, Set<String> roots) {
    final normalized = relativePath.replaceAll('\\', '/');
    for (final rootName in roots) {
      final prefix = '$rootName/';
      if (normalized.startsWith(prefix)) {
        final rest = normalized.substring(prefix.length);
        final slash = rest.indexOf('/');
        final candidate = slash == -1 ? rest : rest.substring(0, slash);
        return candidate.isEmpty ? null : candidate;
      }
    }
    final segments = normalized.split('/');
    for (var i = segments.length - 2; i >= 0; i--) {
      if (roots.contains(segments[i])) {
        final candidate = segments[i + 1];
        return candidate.isEmpty ? null : candidate;
      }
    }
    return null;
  }

  static String? _featurePackage(
    String relativePath, {
    required Set<String> roots,
    Set<String> configuredMfePackages = const {},
  }) {
    final segments = relativePath.split('/');
    final index = segments.indexOf('features');
    if (index != -1 && index + 1 < segments.length) {
      final name = segments[index + 1];
      return (name.endsWith('_mfe') || configuredMfePackages.contains(name))
          ? name
          : null;
    }
    final pkg = _packageAfterRoot(relativePath, roots);
    return (pkg != null &&
            (pkg.endsWith('_mfe') || configuredMfePackages.contains(pkg)))
        ? pkg
        : null;
  }

  static String? _contractPackage(
    String relativePath, {
    required Set<String> roots,
    Set<String> contractPackages = const {},
  }) {
    final segments = relativePath.split('/');
    final index = segments.indexOf('contracts');
    if (index != -1 && index + 1 < segments.length) {
      return segments[index + 1];
    }
    final pkg = _packageAfterRoot(relativePath, roots);
    return (pkg != null &&
            (pkg.endsWith('_contract') || contractPackages.contains(pkg)))
        ? pkg
        : null;
  }

  static ({int offset, int line, int column, int length}) _spanOf(
    String source,
    String needle,
  ) {
    final index = source.indexOf(needle);
    if (index < 0) return (offset: 0, line: 1, column: 1, length: 0);
    var line = 1;
    var lastNewline = -1;
    for (var i = 0; i < index; i++) {
      if (source.codeUnitAt(i) == 10) {
        line++;
        lastNewline = i;
      }
    }
    return (
      offset: index,
      line: line,
      column: index - lastNewline,
      length: needle.length,
    );
  }

  static ({String path, ({int offset, int line, int column, int length}) span})
  _locateNodeId(List<_SourceFile> files, String nodeId) {
    final singleQuoted = "'$nodeId'";
    final doubleQuoted = '"$nodeId"';
    for (final file in files) {
      if (file.source.contains(singleQuoted)) {
        return (
          path: file.relativePath,
          span: _spanOf(file.source, singleQuoted),
        );
      }
      if (file.source.contains(doubleQuoted)) {
        return (
          path: file.relativePath,
          span: _spanOf(file.source, doubleQuoted),
        );
      }
    }
    return (
      path: files.first.relativePath,
      span: (offset: 0, line: 1, column: 1, length: 0),
    );
  }

  /// INV-06 for one `contracts/*` package: diffs its current surface against
  /// `contract.lock.json`. Unversioned packages (no `@MicroContract`) are
  /// skipped; a versioned package without a lock is a violation.
  static List<FacetdLintViolation> checkContractPackage(Directory package) {
    final located = _checkContractPackageLocated(
      package,
      _withTrailingSeparator(package.absolute.path),
    );
    return [for (final file in located) ...file.violations];
  }

  static List<FacetdLintFileResult> _checkContractPackageLocated(
    Directory package,
    String rootPrefix,
  ) {
    final current = ContractSurface.extract(package);
    if (!current.isVersioned) return const [];

    final byPath = <String, List<FacetdLintViolation>>{};
    final lockRelPath = _relativePath(
      '${package.path}${Platform.pathSeparator}$contractLockFileName',
      rootPrefix,
    );
    final annotationSpan = current.annotationSpan;
    final annotationPath = annotationSpan == null
        ? lockRelPath
        : _relativePath(
            '${package.path}${Platform.pathSeparator}${annotationSpan.file}',
            rootPrefix,
          );

    void addViolation({
      required String path,
      required String subCode,
      required String message,
      ContractSourceSpan? span,
      String? remediation,
      bool isWarning = false,
    }) {
      byPath
          .putIfAbsent(path, () => [])
          .add(
            FacetdLintViolation(
              ruleId: 'INV-06',
              subCode: subCode,
              message: message,
              offset: span?.offset ?? 0,
              line: span?.line ?? 1,
              column: span?.column ?? 1,
              length: span?.length ?? 0,
              remediation: remediation,
              isWarning: isWarning,
            ),
          );
    }

    final lock = ContractSurface.readLock(package);
    if (lock == null) {
      addViolation(
        path: lockRelPath,
        subCode: 'INV-06-MISSING-LOCK',
        message:
            'Contract "${current.name}" has no $contractLockFileName; run '
            '`facetd_lint --update-contract-locks` and commit it.',
        remediation:
            'Run `dart run packages/facetd_lints/bin/facetd_lint.dart '
            '--update-contract-locks` and commit $contractLockFileName.',
      );
    } else {
      for (final problem in current.locatedProblems) {
        addViolation(
          path: _relativePath(
            '${package.path}${Platform.pathSeparator}${problem.span.file}',
            rootPrefix,
          ),
          subCode: problem.subCode,
          message: problem.message,
          span: problem.span,
          remediation: problem.remediation,
        );
      }

      final diff = ContractDiff.compare(lock, current);
      for (final change in diff.unversionedBreaking) {
        addViolation(
          path: annotationPath,
          subCode: 'INV-06-UNVERSIONED-BREAKING',
          message:
              '$change Breaking change to "${current.name}" requires a major '
              'version bump (lock: ${lock.version}, now: ${current.version}).',
          span: annotationSpan,
          remediation:
              'Bump the major version in @MicroContract(version: ...) and '
              'pubspec.yaml, then run `facetd_lint --update-contract-locks`.',
        );
      }
      for (final change in diff.unversionedAdditive) {
        addViolation(
          path: annotationPath,
          subCode: 'INV-06-UNVERSIONED-ADDITIVE',
          message:
              '$change Additive change to "${current.name}" should bump the '
              'minor version (lock: ${lock.version}, now: ${current.version}).',
          span: annotationSpan,
          remediation:
              'Bump the minor version in @MicroContract(version: ...) and '
              'pubspec.yaml, then run `facetd_lint --update-contract-locks`.',
          isWarning: true,
        );
      }
    }

    final results = <FacetdLintFileResult>[
      for (final entry in byPath.entries)
        FacetdLintFileResult(
          path: entry.key,
          violations: entry.value..sort((a, b) => a.offset.compareTo(b.offset)),
        ),
    ]..sort((a, b) => a.path.compareTo(b.path));
    return results;
  }

  /// Rewrites `contract.lock.json` for every versioned contract package under
  /// [roots] in [root] and returns the paths of the packages that were written.
  static List<String> updateContractLocks(
    Directory root, {
    List<String>? roots,
  }) {
    final written = <String>[];
    for (final package in discoverContractPackages(root, roots: roots)) {
      final surface = ContractSurface.extract(package);
      if (!surface.isVersioned) continue;
      surface.writeLock(package);
      written.add(package.path);
    }
    return written;
  }

  /// Depth-first listing of `.dart` files, pruning skipped directories.
  static Iterable<File> _dartFiles(Directory dir) sync* {
    final entries = dir.listSync(followLinks: false)
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final entity in entries) {
      if (entity is Directory) {
        if (skippedDirectoryNames.contains(_baseName(entity.path))) continue;
        yield* _dartFiles(entity);
      } else if (entity is File && entity.path.endsWith('.dart')) {
        yield entity;
      }
    }
  }

  static String _baseName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final slash = normalized.lastIndexOf('/');
    return slash == -1 ? normalized : normalized.substring(slash + 1);
  }

  static String _withTrailingSeparator(String path) =>
      path.endsWith(Platform.pathSeparator)
      ? path
      : '$path${Platform.pathSeparator}';

  static String _relativePath(String absolutePath, String rootPrefix) {
    final relative = absolutePath.startsWith(rootPrefix)
        ? absolutePath.substring(rootPrefix.length)
        : absolutePath;
    return relative.replaceAll('\\', '/');
  }
}

class _SourceFile {
  final String relativePath;
  final String source;

  const _SourceFile({required this.relativePath, required this.source});
}
