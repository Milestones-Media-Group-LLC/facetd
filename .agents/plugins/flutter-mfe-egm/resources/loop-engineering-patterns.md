# Context, Loop & Harness Engineering Patterns (`flutter-mfe-egm`)

Authoritative architectural guide for the Context Engineering, Stacked Loop Control, and Harness Guardrail patterns embedded in `flutter-mfe-egm`.

---

## 1. Context as Finite RAM & the 40% Smart-Zone Budget

As agent conversations accumulate tool dumps, failed patches, and long diffs, attention degrades ("context rot"). Keep active reasoning inside the high-signal **Smart Zone** (~40% of effective context capacity):

1. **Smallest High-Signal Set (JIT OCI Slicing):** Never load the entire 12-package monorepo up front. Run `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py <pkg-or-path>` (or `--diff origin/integration`) to pull only the target layer inheritance chain, reverse-dependent blast radius, exact entry/test files, and applicable invariants.
2. **Tool-Output Offloading:** Redirect noisy `flutter test`, `build_runner`, or large `git diff` logs to `.agents/egm-artifacts/logs/` and retain only exit codes, failing assertions, and file:line pointers in active context.
3. **Edge-Anchored Critical Rules:** Keep high-leverage constraints (`INV-01..INV-07`, never hand-edit `*.g.dart`, 2-strike blocker ceiling) concise and externalized in `rules/AGENTS.md` and `session_ledger.md` rather than buried in long chat history.

---

## 2. Frequent Intentional Compaction (FIC) & Externalized State Ledger

Instead of relying on lossy automatic chat compaction after context bloats:

1. **Externalize State on Disk:** Maintain `.agents/egm-artifacts/session_ledger.md` and `.agents/egm-artifacts/active_loop.json` (schemas in [peanut-hay-templates.md](./peanut-hay-templates.md)).
2. **Compaction Checkpoints (`mfe-compact`):** Run `mfe-compact` at every natural phase boundary (`T2 -> T3`, `T3 -> T4`), after noisy build/test debugging, or before handing off to a fresh stateless session.
3. **Dead-End / Failed-Hypothesis Registry:** Record every disproven fix or failed hypothesis (`hypothesis`, `command`, `error`, `why_ruled_out`) in `session_ledger.md`. Stateless or compacted sessions read this first so they never repeat dead-end attempts.

---

## 3. Stacked Loop Architecture (3 Tiers)

| Tier | Loop | Control Mechanism | Exit Criteria |
| :--- | :--- | :--- | :--- |
| **Loop 1** | Inner Execution + Harness Guards | Edit -> Targeted Test + `hooks.json` (`PreToolUse` / `PostToolUse`) | Targeted unit/widget test passes; zero fast `INV-01`/`INV-04` hints |
| **Loop 2** | Verification-First Adversarial Gate | **Deterministic checks first**, then stateless `mfe-goldfish-loop` (`PLAN` / `DIFF` / `CONTEXT`) + `mfe-resolve` | Standard 4-Gate green + 2 consecutive clean Goldfish rounds (cap 5) |
| **Loop 3** | Outer Bounded Ralph Controller | Opt-in `.agents/egm-artifacts/active_loop.json` + `hooks.json` `Stop` hook | All `required_gates` == `"pass"` & `fast_hints` empty, OR explicit `awaiting_human` / `blocked` |

### Deterministic-First Backpressure Rule
Always run fast deterministic verifiers **before** spawning probabilistic LLM Goldfish auditors:
- **Before `CONTEXT` Goldfish (`mfe-drift-auditor`):** run `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --validate`.
- **Before `DIFF` Goldfish:** run `dart analyze --fatal-infos`, `dart run melos run lint:invariants`, `dart run melos run test:changed`, and `dart run melos run codegen:check`.
Never waste LLM reviewer tokens diagnosing syntax errors, broken links, or `facetd_lint` violations a deterministic CLI catches in milliseconds.

---

## 4. Harness Engineering & Safety Boundaries (`hooks.json`)

Deterministic middleware outside the prompt enforces hard invariants without consuming context tokens:

- **`PreToolUse` (`scripts/hooks/pre_tool_guard.py`):**
  - Blocks hand-edits to generated files (`*.mfe.g.dart`, `*.sandbox.g.dart`, `*.descriptor.g.dart`, `*.host.g.dart`, `*.tokens.g.dart`).
  - Blocks forbidden `git merge ... main` backmerges and force pushes to protected `integration` / `main` trunks.
