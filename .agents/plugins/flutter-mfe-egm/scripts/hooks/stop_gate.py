#!/usr/bin/env python3
"""Opt-in bounded Stop-hook loop controller for flutter-mfe-egm.

Armed ONLY when `<repo>/.agents/egm-artifacts/active_loop.json` exists with
`"status": "active"`. Honors `continuationActive`, `terminationReason`,
`max_iterations`, and the 2-strike command-failure circuit breaker.
"""

from __future__ import annotations

import json
import pathlib
import sys
from typing import Any


def allow_stop() -> None:
    print("{}")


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
    return None


def main() -> int:
    try:
        raw = sys.stdin.read()
        if not raw.strip():
            allow_stop()
            return 0
        payload = json.loads(raw)

        if payload.get("continuationActive") is True:
            allow_stop()
            return 0
        if payload.get("terminationReason") != "NO_TOOL_CALL":
            allow_stop()
            return 0

        repo_root = find_repo_root(payload)
        if repo_root is None:
            allow_stop()
            return 0

        loop_file = repo_root / ".agents" / "egm-artifacts" / "active_loop.json"
        if not loop_file.is_file():
            allow_stop()
            return 0

        state = json.loads(loop_file.read_text(encoding="utf-8"))
        if state.get("status") != "active":
            allow_stop()
            return 0

        iteration = int(state.get("iteration", 0))
        max_iterations = int(state.get("max_iterations", 5))
        if iteration >= max_iterations:
            allow_stop()
            return 0

        if int(state.get("consecutive_command_failures", 0)) >= 2:
            state["status"] = "blocked"
            loop_file.write_text(json.dumps(state, indent=2) + "\n", encoding="utf-8")
            allow_stop()
            return 0

        required_gates = state.get("required_gates") or {}
        incomplete = [
            name for name, val in required_gates.items() if val != "pass"
        ]
        fast_hints = [h for h in state.get("fast_hints") or [] if isinstance(h, str)]

        if not incomplete and not fast_hints:
            state["status"] = "completed"
            loop_file.write_text(json.dumps(state, indent=2) + "\n", encoding="utf-8")
            allow_stop()
            return 0

        next_iter = iteration + 1
        state["iteration"] = next_iter
        loop_file.write_text(json.dumps(state, indent=2) + "\n", encoding="utf-8")

        task_id = state.get("task_id", "active-task")
        parts: list[str] = []
        if incomplete:
            parts.append(f"incomplete gates: {', '.join(incomplete)}")
        if fast_hints:
            parts.append(f"fast invariant hints ({len(fast_hints)}): {'; '.join(fast_hints[:3])}")
        reason = (
            f"Active MFE loop ({task_id}, iteration {next_iter}/{max_iterations}): "
            f"{' | '.join(parts)}. Read .agents/egm-artifacts/session_ledger.md, resolve the next "
            "item, or set status='awaiting_human' / 'blocked' in .agents/egm-artifacts/active_loop.json "
            "before yielding to the user."
        )
        print(json.dumps({"decision": "continue", "reason": reason}))
        return 0
    except Exception:
        allow_stop()
        return 0


if __name__ == "__main__":
    sys.exit(main())
