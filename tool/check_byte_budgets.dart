import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// Verifies compiled Flutter web JS bundle and deferred chunk sizes (and, with
/// `--hybrid`, the Hybrid Jaspr SSR shell + deferred Flutter Web MFE island
/// artifacts) against byte budgets declared in `tool/byte_budgets.yaml`.
///
/// Exit codes:
///   0 — all artifacts and totals are within budgets
///   1 — one or more budget or SEO/non-eager assertions failed
///   2 — invalid CLI arguments, missing/malformed config, or missing build output
void main(List<String> args) {
  final options = _parseArgs(args);
  if (options == null) {
    exitCode = 2;
    return;
  }
  if (options.showHelp) {
    _printUsage();
    return;
  }

  final configFile = File(options.configPath);
  if (!configFile.existsSync()) {
    stderr.writeln('Config file not found: ${configFile.path}');
    exitCode = 2;
    return;
  }

  if (options.hybridMode) {
    _runHybridCheck(configFile: configFile, jsonOutput: options.jsonOutput);
    return;
  }

  final config = _loadConfig(configFile);
  if (config == null) {
    exitCode = 2;
    return;
  }

  final buildDirPath = options.dirOverride ?? config.buildDir;
  final buildDir = Directory(buildDirPath);
  if (!buildDir.existsSync()) {
    stderr.writeln(
      'Web build directory not found: $buildDirPath '
      '(run `flutter build web` first or pass --dir <path>)',
    );
    exitCode = 2;
    return;
  }

  final mainFile = File(
    '${buildDir.path}${Platform.pathSeparator}main.dart.js',
  );
  if (!mainFile.existsSync()) {
    stderr.writeln('Main bundle not found: ${mainFile.path}');
    exitCode = 2;
    return;
  }

  final partFiles = _discoverPartFiles(buildDir);
  final mainStats = _measureArtifact(mainFile, kind: 'main');
  final partStats = <_ArtifactStats>[
    for (final file in partFiles) _measureArtifact(file, kind: 'deferred'),
  ];

  final totalRawBytes =
      mainStats.rawBytes +
      partStats.fold<int>(0, (sum, item) => sum + item.rawBytes);
  final totalGzipBytes =
      mainStats.gzipBytes +
      partStats.fold<int>(0, (sum, item) => sum + item.gzipBytes);

  final violations = _evaluateBudgets(
    budgets: config.budgets,
    mainStats: mainStats,
    partStats: partStats,
    totalRawBytes: totalRawBytes,
    totalGzipBytes: totalGzipBytes,
  );

  if (options.jsonOutput) {
    _printJson(
      configPath: options.configPath,
      buildDir: buildDirPath,
      budgets: config.budgets,
      mainStats: mainStats,
      partStats: partStats,
      totalRawBytes: totalRawBytes,
      totalGzipBytes: totalGzipBytes,
      violations: violations,
    );
  } else {
    _printTable(
      configPath: options.configPath,
      buildDir: buildDirPath,
      budgets: config.budgets,
      mainStats: mainStats,
      partStats: partStats,
      totalRawBytes: totalRawBytes,
      totalGzipBytes: totalGzipBytes,
      violations: violations,
    );
  }

  if (violations.isNotEmpty) {
    exitCode = 1;
  }
}

class _CliOptions {
  const _CliOptions({
    required this.configPath,
    required this.dirOverride,
    required this.hybridMode,
    required this.jsonOutput,
    required this.showHelp,
  });

  final String configPath;
  final String? dirOverride;
  final bool hybridMode;
  final bool jsonOutput;
  final bool showHelp;
}

class _Budgets {
  const _Budgets({
    required this.mainBundleMaxBytes,
    required this.mainBundleMaxGzipBytes,
    required this.deferredPartMaxBytes,
    required this.deferredPartMaxGzipBytes,
    required this.totalJsMaxBytes,
    required this.totalJsMaxGzipBytes,
  });

  final int mainBundleMaxBytes;
  final int mainBundleMaxGzipBytes;
  final int deferredPartMaxBytes;
  final int deferredPartMaxGzipBytes;
  final int totalJsMaxBytes;
  final int totalJsMaxGzipBytes;