- **`PostToolUse` (`scripts/hooks/post_tool_ledger.py`):**
  - Active only when `.agents/egm-artifacts/active_loop.json` exists.
  - Appends compact telemetry to `.agents/egm-artifacts/loop_trace.jsonl`, tracks `consecutive_command_failures` for the 2-Strike Circuit-Breaker, and records sub-20ms regex hints for `Color(0x...)`/`Colors.*` (`INV-04`) or cross-MFE imports (`INV-01`) inside `features/*_mfe/`.
- **`Stop` (`scripts/hooks/stop_gate.py`):**
  - Active only when `.agents/egm-artifacts/active_loop.json` exists with `"status": "active"`, `terminationReason == "NO_TOOL_CALL"`, `continuationActive == false`, and `iteration < max_iterations`.
  - Automatically yields when `"status"` is `"awaiting_human"`, `"blocked"`, or `"paused"`, when `consecutive_command_failures >= 2` (2-Strike Circuit-Breaker), or when all required gates pass.

---

## 5. Goldfish Context Firewall & Return Budgets

1. **Zero-Leak Prompting:** Pass ONLY `TargetFile` (or diff context), `GoldfishContext` file paths, `Mode`, and the mapped rubric (`resources/mfe-*-standard.md`) to Goldfish subagents. **NEVER** leak parent Elephant chat history, author justifications (*"we did this because..."*), or leading questions.
2. **Strict Subagent Return Budgets:**
   - `mfe-context-scout`: Strictly schema JSON only (zero prose wrapper).
   - `mfe-invariant-auditor` / `mfe-runtime-test-auditor` / `mfe-plan-auditor` / `mfe-drift-auditor`: Report **only** concrete discrepancies grounded in `[file:symbol]` citations (zero "looks good" filler).
   - `mfe-review-synthesizer`: Write full findings to `.agents/egm-artifacts/mfe_goldfish_review_report.md` and return <= 25 lines + reviewer statuses + artifact path back to the Elephant.

---

## 6. Intelligent Subagent Spawning: DAG Routing, 3-Gear Selection, Model Escalation & Workspace Isolation

Rather than spawning fixed reviewer lists manually, compute an execution plan first via:

```bash
python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py [<pkg>...] [--diff origin/integration] --plan-spawn --mode PLAN|DIFF|CONTEXT --json
```

1. **Risk-Weighted Reviewer Selection:**
   - Docs-only diffs spawn only `mfe-drift-auditor` on `flash` (avoiding needless invariant/runtime cost).
   - Contract/annotation/codegen changes elevate `mfe-invariant-auditor` + `mfe-plan-auditor` (`pro`).
   - UI MFE changes include `mfe-invariant-auditor` + `mfe-runtime-test-auditor` (`pro`) and optional external `flutter_a11y_agent` (`flash`).
   - Tier L architectural plans also route to external `egm-zoom-out` and `egm-inventive-catalyst` (`pro`).
2. **Dynamic `flash` -> `pro` Model Escalation:** Low-risk checks start on `flash`, escalating automatically to `pro` when `round >= 2`, `blastRadiusDependents >= 3`, foundational layers (`domain-contract`, `pure-dart-foundation`, `build-codegen`) are touched, or `--escalate` is passed.
3. **3-Gear Orchestration Selector:**
   - **Gear 1 (`invoke_subagent`):** Single focused subagent (`workspace="inherit"` for read-only Goldfish).
   - **Gear 2 (`run_workflow`):** Schema-enforced Python DAGs under `workflows/` — [goldfish_review.py](../workflows/goldfish_review.py) for parallel Goldfish reviews with per-agent retry-once + deterministic synthesis, and [peanuts_bootstrap.py](../workflows/peanuts_bootstrap.py) for bottom-up topological `mfe-context-scout` fan-out.
   - **Gear 3 (`swarm`):** Reserved for Tier L multi-MFE epics with parallel disjoint write waves (`workspace="share"`).
4. **Topological Write Waves & Shared-File Guard:** `compute_write_waves()` groups independent packages with zero transitive dependencies into concurrent `workspace="share"` waves (`catalog_mfe`, `checkout_mfe`) while serializing dependent layers (`facetd_tokens_flutter` -> features -> `host_shell`) and protecting `pubspec.yaml`, `.context/kanban/board.yaml`, and `app.host.g.dart` under single-owner guards.
5. **Budget Caps & Hook Enforcement:** Track `subagent_budget` (`max_spawns_per_round`, `max_total_spawns`, `spawns_used`) inside `.agents/egm-artifacts/active_loop.json`. `pre_tool_guard.py` enforces `Workspace="inherit"`, blocks raw transcript markers (`<USER_REQUEST>`, `transcript.jsonl`), and stops spawning once `spawns_used >= max_total_spawns`; `post_tool_ledger.py` increments `spawns_used` and logs spawn metadata to `loop_trace.jsonl`.
