import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// Represents an inline `actions/github-script` block extracted from a workflow.
class GithubScriptBlock {
  const GithubScriptBlock({
    required this.file,
    required this.jobId,
    required this.stepName,
    required this.script,
    required this.startLine,
    required this.isLiteralScalar,
  });

  final String file;
  final String jobId;
  final String stepName;
  final String script;
  final int startLine;
  final bool isLiteralScalar;
}

/// Validates `.github/workflows/*.{yml,yaml}` schema, command references,
/// cross-workflow parity, and embedded `actions/github-script` JS syntax.
Future<void> validateWorkflows(
  Directory root,
  List<String> errors, {
  bool requireNode = false,
  String nodeExecutable = 'node',
}) async {
  final workflowsDir = Directory('${root.path}/.github/workflows');
  if (!workflowsDir.existsSync()) return;

  final workflowFiles =
      workflowsDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.yml') || f.path.endsWith('.yaml'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  if (workflowFiles.isEmpty) return;

  final melosScripts = _readMelosScriptNames(root, errors);
  final lockFileIgnored = _isPubspecLockGitignored(root);
  final flutterVersions = <String, List<String>>{};
  final parsedByName = <String, _ParsedWorkflow>{};
  final scriptBlocks = <GithubScriptBlock>[];

  for (final file in workflowFiles) {
    final rel = _rel(root, file.path);
    final fileName = file.uri.pathSegments.last;
    final parsed = _parseWorkflowFile(
      root: root,
      file: file,
      relPath: rel,
      melosScripts: melosScripts,
      lockFileIgnored: lockFileIgnored,
      flutterVersions: flutterVersions,
      scriptBlocks: scriptBlocks,
      errors: errors,
    );
    if (parsed != null) {
      parsedByName[fileName] = parsed;
    }
  }

  _checkFlutterVersionParity(flutterVersions, errors);
  _checkGateParity(parsedByName, errors);

  await validateGithubScriptsWithNode(
    scriptBlocks,
    requireNode: requireNode || Platform.environment['CI'] == 'true',
    nodeExecutable: nodeExecutable,
    errors: errors,
  );
}

/// Replaces `${{ ... }}` GitHub Actions expression spans with `__GH_EXPR__`
/// plus preserved newlines so Node V8 can syntax-check inline JS blocks.
String sanitizeGithubExpressions(
  String source, {
  required String file,
  required int baseLine,
  required List<String> errors,
}) {
  final out = StringBuffer();
  var i = 0;
  var line = baseLine;

  while (i < source.length) {
    final nextExpr = source.indexOf(r'${{', i);
    if (nextExpr == -1) {
      out.write(source.substring(i));
      break;
    }

    final chunk = source.substring(i, nextExpr);
    out.write(chunk);
    line += _countNewlines(chunk);

    final exprStartLine = line;
    var j = nextExpr + 3;
    var inSingleQuote = false;
    var closed = false;

    while (j < source.length) {
      final ch = source[j];
      if (ch == '\n') {
        line++;
      }
      if (inSingleQuote) {
        if (ch == "'") {
          // GitHub expression strings escape single quotes as '' (not \').
          if (j + 1 < source.length && source[j + 1] == "'") {
            j += 2;
            continue;
          }
          inSingleQuote = false;
        }
        j++;
        continue;
      }

      if (ch == "'") {
        inSingleQuote = true;
        j++;
        continue;
      }
      if (ch == '}' && j + 1 < source.length && source[j + 1] == '}') {
        closed = true;
        j += 2;
        break;
      }
      j++;
    }

    if (!closed) {
      errors.add(
        '$file:$exprStartLine: Unclosed GitHub Actions expression `\${{ ... }}`.',
      );
      return out.toString();
    }

    final spanNewlines = _countNewlines(source.substring(nextExpr, j));
    out.write('__GH_EXPR__');
    for (var n = 0; n < spanNewlines; n++) {
      out.write('\n');
    }
    i = j;
  }

  return out.toString();
}

