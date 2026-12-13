#!/usr/bin/env python3
"""Deterministic JIT Context Resolver & Layer-1 Validator for flutter_mfe.

Usage:
  resolve_context.py <package-id-or-path> [<pkg>...] [--repo <root>] [--json]
  resolve_context.py --diff <base-ref> [--repo <root>] [--json]
  resolve_context.py --validate [--repo <root>]
  resolve_context.py [<pkg>...] [--diff <base-ref>] --plan-spawn [--mode PLAN|DIFF|CONTEXT] [--tier S|M|L] [--round N] [--escalate] [--json]
"""

from __future__ import annotations

import argparse
from collections import deque
import json
import pathlib
import re
import subprocess
import sys
from typing import Any


PLUGIN_ROOT = pathlib.Path(__file__).resolve().parent.parent
GRAPH_PATH = PLUGIN_ROOT / "resources" / "context-graph.json"


def find_repo_root(explicit_repo: str | None) -> pathlib.Path:
    if explicit_repo:
        return pathlib.Path(explicit_repo).resolve()
    cwd = pathlib.Path.cwd().resolve()
    for candidate in (cwd, *cwd.parents):
        pubspec = candidate / "pubspec.yaml"
        if pubspec.is_file() and re.search(
            r"^workspace\s*:", pubspec.read_text(encoding="utf-8"), re.MULTILINE
        ):
            return candidate
    return PLUGIN_ROOT.parent.parent.parent


def load_graph() -> dict[str, Any]:
    return json.loads(GRAPH_PATH.read_text(encoding="utf-8"))


def parse_workspace_members(pubspec_path: pathlib.Path) -> list[str]:
    members: list[str] = []
    in_workspace = False
    for raw_line in pubspec_path.read_text(encoding="utf-8").splitlines():
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        if not raw_line.startswith((" ", "\t")):
            in_workspace = stripped.startswith("workspace:")
            continue
        if in_workspace and stripped.startswith("- "):
            item = stripped[2:].strip().strip("'\"")
            members.append(item)
    return members


def resolve_layer(
    layer_id: str, layers: dict[str, Any], seen: set[str] | None = None
) -> dict[str, list[str]]:
    seen = seen or set()
    if layer_id in seen or layer_id not in layers:
        return {"invariants": [], "commands": [], "gotchas": []}
    seen.add(layer_id)
    layer = layers[layer_id]
    invariants: list[str] = []
    commands: list[str] = []
    gotchas: list[str] = []
    for parent in layer.get("inherits", []):
        parent_resolved = resolve_layer(parent, layers, seen)
        for item in parent_resolved["invariants"]:
            if item not in invariants:
                invariants.append(item)
        for item in parent_resolved["commands"]:
            if item not in commands:
                commands.append(item)
        for item in parent_resolved["gotchas"]:
            if item not in gotchas:
                gotchas.append(item)
    for item in layer.get("invariants", []):
        if item not in invariants:
            invariants.append(item)
    for item in layer.get("commands", []):
        if item not in commands:
            commands.append(item)
    for item in layer.get("gotchas", []):
        if item not in gotchas:
            gotchas.append(item)
    return {"invariants": invariants, "commands": commands, "gotchas": gotchas}


def reverse_dependents(pkg_id: str, packages: list[dict[str, Any]]) -> list[str]:
    return sorted(
        p["id"] for p in packages if pkg_id in p.get("dependsOn", [])
    )


def match_package(query: str, packages: list[dict[str, Any]]) -> dict[str, Any] | None:
    norm = query.strip().rstrip("/").replace("\\", "/")
    for pkg in packages:
        if pkg["id"] == norm or pkg["path"] == norm:
            return pkg
    for pkg in packages:
        if norm.startswith(pkg["path"] + "/"):
            return pkg
    return None


