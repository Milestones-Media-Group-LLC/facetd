"""EGM Bottom-Up Peanuts & Hay Extraction Workflow (`run_workflow` DAG).

Extracts grounded JSON package contracts in topological dependency waves
(leaves -> foundations -> features -> host) via parallel `mfe-context-scout`
subagents, feeding dependency exports into downstream waves.

Args (passed via `run_workflow(..., Args={...})`):
  packages (list[str]): Optional package IDs (default: all 12 from context-graph.json)
  model (str): Model tier for scouts (default: "flash")
  output_dir (str): Directory for extracted JSON payloads (default: ".agents/egm-artifacts/peanuts_extract")
"""

from collections import deque
import json
import pathlib

repo_root = pathlib.Path(WORKSPACES[0]).resolve()
plugin_root = repo_root / ".agents" / "plugins" / "flutter-mfe-egm"
graph = json.loads((plugin_root / "resources" / "context-graph.json").read_text(encoding="utf-8"))

requested = list(args.get("packages") or [])
model_tier = str(args.get("model", "flash"))
output_dir = repo_root / str(args.get("output_dir", ".agents/egm-artifacts/peanuts_extract"))
output_dir.mkdir(parents=True, exist_ok=True)

packages_by_id = {p["id"]: p for p in graph["packages"]}
target_ids = [pid for pid in requested if pid in packages_by_id] if requested else list(packages_by_id.keys())
if not target_ids:
    raise ValueError("No valid package IDs selected for peanuts_bootstrap.py")

PEANUT_SCHEMA = {
    "type": "object",
    "properties": {
        "package": {"type": "string"},
        "path": {"type": "string"},
        "layer": {"type": "string"},
        "workspace_dependencies": {"type": "array", "items": {"type": "string"}},
        "exports": {"type": "array", "items": {"type": "string"}},
        "interface": {"type": "array", "items": {"type": "string"}},
        "contracts_owned": {"type": "array", "items": {"type": "string"}},
        "contracts_consumed": {"type": "array", "items": {"type": "string"}},
        "invariants": {"type": "array", "items": {"type": "string"}},
        "side_effects": {"type": "array", "items": {"type": "string"}},
        "generated_files": {"type": "array", "items": {"type": "string"}},
        "verification": {"type": "array", "items": {"type": "string"}},
    },
    "required": [
        "package",
        "path",
        "layer",
        "workspace_dependencies",
        "exports",
        "interface",
        "contracts_owned",
        "contracts_consumed",
        "invariants",
        "side_effects",
        "generated_files",
        "verification",
    ],
}

phase("Topological Wave Planning")
sub = set(target_ids)
in_deg = {pid: 0 for pid in sub}
adj = {pid: set() for pid in sub}
for pid in sub:
    for dep in packages_by_id[pid].get("dependsOn", []):
        if dep in sub and dep != pid:
            in_deg[pid] += 1
            adj[dep].add(pid)

waves = []
remaining = set(sub)
while remaining:
    ready = sorted(pid for pid in remaining if in_deg[pid] == 0)
    if not ready:
        ready = [sorted(remaining)[0]]
    waves.append([packages_by_id[pid] for pid in ready])
    for pid in ready:
        remaining.remove(pid)
        for nxt in adj.get(pid, set()):
            in_deg[nxt] -= 1

log(f"Planned {len(waves)} topological wave(s) for {len(target_ids)} package(s): " + str([[p['id'] for p in w] for w in waves]))

phase("Wave Extraction")
extracted_exports = {}
succeeded = []
failed = []


async def scout_pkg(pkg):
    dep_context_lines = []
    for dep_id in pkg.get("dependsOn", []):
        if dep_id in extracted_exports:
            exp = ", ".join(extracted_exports[dep_id][:12])
            dep_context_lines.append(f"- {dep_id} exports: {exp}")
    dep_block = "\n".join(dep_context_lines) if dep_context_lines else "- (None or external to scope)"

    prompt = (
        f"Read `.agents/plugins/flutter-mfe-egm/agents/mfe-context-scout.md` first.\n"
        f"TargetPackage: {pkg['id']}\n"
        f"TargetDirectory: {pkg['path']}\n"
        f"Layer: {pkg['layer']}\n"
        f"EntryFilesHint: {', '.join(pkg.get('entryFiles', []))}\n"
        f"TestsHint: {', '.join(pkg.get('tests', []))}\n\n"
        f"Dependency Exports From Earlier Waves:\n{dep_block}\n\n"
        "Inspect all non-test source files, manifests, and contract locks in TargetDirectory and "
        "return strictly the grounded JSON schema via `finish` citing exact [relative_path:SymbolName] entries."
    )

    last_err = None
    for _attempt in (1, 2):
        try:
            data = await agent(
                prompt,
                schema=PEANUT_SCHEMA,
                role=f"Scout {pkg['id']}",
                type_name="mfe-context-scout",
                workspace="inherit",
                model=model_tier,
            )
            return {"id": pkg["id"], "status": "completed", "data": data}
        except Exception as exc:
            last_err = str(exc)
    return {"id": pkg["id"], "status": "failed", "error": last_err or "scout failed"}


async def run_wave(wave_pkgs):
    wave_results = await parallel(wave_pkgs, scout_pkg)
    for item in wave_results:
        pid = item["id"]
        if item["status"] == "completed" and isinstance(item.get("data"), dict):
            data = item["data"]
            extracted_exports[pid] = list(data.get("exports", []))
            (output_dir / f"{pid}.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
            succeeded.append(pid)
        else:
            failed.append({"id": pid, "error": item.get("error", "unknown")})
    return wave_results


await pipeline(waves, run_wave)

phase("Write Extracts")
index = {
    "waves": [[p["id"] for p in w] for w in waves],
    "succeeded": succeeded,
    "failed": failed,
    "output_dir": str(output_dir.relative_to(repo_root)),
}
(output_dir / "index.json").write_text(json.dumps(index, indent=2) + "\n", encoding="utf-8")
log(f"Peanuts extract finished: {len(succeeded)} succeeded, {len(failed)} failed -> {index['output_dir']}/index.json")
print(json.dumps(index, indent=2))
