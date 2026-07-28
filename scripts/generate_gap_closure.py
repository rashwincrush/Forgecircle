#!/usr/bin/env python3
"""
Iteratively generate a gap-closure SQL migration for the 42 missing RPCs.
Connects to the local Supabase DB, extracts source blocks from SQL archives,
resolves missing schema dependencies, and writes a reproducible migration.
"""
from __future__ import annotations

import re
import json
import sys
import os
from pathlib import Path
from collections import deque
from typing import Optional

import psycopg2

REPO = Path(__file__).resolve().parent.parent

SOURCE_FILES = [
    REPO / "supabase/main_schema.sql",
    REPO / "supabase/migration_artifacts/forge_schema_legacy_20260728.sql",
    REPO / "supabase/migrations_legacy_archived/pre_canonical_active_chain/20241207_000000_baseline_schema.sql",
    REPO / "supabase/applied_migrations_log.sql",
]
SOURCE_DIRS = [
    REPO / "supabase/migrations_legacy",
    REPO / "supabase/migrations_legacy_archived",
    REPO / "supabase/schema_backups/2026-07-19_forgecircle",
]

MISSING_REPORT = REPO / "apps/reports/2026-07-29_rpc_coverage_after_partial_consolidation.md"
SOURCE_MAP = REPO / "apps/reports/2026-07-29_missing_rpc_source_map.json"
OUTPUT = REPO / "apps/reports/draft_gap_closure.sql"

DB_URL = os.environ.get("DATABASE_URL", "postgresql://postgres:postgres@localhost:54322/postgres")


def source_paths() -> list[Path]:
    paths: list[Path] = [p for p in SOURCE_FILES if p.exists()]
    for d in SOURCE_DIRS:
        if d.exists():
            paths.extend(sorted(d.rglob("*.sql")))
    return paths


def _cache() -> dict[Path, str]:
    if not hasattr(_cache, "data"):
        data = {}
        for p in source_paths():
            try:
                data[p] = p.read_text(encoding="utf-8", errors="ignore")
            except Exception as e:
                print(f"WARN: cannot read {p}: {e}", file=sys.stderr)
        _cache.data = data  # type: ignore[attr-defined]
    return _cache.data  # type: ignore[return-value]


def find_pattern(name: str, pattern: re.Pattern) -> Optional[tuple[Path, str]]:
    """Return (path, block) for the first source file that contains the pattern."""
    for path, text in _cache().items():
        m = pattern.search(text)
        if m:
            return path, m.group(0)
    return None


def extract_table(text: str, name: str) -> Optional[str]:
    # Match CREATE [OR REPLACE] [TABLE|VIEW] "public"."name" or public.name
    for pat in [
        rf'CREATE\s+OR\s+REPLACE\s+VIEW\s+(?:"?public"?\.)?"?{re.escape(name)}"?\b',
        rf'CREATE\s+VIEW\s+(?:"?public"?\.)?"?{re.escape(name)}"?\b',
        rf'CREATE\s+TABLE\s+IF\s+NOT\s+EXISTS\s+(?:"?public"?\.)?"?{re.escape(name)}"?\s*\(',
        rf'CREATE\s+TABLE\s+(?:"?public"?\.)?"?{re.escape(name)}"?\s*\(',
    ]:
        m = re.search(pat, text, re.IGNORECASE)
        if not m:
            continue
        start = m.start()
        # Find end: for VIEW ';', for TABLE ');' at paren depth 0
        body = text[start:]
        if "VIEW" in body[:80].upper():
            # find terminating semicolon not in string
            i = 0
            in_str = False
            while i < len(body):
                c = body[i]
                if c == "'":
                    if i + 1 < len(body) and body[i + 1] == "'":
                        i += 2
                        continue
                    in_str = not in_str
                if not in_str and c == ";":
                    return body[: i + 1]
                i += 1
        else:
            # table: track paren depth from opening (
            open_pos = body.find("(")
            if open_pos == -1:
                continue
            depth = 1
            in_str = False
            i = open_pos + 1
            while i < len(body) and depth > 0:
                c = body[i]
                if c == "'":
                    if i + 1 < len(body) and body[i + 1] == "'":
                        i += 2
                        continue
                    in_str = not in_str
                if not in_str:
                    if c == "(":
                        depth += 1
                    elif c == ")":
                        depth -= 1
                i += 1
            # skip whitespace then expect ';'
            while i < len(body) and body[i].isspace():
                i += 1
            if i < len(body) and body[i] == ";":
                i += 1
            return body[:i]
    return None


def extract_type(text: str, name: str) -> Optional[str]:
    pat = rf'CREATE\s+TYPE\s+(?:"?public"?\.)?"?{re.escape(name)}"?\s+AS\s+ENUM\s*\('
    m = re.search(pat, text, re.IGNORECASE)
    if not m:
        return None
    body = text[m.start():]
    i = 0
    depth = 1
    in_str = False
    open_pos = body.find("(")
    i = open_pos + 1
    while i < len(body) and depth > 0:
        c = body[i]
        if c == "'":
            if i + 1 < len(body) and body[i + 1] == "'":
                i += 2
                continue
            in_str = not in_str
        if not in_str:
            if c == "(":
                depth += 1
            elif c == ")":
                depth -= 1
        i += 1
    while i < len(body) and body[i].isspace():
        i += 1
    if i < len(body) and body[i] == ";":
        i += 1
    return body[:i]