def resolve_packages_slice(
    pkg_ids: list[str], graph: dict[str, Any], repo_root: pathlib.Path
) -> dict[str, Any]:
    packages_by_id = {p["id"]: p for p in graph["packages"]}
    layers = graph["layers"]
    invariants_meta = graph["invariants"]
    contracts_meta = graph["contracts"]

    selected: list[dict[str, Any]] = []
    merged_invariants: list[str] = []
    merged_commands: list[str] = []
    merged_gotchas: list[str] = []
    entry_files: list[str] = []
    test_files: list[str] = []
    peanuts: list[str] = []
    dependents_union: set[str] = set()
    contracts_touched: set[str] = set()
    codegen_needed: list[str] = []

    for pid in pkg_ids:
        pkg = packages_by_id.get(pid)
        if not pkg:
            continue
        selected.append(
            {
                "id": pkg["id"],
                "path": pkg["path"],
                "layer": pkg["layer"],
                "dependsOn": pkg.get("dependsOn", []),
                "dependents": reverse_dependents(pkg["id"], graph["packages"]),
                "generatedGlobs": pkg.get("generatedGlobs", []),
                "testCommand": pkg.get("testCommand"),
            }
        )
        dependents_union.update(reverse_dependents(pkg["id"], graph["packages"]))
        contracts_touched.update(pkg.get("contracts", []))
        readme = repo_root / pkg["path"] / "README.md"
        if readme.is_file():
            peanuts.append(f"{pkg['path']}/README.md")

        layer_data = resolve_layer(pkg["layer"], layers)
        for inv in layer_data["invariants"]:
            if inv not in merged_invariants:
                merged_invariants.append(inv)
        for cmd in layer_data["commands"]:
            if cmd not in merged_commands:
                merged_commands.append(cmd)
        for gotcha in layer_data["gotchas"]:
            if gotcha not in merged_gotchas:
                merged_gotchas.append(gotcha)
        if pkg.get("testCommand") and pkg["testCommand"] not in merged_commands:
            merged_commands.append(pkg["testCommand"])
        for f in pkg.get("entryFiles", []):
            if f not in entry_files:
                entry_files.append(f)
        for t in pkg.get("tests", []):
            if t not in test_files:
                test_files.append(t)

    for step_path in graph.get("codegenOrder", []):
        for pkg in selected:
            if pkg["path"] == step_path or pkg["id"] in (
                "facetd_annotations",
                "facetd_codegen",
                "facetd_jaspr_codegen",
                "facetd_tokens_core",
                "facetd_tokens_flutter",
                "facetd_tokens_jaspr",
            ):
                if step_path not in codegen_needed:
                    codegen_needed.append(step_path)

    return {
        "packages": selected,
        "blastRadiusDependents": sorted(dependents_union),
        "peanuts": peanuts,
        "contracts": {
            cid: contracts_meta[cid]
            for cid in sorted(contracts_touched)
            if cid in contracts_meta
        },
        "invariants": {
            inv: invariants_meta[inv]
            for inv in sorted(merged_invariants)
            if inv in invariants_meta
        },
        "entryFiles": entry_files,
        "tests": test_files,
        "codegenOrder": codegen_needed,
        "verificationCommands": merged_commands,
        "standardGate": [
            "dart analyze --fatal-infos",
            "dart run melos run test:changed",
            "dart run melos run lint:invariants",
            "dart run melos run codegen:check",
        ],
        "gotchas": merged_gotchas,
    }


def git_changed_files(repo_root: pathlib.Path, base_ref: str) -> list[str]:
    changed: set[str] = set()
    diff_proc = subprocess.run(
        ["git", "-C", str(repo_root), "diff", "--name-only", f"{base_ref}...HEAD"],
        capture_output=True,
        text=True,
        check=False,
    )
    if diff_proc.returncode == 0:
        for line in diff_proc.stdout.splitlines():
            line = line.strip()
            if line:
                changed.add(line)
    status_proc = subprocess.run(
        ["git", "-C", str(repo_root), "status", "--porcelain", "-u"],
        capture_output=True,
        text=True,
        check=False,
    )
    if status_proc.returncode == 0:
        for raw in status_proc.stdout.splitlines():
            if len(raw) < 4:
                continue
            path_part = raw[3:].strip()
            if " -> " in path_part:
                path_part = path_part.split(" -> ", 1)[1].strip()
            if path_part:
                changed.add(path_part)
    return sorted(changed)


