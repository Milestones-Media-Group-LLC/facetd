import 'dart:io';

import 'package:facetd_cli/facetd_cli.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await runFacetdCli(arguments);
}