/// Compiles extracted `actions/github-script` blocks via `new AsyncFunction(...)`
/// in a single batched Node.js subprocess without executing them.
Future<void> validateGithubScriptsWithNode(
  List<GithubScriptBlock> blocks, {
  required bool requireNode,
  required List<String> errors,
  String nodeExecutable = 'node',
}) async {
  if (blocks.isEmpty) return;

  final sanitizedEntries = <Map<String, Object?>>[];
  for (final block in blocks) {
    final exprErrors = <String>[];
    final code = sanitizeGithubExpressions(
      block.script,
      file: block.file,
      baseLine: block.startLine,
      errors: exprErrors,
    );
    if (exprErrors.isNotEmpty) {
      errors.addAll(exprErrors);
      continue;
    }
    sanitizedEntries.add(<String, Object?>{
      'file': block.file,
      'jobId': block.jobId,
      'stepName': block.stepName,
      'startLine': block.startLine,
      'isLiteralScalar': block.isLiteralScalar,
      'code': code,
    });
  }

  if (sanitizedEntries.isEmpty) return;

  Process process;
  try {
    process = await Process.start(nodeExecutable, const [
      '-e',
      _nodeValidatorJs,
    ]);
  } on ProcessException catch (e) {
    final msg =
        'Unable to run "$nodeExecutable" to syntax-check actions/github-script blocks: ${e.message}';
    if (requireNode) {
      errors.add(msg);
    } else {
      stderr.writeln('Warning: $msg');
    }
    return;
  }

  process.stdin.write(jsonEncode(sanitizedEntries));
  await process.stdin.close();

  final stdoutFuture = utf8.decodeStream(process.stdout);
  final stderrFuture = utf8.decodeStream(process.stderr);
  final exitCodeResult = await process.exitCode;
  final outText = (await stdoutFuture).trim();
  final errText = (await stderrFuture).trim();

  if (exitCodeResult != 0 || outText.isEmpty) {
    final msg =
        'Node.js syntax validation failed (exit=$exitCodeResult)'
        '${errText.isEmpty ? '' : ': $errText'}';
    if (requireNode) {
      errors.add(msg);
    } else {
      stderr.writeln('Warning: $msg');
    }
    return;
  }

  final decoded = jsonDecode(outText);
  if (decoded is! List<Object?>) {
    errors.add('Unexpected response from Node.js script validator.');
    return;
  }

  for (final item in decoded) {
    if (item is! Map<String, Object?>) continue;
    final ok = item['ok'] == true;
    if (ok) continue;
    final file = item['file']?.toString() ?? 'unknown';
    final jobId = item['jobId']?.toString() ?? 'unknown';
    final detail = item['error']?.toString() ?? 'JavaScript syntax error';
    errors.add(
      'Invalid actions/github-script JS in $file (job "$jobId"): $detail',
    );
  }
}

class _ParsedWorkflow {
  _ParsedWorkflow({
    required this.relPath,
    required this.runCommands,
    required this.hasMacosGoldens,
    required this.hasGoldensPubCacheKey,
    required this.hasGoldensFailureArtifact,
  });

  final String relPath;
  final List<String> runCommands;
  final bool hasMacosGoldens;
  final bool hasGoldensPubCacheKey;
  final bool hasGoldensFailureArtifact;
}

