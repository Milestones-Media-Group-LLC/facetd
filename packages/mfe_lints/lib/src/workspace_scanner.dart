import 'dart:io';

import 'contract_surface.dart';
import 'lint_rules.dart';

/// Lint results for a single file that contains at least one violation.
class MfeLintFileResult {
  /// Path relative to the workspace root, using forward slashes.
  final String path;

  /// Violations found in [path], sorted by source offset.
  final List<MfeLintViolation> violations;

  const MfeLintFileResult({required this.path, required this.violations});
}

/// Aggregated result of an [MfeWorkspaceScanner.scan] run.
class MfeLintReport {
  /// Absolute path of the scanned workspace root.
  final String rootPath;

  /// Number of `.dart` files that were parsed and analyzed.
  final int filesScanned;

  /// Only the files that produced at least one violation.
  final List<MfeLintFileResult> files;

  /// Wall-clock time taken by the scan.
  final Duration elapsed;

  const MfeLintReport({
    required this.rootPath,
    required this.filesScanned,
    required this.files,
    required this.elapsed,
  });

  /// Violation counts (warnings excluded) keyed by rule id. Always contains
  /// every rule in [MfeLinter.ruleIds] (with `0` when a rule produced none).
  Map<String, int> get countsByRule {
    final counts = <String, int>{for (final id in MfeLinter.ruleIds) id: 0};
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
    buffer
      ..writeln()
      ..writeln(
        'Files scanned: $filesScanned  Elapsed: ${elapsed.inMilliseconds}ms',
      );
    return buffer.toString();
  }
}

/// Walks the workspace and runs [MfeLinter] over every Dart file.
class MfeWorkspaceScanner {
  MfeWorkspaceScanner._();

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
    final pubspec = File('${dir.path}${Platform.pathSeparator}pubspec.yaml');
    if (pubspec.existsSync()) {
      final hasWorkspaceKey = pubspec.readAsLinesSync().any(
        (line) => RegExp(r'^workspace\s*:').hasMatch(line),
      );
      if (hasWorkspaceKey) return true;
    }
    final sep = Platform.pathSeparator;
    return Directory('${dir.path}${sep}apps').existsSync() &&
        Directory('${dir.path}${sep}features').existsSync();
  }

  /// Scans every `*.dart` file under `root/<roots>` recursively (skipping
  /// [skippedDirectoryNames]) and runs [MfeLinter.analyzeSource] with the
  /// root-relative forward-slash path as `filePath`.
  static MfeLintReport scan(
    Directory root, {
    List<String> roots = defaultRoots,
  }) {
    final stopwatch = Stopwatch()..start();
    final absoluteRoot = root.absolute;
    final rootPrefix = _withTrailingSeparator(absoluteRoot.path);

    var filesScanned = 0;
    final results = <MfeLintFileResult>[];

    for (final rootName in roots) {
      final dir = Directory(
        '${absoluteRoot.path}${Platform.pathSeparator}$rootName',
      );
      if (!dir.existsSync()) continue;

      for (final file in _dartFiles(dir)) {
        filesScanned++;
        final relativePath = _relativePath(file.path, rootPrefix);
        final violations = MfeLinter.analyzeSource(
          filePath: relativePath,
          sourceCode: file.readAsStringSync(),
        );
        if (violations.isNotEmpty) {
          results.add(
            MfeLintFileResult(path: relativePath, violations: violations),
          );
        }
      }
    }

    if (roots.contains('contracts')) {
      final contractsDir = Directory(
        '${absoluteRoot.path}${Platform.pathSeparator}contracts',
      );
      if (contractsDir.existsSync()) {
        final packages = contractsDir.listSync().whereType<Directory>().toList()
          ..sort((a, b) => a.path.compareTo(b.path));
        for (final package in packages) {
          final violations = checkContractPackage(package);
          if (violations.isNotEmpty) {
            results.add(
              MfeLintFileResult(
                path: _relativePath(
                  '${package.path}${Platform.pathSeparator}$contractLockFileName',
                  rootPrefix,
                ),
                violations: violations,
              ),
            );
          }
        }
      }
    }

    results.sort((a, b) => a.path.compareTo(b.path));
    stopwatch.stop();

    return MfeLintReport(
      rootPath: absoluteRoot.path,
      filesScanned: filesScanned,
      files: results,
      elapsed: stopwatch.elapsed,
    );
  }

  /// INV-06 for one `contracts/*` package: diffs its current surface against
  /// `contract.lock.json`. Unversioned packages (no `@MicroContract`) are
  /// skipped; a versioned package without a lock is a violation.
  static List<MfeLintViolation> checkContractPackage(Directory package) {
    final current = ContractSurface.extract(package);
    if (!current.isVersioned) return const [];

    MfeLintViolation violation(String message, {bool isWarning = false}) =>
        MfeLintViolation(
          ruleId: 'INV-06',
          message: message,
          offset: 0,
          line: 1,
          isWarning: isWarning,
        );

    final lock = ContractSurface.readLock(package);
    if (lock == null) {
      return [
        violation(
          'Contract "${current.name}" has no $contractLockFileName; run '
          '`mfe_lint --update-contract-locks` and commit it.',
        ),
      ];
    }

    final diff = ContractDiff.compare(lock, current);
    return [
      for (final problem in current.problems) violation(problem),
      for (final change in diff.unversionedBreaking)
        violation(
          '$change Breaking change to "${current.name}" requires a major '
          'version bump (lock: ${lock.version}, now: ${current.version}).',
        ),
      for (final change in diff.unversionedAdditive)
        violation(
          '$change Additive change to "${current.name}" should bump the minor '
          'version (lock: ${lock.version}, now: ${current.version}).',
          isWarning: true,
        ),
    ];
  }

  /// Rewrites `contract.lock.json` for every versioned `contracts/*` package
  /// under [root] and returns the paths of the packages that were written.
  static List<String> updateContractLocks(Directory root) {
    final contractsDir = Directory(
      '${root.absolute.path}${Platform.pathSeparator}contracts',
    );
    if (!contractsDir.existsSync()) return const [];
    final written = <String>[];
    final packages = contractsDir.listSync().whereType<Directory>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final package in packages) {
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