  Map<String, Object?> toJson() => <String, Object?>{
    'main_bundle_max_bytes': mainBundleMaxBytes,
    'main_bundle_max_gzip_bytes': mainBundleMaxGzipBytes,
    'deferred_part_max_bytes': deferredPartMaxBytes,
    'deferred_part_max_gzip_bytes': deferredPartMaxGzipBytes,
    'total_js_max_bytes': totalJsMaxBytes,
    'total_js_max_gzip_bytes': totalJsMaxGzipBytes,
  };
}

class _Config {
  const _Config({
    required this.version,
    required this.buildDir,
    required this.budgets,
  });

  final int version;
  final String buildDir;
  final _Budgets budgets;
}

class _ArtifactStats {
  const _ArtifactStats({
    required this.name,
    required this.kind,
    required this.rawBytes,
    required this.gzipBytes,
  });

  final String name;
  final String kind;
  final int rawBytes;
  final int gzipBytes;

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'kind': kind,
    'raw_bytes': rawBytes,
    'gzip_bytes': gzipBytes,
  };
}

class _Violation {
  const _Violation({
    required this.budgetKey,
    required this.artifact,
    required this.actualBytes,
    required this.limitBytes,
  });

  final String budgetKey;
  final String artifact;
  final int actualBytes;
  final int limitBytes;

  int get overageBytes => actualBytes - limitBytes;

  Map<String, Object?> toJson() => <String, Object?>{
    'budget': budgetKey,
    'artifact': artifact,
    'actual_bytes': actualBytes,
    'limit_bytes': limitBytes,
    'overage_bytes': overageBytes,
  };
}

_CliOptions? _parseArgs(List<String> args) {
  var configPath = 'tool/byte_budgets.yaml';
  String? dirOverride;
  var hybridMode = false;
  var jsonOutput = false;
  var showHelp = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--help' || arg == '-h') {
      showHelp = true;
    } else if (arg == '--hybrid') {
      hybridMode = true;
    } else if (arg == '--json') {
      jsonOutput = true;
    } else if (arg == '--config') {
      if (i + 1 >= args.length) {
        stderr.writeln('Missing value for --config');
        return null;
      }
      configPath = args[++i];
    } else if (arg.startsWith('--config=')) {
      configPath = arg.substring('--config='.length);
    } else if (arg == '--dir') {
      if (i + 1 >= args.length) {
        stderr.writeln('Missing value for --dir');
        return null;
      }
      dirOverride = args[++i];
    } else if (arg.startsWith('--dir=')) {
      dirOverride = arg.substring('--dir='.length);
    } else {
      stderr.writeln('Unknown argument: $arg');
      _printUsage(sink: stderr);
      return null;
    }
  }

  return _CliOptions(
    configPath: configPath,
    dirOverride: dirOverride,
    hybridMode: hybridMode,
    jsonOutput: jsonOutput,
    showHelp: showHelp,
  );
}

void _printUsage({IOSink? sink}) {
  (sink ?? stdout).writeln(
    'Usage: dart run tool/check_byte_budgets.dart '
    '[--hybrid] [--config <path>] [--dir <path>] [--json] [--help]',
  );
}

_Config? _loadConfig(File file) {
  final Object? parsed;
  try {
    parsed = loadYaml(file.readAsStringSync());
  } on Object catch (e) {
    stderr.writeln('Failed to parse YAML config ${file.path}: $e');
    return null;
  }

  if (parsed is! YamlMap) {
    stderr.writeln('Expected a YAML map at root of ${file.path}');
    return null;
  }

  final version = parsed['version'];
  if (version is! int) {
    stderr.writeln('Invalid or missing integer "version" in ${file.path}');
    return null;
  }

  final buildDir = parsed['build_dir'];
  if (buildDir is! String || buildDir.isEmpty) {
    stderr.writeln('Invalid or missing string "build_dir" in ${file.path}');
    return null;
  }

  final budgetsNode = parsed['budgets'];
  if (budgetsNode is! YamlMap) {
    stderr.writeln('Invalid or missing map "budgets" in ${file.path}');
    return null;
  }

  int? readBudget(String key) {
    final value = budgetsNode[key];
    if (value is! int || value < 0) {
      stderr.writeln(
        'Invalid or missing non-negative integer "budgets.$key" in ${file.path}',
      );
      return null;
    }
    return value;
  }

  final mainMax = readBudget('main_bundle_max_bytes');
  final mainGzipMax = readBudget('main_bundle_max_gzip_bytes');
  final partMax = readBudget('deferred_part_max_bytes');
  final partGzipMax = readBudget('deferred_part_max_gzip_bytes');
  final totalMax = readBudget('total_js_max_bytes');
  final totalGzipMax = readBudget('total_js_max_gzip_bytes');

  if (mainMax == null ||
      mainGzipMax == null ||
      partMax == null ||
      partGzipMax == null ||
      totalMax == null ||
      totalGzipMax == null) {
    return null;
  }

  return _Config(
    version: version,
    buildDir: buildDir,
    budgets: _Budgets(
      mainBundleMaxBytes: mainMax,
      mainBundleMaxGzipBytes: mainGzipMax,
      deferredPartMaxBytes: partMax,
      deferredPartMaxGzipBytes: partGzipMax,
      totalJsMaxBytes: totalMax,
      totalJsMaxGzipBytes: totalGzipMax,
    ),
  );
}

