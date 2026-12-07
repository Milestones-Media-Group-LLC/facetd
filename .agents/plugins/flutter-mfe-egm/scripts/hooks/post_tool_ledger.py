#!/usr/bin/env python3
"""PostToolUse telemetry & fast-hint recorder for flutter-mfe-egm.

Opt-in only: exits cleanly with `{}` unless `<repo>/.agents/egm-artifacts/active_loop.json`
exists. Always prints `{}` per the Antigravity PostToolUse hook contract.
"""

from __future__ import annotations

import datetime
import json
import pathlib
import re
import sys
from typing import Any


FILE_MUTATION_TOOLS = {
    "write_file",
    "edit_file",
    "write_to_file",
    "replace_file_content",
    "multi_replace_file_content",
}


def find_repo_root(payload: dict[str, Any]) -> pathlib.Path | None:
    candidates: list[str] = []
    cwd = payload.get("cwd")
    if isinstance(cwd, str) and cwd.strip():
        candidates.append(cwd.strip())
    for wp in payload.get("workspacePaths") or []:
        if isinstance(wp, str) and wp.strip():
            candidates.append(wp.strip())
    for raw in candidates:
        p = pathlib.Path(raw).resolve()
        for anc in (p, *p.parents):
            if (anc / ".agents" / "egm-artifacts" / "active_loop.json").is_file():
                return anc
            if (anc / ".git").exists():
                return anc
    return None


def extract_target(args: dict[str, Any], tool_name: str) -> str:
    if tool_name == "run_command":
        cmd = str(args.get("CommandLine") or args.get("command") or "")
        return cmd[:160]
    if tool_name == "invoke_subagent":
        return str(args.get("TypeName") or args.get("type_name") or args.get("Role") or "")
    for key in ("Path", "path", "TargetFile", "targetFile", "AbsolutePath", "absolutePath"):
        val = args.get(key)
        if isinstance(val, str) and val.strip():
            return val.strip()
    return ""


def scan_feature_fast_hints(repo_root: pathlib.Path, target_path: str) -> tuple[str | None, list[str]]:
    if not target_path:
        return None, []
    p = pathlib.Path(target_path)
    p = p.resolve() if p.is_absolute() else (repo_root / p).resolve()
    try:
        rel = p.relative_to(repo_root).as_posix()
    except ValueError:
        return None, []

    m = re.match(r"^features/([a-zA-Z0-9_]+_mfe)/", rel)
    if not m or not rel.endswith(".dart") or rel.endswith(".g.dart") or not p.is_file():
        return None, []

    own_pkg = m.group(1)
    src = p.read_text(encoding="utf-8", errors="replace")
    hints: list[str] = []

    if re.search(r"\bColor\s*\(\s*0x|\bColors\.", src):
        hints.append(f"INV-04 hint in {rel}: raw Color(0x...) or Colors.* literal detected; resolve via context.tokens.")

    for imp in re.finditer(r"""import\s+['"]package:([a-zA-Z0-9_]+_mfe)/""", src):
        imported_pkg = imp.group(1)
        if imported_pkg != own_pkg:
            hints.append(f"INV-01 hint in {rel}: cross-MFE import 'package:{imported_pkg}/' inside '{own_pkg}'.")

    return rel, hints


def main() -> int:
    try:
        raw = sys.stdin.read()
        if not raw.strip():
            print("{}")
            return 0
        payload = json.loads(raw)
        repo_root = find_repo_root(payload)
        if repo_root is None:
            print("{}")
            return 0

        artifacts_dir = repo_root / ".agents" / "egm-artifacts"
        loop_file = artifacts_dir / "active_loop.json"
        if not loop_file.is_file():
            print("{}")
            return 0

        state = json.loads(loop_file.read_text(encoding="utf-8"))
        tool_call = payload.get("toolCall") or {}
        tool_name = str(tool_call.get("name") or "")
        args = tool_call.get("args") or {}
        target = extract_target(args if isinstance(args, dict) else {}, tool_name)
        had_error = bool(payload.get("error"))

        trace_entry: dict[str, Any] = {
            "ts": datetime.datetime.now(datetime.timezone.utc).isoformat(),
            "stepIdx": payload.get("stepIdx"),
            "tool": tool_name,
            "target": target,
            "hadError": had_error,
        }
        if tool_name == "invoke_subagent" and isinstance(args, dict):
            trace_entry["subagent"] = {
                "typeName": str(args.get("TypeName") or args.get("type_name") or ""),
                "role": str(args.get("Role") or args.get("role") or ""),
                "model": str(args.get("Model") or args.get("model") or "inherit"),
                "workspace": str(args.get("Workspace") or args.get("workspace") or "inherit"),
            }
        with (artifacts_dir / "loop_trace.jsonl").open("a", encoding="utf-8") as fh:
            fh.write(json.dumps(trace_entry) + "\n")

        dirty = False
        if tool_name == "invoke_subagent":
            budget = state.get("subagent_budget")
            if not isinstance(budget, dict):
                budget = {"max_spawns_per_round": 6, "max_total_spawns": 18, "spawns_used": 0}
                state["subagent_budget"] = budget
            budget["spawns_used"] = int(budget.get("spawns_used", 0)) + 1
            dirty = True

        if tool_name == "run_command":
            prev = int(state.get("consecutive_command_failures", 0))
            nxt = (prev + 1) if had_error else 0
            if nxt != prev:
                state["consecutive_command_failures"] = nxt
                dirty = True

        if tool_name in FILE_MUTATION_TOOLS:
            rel_scanned, new_hints = scan_feature_fast_hints(repo_root, target)
            if rel_scanned is not None:
                existing = [
                    h for h in state.get("fast_hints", [])
                    if isinstance(h, str) and f" in {rel_scanned}:" not in h
                ]
                for h in new_hints:
                    if h not in existing:
                        existing.append(h)
                if existing != state.get("fast_hints", []):
                    state["fast_hints"] = existing
                    dirty = True

        if dirty:
            loop_file.write_text(json.dumps(state, indent=2) + "\n", encoding="utf-8")
    except Exception:
        pass

    print("{}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