def resolve_diff(
    base_ref: str, graph: dict[str, Any], repo_root: pathlib.Path
) -> dict[str, Any]:
    changed_files = git_changed_files(repo_root, base_ref)
    matched_ids: list[str] = []
    unmatched: list[str] = []
    for path in changed_files:
        pkg = match_package(path, graph["packages"])
        if pkg:
            if pkg["id"] not in matched_ids:
                matched_ids.append(pkg["id"])
        else:
            unmatched.append(path)

    slice_data = resolve_packages_slice(matched_ids, graph, repo_root)
    conditional_gates: list[str] = []
    affected_set = set(matched_ids)
    if affected_set & {
        "facetd",
        "facetd_flutter",
        "facetd_concurrency",
        "facetd_codegen",
        "facetd_tokens_core",
        "facetd_tokens_flutter",
        "checkout_mfe",
        "catalog_mfe",
        "receipt_mfe",
        "host_shell",
    }:
        conditional_gates.append("cd apps/host_shell && flutter build web")
    if affected_set & {"facetd_tokens_core", "facetd_tokens_flutter", "checkout_mfe", "catalog_mfe"}:
        conditional_gates.append("dart run melos run test:goldens (macOS)")
    if affected_set & {"checkout_contract", "catalog_contract"}:
        conditional_gates.append(
            "dart run packages/facetd_lints/bin/facetd_lint.dart --update-contract-locks (if surface intentionally updated)"
        )

    return {
        "baseRef": base_ref,
        "changedFiles": changed_files,
        "nonPackageFiles": unmatched,
        "conditionalGates": conditional_gates,
        **slice_data,
    }


def validate_markdown_links(
    md_files: list[pathlib.Path], repo_root: pathlib.Path, errors: list[str]
) -> int:
    link_re = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
    inline_code_re = re.compile(r"`[^`\n]+`")
    checked = 0
    for md in md_files:
        if not md.is_file():
            continue
        lines: list[str] = []
        in_fence = False
        for line in md.read_text(encoding="utf-8").splitlines():
            stripped = line.strip()
            if stripped.startswith("```") or stripped.startswith("````"):
                in_fence = not in_fence
                continue
            if not in_fence:
                lines.append(inline_code_re.sub("", line))
        cleaned = "\n".join(lines)
        for target in link_re.findall(cleaned):
            if target.startswith(("http://", "https://", "mailto:", "customization://", "#")):
                continue
            path_part = target.split("#", 1)[0].strip()
            if not path_part:
                continue
            checked += 1
            resolved = (md.parent / path_part).resolve()
            if not resolved.exists():
                rel_md = md.relative_to(repo_root)
                errors.append(f"Broken markdown link in {rel_md}: {target}")
    return checked


