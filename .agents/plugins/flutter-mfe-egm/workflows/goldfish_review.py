"""EGM Multi-Lens Goldfish Review Workflow (`run_workflow` DAG).

Args (passed via `run_workflow(..., Args={...})`):
  mode (str): "PLAN" | "DIFF" | "CONTEXT" (default: "DIFF")
  target_file (str): Workspace-relative path to the plan, diff manifest, or doc under review (required)
  base_ref (str): Git base ref for DIFF resolution (default: "origin/integration")
  targets (list[str]): Optional package IDs/paths instead of git diff
  tier (str | None): Optional "S" | "M" | "L"
  round (int): Review round number >= 1 (default: 1)
  escalate (bool): Force flash -> pro escalation (default: False)
  goldfish_context (list[str]): Explicit workspace-relative file paths for reviewers
  settled_ids (list[str]): Previously settled finding keys or IDs to exclude from blocking clean round
  output_path (str): Report output path (default: ".agents/egm-artifacts/mfe_goldfish_review_report.md")
  include_external (bool): Whether to include external global agents like flutter_a11y_agent / egm-* (default: False)
"""

import json
import pathlib
import subprocess

repo_root = pathlib.Path(WORKSPACES[0]).resolve()
plugin_root = repo_root / ".agents" / "plugins" / "flutter-mfe-egm"
resolver = plugin_root / "scripts" / "resolve_context.py"

mode = str(args.get("mode", "DIFF")).upper()
target_file = str(args.get("target_file", "")).strip()
base_ref = str(args.get("base_ref", "origin/integration"))
targets = list(args.get("targets") or [])
tier = args.get("tier")
round_num = int(args.get("round", 1))
escalate = bool(args.get("escalate", False))
goldfish_context = [str(p) for p in (args.get("goldfish_context") or [])]
settled_ids = set(str(s) for s in (args.get("settled_ids") or []))
output_path = str(args.get("output_path", ".agents/egm-artifacts/mfe_goldfish_review_report.md"))
include_external = bool(args.get("include_external", False))

if not target_file:
    raise ValueError("Args['target_file'] is required for goldfish_review.py")

FINDINGS_SCHEMA = {
    "type": "object",
    "properties": {
        "findings": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "severity": {"type": "string", "enum": ["Blocker", "Major", "Nit"]},
                    "title": {"type": "string"},
                    "scope": {"type": "string"},
                    "invariant": {"type": "string"},
                    "discrepancy": {"type": "string"},
                    "recommendation": {"type": "string"},
                },
                "required": [
                    "severity",
                    "title",
                    "scope",
                    "invariant",
                    "discrepancy",
                    "recommendation",
                ],
            },
        }
    },
    "required": ["findings"],
}

phase("Plan Spawn")
cmd = [
    "python3",
    str(resolver),
    "--plan-spawn",
    "--mode",
    mode,
    "--round",
    str(round_num),
    "--repo",
    str(repo_root),
    "--json",
]
if tier:
    cmd.extend(["--tier", str(tier)])
if escalate:
    cmd.append("--escalate")
if targets:
    cmd.extend(targets)
else:
    cmd.extend(["--diff", base_ref])

proc = subprocess.run(cmd, capture_output=True, text=True, check=True)
spawn_plan = json.loads(proc.stdout)
reviewers = [
    r for r in spawn_plan.get("reviewers", [])
    if include_external or not r.get("external", False)
]
if not reviewers:
    reviewers = [
        {
            "agent": "mfe-invariant-auditor",
            "model": "pro",
            "workspace": "inherit",
            "standard": f"resources/mfe-{mode.lower()}-standard.md",
            "external": False,
        }
    ]

log(
    f"Mode={mode} Round={round_num} Gear={spawn_plan.get('orchestrationGear')} "
    f"Escalated={spawn_plan.get('escalated')} Reviewers={[r['agent'] + ':' + r['model'] for r in reviewers]}"
)

phase("Goldfish Swarm")
context_block = "\n".join(f"- {p}" for p in goldfish_context) if goldfish_context else "- (None supplied)"


def build_zero_leak_prompt(spec):
    persona_rel = f".agents/plugins/flutter-mfe-egm/agents/{spec['agent']}.md"
    standard_rel = f".agents/plugins/flutter-mfe-egm/{spec['standard']}"
    persona_hint = (
        f"Read your persona definition at `{persona_rel}` first.\n"
        if not spec.get("external")
        else ""
    )
    return (
        f"Role: {spec['agent']} (Stateless Goldfish Audit)\n"
        f"{persona_hint}"
        f"Mode: {mode}\n"
        f"TargetFile: {target_file}\n"
        f"TargetScope: full file\n"
        f"AuditStandard: {standard_rel}\n\n"
        f"GoldfishContext (live repo files to inspect):\n{context_block}\n\n"
        "Instructions:\n"
        "- Operate strictly read-only with zero assumptions outside TargetFile, AuditStandard, and live repo files.\n"
        "- Cite exact [file:symbol] or line numbers for every finding.\n"
        "- Return ONLY concrete findings in the `finish` JSON schema (return {\"findings\": []} if none).\n"
    )