_ParsedWorkflow? _parseWorkflowFile({
  required Directory root,
  required File file,
  required String relPath,
  required Set<String> melosScripts,
  required bool lockFileIgnored,
  required Map<String, List<String>> flutterVersions,
  required List<GithubScriptBlock> scriptBlocks,
  required List<String> errors,
}) {
  final rawText = file.readAsStringSync();
  late final YamlNode rootNode;
  try {
    rootNode = loadYamlNode(rawText, sourceUrl: file.uri);
  } on YamlException catch (e) {
    errors.add('YAML parse error in $relPath: $e');
    return null;
  }

  if (rootNode is! YamlMap) {
    errors.add('Workflow $relPath must have a YAML mapping at its root.');
    return null;
  }

  final nameNode = _lookup(rootNode, 'name');
  if (nameNode == null ||
      nameNode.value is! String ||
      (nameNode.value as String).trim().isEmpty) {
    errors.add('Workflow $relPath is missing a non-empty "name".');
  }

  final onNode = _lookup(rootNode, 'on');
  if (onNode == null) {
    errors.add('Workflow $relPath is missing an "on" trigger block.');
  }

  final triggersTrunkPush = _triggersTrunkPush(onNode);
  if (triggersTrunkPush) {
    final topConcurrency = _lookup(rootNode, 'concurrency');
    _checkConcurrencyCancellation(
      concurrencyNode: topConcurrency,
      location: '$relPath concurrency',
      errors: errors,
    );
  }

  final envNode = _lookup(rootNode, 'env');
  if (envNode is YamlMap) {
    final flutterVersionNode = _lookup(envNode, 'FLUTTER_VERSION');
    if (flutterVersionNode != null && flutterVersionNode.value is String) {
      final version = (flutterVersionNode.value as String).trim();
      flutterVersions.putIfAbsent(version, () => <String>[]).add(relPath);
    }
  }

  final jobsNode = _lookup(rootNode, 'jobs');
  if (jobsNode is! YamlMap || jobsNode.nodes.isEmpty) {
    errors.add('Workflow $relPath must define a non-empty "jobs" map.');
    return null;
  }

  final runCommands = <String>[];
  var hasMacosGoldens = false;
  var hasGoldensPubCacheKey = false;
  var hasGoldensFailureArtifact = false;

  for (final jobEntry in jobsNode.nodes.entries) {
    final jobId = jobEntry.key.toString();
    final jobNode = jobEntry.value;
    if (jobNode is! YamlMap) {
      errors.add('Job "$jobId" in $relPath must be a YAML mapping.');
      continue;
    }

    if (triggersTrunkPush) {
      _checkConcurrencyCancellation(
        concurrencyNode: _lookup(jobNode, 'concurrency'),
        location: '$relPath job "$jobId" concurrency',
        errors: errors,
      );
    }

    final usesNode = _lookup(jobNode, 'uses');
    if (usesNode != null) {
      final usesVal = usesNode.value?.toString() ?? '';
      if (usesVal.startsWith('./.github/')) {
        final localTarget = '${root.path}/${usesVal.substring(2)}';
        if (!FileSystemEntity.isFileSync(localTarget) &&
            !FileSystemEntity.isDirectorySync(localTarget)) {
          errors.add(
            '$relPath job "$jobId" references missing local workflow/action "$usesVal".',
          );
        }
      }
      continue;
    }

    final runsOnNode = _lookup(jobNode, 'runs-on');
    if (runsOnNode == null || runsOnNode.value == null) {
      errors.add('Job "$jobId" in $relPath is missing "runs-on".');
    }

    final stepsNode = _lookup(jobNode, 'steps');
    if (stepsNode is! YamlList || stepsNode.nodes.isEmpty) {
      errors.add(
        'Job "$jobId" in $relPath must define a non-empty "steps" list.',
      );
      continue;
    }

    final isMacosJob = runsOnNode?.value?.toString().contains('macos') ?? false;
    var jobRunsGoldens = false;
    var jobHasPubCacheKey = false;
    var jobUploadsFailureArtifact = false;

    for (var idx = 0; idx < stepsNode.nodes.length; idx++) {
      final stepNode = stepsNode.nodes[idx];
      if (stepNode is! YamlMap) {
        errors.add(
          '$relPath job "$jobId" step #${idx + 1} must be a YAML mapping.',
        );
        continue;
      }

      final stepName =
          _lookup(stepNode, 'name')?.value?.toString() ?? 'step-${idx + 1}';
      final stepUses = _lookup(stepNode, 'uses')?.value?.toString() ?? '';
      final stepWith = _lookup(stepNode, 'with');
      final stepRun = _lookup(stepNode, 'run');

      if (stepUses.startsWith('./.github/')) {
        final localTarget = '${root.path}/${stepUses.substring(2)}';
        if (!FileSystemEntity.isFileSync(localTarget) &&
            !FileSystemEntity.isDirectorySync(localTarget)) {
          errors.add(
            '$relPath job "$jobId" step "$stepName" references missing local action "$stepUses".',
          );
        }
      }

      if (stepUses == 'actions/github-script' ||
          stepUses.startsWith('actions/github-script@')) {
        if (stepWith is! YamlMap) {
          errors.add(
            '$relPath job "$jobId" step "$stepName" is missing "with".',
          );
          continue;
        }
        final scriptNode = _lookup(stepWith, 'script');
        if (scriptNode is! YamlScalar ||
            scriptNode.value is! String ||
            (scriptNode.value as String).trim().isEmpty) {
          errors.add(
            '$relPath job "$jobId" step "$stepName" requires a non-empty string "with.script".',
          );
          continue;
        }
        final isLiteral = scriptNode.style == ScalarStyle.LITERAL;
        // span.start.line is 0-based; for `|` literal blocks content begins on the next line.
        final startLine = isLiteral
            ? scriptNode.span.start.line + 2
            : scriptNode.span.start.line + 1;
        scriptBlocks.add(
          GithubScriptBlock(
            file: relPath,
            jobId: jobId,
            stepName: stepName,
            script: scriptNode.value as String,
            startLine: startLine,
            isLiteralScalar: isLiteral,
          ),
        );
      }

      if (stepUses == 'subosito/flutter-action' ||
          stepUses.startsWith('subosito/flutter-action@')) {
        if (stepWith is YamlMap) {
          final pubCache = _lookup(stepWith, 'pub-cache')?.value;
          final cacheKey =
              _lookup(stepWith, 'pub-cache-key')?.value?.toString() ?? '';
          if (pubCache == true) {
            if (cacheKey.trim().isEmpty) {
              errors.add(
                '$relPath job "$jobId" enables pub-cache without a non-empty pub-cache-key.',
              );
            } else {
              jobHasPubCacheKey = true;
              if (lockFileIgnored &&
                  cacheKey.contains('pubspec.lock') &&
                  !cacheKey.contains('pubspec.yaml')) {
                errors.add(
                  '$relPath job "$jobId" pub-cache-key hashes gitignored pubspec.lock without pubspec.yaml.',
                );
              }
            }
          }
        }
      }

      if (stepUses == 'actions/upload-artifact' ||
          stepUses.startsWith('actions/upload-artifact@')) {
        final ifCond = _lookup(stepNode, 'if')?.value?.toString() ?? '';
        if (ifCond.contains('failure()')) {
          jobUploadsFailureArtifact = true;
        }
      }

      if (stepRun != null && stepRun.value is String) {
        final runCmd = stepRun.value as String;
        runCommands.add(runCmd);
        if (runCmd.contains('test:goldens')) {
          jobRunsGoldens = true;
        }
        _validateRunCommand(
          root: root,
          relPath: relPath,
          jobId: jobId,
          runCmd: runCmd,
          melosScripts: melosScripts,
          errors: errors,
        );
      }
    }

    if (isMacosJob && jobRunsGoldens) {
      hasMacosGoldens = true;
      hasGoldensPubCacheKey = jobHasPubCacheKey;
      hasGoldensFailureArtifact = jobUploadsFailureArtifact;
    }
  }

  return _ParsedWorkflow(
    relPath: relPath,
    runCommands: runCommands,
    hasMacosGoldens: hasMacosGoldens,
    hasGoldensPubCacheKey: hasGoldensPubCacheKey,
    hasGoldensFailureArtifact: hasGoldensFailureArtifact,
  );
}

