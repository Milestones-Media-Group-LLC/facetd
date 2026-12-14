/// Architectural lint rules and workspace scanner for the MFE monorepo.
///
/// See [FacetdLinter] for the invariants (INV-01..INV-08) and
/// [FacetdWorkspaceScanner] for workspace-wide scanning. The `facetd_lint`
/// executable in `bin/` wraps the scanner as a CLI.
library;

export 'src/contract_surface.dart';
export 'src/graph_descriptor_surface.dart';
export 'src/lint_rules.dart';
export 'src/workspace_introspection.dart';
export 'src/workspace_scanner.dart';
