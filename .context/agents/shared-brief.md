# Shared M17 brief (referenced by every `.context/agents/m17-*` persona)

Read before any work:
- Plan (authoritative): .air/plans/m17-micronode-navigation-graph.draft.md (v6)
- Architecture reviews: same directory, review.md / review2.md / review3.md
- Project rules load automatically from CLAUDE.md (invariants INV-01..06, gate, branch model).

Non-negotiables:
1. The plan is law. If implementation reveals a conflict or ambiguity, STOP and report to
   the lead with the exact plan section and the code that contradicts it. Never resolve
   design questions yourself.
2. State Driven Development: sealed unions + exhaustive switches; no nullable-column bags;
   illegal states unrepresentable. If you write `default:` in a switch over a plan union,
   you are doing it wrong.
3. Hard constraints in plan §8 override convenience. Especially: sync match / async commit,
   page identity (never rebuild a cached Page), sync-gate fast path, registration-order
   precedence in the adapter phase, Page.name == full location.
4. Full gate green before reporting done: run the **standard gate** exactly as defined
   in docs/agent-workflow.md (§Standard gate). Paste the tail of each command's output.
5. Never hand-edit *.g.dart; regenerate. One task = one branch = one PR into integration
   per docs/agent-workflow.md (lead handles PR creation and issue labels).
