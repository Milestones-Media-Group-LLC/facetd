/// Architectural lint rules and workspace scanner for the MFE monorepo.
///
/// See [MfeLinter] for the invariants (INV-01..INV-07) and
/// [MfeWorkspaceScanner] for workspace-wide scanning. The `mfe_lint`
/// executable in `bin/` wraps the scanner as a CLI.
library;

export 'src/contract_surface.dart';
export 'src/graph_descriptor_surface.dart';
export 'src/lint_rules.dart';
export 'src/workspace_scanner.dart';