List<File> _discoverPartFiles(Directory buildDir) {
  final parts = <File>[];
  for (final entity in buildDir.listSync(followLinks: false)) {
    if (entity is! File) continue;
    final name = _basename(entity);
    if (name.startsWith('main.dart.js_') && name.endsWith('.part.js')) {
      parts.add(entity);
    }
  }
  parts.sort((a, b) => _basename(a).compareTo(_basename(b)));
  return parts;
}

_ArtifactStats _measureArtifact(File file, {required String kind}) {
  final bytes = file.readAsBytesSync();
  final gzipped = gzip.encode(bytes);
  return _ArtifactStats(
    name: _basename(file),
    kind: kind,
    rawBytes: bytes.length,
    gzipBytes: gzipped.length,
  );
}

List<_Violation> _evaluateBudgets({
  required _Budgets budgets,
  required _ArtifactStats mainStats,
  required List<_ArtifactStats> partStats,
  required int totalRawBytes,
  required int totalGzipBytes,
}) {
  final violations = <_Violation>[];

  if (mainStats.rawBytes > budgets.mainBundleMaxBytes) {
    violations.add(
      _Violation(
        budgetKey: 'main_bundle_max_bytes',
        artifact: mainStats.name,
        actualBytes: mainStats.rawBytes,
        limitBytes: budgets.mainBundleMaxBytes,
      ),
    );
  }
  if (mainStats.gzipBytes > budgets.mainBundleMaxGzipBytes) {
    violations.add(
      _Violation(
        budgetKey: 'main_bundle_max_gzip_bytes',
        artifact: mainStats.name,
        actualBytes: mainStats.gzipBytes,
        limitBytes: budgets.mainBundleMaxGzipBytes,
      ),
    );
  }

  for (final part in partStats) {
    if (part.rawBytes > budgets.deferredPartMaxBytes) {
      violations.add(
        _Violation(
          budgetKey: 'deferred_part_max_bytes',
          artifact: part.name,
          actualBytes: part.rawBytes,
          limitBytes: budgets.deferredPartMaxBytes,
        ),
      );
    }
    if (part.gzipBytes > budgets.deferredPartMaxGzipBytes) {
      violations.add(
        _Violation(
          budgetKey: 'deferred_part_max_gzip_bytes',
          artifact: part.name,
          actualBytes: part.gzipBytes,
          limitBytes: budgets.deferredPartMaxGzipBytes,
        ),
      );
    }
  }

  if (totalRawBytes > budgets.totalJsMaxBytes) {
    violations.add(
      _Violation(
        budgetKey: 'total_js_max_bytes',
        artifact: 'TOTAL (${1 + partStats.length} files)',
        actualBytes: totalRawBytes,
        limitBytes: budgets.totalJsMaxBytes,
      ),
    );
  }
  if (totalGzipBytes > budgets.totalJsMaxGzipBytes) {
    violations.add(
      _Violation(
        budgetKey: 'total_js_max_gzip_bytes',
        artifact: 'TOTAL (${1 + partStats.length} files)',
        actualBytes: totalGzipBytes,
        limitBytes: budgets.totalJsMaxGzipBytes,
      ),
    );
  }

  return violations;
}

