# ==============================================================================
# SAVEPOINT.yaml — Autonomous Agent Kanban & Context State Tracker
# ==============================================================================
# INSTRUCTIONS FOR AGENT:
# Update this file immediately after completing any milestone, running a
# verification gate, or encountering a blocker. Keep notes concise and factual.

project_state:
  project_name: "flutter_mfe_workspace"
  current_phase: "Bootstrap"
  active_milestone_id: "M0"
  last_updated: "2026-10-31T22:08:00Z"
  overall_health: "GREEN" # GREEN | YELLOW | RED

# ------------------------------------------------------------------------------
# KANBAN BOARD
# ------------------------------------------------------------------------------
kanban:
  completed: []

  in_progress:
    - id: "M0"
      title: "Workspace Root & Tooling Scaffold"
      spec_ref: "AGENTS.md#m0-workspace--savepoint-initialization"
      started_at: "2026-10-31T22:08:00Z"
      checklist:
        - "[ ] Create directory structure (apps/, packages/, contracts/, features/)"
        - "[ ] Create root pubspec.yaml with Pub Workspace & Melos 8+ scripts"
        - "[ ] Create strict root analysis_options.yaml"
        - "[ ] Create minimal placeholder pubspec.yaml in sub-packages so `dart pub get` succeeds"

  backlog:
    - id: "M1"
      title: "Pure Dart Annotations & Sealed Contracts (`packages/mfe_annotations`)"
      spec_ref: "AGENTS.md#m1-pure-dart-annotations--sealed-contracts-mfe_annotations"
      depends_on: ["M0"]

    - id: "M2"
      title: "Runtime Engine & Fault-Isolating Boundary (`packages/mfe_core`)"
      spec_ref: "AGENTS.md#m2-runtime-engine--fault-isolation-mfe_core"
      depends_on: ["M1"]

    - id: "M3"
      title: "W3C DTCG Design Token Compiler (`packages/design_tokens`)"
      spec_ref: "AGENTS.md#m3-w3c-dtcg-design-token-compiler-design_tokens"
      depends_on: ["M0"]

    - id: "M4"
      title: "Federation & Sandbox Harness Code Generators (`packages/mfe_codegen`)"
      spec_ref: "AGENTS.md#m4-federation--sandbox-codegen-mfe_codegen"
      depends_on: ["M1", "M2"]

    - id: "M5"
      title: "Reference Contract, Checkout MFE & Host Shell Integration"
      spec_ref: "AGENTS.md#m5-reference-contract-feature-mfe--host-shell-verification"
      depends_on: ["M2", "M3", "M4"]

# ------------------------------------------------------------------------------
# BLOCKERS & DIAGNOSTIC LOG
# ------------------------------------------------------------------------------
blockers: []

# ------------------------------------------------------------------------------
# ARCHITECTURAL & EXECUTION NOTES
# ------------------------------------------------------------------------------
important_notes:
  - timestamp: "2026-10-31T22:08:00Z"
    milestone: "M0"
    note: >
      Dart Pub Workspaces require every path listed under the root `workspace:` key
      to contain a valid `pubspec.yaml` with `resolution: workspace` before running
      the initial `dart pub get`. Scaffold minimal `pubspec.yaml` files for all
      7 workspace packages during M0 so workspace resolution succeeds immediately.
  - timestamp: "2026-10-31T22:08:00Z"
    milestone: "M3"
    note: >
      Ensure `packages/design_tokens` generates sealed token classes (`SurfaceToken`,
      `SpacingToken`, `RadiusToken`) alongside `MfeDesignTokens` so feature MFEs can
      project domain state onto semantic tokens without importing raw color values.