def validate_repo(graph: dict[str, Any], repo_root: pathlib.Path) -> int:
    errors: list[str] = []

    # 1. Workspace membership sync against root pubspec.yaml
    root_pubspec = repo_root / "pubspec.yaml"
    if not root_pubspec.is_file():
        errors.append(f"Missing root pubspec.yaml at {root_pubspec}")
    else:
        pubspec_members = set(parse_workspace_members(root_pubspec))
        graph_members = {p["path"] for p in graph["packages"]}
        for missing_in_graph in sorted(pubspec_members - graph_members):
            errors.append(
                f"Workspace package {missing_in_graph} in pubspec.yaml is missing from context-graph.json"
            )
        for extra_in_graph in sorted(graph_members - pubspec_members):
            errors.append(
                f"Package {extra_in_graph} in context-graph.json is not listed in pubspec.yaml workspace:"
            )

    # 2. Path existence checks
    paths_to_check: list[tuple[str, str]] = []
    for inv_id, inv in graph["invariants"].items():
        for p in inv.get("enforcedBy", []):
            paths_to_check.append((f"invariants.{inv_id}.enforcedBy", p))
    for pkg in graph["packages"]:
        for p in pkg.get("entryFiles", []):
            paths_to_check.append((f"packages.{pkg['id']}.entryFiles", p))
        for p in pkg.get("tests", []):
            paths_to_check.append((f"packages.{pkg['id']}.tests", p))
    for doc in graph.get("docsToValidate", []):
        paths_to_check.append(("docsToValidate", doc))

    for label, rel_path in paths_to_check:
        if not (repo_root / rel_path).exists():
            errors.append(f"Missing path for {label}: {rel_path}")

    # 3. Contract lock & Dart source version alignment
    for cid, contract in graph["contracts"].items():
        auth_file = repo_root / contract["authority"]
        lock_file = repo_root / contract["lockFile"]
        expected_ver = contract["version"]
        if not auth_file.is_file():
            errors.append(f"Missing contract authority file: {contract['authority']}")
            continue
        if not lock_file.is_file():
            errors.append(f"Missing contract lock file: {contract['lockFile']}")
            continue
        lock_data = json.loads(lock_file.read_text(encoding="utf-8"))
        lock_ver = lock_data.get("version")
        if lock_ver != expected_ver:
            errors.append(
                f"Contract '{cid}' version mismatch: context-graph={expected_ver} vs lock={lock_ver}"
            )
        src = auth_file.read_text(encoding="utf-8")
        ann_match = re.search(
            r"@MicroContract\([^)]*version:\s*['\"]([^'\"]+)['\"]", src
        )
        const_match = re.search(
            r"const\s+String\s+\w*ContractVersion\s*=\s*['\"]([^'\"]+)['\"]", src
        )
        if not ann_match or ann_match.group(1) != expected_ver:
            errors.append(
                f"Contract '{cid}' @MicroContract version mismatch in {contract['authority']}: "
                f"found {ann_match.group(1) if ann_match else 'missing'} vs {expected_ver}"
            )
        if not const_match or const_match.group(1) != expected_ver:
            errors.append(
                f"Contract '{cid}' *ContractVersion mismatch in {contract['authority']}: "
                f"found {const_match.group(1) if const_match else 'missing'} vs {expected_ver}"
            )

    # 4. Markdown relative link verification
    md_files: list[pathlib.Path] = []
    for doc in graph.get("docsToValidate", []):
        md_files.append(repo_root / doc)
    for md in PLUGIN_ROOT.rglob("*.md"):
        md_files.append(md)
    for pkg in graph["packages"]:
        readme = repo_root / pkg["path"] / "README.md"
        if readme.is_file():
            md_files.append(readme)
    for layer_dir in ("apps", "packages", "contracts", "features"):
        layer_readme = repo_root / layer_dir / "README.md"
        if layer_readme.is_file():
            md_files.append(layer_readme)

    links_checked = validate_markdown_links(md_files, repo_root, errors)

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    print(
        f"Context validation passed: {len(graph['packages'])} packages, "
        f"{len(graph['contracts'])} contracts, {len(graph['invariants'])} invariants, "
        f"{links_checked} markdown links verified."
    )
    return 0


