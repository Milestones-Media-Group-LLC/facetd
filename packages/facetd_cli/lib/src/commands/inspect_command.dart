import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:facetd_lints/facetd_lints.dart';

/// `facetd inspect [dir] [--json]`
///
/// Delegates directly to [FacetdWorkspaceIntrospection] in `packages/facetd_lints`.
final class InspectCommand extends Command<int> {
  final StringSink out;
  final StringSink err;

  @override
  String get name => 'inspect';

  @override
  String get description =>
      'Emit the unified workspace AST introspection snapshot (contracts, graph descriptors, Mermaid topology).';

  @override
  String get invocation => 'facetd inspect [dir] [--json]';

  InspectCommand({required this.out, required this.err}) {
    argParser
      ..addFlag(
        'json',
        defaultsTo: true,
        help: 'Emit machine-readable JSON introspection output.',
      )
      ..addOption(
        'roots',
        help: 'Comma-separated top-level directories to scan.',
      );
  }

  @override
  Future<int> run() async {
    final results = argResults!;
    final positional = results.rest;
    if (positional.length > 1) {
      err.writeln('facetd inspect: expected at most one workspace directory.');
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

    final Directory root;
    if (positional.isNotEmpty) {
      root = Directory(positional.single);
      if (!root.existsSync()) {
        err.writeln('facetd inspect: directory not found: ${root.path}');
        return 2;
      }
    } else {
      root =
          FacetdWorkspaceScanner.locateWorkspaceRoot(Directory.current) ??
          Directory.current;
    }

    final snapshot = FacetdWorkspaceIntrospection.scan(root, roots: roots);
    out.write(snapshot.renderJson());
    return 0;
  }
}