void _validateRunCommand({
  required Directory root,
  required String relPath,
  required String jobId,
  required String runCmd,
  required Set<String> melosScripts,
  required List<String> errors,
}) {
  final melosMatches = RegExp(
    r'\bmelos\s+run\s+([A-Za-z0-9:_-]+)',
  ).allMatches(runCmd);
  for (final match in melosMatches) {
    final scriptName = match.group(1)!;
    if (!melosScripts.contains(scriptName)) {
      errors.add(
        '$relPath job "$jobId" invokes unknown melos script "$scriptName".',
      );
    }
  }

  final dartRunMatches = RegExp(
    r'\bdart\s+run\s+((?:tool|packages)/[A-Za-z0-9_./-]+\.dart)\b',
  ).allMatches(runCmd);
  for (final match in dartRunMatches) {
    final scriptPath = match.group(1)!;
    if (!File('${root.path}/$scriptPath').existsSync()) {
      errors.add(
        '$relPath job "$jobId" invokes missing Dart entrypoint "$scriptPath".',
      );
    }
  }
}

void _checkFlutterVersionParity(
  Map<String, List<String>> flutterVersions,
  List<String> errors,
) {
  if (flutterVersions.length <= 1) return;
  final summary = flutterVersions.entries
      .map((e) => '${e.key} (${e.value.join(', ')})')
      .join('; ');
  errors.add('FLUTTER_VERSION drift across workflows: $summary');
}

void _checkGateParity(
  Map<String, _ParsedWorkflow> workflows,
  List<String> errors,
) {
  final ci = workflows['ci.yaml'];
  final hardening = workflows['hardening.yml'];
  final goldens = workflows['goldens.yaml'];

  if (ci != null && hardening != null) {
    const requiredChecks = <String, List<String>>{
      'analyze': ['dart analyze --fatal-infos'],
      'context': ['context:check', 'tool/check_context.dart'],
      'invariants': ['lint:invariants'],
      'test': ['test:changed'],
      'codegen': ['codegen:check'],
      'web build': ['flutter build web'],
      'byte budgets': ['budget:check', 'tool/check_byte_budgets.dart'],
    };
    for (final entry in requiredChecks.entries) {
      if (!_hasAnyCommand(ci.runCommands, entry.value)) {
        errors.add(
          '${ci.relPath} is missing required gate command for "${entry.key}".',
        );
      }
      if (!_hasAnyCommand(hardening.runCommands, entry.value)) {
        errors.add(
          '${hardening.relPath} is missing required gate command for "${entry.key}".',
        );
      }
    }
  }

  if (goldens != null && hardening != null) {
    for (final wf in [goldens, hardening]) {
      if (!wf.hasMacosGoldens) {
        errors.add('${wf.relPath} is missing macOS golden test execution.');
      } else {
        if (!wf.hasGoldensPubCacheKey) {
          errors.add(
            '${wf.relPath} macOS goldens job is missing pub-cache-key.',
          );
        }
        if (!wf.hasGoldensFailureArtifact) {
          errors.add(
            '${wf.relPath} macOS goldens job is missing failure artifact upload.',
          );
        }
      }
    }
  }
}

