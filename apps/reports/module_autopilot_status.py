#!/usr/bin/env python3
"""Module autopilot status scanner.

Reads each apps/web/src/features/<module>/manifest.json, checks whether the
listed routes have a corresponding route file, and whether the listed
backend_bindings tables and RPCs exist in the local Supabase DB.

Outputs a JSON report to stdout and a Markdown summary to
apps/reports/autopilot_module_status.md.
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
FEATURES_DIR = REPO / "apps" / "web" / "src" / "features"
ROUTES_DIR = REPO / "apps" / "web" / "src" / "routes"
DB_URL = "postgresql://postgres:postgres@127.0.0.1:54322/postgres"


def psql(query, tuples_only=True):
    cmd = ["psql", DB_URL, "-c", query]
    if tuples_only:
        cmd += ["--tuples-only", "-A", "-F'|'"]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
    if result.returncode != 0:
        print(f"psql error: {result.stderr}", file=sys.stderr)
        return ""
    return result.stdout


def get_db_objects():
    tables = set()
    rpcs = set()
    table_out = psql(
        "SELECT table_name FROM information_schema.tables WHERE table_schema='public' AND table_type='BASE TABLE';"
    )
    for line in table_out.splitlines():
        if line.strip():
            tables.add(line.strip().lower())
    rpc_out = psql(
        "SELECT proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid WHERE n.nspname='public';"
    )
    for line in rpc_out.splitlines():
        if line.strip():
            rpcs.add(line.strip().lower())
    return tables, rpcs


def route_file_for_module(module_name):
    # Convention: <ModuleName>Routes.jsx or module specific route file
    candidates = [
        ROUTES_DIR / f"{module_name.replace('_', '').title()}Routes.jsx",
        ROUTES_DIR / f"{module_name.title()}Routes.jsx",
    ]
    # Fallback: any .jsx in routes with the module name
    for f in ROUTES_DIR.glob("*.jsx"):
        if module_name.lower() in f.stem.lower():
            candidates.append(f)
    for c in candidates:
        if c.exists():
            return str(c.relative_to(REPO))
    # Also check if routes are in AppRoutes / MainRoutes
    return None


def main():
    tables, rpcs = get_db_objects()
    results = []
    for manifest_path in sorted(FEATURES_DIR.glob("*/manifest.json")):
        module = manifest_path.parent.name
        data = json.loads(manifest_path.read_text())
        routes = data.get("routes", [])
        backend = data.get("backend_bindings", {})
        expected_tables = backend.get("tables", [])
        expected_rpcs = backend.get("rpcs", [])

        route_file = route_file_for_module(module)
        missing_tables = [t for t in expected_tables if t.lower() not in tables]
        missing_rpcs = [r for r in expected_rpcs if r.lower() not in rpcs]

        present_pct = 0
        total_expected = len(expected_tables) + len(expected_rpcs)
        if total_expected:
            present = total_expected - len(missing_tables) - len(missing_rpcs)
            present_pct = round(100 * present / total_expected)

        status = "implemented" if (route_file and not missing_tables and not missing_rpcs) else "partial" if route_file or present_pct > 0 else "missing"

        results.append({
            "module": module,
            "feature_key": data.get("feature_key"),
            "routes_count": len(routes),
            "route_file": route_file,
            "expected_tables": expected_tables,
            "missing_tables": missing_tables,
            "expected_rpcs": expected_rpcs,
            "missing_rpcs": missing_rpcs,
            "present_pct": present_pct,
            "status": status,
        })

    # Output JSON to stdout
    print(json.dumps(results, indent=2))

    # Write Markdown summary
    md = ["# Autopilot Module Status Scan\n\n"]
    md.append(f"**Date:** 2026-07-20\n**DB:** {DB_URL}\n**Features dir:** {FEATURES_DIR.relative_to(REPO)}\n\n")
    md.append("| Module | Status | Route File | Tables (missing) | RPCs (missing) | Backend % |\n")
    md.append("|---|---|---|---|---|---|\n")
    for r in results:
        t_missing = ", ".join(r["missing_tables"]) if r["missing_tables"] else "-"
        r_missing = ", ".join(r["missing_rpcs"]) if r["missing_rpcs"] else "-"
        route = r["route_file"] or "❌"
        md.append(f"| {r['module']} | {r['status']} | {route} | {len(r['expected_tables'])-len(r['missing_tables'])}/{len(r['expected_tables'])} ({t_missing}) | {len(r['expected_rpcs'])-len(r['missing_rpcs'])}/{len(r['expected_rpcs'])} ({r_missing}) | {r['present_pct']}% |\n")

    summary_path = REPO / "apps" / "reports" / "autopilot_module_status.md"
    summary_path.write_text("".join(md))
    print(f"\nMarkdown summary written to {summary_path}", file=sys.stderr)


if __name__ == "__main__":
    main()