def extract_function(text: str, name: str) -> Optional[str]:
    from extract_function_block import extract_function as ef
    return ef(text, name)


def rewrite_object(sql: str) -> str:
    """Normalize legacy schema blocks to the V2 active baseline conventions."""
    # Replace public_legacy defaults/functions with public
    sql = re.sub(r'"?public_legacy"?\.', 'public.', sql)
    # Remove OWNER lines
    sql = re.sub(r'\nALTER\s+.*\s+OWNER\s+TO\s+.*;', '', sql, flags=re.IGNORECASE)
    # Remove FORCE ROW LEVEL SECURITY
    sql = re.sub(r'\nALTER\s+TABLE\s+ONLY\s+.*\s+FORCE\s+ROW\s+LEVEL\s+SECURITY;', '', sql, flags=re.IGNORECASE)
    # tenant_id default: avoid the legacy constant default if any remains
    sql = re.sub(
        r'DEFAULT\s+\'00000000-0000-0000-0000-000000000001\':::?text',
        'DEFAULT public.current_tenant_id() NOT NULL',
        sql,
        flags=re.IGNORECASE,
    )
    # user_invitations tenant_id default
    sql = sql.replace('"tenant_id" "uuid" DEFAULT "public"."current_tenant_id"() NOT NULL', '"tenant_id" "uuid" DEFAULT public.current_tenant_id() NOT NULL')
    return sql


def rewrite_function(sql: str) -> str:
    """Make a function body compatible with the V2 active baseline schema."""
    # Normalize header already done by extract_function_block.normalize_function_block,
    # but additional in-body rewrites follow.
    sql = re.sub(r"public\.app_is_admin\s*\(\s*\)", r"public.app_is_admin_of(auth.uid())", sql)
    sql = re.sub(r"public\.is_admin\s*\(\s*\)", r"public.is_admin_like(auth.uid())", sql)
    sql = re.sub(r"\bfc_is_admin\s*\(\s*\)", r"public.is_admin_like(auth.uid())", sql)
    # remove enum casts that are compared to text columns
    sql = re.sub(r"::(?:public\.)?app_role_enum\b(?:\[\])?", "", sql)
    sql = re.sub(r"::(?:public\.)?profile_approval_status\b(?:\[\])?", "", sql)
    # if an array literal is left without a cast and contains ::text, keep it text[]
    sql = re.sub(r"ARRAY\[(\s*'[^']*'(?:\s*,\s*'[^']*')*)\]\s*::text\[\]", r"ARRAY[\1]", sql)
    # is_admin column references on profiles aliases
    sql = re.sub(r"\b(profiles)\s*\.\s*is_admin\b", r"public.is_admin_like(\1.id)", sql)
    sql = re.sub(r"\b(p)\s*\.\s*is_admin\b", r"public.is_admin_like(\1.id)", sql)
    # SELECT COALESCE(is_admin, false) INTO var FROM profiles WHERE id = uid;
    sql = re.sub(
        r"SELECT\s+COALESCE\s*\(\s*is_admin\s*,\s*false\s*\)\s+INTO\s+(\w+)\s+FROM\s+public?\.?profiles\s+WHERE\s+id\s*=\s*([\w\(\)\.]+)\s*;",
        r"\1 := public.is_admin_like(\2);",
        sql,
        flags=re.IGNORECASE,
    )
    # IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true) THEN
    sql = re.sub(
        r"IF\s+NOT\s+EXISTS\s*\(\s*SELECT\s+1\s+FROM\s+public?\.?profiles\s+WHERE\s+id\s*=\s*auth\.uid\s*\(\s*\)\s+AND\s+is_admin\s*=\s*true\s*\)\s+THEN",
        "IF NOT public.is_admin_like(auth.uid()) THEN",
        sql,
        flags=re.IGNORECASE,
    )
    return sql


def get_missing_functions() -> list[str]:
    text = MISSING_REPORT.read_text(encoding="utf-8")
    return [line.strip()[2:].strip() for line in text.splitlines() if line.strip().startswith("- ")]


def get_source_map() -> dict[str, dict]:
    return {item["rpc"]: item for item in json.loads(SOURCE_MAP.read_text(encoding="utf-8"))}


def run_sql(conn, sql: str) -> None:
    with conn.cursor() as cur:
        cur.execute(sql)
    conn.commit()


def try_sql(conn, sql: str) -> Optional[str]:
    """Execute sql in a rollback-protected transaction. Return error string or None."""
    try:
        with conn.cursor() as cur:
            cur.execute(sql)
        conn.rollback()
        return None
    except Exception as e:
        conn.rollback()
        return str(e)


