# `facetd_cli` Example

Install globally:

```bash
dart pub global activate facetd_cli
```

Scaffold a new workspace, add a federated feature, and verify architectural
invariants:

```bash
# Create a workspace with host, contract, MFE, analysis_options.yaml, and AGENTS.md
facetd init my_app

# Add a compliant contract + MFE pair inside the workspace
cd my_app
facetd add billing --target both

# Verify INV-01..INV-08 invariants (supports --json and --sarif in CI)
facetd check .

# Emit the workspace AST introspection snapshot
facetd inspect . --json
```