async def run_auditor(spec):
    prompt = build_zero_leak_prompt(spec)
    last_err = None
    for attempt in (1, 2):
        try:
            res = await agent(
                prompt,
                schema=FINDINGS_SCHEMA,
                role=f"{spec['agent']} (R{round_num})",
                type_name=spec["agent"],
                workspace="inherit",
                model=spec["model"],
            )
            findings = res.get("findings", []) if isinstance(res, dict) else []
            return {
                "agent": spec["agent"],
                "model": spec["model"],
                "status": "completed",
                "findings": findings,
                "attempt": attempt,
            }
        except Exception as exc:
            last_err = str(exc)
    return {
        "agent": spec["agent"],
        "model": spec["model"],
        "status": "not run",
        "findings": [],
        "error": last_err or "failed after retry",
    }


raw_results = await parallel(reviewers, run_auditor)

phase("Deterministic Synthesis")
sev_rank = {"Blocker": 0, "Major": 1, "Nit": 2}
dedup = {}
not_run_count = 0

for entry in raw_results:
    if entry["status"] != "completed":
        not_run_count += 1
        continue
    agent_name = entry["agent"]
    for f in entry["findings"]:
        key = (
            str(f.get("scope", "")).strip().lower(),
            str(f.get("invariant", "")).strip().upper(),
            str(f.get("title", "")).strip().lower(),
        )
        sev = str(f.get("severity", "Major"))
        if sev not in sev_rank:
            sev = "Major"
        if key in dedup:
            existing = dedup[key]
            if agent_name not in existing["lenses"]:
                existing["lenses"].append(agent_name)
            if sev_rank[sev] < sev_rank[existing["severity"]]:
                existing["severity"] = sev
        else:
            dedup[key] = {
                "primary_agent": agent_name,
                "lenses": [agent_name],
                "severity": sev,
                "title": str(f.get("title", "Untitled finding")).strip(),
                "scope": str(f.get("scope", "unspecified")).strip(),
                "invariant": str(f.get("invariant", "General")).strip(),
                "discrepancy": str(f.get("discrepancy", "")).strip(),
                "recommendation": str(f.get("recommendation", "")).strip(),
            }

ordered = sorted(
    dedup.values(),
    key=lambda x: (sev_rank.get(x["severity"], 9), x["primary_agent"], x["title"].lower()),
)

per_agent_idx = {}
counts = {"Blocker": 0, "Major": 0, "Nit": 0}
open_blockers = 0
open_majors = 0

for item in ordered:
    ag = item["primary_agent"]
    per_agent_idx[ag] = per_agent_idx.get(ag, 0) + 1
    item["id"] = f"{ag}-r{round_num}-{per_agent_idx[ag]}"
    item["settled"] = item["id"] in settled_ids or item["scope"].lower() in settled_ids
    counts[item["severity"]] += 1
    if not item["settled"]:
        if item["severity"] == "Blocker":
            open_blockers += 1
        elif item["severity"] == "Major":
            open_majors += 1

clean_round = (open_blockers == 0 and open_majors == 0 and not_run_count == 0)

report_lines = [
    "# MFE Goldfish Review Report",
    "",
    f"- **Mode:** `{mode}`",
    f"- **Round:** `{round_num}`",
    f"- **Target:** `{target_file}` (`full file`)",
    f"- **Clean Round:** `{clean_round}`",
    "",
    "## Reviewer Status",
    "",
    "| Reviewer | Model | Status |",
    "| :--- | :--- | :--- |",
]
for entry in raw_results:
    report_lines.append(f"| `{entry['agent']}` | `{entry['model']}` | {entry['status']} |")

report_lines.extend(["", "## Prioritized Findings (Blockers -> Major -> Nits)", ""])
if not ordered:
    report_lines.append("No findings reported.")
else:
    for item in ordered:
        settled_tag = " *(settled)*" if item["settled"] else ""
        lenses = ", ".join(f"`{l}`" for l in item["lenses"])
        report_lines.extend(
            [
                f"### `[{item['id']}]` {item['title']} — Severity: {item['severity']}{settled_tag}",
                f"- **Reviewer Lens:** {lenses}",
                f"- **Affected Scope:** `{item['scope']}`",
                f"- **Invariant / Standard Ref:** `{item['invariant']}`",
                f"- **Discrepancy Description:** {item['discrepancy']}",
                f"- **Rationale & Recommendation:** {item['recommendation']}",
                "",
            ]
        )

report_file = (repo_root / output_path).resolve()
report_file.parent.mkdir(parents=True, exist_ok=True)
report_file.write_text("\n".join(report_lines), encoding="utf-8")

summary = {
    "output_path": output_path,
    "mode": mode,
    "round": round_num,
    "clean_round": clean_round,
    "counts": counts,
    "not_run": not_run_count,
    "reviewer_status": {e["agent"]: e["status"] for e in raw_results},
}
log(f"Synthesis complete -> {output_path} | counts={counts} clean={clean_round} not_run={not_run_count}")
print(json.dumps(summary, indent=2))