def parse_error(err: str) -> Optional[tuple[str, str, str]]:
    """Return (kind, name, detail) for common dependency errors."""
    # relation "X" does not exist
    m = re.search(r'relation "([^"]+)" does not exist', err)
    if m:
        return ("relation", m.group(1), err)
    # type "X" does not exist
    m = re.search(r'type "([^"]+)" does not exist', err)
    if m:
        return ("type", m.group(1), err)
    # column "X" does not exist
    m = re.search(r'column "([^"]+)" does not exist', err)
    if m:
        return ("column", m.group(1), err)
    # function public.X does not exist
    m = re.search(r'function ([^\s(]+)\s*\(', err)
    if m:
        return ("function", m.group(1), err)
    # operator does not exist
    m = re.search(r'operator does not exist: (.+)', err)
    if m:
        return ("operator", m.group(1), err)
    return None


def resolve_dependency(kind: str, name: str, err: str, created: set) -> Optional[str]:
    """Return SQL to create the missing dependency, or None if not resolvable here."""
    # Normalize quoted public schema prefix
    if name.startswith("public."):
        name = name.split(".", 1)[1]

    if kind in ("relation", "type"):
        # Try table, view, or type
        for path, text in _cache().items():
            block = extract_table(text, name)
            if block:
                return rewrite_object(block)
            block = extract_type(text, name)
            if block:
                return rewrite_object(block)
        return None

    if kind == "column":
        # Extract table from CONTEXT line or nearby
        table = None
        m = re.search(r'"?public"?\.?"?([^"]+)"?', err)
        if m:
            table = m.group(1)
        if not table or table == name:
            return None
        # Column type from main_schema profiles or source
        for path, text in _cache().items():
            # find CREATE TABLE for table and extract column definition
            # simple: find the column line
            col_pat = rf'"?{re.escape(name)}"?\s+"?[^"\n]+"?' if name.isidentifier() else rf'"{re.escape(name)}"\s+[^,\n]+'
            # too loose; rely on full table parse
            pass
        return None

    if kind == "function":
        # Will be handled by the main queue
        return f"-- TODO: create missing function {name}\n"

    return None


def main() -> int:
    missing = get_missing_functions()
    if not missing:
        print("No missing functions in report")
        return 0

    source_map = get_source_map()
    conn = psycopg2.connect(DB_URL)
    conn.autocommit = False

    created_objects: list[str] = []
    created_functions: list[str] = []
    pending = deque(missing)
    seen: set[str] = set(missing)
    errors: dict[str, str] = {}

    # Helper functions first
    helpers = """
-- V2 helper shims for legacy role-check functions
CREATE OR REPLACE FUNCTION public.app_is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION public.is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION public.fc_is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;
"""
    if try_sql(conn, helpers) is None:
        created_objects.append(helpers)

    # Pre-cache source files
    _cache()

    max_iterations = 20
    for iteration in range(max_iterations):
        if not pending:
            break
        progress = False
        for _ in range(len(pending)):
            name = pending.popleft()
            info = source_map.get(name)
            if not info or not info.get("primary_source"):
                errors[name] = "no primary source"
                continue
            src_path = REPO / info["primary_source"]
            if not src_path.exists():
                errors[name] = f"source not found: {src_path}"
                continue
            text = src_path.read_text(encoding="utf-8", errors="ignore")
            raw = extract_function(text, name)
            if not raw:
                errors[name] = "could not extract function block"
                continue
            from extract_function_block import normalize_function_block
            norm = normalize_function_block(raw)
            if not norm:
                norm = raw
            fixed = rewrite_function(norm)
            err = try_sql(conn, fixed)
            if err is None:
                created_functions.append(fixed)
                progress = True
                continue
            dep = parse_error(err)
            if dep:
                kind, dep_name, _ = dep
                if kind == "function" and dep_name.startswith("public."):
                    dep_name = dep_name.split(".", 1)[1]
                if kind == "function" and dep_name not in seen:
                    pending.append(dep_name)
                    seen.add(dep_name)
                    pending.append(name)  # retry after dependency
                    progress = True
                    continue
                sql = resolve_dependency(kind, dep_name, err, set())
                if sql:
                    if try_sql(conn, sql) is None:
                        created_objects.append(sql)
                        pending.append(name)
                        progress = True
                        continue
                    else:
                        errors[name] = f"failed to create dependency {dep_name}: {err}"
                else:
                    errors[name] = f"unresolved dependency: {err}"
            else:
                errors[name] = err
        if not progress:
            break

    conn.close()

    # Write migration
    parts = ["-- RPC gap closure migration\n-- Generated automatically\n"]
    parts.extend(created_objects)
    parts.extend(created_functions)
    if errors:
        parts.append("\n-- Remaining errors:\n")
        for name, e in errors.items():
            parts.append(f"-- {name}: {e.replace(chr(10), ' ')}\n")
    OUTPUT.write_text("\n".join(parts), encoding="utf-8")
    print(f"Wrote {OUTPUT}")
    print(f"Objects: {len(created_objects)}, Functions: {len(created_functions)}, Remaining errors: {len(errors)}")
    return 0 if not errors else 1


if __name__ == "__main__":
    raise SystemExit(main())