def print_human(data: dict[str, Any]) -> None:
    pkgs = data.get("packages", [])
    if "changedFiles" in data:
        print(f"Diff Base: {data['baseRef']} | Changed files: {len(data['changedFiles'])}")
        if data.get("nonPackageFiles"):
            print(f"Non-package files: {', '.join(data['nonPackageFiles'])}")
    if not pkgs:
        print("No workspace packages matched.")
    for pkg in pkgs:
        print(
            f"- {pkg['id']} ({pkg['path']}, layer={pkg['layer']}) "
            f"| deps={pkg['dependsOn'] or ['none']} | dependents={pkg['dependents'] or ['none']}"
        )
    if data.get("contracts"):
        print("Contracts:")
        for cid, c in data["contracts"].items():
            print(f"  - {cid}@{c['version']}: {c['authority']} (lock: {c['lockFile']})")
    if data.get("invariants"):
        print("Invariants:")
        for inv_id, inv in data["invariants"].items():
            print(f"  - {inv_id} ({inv['title']}): {inv['summary']}")
    if data.get("peanuts"):
        print("Peanuts: " + ", ".join(data["peanuts"]))
    if data.get("entryFiles"):
        print("Entry Files:")
        for f in data["entryFiles"]:
            print(f"  - {f}")
    if data.get("tests"):
        print("Tests:")
        for t in data["tests"]:
            print(f"  - {t}")
    if data.get("codegenOrder"):
        print("Codegen Order: " + " -> ".join(data["codegenOrder"]))
    if data.get("conditionalGates"):
        print("Conditional Gates: " + " | ".join(data["conditionalGates"]))
    print("Verification Commands:")
    for cmd in data.get("verificationCommands", []):
        print(f"  - {cmd}")
    print("Standard 4-Gate: " + " && ".join(data.get("standardGate", [])))
    if data.get("gotchas"):
        print("Gotchas:")
        for g in data["gotchas"]:
            print(f"  - {g}")


def _transitive_deps_map(graph: dict[str, Any]) -> dict[str, set[str]]:
    direct: dict[str, set[str]] = {
        p["id"]: set(p.get("dependsOn", [])) for p in graph["packages"]
    }
    path_to_id = {p["path"]: p["id"] for p in graph["packages"]}
    codegen_ids = [path_to_id[p] for p in graph.get("codegenOrder", []) if p in path_to_id]
    for token_pkg in ("facetd_tokens_flutter", "facetd_tokens_jaspr"):
        if token_pkg in codegen_ids:
            for pid in codegen_ids:
                if pid != token_pkg:
                    direct.setdefault(pid, set()).add(token_pkg)
    if "host_shell" in codegen_ids:
        for pid in codegen_ids:
            if pid != "host_shell":
                direct.setdefault("host_shell", set()).add(pid)

    closure: dict[str, set[str]] = {}
    for pid in direct:
        seen: set[str] = set()
        queue = deque(direct[pid])
        while queue:
            dep = queue.popleft()
            if dep in seen:
                continue
            seen.add(dep)
            queue.extend(direct.get(dep, set()))
        closure[pid] = seen
    return closure


def compute_write_waves(pkg_ids: list[str], graph: dict[str, Any]) -> list[dict[str, Any]]:
    unique_ids = sorted(set(pkg_ids))
    if not unique_ids:
        return []
    closure = _transitive_deps_map(graph)
    sub = set(unique_ids)
    in_deg: dict[str, int] = {}
    adj: dict[str, set[str]] = {pid: set() for pid in sub}

    for pid in sub:
        deps_in_sub = closure.get(pid, set()) & sub
        in_deg[pid] = len(deps_in_sub)
        for dep in deps_in_sub:
            adj[dep].add(pid)

    waves: list[dict[str, Any]] = []
    remaining = set(sub)
    wave_num = 1
    while remaining:
        ready = sorted(pid for pid in remaining if in_deg[pid] == 0)
        if not ready:
            # Defensive fallback: break any cycle sequentially.
            ready = [sorted(remaining)[0]]
        is_parallel = len(ready) >= 2
        waves.append(
            {
                "wave": wave_num,
                "packages": ready,
                "parallel": is_parallel,
                "workspace": "share" if is_parallel else "inherit",
            }
        )
        for pid in ready:
            remaining.remove(pid)
            for nxt in adj.get(pid, set()):
                in_deg[nxt] -= 1
        wave_num += 1
    return waves