void _printTable({
  required String configPath,
  required String buildDir,
  required _Budgets budgets,
  required _ArtifactStats mainStats,
  required List<_ArtifactStats> partStats,
  required int totalRawBytes,
  required int totalGzipBytes,
  required List<_Violation> violations,
}) {
  final all = <_ArtifactStats>[mainStats, ...partStats];
  var nameWidth = 'TOTAL (${all.length} files)'.length;
  for (final item in all) {
    if (item.name.length > nameWidth) {
      nameWidth = item.name.length;
    }
  }
  if (nameWidth < 20) nameWidth = 20;

  final rows = <({String name, String kind, String rawCell, String gzipCell, String status})>[
    (
      name: mainStats.name,
      kind: mainStats.kind,
      rawCell:
          '${_formatBytes(mainStats.rawBytes)} / ${_formatBytes(budgets.mainBundleMaxBytes)}',
      gzipCell:
          '${_formatBytes(mainStats.gzipBytes)} / ${_formatBytes(budgets.mainBundleMaxGzipBytes)}',
      status:
          (mainStats.rawBytes > budgets.mainBundleMaxBytes ||
              mainStats.gzipBytes > budgets.mainBundleMaxGzipBytes)
          ? 'FAIL'
          : 'OK',
    ),
    for (final part in partStats)
      (
        name: part.name,
        kind: part.kind,
        rawCell:
            '${_formatBytes(part.rawBytes)} / ${_formatBytes(budgets.deferredPartMaxBytes)}',
        gzipCell:
            '${_formatBytes(part.gzipBytes)} / ${_formatBytes(budgets.deferredPartMaxGzipBytes)}',
        status:
            (part.rawBytes > budgets.deferredPartMaxBytes ||
                part.gzipBytes > budgets.deferredPartMaxGzipBytes)
            ? 'FAIL'
            : 'OK',
      ),
  ];

  final totalRow = (
    name: 'TOTAL (${all.length} files)',
    kind: 'all',
    rawCell:
        '${_formatBytes(totalRawBytes)} / ${_formatBytes(budgets.totalJsMaxBytes)}',
    gzipCell:
        '${_formatBytes(totalGzipBytes)} / ${_formatBytes(budgets.totalJsMaxGzipBytes)}',
    status:
        (totalRawBytes > budgets.totalJsMaxBytes ||
            totalGzipBytes > budgets.totalJsMaxGzipBytes)
        ? 'FAIL'
        : 'OK',
  );

  var rawWidth = 'Raw'.length;
  var gzipWidth = 'Gzip'.length;
  for (final r in [...rows, totalRow]) {
    if (r.rawCell.length > rawWidth) rawWidth = r.rawCell.length;
    if (r.gzipCell.length > gzipWidth) gzipWidth = r.gzipCell.length;
  }

  stdout.writeln('Web JS Byte Budget Check');
  stdout.writeln('  Config:    $configPath');
  stdout.writeln('  Build dir: $buildDir');
  stdout.writeln();

  final header =
      '${'Artifact'.padRight(nameWidth)}  '
      '${'Kind'.padRight(8)}  '
      '${'Raw'.padLeft(rawWidth)}  '
      '${'Gzip'.padLeft(gzipWidth)}  '
      'Status';
  stdout.writeln(header);
  stdout.writeln('-' * header.length);

  String formatRow(
    ({String name, String kind, String rawCell, String gzipCell, String status})
    r,
  ) =>
      '${r.name.padRight(nameWidth)}  '
      '${r.kind.padRight(8)}  '
      '${r.rawCell.padLeft(rawWidth)}  '
      '${r.gzipCell.padLeft(gzipWidth)}  '
      '${r.status}';

  for (final r in rows) {
    stdout.writeln(formatRow(r));
  }

  stdout.writeln('-' * header.length);
  stdout.writeln(formatRow(totalRow));
  stdout.writeln();

  if (violations.isEmpty) {
    stdout.writeln(
      'PASS: All ${all.length} JS artifact(s) and totals are within budget.',
    );
  } else {
    stderr.writeln('FAIL: ${violations.length} byte budget violation(s):');
    for (final v in violations) {
      stderr.writeln(
        '  - [${v.budgetKey}] ${v.artifact}: '
        '${v.actualBytes} B (${_formatBytes(v.actualBytes)}) > '
        'limit ${v.limitBytes} B (${_formatBytes(v.limitBytes)}) '
        '[+${v.overageBytes} B]',
      );
    }
  }
}

