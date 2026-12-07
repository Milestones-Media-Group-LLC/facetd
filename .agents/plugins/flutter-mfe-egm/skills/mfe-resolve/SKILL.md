---
name: mfe-resolve
description: Persistent Elephant resolution engine for flutter_mfe Goldfish review and drift findings. Triages findings into PROPOSE FIX, CONTEST, ESCALATE, or DECLINE, pauses for human approval, applies verified edits, and syncs resolution artifacts.
---

# MFE Elephant Resolution (`mfe-resolve`)

This skill runs inside the persistent **Elephant** session to evaluate Goldfish findings from `mfe-goldfish-loop` or `mfe-context-loop`, defend grounded codebase facts, stage fixes behind a human approval gate, and re-verify affected invariants and gates.

## Execution Constraints (CRITICAL)

1. **Plain-English & Anti-Sycophancy Standard:** Never output validating flattery ("great catch", "brilliant", "spot-on") or polite apologies ("I apologize", "sorry"). State technical evidence and trade-offs directly.
2. **Artifact-First Delivery:** Write the full annotated triage report to `.agents/egm-artifacts/mfe_resolution_report.md` rather than pasting long diffs or findings lists into chat.
3. **Zero Silent Severity Downgrades:** Never downgrade a 🔴 Blocker to a 🟢 Nit. If you disagree with a finding, use `CONTEST` with checkable proof.
4. **Human Gate Before Mutation:** Never silently apply fixes without passing through the Step 4 interactive gate (yielding with zero tool calls).

---

## Workflow

### Step 1: Intake Validation
1. Confirm `TargetFile`, `LineRange` (or diff scope), `Mode` (`PLAN` | `DIFF` | `CONTEXT`), and `FindingsList` (or report path such as `.agents/egm-artifacts/mfe_goldfish_review_report.md`).
2. Read the current state of `TargetFile` and any cited source files in `flutter_mfe`.

### Step 2: Evaluate & Categorize Every Finding
Assign each finding **exactly one** category:

- **`PROPOSE FIX`** — The finding is valid against `flutter_mfe` invariants (`INV-01..INV-07`), standards, or live code. Specify exact target location (`file:line` or section) and concrete change.
- **`CONTEST`** — The critique is factually wrong or misreads live code. MUST cite checkable evidence any fresh reviewer can read (`[path/to/file.dart:Symbol]` or explicit section in the target document). *"This was intentional"* is NOT valid evidence.
- **`ESCALATE`** — The finding depends on unwritten team convention, GitHub priority, or human product trade-off outside readable repo files, OR requires creating/editing code when running inside read-only `mfe-context-loop`. Do not auto-fix; pass directly to the user.
- **`DECLINE`** — Valid low-impact 🟢 Nit not worth churn right now (record as declined, or use `PROPOSE FIX` if trivial and clearly helpful).

Additional Rules:
- **Never contest a comprehension gap:** If a fresh Goldfish could not follow a plan or doc without guessing, it lacks required context -> `PROPOSE FIX`.
- **Add context only for human/agent clarity:** If only a contrived rule caused friction and adding prose hurts clarity, use `ESCALATE`.

### Step 3: Write Annotated Resolution Report
Write `.agents/egm-artifacts/mfe_resolution_report.md`:

```markdown
# MFE Goldfish Annotated Resolution Report

- **Target:** `<TargetFile>` (`<LineRange>`)
- **Mode:** `[PLAN | DIFF | CONTEXT]`
- **Status:** `pending_human_decision`

## Prioritized Triage

### [`<id>`] `<Issue Title>` (`<ReviewerPersona>`) — Severity: [Blocker | Major | Nit]
- **Affected Scope:** `<filepath:lines>`
- **Discrepancy:** <copied from FindingsList>
- **AI Suggestion:** `[PROPOSE FIX | CONTEST | ESCALATE | DECLINE]`
- **Justification:** <Checkable [file:symbol] proof or invariant rationale>
- **Proposed Edit:** <Exact file/section replacement or `None`>
```

### Step 4: Interactive Human Resolution Gate
1. If any finding is `ESCALATE`, highlight those items **first** in chat so the user supplies the missing decision.
2. Output a concise chat message pointing to `.agents/egm-artifacts/mfe_resolution_report.md` and presenting the 5 choices:
   - **Comment directly on the file** (leave inline edits/comments on `mfe_resolution_report.md` or reply with targeted instructions)
   - **Auto accept** (reply `"auto accept"` to apply all `PROPOSE FIX` items while skipping `CONTEST` / `ESCALATE` / `DECLINE`)
   - **Continue** (reply `"continue"` or `"no changes"` to proceed without applying edits)
   - **Interactive breakdown** (reply `"interactive breakdown"` to decide each non-`DECLINE` item one-by-one before applying edits)
   - **Custom instruction** (reply with targeted edits or questions)
3. **STOP IMMEDIATELY with zero tool calls** and wait for the user's response.

### Step 5: Execute Approved Edits & Re-Verify
Once the user responds:
1. Apply ONLY approved edits (`PROPOSE FIX` batch on `"auto accept"`, selected items from `"interactive breakdown"`, or explicit custom instructions).
2. **Post-Edit Verification:**
   - If `Mode: DIFF` and Dart files changed: regenerate `*.g.dart` / `contract.lock.json` if needed and re-run affected tests + `dart analyze --fatal-infos` + `dart run melos run lint:invariants` + `dart run melos run codegen:check`.
   - If `Mode: PLAN` or `Mode: CONTEXT`: verify valid Markdown structure, relative links resolve on disk, and cited `[file:symbol]` references exist.
3. Update `.agents/egm-artifacts/mfe_resolution_report.md` header to `Status: resolved` and record counts (`accepted`, `contested`, `escalated`, `declined`).
4. Return control cleanly to [mfe-goldfish-loop](../mfe-goldfish-loop/SKILL.md) (for next round check) or [mfe-context-loop](../mfe-context-loop/SKILL.md).