def build_spawn_plan(
    context_slice: dict[str, Any],
    graph: dict[str, Any],
    *,
    mode: str,
    tier: str | None,
    round_num: int,
    escalate: bool,
) -> dict[str, Any]:
    packages = context_slice.get("packages", [])
    pkg_ids = [p["id"] for p in packages]
    touched_layers = {p["layer"] for p in packages}
    blast_radius = context_slice.get("blastRadiusDependents", [])
    changed_files = context_slice.get("changedFiles", [])
    non_pkg_files = context_slice.get("nonPackageFiles", [])

    inferred_tier = tier
    if inferred_tier is None:
        if len(pkg_ids) >= 3:
            inferred_tier = "L"
        elif len(pkg_ids) <= 1 and not (
            touched_layers & {"domain-contract", "pure-dart-foundation", "build-codegen"}
        ) and len(changed_files) <= 3:
            inferred_tier = "S"
        else:
            inferred_tier = "M"

    should_escalate = bool(
        escalate
        or round_num >= 2
        or len(blast_radius) >= 3
        or bool(touched_layers & {"domain-contract", "pure-dart-foundation", "build-codegen"})
    )

    def tier_for(base: str) -> str:
        return "pro" if should_escalate else base

    reviewers_map: dict[str, dict[str, Any]] = {}

    def add_reviewer(
        agent_name: str,
        *,
        model: str,
        standard: str,
        reason: str,
        external: bool = False,
    ) -> None:
        rank = {"flash_lite": 0, "flash": 1, "pro": 2}
        existing = reviewers_map.get(agent_name)
        if existing is None or rank.get(model, 1) > rank.get(existing["model"], 1):
            reviewers_map[agent_name] = {
                "agent": agent_name,
                "model": model,
                "workspace": "inherit",
                "standard": standard,
                "external": external,
                "reason": reason,
            }

    if not pkg_ids:
        add_reviewer(
            "mfe-drift-auditor",
            model=tier_for("flash"),
            standard="resources/mfe-context-standard.md",
            reason="Docs / non-package changes only; verify doc-vs-code alignment without wasting runtime/invariant auditors.",
        )
        if any(f in ("AGENTS.md", "CLAUDE.md", ".context/kanban/board.yaml") or f.startswith("docs/") for f in non_pkg_files):
            # Keep single drift auditor on Round 1 unless explicitly escalated.
            if should_escalate:
                add_reviewer(
                    "mfe-invariant-auditor",
                    model="pro",
                    standard="resources/mfe-context-standard.md",
                    reason="Escalated invariant verification for core workspace instruction changes.",
                )
    elif mode == "CONTEXT":
        add_reviewer(
            "mfe-drift-auditor",
            model=tier_for("flash"),
            standard="resources/mfe-context-standard.md",
            reason="Compare Peanuts/Hay and workspace docs against live Dart source.",
        )
        add_reviewer(
            "mfe-invariant-auditor",
            model=tier_for("pro"),
            standard="resources/mfe-context-standard.md",
            reason="Verify documented INV-01..INV-07 rules and contract lock versions.",
        )
    else:
        std = "resources/mfe-plan-standard.md" if mode == "PLAN" else "resources/mfe-diff-standard.md"
        if touched_layers & {"domain-contract", "pure-dart-foundation", "build-codegen", "static-analysis-cli"}:
            add_reviewer(
                "mfe-invariant-auditor",
                model="pro",
                standard=std,
                reason="Contract/annotation/codegen/lint layers govern INV-02, INV-03, INV-06, and INV-07.",
            )
            add_reviewer(
                "mfe-plan-auditor",
                model="pro" if mode == "PLAN" else tier_for("flash"),
                standard=std,
                reason="Verify contract/plan actionability, workspace sync, and PR policy compliance.",
            )
        if "ui-feature-mfe" in touched_layers:
            add_reviewer(
                "mfe-invariant-auditor",
                model=tier_for("pro"),
                standard=std,
                reason="Check INV-01 isolation, INV-04 zero visual literals, INV-05 MicroBoundary, and INV-07 deferred imports.",
            )
            add_reviewer(
                "mfe-runtime-test-auditor",
                model="pro",
                standard=std,
                reason="Check MicroScope disposal, MicroNavigation URL sync, and Facetd test gotchas.",
            )
            add_reviewer(
                "flutter_a11y_agent",
                model="flash",
                standard=std,
                external=True,
                reason="UI MFE accessibility/WCAG semantics audit.",
            )
        if touched_layers & {"flutter-runtime", "flutter-concurrency", "host-application", "headless-feature-mfe", "design-system"}:
            add_reviewer(
                "mfe-runtime-test-auditor",
                model="pro",
                standard=std,
                reason="Audit MicroBoundary error hooks, FacetdLoader/FacetdClock, ACL deny-override, isolates, and golden tags.",
            )
            add_reviewer(
                "mfe-invariant-auditor",
                model=tier_for("pro"),
                standard=std,
                reason="Audit runtime/host/design-system invariants and codegen order.",
            )
        if mode == "PLAN":
            add_reviewer(
                "mfe-plan-auditor",
                model="pro",
                standard=std,
                reason="Enforce zero unmade design decisions, Create/Modify/Delete tags, and YAGNI.",
            )
            if inferred_tier == "L":
                add_reviewer(
                    "egm-zoom-out",
                    model="pro",
                    standard=std,
                    external=True,
                    reason="Tier L high-altitude YAGNI & architecture simplicity audit.",
                )
                add_reviewer(
                    "egm-inventive-catalyst",
                    model="pro",
                    standard=std,
                    external=True,
                    reason="Tier L TRIZ contradiction elimination audit.",
                )
        if mode == "DIFF":
            add_reviewer(
                "mfe-plan-auditor",
                model=tier_for("flash"),
                standard=std,
                reason="Verify acceptance criteria traceability and GitHub PR policy compliance.",
            )
            if not changed_files or any(
                "/lib/" in f or f.endswith(("pubspec.yaml", ".md", ".context/kanban/board.yaml"))
                for f in changed_files
            ):
                add_reviewer(
                    "mfe-drift-auditor",
                    model=tier_for("flash"),
                    standard=std,
                    reason="Check whether lib/ or manifest diffs require doc/Peanut/SAVEPOINT sync.",
                )

    reviewers = list(reviewers_map.values())
    write_waves = compute_write_waves(pkg_ids, graph)
    has_parallel_write_wave = any(w["parallel"] for w in write_waves)

    if inferred_tier == "L" and (has_parallel_write_wave or len(pkg_ids) >= 3) and mode == "PLAN":
        gear = "swarm"
    elif len(reviewers) >= 2 or (mode == "CONTEXT" and len(pkg_ids) >= 2):
        gear = "run_workflow"
    elif len(reviewers) == 1:
        gear = "invoke_subagent"
    else:
        gear = "inline"

    recommended_workflow: dict[str, Any] | None = None
    if len(reviewers) >= 2:
        recommended_workflow = {
            "scriptPath": ".agents/plugins/flutter-mfe-egm/workflows/goldfish_review.py",
            "args": {
                "mode": mode,
                "targets": pkg_ids,
                "tier": inferred_tier,
                "round": round_num,
                "escalate": should_escalate,
            },
        }
    elif mode == "CONTEXT" and len(pkg_ids) >= 2:
        recommended_workflow = {
            "scriptPath": ".agents/plugins/flutter-mfe-egm/workflows/peanuts_bootstrap.py",
            "args": {"packages": pkg_ids, "model": tier_for("flash")},
        }

    return {
        "mode": mode,
        "tier": inferred_tier,
        "round": round_num,
        "escalated": should_escalate,
        "escalationReasons": [
            r
            for cond, r in (
                (escalate, "explicit --escalate flag"),
                (round_num >= 2, f"round={round_num} >= 2"),
                (len(blast_radius) >= 3, f"blastRadiusDependents={len(blast_radius)} >= 3"),
                (
                    bool(touched_layers & {"domain-contract", "pure-dart-foundation", "build-codegen"}),
                    "touches foundational contract/annotation/codegen layer",
                ),
            )
            if cond
        ],
        "orchestrationGear": gear,
        "recommendedWorkflow": recommended_workflow,
        "reviewers": reviewers,
        "writeWaves": write_waves,
        "sharedFilesGuard": [
            "pubspec.yaml",
            ".context/kanban/board.yaml",
            "apps/host_shell/lib/app.host.g.dart",
        ],
        "budgetRecommendation": {
            "max_spawns_per_round": max(len(reviewers), 2),
            "max_total_spawns": max(len(reviewers) * 3, 6),
            "max_retries_per_reviewer": 1,
        },
        "contextSlice": context_slice,
    }