void _printJson({
  required String configPath,
  required String buildDir,
  required _Budgets budgets,
  required _ArtifactStats mainStats,
  required List<_ArtifactStats> partStats,
  required int totalRawBytes,
  required int totalGzipBytes,
  required List<_Violation> violations,
}) {
  final payload = <String, Object?>{
    'ok': violations.isEmpty,
    'config': configPath,
    'build_dir': buildDir,
    'budgets': budgets.toJson(),
    'artifacts': <Map<String, Object?>>[
      mainStats.toJson(),
      for (final part in partStats) part.toJson(),
    ],
    'totals': <String, Object?>{
      'file_count': 1 + partStats.length,
      'raw_bytes': totalRawBytes,
      'gzip_bytes': totalGzipBytes,
    },
    'violations': <Map<String, Object?>>[
      for (final v in violations) v.toJson(),
    ],
  };
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(payload));
}

String _formatBytes(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MiB';
  }
  if (bytes >= 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KiB';
  }
  return '$bytes B';
}

String _basename(File file) {
  final segments = file.uri.pathSegments.where((s) => s.isNotEmpty).toList();
  return segments.isEmpty ? file.path : segments.last;
}

void _runHybridCheck({required File configFile, required bool jsonOutput}) {
  final Object? parsed;
  try {
    parsed = loadYaml(configFile.readAsStringSync());
  } on Object catch (e) {
    stderr.writeln('Failed to parse YAML config ${configFile.path}: $e');
    exitCode = 2;
    return;
  }
  if (parsed is! YamlMap) {
    stderr.writeln('Expected a YAML map at root of ${configFile.path}');
    exitCode = 2;
    return;
  }

  final hybridNode = parsed['hybrid'];
  if (hybridNode is! YamlMap) {
    stderr.writeln(
      'Missing "hybrid" section in ${configFile.path} '
      '(required when running with --hybrid)',
    );
    exitCode = 2;
    return;
  }

  final ssrNode = hybridNode['ssr_shell'];
  final islandNode = hybridNode['flutter_island'];
  if (ssrNode is! YamlMap || islandNode is! YamlMap) {
    stderr.writeln(
      '"hybrid" section in ${configFile.path} requires "ssr_shell" and '
      '"flutter_island" maps.',
    );
    exitCode = 2;
    return;
  }

  final ssrBuildDir = ssrNode['build_dir'];
  final islandBuildDir = islandNode['build_dir'];
  if (ssrBuildDir is! String ||
      ssrBuildDir.isEmpty ||
      islandBuildDir is! String ||
      islandBuildDir.isEmpty) {
    stderr.writeln(
      'Invalid or missing "build_dir" under hybrid.ssr_shell or '
      'hybrid.flutter_island in ${configFile.path}.',
    );
    exitCode = 2;
    return;
  }

  final ssrDir = Directory(ssrBuildDir);
  if (!ssrDir.existsSync()) {
    stderr.writeln(
      'SSR build directory not found: ${ssrDir.path} '
      '(run `dart run apps/hybrid_storefront_jaspr/bin/render_ssr.dart` first)',
    );
    exitCode = 2;
    return;
  }

  final islandDir = Directory(islandBuildDir);
  if (!islandDir.existsSync()) {
    stderr.writeln(
      'Flutter island build directory not found: ${islandDir.path} '
      '(run `cd apps/hybrid_checkout_island && flutter build web --base-href /island/` first)',
    );
    exitCode = 2;
    return;
  }

  final ssrBudgets = ssrNode['budgets'];
  final islandBudgetsNode = islandNode['budgets'];
  if (ssrBudgets is! YamlMap || islandBudgetsNode is! YamlMap) {
    stderr.writeln(
      'Missing "budgets" map under hybrid.ssr_shell or hybrid.flutter_island '
      'in ${configFile.path}.',
    );
    exitCode = 2;
    return;
  }

  int? readInt(YamlMap map, String section, String key) {
    final value = map[key];
    if (value is! int || value < 0) {
      stderr.writeln(
        'Invalid or missing non-negative integer "$section.$key" in '
        '${configFile.path}',
      );
      return null;
    }
    return value;
  }

  final htmlMax = readInt(ssrBudgets, 'hybrid.ssr_shell.budgets', 'html_max_bytes');
  final htmlGzipMax = readInt(
    ssrBudgets,
    'hybrid.ssr_shell.budgets',
    'html_max_gzip_bytes',
  );
  final jsMax = readInt(
    ssrBudgets,
    'hybrid.ssr_shell.budgets',
    'initial_js_max_bytes',
  );
  final jsGzipMax = readInt(
    ssrBudgets,
    'hybrid.ssr_shell.budgets',
    'initial_js_max_gzip_bytes',
  );
  final islandMainMax = readInt(
    islandBudgetsNode,
    'hybrid.flutter_island.budgets',
    'main_bundle_max_bytes',
  );
  final islandMainGzipMax = readInt(
    islandBudgetsNode,
    'hybrid.flutter_island.budgets',
    'main_bundle_max_gzip_bytes',
  );
  final islandPartMax = readInt(
    islandBudgetsNode,
    'hybrid.flutter_island.budgets',
    'deferred_part_max_bytes',
  );
  final islandPartGzipMax = readInt(
    islandBudgetsNode,
    'hybrid.flutter_island.budgets',
    'deferred_part_max_gzip_bytes',
  );
  final islandTotalMax = readInt(
    islandBudgetsNode,
    'hybrid.flutter_island.budgets',
    'total_js_max_bytes',
  );
  final islandTotalGzipMax = readInt(
    islandBudgetsNode,
    'hybrid.flutter_island.budgets',
    'total_js_max_gzip_bytes',
  );

  if (htmlMax == null ||
      htmlGzipMax == null ||
      jsMax == null ||
      jsGzipMax == null ||
      islandMainMax == null ||
      islandMainGzipMax == null ||
      islandPartMax == null ||
      islandPartGzipMax == null ||
      islandTotalMax == null ||
      islandTotalGzipMax == null) {
    exitCode = 2;
    return;
  }

  final islandBudgets = _Budgets(
    mainBundleMaxBytes: islandMainMax,
    mainBundleMaxGzipBytes: islandMainGzipMax,
    deferredPartMaxBytes: islandPartMax,
    deferredPartMaxGzipBytes: islandPartGzipMax,
    totalJsMaxBytes: islandTotalMax,
    totalJsMaxGzipBytes: islandTotalGzipMax,
  );

  final requiredSubstrings = <String>[
    for (final s
        in (ssrNode['required_html_substrings'] as YamlList? ?? const []))
      s as String,
  ];
  final forbiddenSubstrings = <String>[
    for (final s
        in (ssrNode['forbidden_html_substrings'] as YamlList? ?? const []))
      s as String,
  ];

  final violations = <String>[];
  final ssrArtifacts = <_ArtifactStats>[];

  for (final name in (ssrNode['html_files'] as YamlList).cast<String>()) {
    final file = File('${ssrDir.path}${Platform.pathSeparator}$name');
    if (!file.existsSync()) {
      stderr.writeln('Missing SSR HTML artifact: ${file.path}');
      exitCode = 2;
      return;
    }
    final stats = _measureArtifact(file, kind: 'ssr_html');
    ssrArtifacts.add(stats);
    final html = file.readAsStringSync();
    if (stats.rawBytes > htmlMax) {
      violations.add(
        '[ssr_shell.html_max_bytes] $name: ${stats.rawBytes} B > $htmlMax B',
      );
    }
    if (stats.gzipBytes > htmlGzipMax) {
      violations.add(
        '[ssr_shell.html_max_gzip_bytes] $name: '
        '${stats.gzipBytes} B > $htmlGzipMax B',
      );
    }
    for (final req in requiredSubstrings) {
      if (!html.contains(req)) {
        violations.add(
          '[ssr_shell.seo] $name missing required substring "$req"',
        );
      }
    }
    for (final forbidden in forbiddenSubstrings) {
      if (html.contains(forbidden)) {
        violations.add(
          '[ssr_shell.non_eager] $name must not contain "$forbidden"',
        );
      }
    }
  }

  for (final name in (ssrNode['js_files'] as YamlList).cast<String>()) {
    final file = File('${ssrDir.path}${Platform.pathSeparator}$name');
    if (!file.existsSync()) {
      stderr.writeln('Missing SSR JS artifact: ${file.path}');
      exitCode = 2;
      return;
    }
    final stats = _measureArtifact(file, kind: 'ssr_js');
    ssrArtifacts.add(stats);
    if (stats.rawBytes > jsMax) {
      violations.add(
        '[ssr_shell.initial_js_max_bytes] $name: ${stats.rawBytes} B > $jsMax B',
      );
    }
    if (stats.gzipBytes > jsGzipMax) {
      violations.add(
        '[ssr_shell.initial_js_max_gzip_bytes] $name: '
        '${stats.gzipBytes} B > $jsGzipMax B',
      );
    }
  }

  final mainFile = File(
    '${islandDir.path}${Platform.pathSeparator}main.dart.js',
  );
  if (!mainFile.existsSync()) {
    stderr.writeln('Missing Flutter island main bundle: ${mainFile.path}');
    exitCode = 2;
    return;
  }

  final mainStats = _measureArtifact(mainFile, kind: 'island_main');
  final partFiles = _discoverPartFiles(islandDir);
  final partStats = <_ArtifactStats>[
    for (final part in partFiles)
      _measureArtifact(part, kind: 'island_deferred'),
  ];

  final requireDeferredParts =
      (islandNode['require_deferred_parts'] as bool?) ?? true;
  if (requireDeferredParts && partStats.isEmpty) {
    violations.add(
      '[flutter_island.deferred_parts] Expected at least one deferred '
      'main.dart.js_*.part.js chunk in ${islandDir.path}',
    );
  }

  final totalRaw =
      mainStats.rawBytes +
      partStats.fold<int>(0, (sum, item) => sum + item.rawBytes);
  final totalGzip =
      mainStats.gzipBytes +
      partStats.fold<int>(0, (sum, item) => sum + item.gzipBytes);

  final islandViolations = _evaluateBudgets(
    budgets: islandBudgets,
    mainStats: mainStats,
    partStats: partStats,
    totalRawBytes: totalRaw,
    totalGzipBytes: totalGzip,
  );
  for (final v in islandViolations) {
    violations.add(
      '[flutter_island.${v.budgetKey}] ${v.artifact}: '
      '${v.actualBytes} B > ${v.limitBytes} B',
    );
  }

  final islandArtifacts = <_ArtifactStats>[mainStats, ...partStats];

  if (jsonOutput) {
    final payload = <String, Object?>{
      'ok': violations.isEmpty,
      'config': configFile.path,
      'mode': 'hybrid',
      'ssr_shell': <String, Object?>{
        'build_dir': ssrDir.path,
        'artifacts': <Map<String, Object?>>[
          for (final a in ssrArtifacts) a.toJson(),
        ],
      },
      'flutter_island': <String, Object?>{
        'build_dir': islandDir.path,
        'budgets': islandBudgets.toJson(),
        'artifacts': <Map<String, Object?>>[
          for (final a in islandArtifacts) a.toJson(),
        ],
        'totals': <String, Object?>{
          'file_count': islandArtifacts.length,
          'raw_bytes': totalRaw,
          'gzip_bytes': totalGzip,
        },
      },
      'violations': violations,
    };
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(payload));
  } else {
    stdout.writeln(
      'Hybrid Jaspr SSR Shell vs. Deferred Flutter Web Island Byte Budgets',
    );
    stdout.writeln('  Config: ${configFile.path}');
    stdout.writeln();
    stdout.writeln('1. Initial Jaspr SSR Shell (${ssrDir.path})');
    for (final a in ssrArtifacts) {
      stdout.writeln(
        '   - ${a.name} (${a.kind}): '
        '${_formatBytes(a.rawBytes)} raw, ${_formatBytes(a.gzipBytes)} gzip',
      );
    }
    stdout.writeln();
    stdout.writeln('2. Deferred Flutter Web Island (${islandDir.path})');
    for (final a in islandArtifacts) {
      stdout.writeln(
        '   - ${a.name} (${a.kind}): '
        '${_formatBytes(a.rawBytes)} raw, ${_formatBytes(a.gzipBytes)} gzip',
      );
    }
    stdout.writeln(
      '   - TOTAL island JS: ${_formatBytes(totalRaw)} raw, '
      '${_formatBytes(totalGzip)} gzip',
    );
    stdout.writeln();
    if (violations.isEmpty) {
      stdout.writeln(
        'PASS: Initial SSR shell SEO/non-eager checks and all hybrid byte budgets passed.',
      );
    } else {
      stderr.writeln(
        'FAIL: ${violations.length} hybrid budget/SEO violation(s):',
      );
      for (final v in violations) {
        stderr.writeln('  - $v');
      }
    }
  }

  if (violations.isNotEmpty) {
    exitCode = 1;
  }
}