bool _hasAnyCommand(List<String> commands, List<String> needles) {
  for (final cmd in commands) {
    for (final needle in needles) {
      if (cmd.contains(needle)) return true;
    }
  }
  return false;
}

bool _triggersTrunkPush(YamlNode? onNode) {
  if (onNode is! YamlMap) return false;
  final pushNode = _lookup(onNode, 'push');
  if (pushNode is! YamlMap) return false;
  final branches = _lookup(pushNode, 'branches');
  if (branches is! YamlList) return false;
  return branches.nodes.any((b) {
    final v = b.value?.toString();
    return v == 'integration' || v == 'main';
  });
}

void _checkConcurrencyCancellation({
  required YamlNode? concurrencyNode,
  required String location,
  required List<String> errors,
}) {
  if (concurrencyNode is! YamlMap) return;
  final cancelNode = _lookup(concurrencyNode, 'cancel-in-progress');
  if (cancelNode != null && cancelNode.value == true) {
    errors.add(
      '$location sets unconditional cancel-in-progress: true on a trunk-push workflow '
      '(use \${{ github.event_name == \'pull_request\' }}).',
    );
  }
}

Set<String> _readMelosScriptNames(Directory root, List<String> errors) {
  final pubspecFile = File('${root.path}/pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    errors.add('Missing root pubspec.yaml.');
    return const <String>{};
  }
  final doc = loadYaml(pubspecFile.readAsStringSync());
  if (doc is! YamlMap) return const <String>{};
  final melos = doc['melos'];
  if (melos is! YamlMap) return const <String>{};
  final scripts = melos['scripts'];
  if (scripts is! YamlMap) return const <String>{};
  return scripts.keys.map((k) => k.toString()).toSet();
}

bool _isPubspecLockGitignored(Directory root) {
  final gitignore = File('${root.path}/.gitignore');
  if (!gitignore.existsSync()) return false;
  for (final rawLine in gitignore.readAsLinesSync()) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line == 'pubspec.lock' || line == '/pubspec.lock') return true;
  }
  return false;
}

YamlNode? _lookup(YamlMap map, String key) {
  for (final entry in map.nodes.entries) {
    final k = entry.key;
    if (k is YamlNode) {
      if (k.value?.toString() == key || k.span.text == key) {
        return entry.value;
      }
    } else if (k.toString() == key) {
      return entry.value;
    }
  }
  return null;
}

int _countNewlines(String text) {
  var count = 0;
  for (var i = 0; i < text.length; i++) {
    if (text.codeUnitAt(i) == 10) count++;
  }
  return count;
}

String _rel(Directory root, String fullPath) {
  final prefix = '${root.path}/';
  return fullPath.startsWith(prefix)
      ? fullPath.substring(prefix.length)
      : fullPath;
}

const String _nodeValidatorJs = r'''
const fs = require('fs');
const vm = require('vm');
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;

const raw = fs.readFileSync(0, 'utf8');
const entries = JSON.parse(raw);
const results = [];

for (const entry of entries) {
  try {
    new AsyncFunction('github', 'context', 'core', 'glob', 'io', 'exec', 'require', entry.code);
    results.push({ ok: true, file: entry.file, jobId: entry.jobId });
  } catch (err) {
    let detail = `${err.name}: ${err.message}`;
    if (err instanceof SyntaxError) {
      try {
        new vm.Script(
          '(async function(github, context, core, glob, io, exec, require) {\n' +
            entry.code +
            '\n})',
          {
            filename: entry.file,
            lineOffset: entry.isLiteralScalar ? entry.startLine - 2 : 0,
          },
        );
      } catch (vmErr) {
        const stackLines = (vmErr.stack || '').split('\n').slice(0, 4).join(' | ');
        detail = `${vmErr.name}: ${vmErr.message} (${stackLines})`;
      }
    }
    results.push({
      ok: false,
      file: entry.file,
      jobId: entry.jobId,
      error: detail,
    });
  }
}

process.stdout.write(JSON.stringify(results));
''';
