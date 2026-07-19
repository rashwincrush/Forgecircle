#!/usr/bin/env python3
"""
V2 migration mapper: compare current live ForgeCircle schema to V2 blueprint.

Uses psycopg2 to connect to two Postgres databases and produces a markdown
report in the same directory.
"""

import json
import os
import sys
from collections import defaultdict
from datetime import datetime, timezone

import psycopg2

LIVE_DB = "postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live"
V2_DB = "postgresql://postgres:postgres@127.0.0.1:54322/postgres"
REPORT_PATH = os.path.join(os.path.dirname(__file__), "V2_DATA_MIGRATION_MAP.md")


def get_conn(url):
    return psycopg2.connect(url)


def list_tables(cur, schema="public"):
    cur.execute(
        """
        SELECT table_name
        FROM information_schema.tables
        WHERE table_schema = %s AND table_type = 'BASE TABLE'
        ORDER BY table_name;
        """,
        (schema,),
    )
    return {row[0] for row in cur.fetchall()}


def list_columns(cur, schema="public"):
    cur.execute(
        """
        SELECT table_name, column_name, data_type, udt_name, character_maximum_length,
               numeric_precision, numeric_scale, is_nullable, column_default, ordinal_position
        FROM information_schema.columns
        WHERE table_schema = %s
        ORDER BY table_name, ordinal_position;
        """,
        (schema,),
    )
    cols = defaultdict(dict)
    for row in cur.fetchall():
        (table, name, data_type, udt_name, char_max, num_precision, num_scale,
         is_nullable, default, ordinal) = row
        # Normalize array types
        if data_type == "ARRAY":
            data_type = f"{udt_name}[]"
        elif udt_name and udt_name != data_type and udt_name != "_" + data_type:
            data_type = f"{data_type}({udt_name})"
        cols[table][name] = {
            "type": data_type,
            "is_nullable": is_nullable,
            "default": default,
            "ordinal": ordinal,
        }
    return dict(cols)


def list_pks(cur, schema="public"):
    cur.execute(
        """
        SELECT tc.table_name, kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
            ON tc.constraint_name = kcu.constraint_name
            AND tc.table_schema = kcu.table_schema
        WHERE tc.constraint_type = 'PRIMARY KEY'
          AND tc.table_schema = %s
        ORDER BY tc.table_name, kcu.ordinal_position;
        """,
        (schema,),
    )
    pks = defaultdict(list)
    for table, col in cur.fetchall():
        pks[table].append(col)
    return dict(pks)


def list_fks(cur, schema="public"):
    cur.execute(
        """
        SELECT tc.table_name, kcu.column_name, ccu.table_name AS foreign_table,
               ccu.column_name AS foreign_column, tc.constraint_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu
            ON tc.constraint_name = kcu.constraint_name
            AND tc.table_schema = kcu.table_schema
        JOIN information_schema.constraint_column_usage ccu
            ON tc.constraint_name = ccu.constraint_name
            AND tc.table_schema = ccu.table_schema
        WHERE tc.constraint_type = 'FOREIGN KEY'
          AND tc.table_schema = %s
        ORDER BY tc.table_name, kcu.ordinal_position;
        """,
        (schema,),
    )
    fks = defaultdict(list)
    for table, col, ftable, fcol, name in cur.fetchall():
        fks[table].append({"column": col, "foreign_table": ftable, "foreign_column": fcol, "name": name})
    return dict(fks)


def list_rls(cur, schema="public"):
    cur.execute(
        """
        SELECT c.relname, c.relrowsecurity
        FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = %s AND c.relkind = 'r'
        ORDER BY c.relname;
        """,
        (schema,),
    )
    return {row[0]: row[1] for row in cur.fetchall()}


def list_indexes(cur, schema="public"):
    cur.execute(
        """
        SELECT tablename, indexname
        FROM pg_indexes
        WHERE schemaname = %s
        ORDER BY tablename, indexname;
        """,
        (schema,),
    )
    idx = defaultdict(list)
    for table, name in cur.fetchall():
        idx[table].append(name)
    return dict(idx)


def table_rows(cur, table, schema="public"):
    # Fast approximate row count for sizing
    cur.execute(
        "SELECT reltuples::bigint FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace "
        "WHERE n.nspname=%s AND c.relname=%s;",
        (schema, table),
    )
    row = cur.fetchone()
    return row[0] if row else None


def type_signature(c):
    parts = [c["type"]]
    if c.get("is_nullable") == "NO":
        parts.append("NOT NULL")
    if c.get("default"):
        parts.append(f"DEFAULT {c['default']}")
    return " ".join(parts)


