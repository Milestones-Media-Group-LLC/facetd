/// Facetd onboarding and workspace verification CLI.
library;

import 'dart:io';

import 'package:args/command_runner.dart';

import 'src/commands/add_command.dart';
import 'src/commands/check_command.dart';
import 'src/commands/init_command.dart';
import 'src/commands/inspect_command.dart';

export 'src/commands/add_command.dart';
export 'src/commands/check_command.dart';
export 'src/commands/init_command.dart';
export 'src/commands/inspect_command.dart';

/// Executes the `facetd` CLI with [arguments] and returns a process exit code.
Future<int> runFacetdCli(
  List<String> arguments, {
  StringSink? out,
  StringSink? err,
  bool? isInteractive,
}) async {
  final stdoutSink = out ?? stdout;
  final stderrSink = err ?? stderr;
  final interactive = isInteractive ?? stdin.hasTerminal;

  final runner =
      CommandRunner<int>(
          'facetd',
          'Facetd microfrontend workspace onboarding and invariant verification CLI.',
        )
        ..addCommand(
          InitCommand(
            out: stdoutSink,
            err: stderrSink,
            isInteractive: interactive,
          ),
        )
        ..addCommand(
          AddCommand(
            out: stdoutSink,
            err: stderrSink,
            isInteractive: interactive,
          ),
        )
        ..addCommand(CheckCommand(out: stdoutSink, err: stderrSink))
        ..addCommand(InspectCommand(out: stdoutSink, err: stderrSink));

  try {
    final code = await runner.run(arguments);
    return code ?? 0;
  } on UsageException catch (e) {
    stderrSink.writeln(e);
    return 2;
  } on Object catch (e) {
    stderrSink.writeln('facetd: $e');
    return 1;
  }
}
