import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// Verifies both sides of the Hybrid Jaspr SSR Shell + Deferred Flutter Web
/// MFE Island showcase against `tool/hybrid_byte_budgets.yaml`:
///
///   1. Initial Jaspr SSR HTML & minimal JS byte budgets (raw + gzip) and
///      SEO/non-eager invariants (no `flutter_bootstrap.js`, `main.dart.js`,
///      or `canvaskit` on initial routes).
///   2. Deferred Flutter Web island `main.dart.js`, `main.dart.js_*.part.js`
///      deferred MFE chunks, and total island JS byte budgets (raw + gzip).
///
/// Exit codes:
///   0 — all SSR assertions and byte budgets pass
///   1 — one or more budget or SEO/non-eager assertions failed
///   2 — invalid CLI arguments, missing/malformed config, or missing build output
void main(List<String> args) {
  var configPath = 'tool/hybrid_byte_budgets.yaml';
  var jsonOutput = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--help' || arg == '-h') {
      stdout.writeln(
        'Usage: dart run tool/check_hybrid_budgets.dart '
        '[--config <path>] [--json] [--help]',
      );
      return;
    } else if (arg == '--json') {
      jsonOutput = true;
    } else if (arg == '--config' && i + 1 < args.length) {
      configPath = args[++i];
    } else if (arg.startsWith('--config=')) {
      configPath = arg.substring('--config='.length);
    } else {
      stderr.writeln('Unknown argument: $arg');
      exitCode = 2;
      return;
    }
  }

  final configFile = File(configPath);
  if (!configFile.existsSync()) {
    stderr.writeln('Config file not found: $configPath');
    exitCode = 2;
    return;
  }

  final Object? parsed;
  try {
    parsed = loadYaml(configFile.readAsStringSync());
  } on Object catch (e) {
    stderr.writeln('Failed to parse YAML $configPath: $e');
    exitCode = 2;
    return;
  }
  if (parsed is! YamlMap) {
    stderr.writeln('Expected YAML map at root of $configPath');
    exitCode = 2;
    return;
  }

  final ssrNode = parsed['ssr_shell'];
  final islandNode = parsed['flutter_island'];
  if (ssrNode is! YamlMap || islandNode is! YamlMap) {
    stderr.writeln('Config requires "ssr_shell" and "flutter_island" maps.');
    exitCode = 2;
    return;
  }

  final ssrDir = Directory(ssrNode['build_dir'] as String);
  if (!ssrDir.existsSync()) {
    stderr.writeln(
      'SSR build directory not found: ${ssrDir.path} '
      '(run `dart run apps/hybrid_storefront_jaspr/bin/render_ssr.dart` first)',
    );
    exitCode = 2;
    return;
  }

  final islandDir = Directory(islandNode['build_dir'] as String);
  if (!islandDir.existsSync()) {
    stderr.writeln(
      'Flutter island build directory not found: ${islandDir.path} '
      '(run `cd apps/hybrid_checkout_island && flutter build web --base-href /island/` first)',
    );
    exitCode = 2;
    return;
  }

  final violations = <String>[];
  final report = <String, Object?>{
    'config': configPath,
    'ssr_shell': <String, Object?>{},
    'flutter_island': <String, Object?>{},
  };

  // --- 1. SSR Shell HTML + Initial JS + SEO/non-eager assertions ---
  final ssrBudgets = ssrNode['budgets'] as YamlMap;
  final htmlMax = ssrBudgets['html_max_bytes'] as int;
  final htmlGzipMax = ssrBudgets['html_max_gzip_bytes'] as int;
  final jsMax = ssrBudgets['initial_js_max_bytes'] as int;
  final jsGzipMax = ssrBudgets['initial_js_max_gzip_bytes'] as int;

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

  final ssrArtifacts = <Map<String, Object?>>[];
  for (final name in (ssrNode['html_files'] as YamlList).cast<String>()) {
    final file = File('${ssrDir.path}${Platform.pathSeparator}$name');
    if (!file.existsSync()) {
      stderr.writeln('Missing SSR HTML artifact: ${file.path}');
      exitCode = 2;
      return;
    }
    final bytes = file.readAsBytesSync();
    final gzipBytes = gzip.encode(bytes).length;
    final html = utf8.decode(bytes);
    ssrArtifacts.add(<String, Object?>{
      'name': name,
      'kind': 'ssr_html',
      'raw_bytes': bytes.length,
      'gzip_bytes': gzipBytes,
    });
    if (bytes.length > htmlMax) {
      violations.add(
        '[ssr_shell.html_max_bytes] $name: ${bytes.length} B > $htmlMax B',
      );
    }
    if (gzipBytes > htmlGzipMax) {
      violations.add(
        '[ssr_shell.html_max_gzip_bytes] $name: $gzipBytes B > $htmlGzipMax B',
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
    final bytes = file.readAsBytesSync();
    final gzipBytes = gzip.encode(bytes).length;
    ssrArtifacts.add(<String, Object?>{
      'name': name,
      'kind': 'ssr_js',
      'raw_bytes': bytes.length,
      'gzip_bytes': gzipBytes,
    });
    if (bytes.length > jsMax) {
      violations.add(
        '[ssr_shell.initial_js_max_bytes] $name: ${bytes.length} B > $jsMax B',
      );
    }
    if (gzipBytes > jsGzipMax) {
      violations.add(
        '[ssr_shell.initial_js_max_gzip_bytes] $name: $gzipBytes B > $jsGzipMax B',
      );
    }
  }
  report['ssr_shell'] = <String, Object?>{
    'build_dir': ssrDir.path,
    'artifacts': ssrArtifacts,
  };

  // --- 2. Deferred Flutter Web Island JS + Deferred Part Chunks ---
  final islandBudgets = islandNode['budgets'] as YamlMap;
  final mainMax = islandBudgets['main_bundle_max_bytes'] as int;
  final mainGzipMax = islandBudgets['main_bundle_max_gzip_bytes'] as int;
  final partMax = islandBudgets['deferred_part_max_bytes'] as int;
  final partGzipMax = islandBudgets['deferred_part_max_gzip_bytes'] as int;
  final totalMax = islandBudgets['total_js_max_bytes'] as int;
  final totalGzipMax = islandBudgets['total_js_max_gzip_bytes'] as int;
  final requireDeferredParts =
      (islandNode['require_deferred_parts'] as bool?) ?? true;

  final mainFile = File(
    '${islandDir.path}${Platform.pathSeparator}main.dart.js',
  );
  if (!mainFile.existsSync()) {
    stderr.writeln('Missing Flutter island main bundle: ${mainFile.path}');
    exitCode = 2;
    return;
  }

  final mainBytes = mainFile.readAsBytesSync();
  final mainGzip = gzip.encode(mainBytes).length;
  final partFiles =
      islandDir.listSync(followLinks: false).whereType<File>().where((f) {
        final name = _basename(f);
        return name.startsWith('main.dart.js_') && name.endsWith('.part.js');
      }).toList()..sort((a, b) => _basename(a).compareTo(_basename(b)));

  if (requireDeferredParts && partFiles.isEmpty) {
    violations.add(
      '[flutter_island.deferred_parts] Expected at least one deferred '
      'main.dart.js_*.part.js chunk in ${islandDir.path}',
    );
  }

  final islandArtifacts = <Map<String, Object?>>[
    <String, Object?>{
      'name': 'main.dart.js',
      'kind': 'island_main',
      'raw_bytes': mainBytes.length,
      'gzip_bytes': mainGzip,
    },
  ];
  var totalRaw = mainBytes.length;
  var totalGzip = mainGzip;

  if (mainBytes.length > mainMax) {
    violations.add(
      '[flutter_island.main_bundle_max_bytes] main.dart.js: '
      '${mainBytes.length} B > $mainMax B',
    );
  }
  if (mainGzip > mainGzipMax) {
    violations.add(
      '[flutter_island.main_bundle_max_gzip_bytes] main.dart.js: '
      '$mainGzip B > $mainGzipMax B',
    );
  }

  for (final part in partFiles) {
    final name = _basename(part);
    final bytes = part.readAsBytesSync();
    final gz = gzip.encode(bytes).length;
    totalRaw += bytes.length;
    totalGzip += gz;
    islandArtifacts.add(<String, Object?>{
      'name': name,
      'kind': 'island_deferred',
      'raw_bytes': bytes.length,
      'gzip_bytes': gz,
    });
    if (bytes.length > partMax) {
      violations.add(
        '[flutter_island.deferred_part_max_bytes] $name: '
        '${bytes.length} B > $partMax B',
      );
    }
    if (gz > partGzipMax) {
      violations.add(
        '[flutter_island.deferred_part_max_gzip_bytes] $name: '
        '$gz B > $partGzipMax B',
      );
    }
  }

  if (totalRaw > totalMax) {
    violations.add(
      '[flutter_island.total_js_max_bytes] TOTAL: $totalRaw B > $totalMax B',
    );
  }
  if (totalGzip > totalGzipMax) {
    violations.add(
      '[flutter_island.total_js_max_gzip_bytes] TOTAL: $totalGzip B > $totalGzipMax B',
    );
  }

  report['flutter_island'] = <String, Object?>{
    'build_dir': islandDir.path,
    'artifacts': islandArtifacts,
    'totals': <String, Object?>{'raw_bytes': totalRaw, 'gzip_bytes': totalGzip},
  };
  report['ok'] = violations.isEmpty;
  report['violations'] = violations;

  if (jsonOutput) {
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(report));
  } else {
    stdout.writeln(
      'Hybrid Jaspr SSR Shell vs. Deferred Flutter Web Island Byte Budgets',
    );
    stdout.writeln('  Config: $configPath');
    stdout.writeln();
    stdout.writeln('1. Initial Jaspr SSR Shell (${ssrDir.path})');
    for (final a in ssrArtifacts) {
      stdout.writeln(
        '   - ${a['name']} (${a['kind']}): '
        '${_fmt(a['raw_bytes'] as int)} raw, ${_fmt(a['gzip_bytes'] as int)} gzip',
      );
    }
    stdout.writeln();
    stdout.writeln('2. Deferred Flutter Web Island (${islandDir.path})');
    for (final a in islandArtifacts) {
      stdout.writeln(
        '   - ${a['name']} (${a['kind']}): '
        '${_fmt(a['raw_bytes'] as int)} raw, ${_fmt(a['gzip_bytes'] as int)} gzip',
      );
    }
    stdout.writeln(
      '   - TOTAL island JS: ${_fmt(totalRaw)} raw, ${_fmt(totalGzip)} gzip',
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

String _fmt(int bytes) {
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