def main():
    live_conn = get_conn(LIVE_DB)
    v2_conn = get_conn(V2_DB)

    live_cur = live_conn.cursor()
    v2_cur = v2_conn.cursor()

    live_tables = list_tables(live_cur)
    v2_tables = list_tables(v2_cur)

    live_cols = list_columns(live_cur)
    v2_cols = list_columns(v2_cur)

    live_pks = list_pks(live_cur)
    v2_pks = list_pks(v2_cur)

    live_fks = list_fks(live_cur)
    v2_fks = list_fks(v2_cur)

    live_rls = list_rls(live_cur)
    v2_rls = list_rls(v2_cur)

    live_idx = list_indexes(live_cur)
    v2_idx = list_indexes(v2_cur)

    only_live = sorted(live_tables - v2_tables)
    only_v2 = sorted(v2_tables - live_tables)
    common = sorted(live_tables & v2_tables)

    changed = []
    added_cols = defaultdict(list)
    removed_cols = defaultdict(list)
    changed_cols = defaultdict(list)

    for table in common:
        live_c = live_cols.get(table, {})
        v2_c = v2_cols.get(table, {})
        live_keys = set(live_c.keys())
        v2_keys = set(v2_c.keys())

        for col in sorted(v2_keys - live_keys):
            added_cols[table].append(col)
        for col in sorted(live_keys - v2_keys):
            removed_cols[table].append(col)
        for col in sorted(live_keys & v2_keys):
            if live_c[col]["type"] != v2_c[col]["type"] or live_c[col]["is_nullable"] != v2_c[col]["is_nullable"]:
                changed_cols[table].append({
                    "column": col,
                    "live": type_signature(live_c[col]),
                    "v2": type_signature(v2_c[col]),
                })

        rls_live = live_rls.get(table, False)
        rls_v2 = v2_rls.get(table, False)
        if rls_live != rls_v2:
            changed.append({"table": table, "aspect": "RLS", "live": rls_live, "v2": rls_v2})

        live_pk = tuple(live_pks.get(table, []))
        v2_pk = tuple(v2_pks.get(table, []))
        if live_pk != v2_pk:
            changed.append({"table": table, "aspect": "Primary Key", "live": live_pk, "v2": v2_pk})

    report_lines = []
    report_lines.append("# ForgeCircle V2 — Data Migration Map")
    report_lines.append("")
    report_lines.append(f"**Generated:** {datetime.now(timezone.utc).isoformat()}Z")
    report_lines.append(f"**Source (live):** `{LIVE_DB}`")
    report_lines.append(f"**Target (V2):** `{V2_DB}`")
    report_lines.append("")
    report_lines.append("## 1. Summary")
    report_lines.append("")
    report_lines.append(f"- Live tables: **{len(live_tables)}**")
    report_lines.append(f"- V2 tables: **{len(v2_tables)}**")
    report_lines.append(f"- Common tables: **{len(common)}**")
    report_lines.append(f"- Tables only in live (to drop / migrate): **{len(only_live)}**")
    report_lines.append(f"- Tables only in V2 (new): **{len(only_v2)}**")
    report_lines.append(f"- Tables with column/RLS/PK changes: **{len(added_cols) + len(removed_cols) + len(changed_cols) + len(changed)}**")
    report_lines.append("")

    report_lines.append("## 2. Tables Only in Live (not in V2)")
    report_lines.append("")
    report_lines.append("These tables exist in the current live DB but have no equivalent in the V2 blueprint. "
                        "For each, decide: drop, archive, or merge into a V2 table.")
    report_lines.append("")
    report_lines.append("| # | Table | Approx rows | Suggested action |")
    report_lines.append("|---|-------|-------------|------------------|")
    for i, table in enumerate(only_live, 1):
        rows = table_rows(live_cur, table)
        action = "Archive then drop" if table.startswith(("old_", "deprecated_", "archive")) else "Map or archive"
        report_lines.append(f"| {i} | `{table}` | {rows if rows is not None else 'unknown'} | {action} |")
    report_lines.append("")

    report_lines.append("## 3. Tables Only in V2 (new)")
    report_lines.append("")
    report_lines.append("These tables are new in V2. They will be created empty and populated from live data or seed fixtures.")
    report_lines.append("")
    report_lines.append("| # | Table | Purpose hint |")
    report_lines.append("|---|-------|--------------|")
    for i, table in enumerate(only_v2, 1):
        hint = "Module entitlement / catalog" if "catalog" in table or "entitlement" in table else "V2 domain table"
        report_lines.append(f"| {i} | `{table}` | {hint} |")
    report_lines.append("")

    report_lines.append("## 4. Common Tables with Structural Differences")
    report_lines.append("")
    report_lines.append("### 4.1 Added columns in V2")
    report_lines.append("")
    if added_cols:
        for table, cols in sorted(added_cols.items()):
            report_lines.append(f"- `{table}`: {', '.join(f'`{c}`' for c in cols)}")
    else:
        report_lines.append("_No added columns in common tables._")
    report_lines.append("")

    report_lines.append("### 4.2 Removed columns in V2")
    report_lines.append("")
    if removed_cols:
        for table, cols in sorted(removed_cols.items()):
            report_lines.append(f"- `{table}`: {', '.join(f'`{c}`' for c in cols)}")
    else:
        report_lines.append("_No removed columns in common tables._")
    report_lines.append("")

    report_lines.append("### 4.3 Columns with type/nullability changes")
    report_lines.append("")
    if changed_cols:
        report_lines.append("| Table | Column | Live | V2 |")
        report_lines.append("|-------|--------|------|----|")
        for table in sorted(changed_cols.keys()):
            for diff in changed_cols[table]:
                report_lines.append(f"| `{table}` | `{diff['column']}` | {diff['live']} | {diff['v2']} |")
    else:
        report_lines.append("_No type/nullability changes in common tables._")
    report_lines.append("")

    report_lines.append("### 4.4 RLS / Primary Key changes")
    report_lines.append("")
    if changed:
        report_lines.append("| Table | Aspect | Live | V2 |")
        report_lines.append("|-------|--------|------|----|")
        for ch in changed:
            report_lines.append(f"| `{ch['table']}` | {ch['aspect']} | {ch['live']} | {ch['v2']} |")
    else:
        report_lines.append("_No RLS or PK changes in common tables._")
    report_lines.append("")

    report_lines.append("## 5. High-Impact Migration Patterns")
    report_lines.append("")
    report_lines.append("1. **Tenant isolation retro-fit:** Common tables that exist in both schemas likely need a `tenant_id` "
                        "column added and backfilled from membership/ownership links before V2 RLS can be enforced.")
    report_lines.append("2. **Module entitlements:** New tables `module_catalog` and `tenant_module_entitlements` must be "
                        "seeded; existing tenants need default entitlements based on their current package/feature flags.")
    report_lines.append("3. **Auth / profile split:** V2 `profiles` references `auth.users(id)`. Live `profiles` likely also "
                        "references `auth.users`, but column shapes may differ (e.g., `tenant_id`, `role`, `approval_status`).")
    report_lines.append("4. **Dropped tables:** Live-only tables should be archived before migration unless their data is "
                        "mapped into a V2 domain (e.g., old feature-specific tables merged into `feature_catalog`).")
    report_lines.append("5. **RLS enablement:** V2 enables RLS on all 109 public tables. The migration job must enable RLS "
                        "and create policies *after* data is migrated, not before, to avoid blocking the load.")
    report_lines.append("")

    report_lines.append("## 6. Suggested Migration Sequence")
    report_lines.append("")
    report_lines.append("1. **Pre-migration:** Snapshot live DB, create V2 DB, apply `000`–`012` + indexes.")
    report_lines.append("2. **Stage 0 — system data:** Migrate `auth.users`, roles, and `platform_memberships`.")
    report_lines.append("3. **Stage 1 — tenants:** Migrate `tenants` and seed `tenant_module_entitlements` from live packages/feature flags.")
    report_lines.append("4. **Stage 2 — core identity:** `profiles`, `tenant_memberships`, `departments`, `degree_programs`, `degrees`.")
    report_lines.append("5. **Stage 3 — modules by entitlement:** Alumni, groups, events, jobs, mentorship, messaging, notifications, imports.")
    report_lines.append("6. **Stage 4 — global catalogs & audit:** `module_catalog`, `feature_catalog`, `audit_events`, `support_access_sessions`.")
    report_lines.append("7. **Stage 5 — enable RLS + policies:** After data load, enable RLS and validate with `two_tenant_tests.sql`.")
    report_lines.append("8. **Stage 6 — health check + cutover gate:** Run `db_health_check.sql` and full two-tenant suite in production-like environment.")
    report_lines.append("")

    report_lines.append("## 7. Rollback Notes")
    report_lines.append("")
    report_lines.append("- Keep the live DB snapshot until cutover is signed off.")
    report_lines.append("- Run the migration into a fresh V2 instance; do not overwrite the live DB until final cutover.")
    report_lines.append("- Validate `tenant_id` backfill with row counts per tenant before enabling RLS.")
    report_lines.append("- If any V2 module entitlement is disabled, skip loading that module's data or mark it archived.")
    report_lines.append("")

    report_lines.append("## 8. Next Steps")
    report_lines.append("")
    report_lines.append("1. Review the table-level lists above and confirm archive/drop decisions for live-only tables.")
    report_lines.append("2. Produce per-table column mapping SQL for the common tables (especially `profiles`, `tenant_memberships`, `tenants`).")
    report_lines.append("3. Write idempotent migration scripts in `supabase/migrations/` following the sequence above.")
    report_lines.append("4. Dry-run migration in a fresh isolated Supabase environment before any production cutover.")
    report_lines.append("")

    report = "\n".join(report_lines)
    with open(REPORT_PATH, "w", encoding="utf-8") as f:
        f.write(report)

    print(f"Report written to {REPORT_PATH}")
    print(f"  live tables: {len(live_tables)}")
    print(f"  v2 tables: {len(v2_tables)}")
    print(f"  common: {len(common)}")
    print(f"  only live: {len(only_live)}")
    print(f"  only v2: {len(only_v2)}")

    live_conn.close()
    v2_conn.close()


if __name__ == "__main__":
    main()
