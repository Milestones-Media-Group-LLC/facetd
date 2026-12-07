#!/usr/bin/env python3
"""PreToolUse harness guard for flutter-mfe-egm.

Blocks:
1. Direct hand-edits to codegen *.g.dart artifacts.
2. Backmerges of `main` and force-pushes targeting `integration` or `main`.

Fails open on malformed input so the agent harness never deadlocks.
"""

from __future__ import annotations

import json
import pathlib
import re
import shlex
import sys
from typing import Any


GENERATED_SUFFIXES = (
    ".mfe.g.dart",
    ".sandbox.g.dart",
    ".descriptor.g.dart",
    ".host.g.dart",
    ".tokens.g.dart",
)

FILE_MUTATION_TOOLS = {
    "write_file",
    "edit_file",
    "write_to_file",
    "replace_file_content",
    "multi_replace_file_content",
}

READ_ONLY_GOLDFISH_AGENTS = {
    "mfe-context-scout",
    "mfe-invariant-auditor",
    "mfe-runtime-test-auditor",
    "mfe-plan-auditor",
    "mfe-drift-auditor",
    "mfe-review-synthesizer",
}


def find_active_loop_file(payload: dict[str, Any]) -> pathlib.Path | None:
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
            candidate = anc / ".agents" / "egm-artifacts" / "active_loop.json"
            if candidate.is_file():
                return candidate
    return None


def check_subagent_spawn(payload: dict[str, Any], args: dict[str, Any]) -> str | None:
    type_name = str(args.get("TypeName") or args.get("type_name") or "").strip()
    workspace = str(args.get("Workspace") or args.get("workspace") or "inherit").strip()
    prompt = str(args.get("Prompt") or args.get("prompt") or "")

    if type_name in READ_ONLY_GOLDFISH_AGENTS:
        if workspace in ("share", "branch"):
            return (
                f"Blocked by flutter-mfe-egm harness: read-only Goldfish agent '{type_name}' "
                f"must use Workspace='inherit' (got '{workspace}')."
            )
        for leak_marker in ("<USER_REQUEST>", "transcript.jsonl", "transcript_full.jsonl"):
            if leak_marker in prompt:
                return (
                    f"Blocked by flutter-mfe-egm harness: Goldfish Context Firewall prohibits "
                    f"passing '{leak_marker}' to '{type_name}'. Pass only TargetFile, standard, and GoldfishContext paths."
                )

    loop_file = find_active_loop_file(payload)
    if loop_file is not None:
        state = json.loads(loop_file.read_text(encoding="utf-8"))
        budget = state.get("subagent_budget")
        if isinstance(budget, dict):
            max_total = budget.get("max_total_spawns")
            used = int(budget.get("spawns_used", 0))
            if max_total is not None and used >= int(max_total):
                return (
                    f"Blocked by flutter-mfe-egm harness: active_loop.json subagent_budget exhausted "
                    f"({used}/{max_total} spawns used). Run mfe-compact or adjust budget."
                )
    return None


def allow() -> None:
    print(json.dumps({"decision": "allow"}))


def deny(reason: str) -> None:
    print(json.dumps({"decision": "deny", "reason": reason}))


def extract_target_path(args: dict[str, Any]) -> str | None:
    for key in ("Path", "path", "TargetFile", "targetFile", "AbsolutePath", "absolutePath"):
        val = args.get(key)
        if isinstance(val, str) and val.strip():
            return val.strip()
    return None


def check_git_command(cmd: str) -> str | None:
    segments = re.split(r"\s*(?:&&|\|\||;|\|)\s*", cmd)
    for seg in segments:
        seg = seg.strip()
        if not seg:
            continue
        try:
            tokens = shlex.split(seg)
        except ValueError:
            tokens = seg.split()
        if len(tokens) < 2 or pathlib.Path(tokens[0]).name != "git":
            continue
        idx = 1
        while idx < len(tokens) and tokens[idx].startswith("-"):
            if tokens[idx] in ("-C", "-c", "--git-dir", "--work-tree") and idx + 1 < len(tokens):
                idx += 2
            else:
                idx += 1
        if idx >= len(tokens):
            continue
        subcmd = tokens[idx]
        rest = tokens[idx + 1 :]

        if subcmd == "merge":
            for tok in rest:
                if tok.startswith("-"):
                    continue
                if tok in ("main", "origin/main", "refs/heads/main"):
                    return (
                        "Blocked by flutter-mfe-egm harness: backmerging 'main' into "
                        "integration or work branches is forbidden (.context/orchestration/workflow.md). "
                        "Use rebase instead."
                    )

        if subcmd == "push":
            has_force = any(
                t in ("--force", "-f", "--force-with-lease") or t.startswith("--force-with-lease=")
                for t in rest
            )
            if not has_force:
                continue
            for tok in rest:
                if tok.startswith("-"):
                    continue
                target = tok.split(":", 1)[-1]
                if target in ("main", "integration", "refs/heads/main", "refs/heads/integration"):
                    return (
                        f"Blocked by flutter-mfe-egm harness: force-pushing to protected trunk "
                        f"'{target}' is forbidden by repository rulesets."
                    )
    return None


def main() -> int:
    try:
        raw = sys.stdin.read()
        if not raw.strip():
            allow()
            return 0
        payload = json.loads(raw)
        tool_call = payload.get("toolCall") or {}
        tool_name = str(tool_call.get("name") or "")
        args = tool_call.get("args") or {}

        if tool_name in FILE_MUTATION_TOOLS and isinstance(args, dict):
            target = extract_target_path(args)
            if target:
                name = pathlib.Path(target).name
                if name.endswith(GENERATED_SUFFIXES):
                    deny(
                        f"Blocked by flutter-mfe-egm harness: generated file '{name}' must never "
                        "be hand-edited. Edit source annotations, tokens JSON, or generators and "
                        "run 'dart run melos run codegen'."
                    )
                    return 0

        if tool_name == "run_command" and isinstance(args, dict):
            cmd = str(args.get("CommandLine") or args.get("command") or "")
            if cmd:
                err = check_git_command(cmd)
                if err:
                    deny(err)
                    return 0

        if tool_name == "invoke_subagent" and isinstance(args, dict):
            err = check_subagent_spawn(payload, args)
            if err:
                deny(err)
                return 0
    except Exception:
        allow()
        return 0

    allow()
    return 0


if __name__ == "__main__":
    sys.exit(main())
