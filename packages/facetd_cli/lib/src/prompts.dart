import 'dart:io';

/// Minimal stdlib `dart:io` TTY prompt helper.
///
/// Never blocks when [interactive] is `false` (CI, piped stdin, or explicit
/// flags); returns the default immediately.
final class CliPrompter {
  final StringSink out;
  final bool interactive;

  const CliPrompter({required this.out, required this.interactive});

  String askText(String question, {required String defaultValue}) {
    if (!interactive) return defaultValue;
    out.write('$question [$defaultValue]: ');
    final line = stdin.readLineSync()?.trim();
    if (line == null || line.isEmpty) return defaultValue;
    return line;
  }

  String askChoice(
    String question, {
    required List<String> choices,
    required String defaultValue,
  }) {
    if (!interactive) return defaultValue;
    out.write('$question (${choices.join('/')}) [$defaultValue]: ');
    final line = stdin.readLineSync()?.trim().toLowerCase();
    if (line == null || line.isEmpty) return defaultValue;
    if (choices.contains(line)) return line;
    return defaultValue;
  }

  bool askConfirm(String question, {required bool defaultValue}) {
    if (!interactive) return defaultValue;
    final hint = defaultValue ? 'Y/n' : 'y/N';
    out.write('$question [$hint]: ');
    final line = stdin.readLineSync()?.trim().toLowerCase();
    if (line == null || line.isEmpty) return defaultValue;
    return line == 'y' || line == 'yes';
  }
}