def print_spawn_plan(plan: dict[str, Any]) -> None:
    print(
        f"Spawn Plan | mode={plan['mode']} tier={plan['tier']} round={plan['round']} "
        f"escalated={plan['escalated']} gear={plan['orchestrationGear']}"
    )
    if plan["escalationReasons"]:
        print("Escalation Reasons: " + "; ".join(plan["escalationReasons"]))
    if plan["recommendedWorkflow"]:
        print(f"Recommended Workflow: {plan['recommendedWorkflow']['scriptPath']}")
    print("Reviewers:")
    for r in plan["reviewers"]:
        ext = " [external]" if r["external"] else ""
        print(f"  - {r['agent']}{ext} (model={r['model']}, workspace={r['workspace']}): {r['reason']}")
    if plan["writeWaves"]:
        print("Topological Write Waves:")
        for w in plan["writeWaves"]:
            print(
                f"  - Wave {w['wave']} (parallel={w['parallel']}, workspace={w['workspace']}): "
                + ", ".join(w["packages"])
            )
        print("Shared Files Guard (single-owner only): " + ", ".join(plan["sharedFilesGuard"]))
    b = plan["budgetRecommendation"]
    print(
        f"Budget Recommendation: max_spawns_per_round={b['max_spawns_per_round']}, "
        f"max_total_spawns={b['max_total_spawns']}, max_retries_per_reviewer={b['max_retries_per_reviewer']}"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Resolve, validate, or plan subagent spawns for flutter_mfe.")
    parser.add_argument("targets", nargs="*", help="Package IDs or workspace-relative paths")
    parser.add_argument("--repo", help="Explicit repository root path")
    parser.add_argument("--diff", metavar="BASE_REF", help="Resolve context slice from git diff against BASE_REF")
    parser.add_argument("--validate", action="store_true", help="Validate context-graph.json, contract locks, and markdown links")
    parser.add_argument("--plan-spawn", action="store_true", help="Emit intelligent subagent spawn plan")
    parser.add_argument("--mode", choices=["PLAN", "DIFF", "CONTEXT"], default="DIFF", help="Spawn plan mode")
    parser.add_argument("--tier", choices=["S", "M", "L"], default=None, help="Task size tier override")
    parser.add_argument("--round", type=int, default=1, help="Review round number (>=2 triggers pro escalation)")
    parser.add_argument("--escalate", action="store_true", help="Force model escalation to pro")
    parser.add_argument("--json", action="store_true", help="Emit JSON output")
    args = parser.parse_args()

    repo_root = find_repo_root(args.repo)
    graph = load_graph()

    if args.validate:
        return validate_repo(graph, repo_root)

    if args.diff:
        result = resolve_diff(args.diff, graph, repo_root)
    elif args.targets:
        pkg_ids: list[str] = []
        for t in args.targets:
            pkg = match_package(t, graph["packages"])
            if not pkg:
                print(f"Unknown package or path: {t}", file=sys.stderr)
                return 2
            if pkg["id"] not in pkg_ids:
                pkg_ids.append(pkg["id"])
        result = resolve_packages_slice(pkg_ids, graph, repo_root)
    elif args.plan_spawn:
        result = resolve_diff("origin/integration", graph, repo_root)
    else:
        parser.print_help()
        return 2

    if args.plan_spawn:
        plan = build_spawn_plan(
            result,
            graph,
            mode=args.mode,
            tier=args.tier,
            round_num=args.round,
            escalate=args.escalate,
        )
        if args.json:
            print(json.dumps(plan, indent=2))
        else:
            print_spawn_plan(plan)
        return 0

    if args.json:
        print(json.dumps(result, indent=2))
    else:
        print_human(result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
