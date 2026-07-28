#!/usr/bin/env python3
"""
Map missing RPCs to their source SQL definitions across legacy/canonical archives.
"""
import re
import json
import csv
import os
from pathlib import Path
from collections import defaultdict

REPO = Path(__file__).resolve().parent.parent
REPORT = REPO / "apps/reports/2026-07-29_rpc_ssot_coverage.md"
OUTPUT = REPO / "apps/reports/2026-07-29_missing_rpc_source_map.json"
CSV_OUT = REPO / "apps/reports/2026-07-29_missing_rpc_source_map.csv"

SEARCH_DIRS = [
    REPO / "supabase/schema_blueprints/forge",
    REPO / "supabase/migrations_legacy_archived",
    REPO / "supabase/migrations_legacy",
    REPO / "supabase/schema_backups",
    REPO / "supabase/migration_artifacts",
]
SEARCH_FILES = [
    REPO / "supabase/main_schema.sql",
    REPO / "supabase/applied_migrations_log.sql",
]


def extract_missing_from_report(report_path: Path) -> list[str]:
    text = report_path.read_text(encoding="utf-8")
    # Find the first fenced code block after the 'Missing RPCs' heading
    m = re.search(r"## Missing RPCs.*?\n```\n(.*?)\n```", text, re.DOTALL)
    if not m:
        raise RuntimeError("Could not find missing RPC block in report")
    return [line.strip() for line in m.group(1).splitlines() if line.strip()]


def find_definitions(rpcs: list[str]):
    # Match both unquoted and quoted identifiers:
    #   CREATE OR REPLACE FUNCTION public.foo(
    #   CREATE OR REPLACE FUNCTION "public"."foo"(
    #   CREATE OR REPLACE FUNCTION "foo"(
    pattern = re.compile(
        r'CREATE\s+(?:OR\s+REPLACE\s+)?FUNCTION\s+(?:"?public"?\."?)?(\w+)"?\s*\(',
        re.IGNORECASE,
    )
    mapping: dict[str, list[tuple[str, int]]] = defaultdict(list)

    paths = []
    for d in SEARCH_DIRS:
        if d.exists():
            paths.extend(sorted(d.rglob("*.sql")))
    for f in SEARCH_FILES:
        if f.exists():
            paths.append(f)

    for path in paths:
        try:
            text = path.read_text(encoding="utf-8", errors="ignore")
        except Exception as e:
            print(f"WARN: cannot read {path}: {e}")
            continue
        for line_no, line in enumerate(text.splitlines(), start=1):
            for match in pattern.finditer(line):
                name = match.group(1)
                if name in rpcs:
                    rel = str(path.relative_to(REPO))
                    mapping[name].append((rel, line_no))

    return mapping


def main():
    missing = extract_missing_from_report(REPORT)
    print(f"Missing RPCs from report: {len(missing)}")
    mapping = find_definitions(missing)

    found = set(mapping.keys())
    not_found = sorted(set(missing) - found)
    print(f"Found definitions: {len(found)}")
    print(f"Not found: {len(not_found)}")

    # Build structured records
    records = []
    for name in missing:
        if name in mapping:
            # Pick most specific/canonical source: prefer schema_blueprints/forge, then active-looking legacy
            sources = mapping[name]
            # Sort so schema_blueprints come first, then pre_canonical_active_chain, then others
            def sort_key(item):
                p = item[0]
                if "schema_blueprints/forge" in p:
                    return (0, p)
                if "pre_canonical_active_chain" in p:
                    return (1, p)
                return (2, p)
            sources_sorted = sorted(sources, key=sort_key)
            primary = sources_sorted[0]
            records.append({
                "rpc": name,
                "found": True,
                "primary_source": primary[0],
                "primary_line": primary[1],
                "all_sources": [f"{p}:{ln}" for p, ln in sources_sorted],
            })
        else:
            records.append({
                "rpc": name,
                "found": False,
                "primary_source": None,
                "primary_line": None,
                "all_sources": [],
            })

    OUTPUT.write_text(json.dumps(records, indent=2), encoding="utf-8")
    print(f"Wrote JSON: {OUTPUT}")

    with CSV_OUT.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["rpc", "found", "primary_source", "primary_line", "all_sources"])
        writer.writeheader()
        for r in records:
            writer.writerow({**r, "all_sources": "; ".join(r["all_sources"])})
    print(f"Wrote CSV: {CSV_OUT}")

    if not_found:
        print("\nRPCs with no definition found anywhere:")
        for n in not_found:
            print(f"  - {n}")


if __name__ == "__main__":
    main()
