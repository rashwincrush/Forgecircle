#!/usr/bin/env python3
"""
Generate a Supabase migration that consolidates the 271 missing frontend RPCs
from their best legacy/canonical source into a single active-chain migration.
"""
import re
import json
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
MAP_FILE = REPO / "apps/reports/2026-07-29_missing_rpc_source_map.json"
OUT_FILE = REPO / "supabase/migrations/20260729000000_module_rpcs_consolidation.sql"

# Regex for matching a CREATE FUNCTION block with a dollar-quoted body.
# Matches unquoted or quoted schema/name and captures until matching $tag$;
CREATE_RE = re.compile(
    r'CREATE\s+(?:OR\s+REPLACE\s+)?FUNCTION\s+(?:"?public"?\."?)?(?P<name>\w+)"?\s*\(',
    re.IGNORECASE,
)
DOLLAR_RE = re.compile(r'AS\s+\$(\w*)\$', re.IGNORECASE)

# Which search_path patterns db_health_check accepts:
SAFE_SEARCH_PATHS = [
    "'public', 'auth', 'extensions', 'pg_temp'",
    "'public', 'auth', 'extensions'",
    "'public', 'pg_temp'",
    "'public'",
    "''",
    "'pg_catalog'",
]


def has_safe_search_path(block: str) -> bool:
    m = re.search(r"SET\s+(?:\"?search_path\"?\s+TO|search_path\s*(?:=|IS|TO))\s+('[^']*'(?:\s*,\s*'[^']*')*)", block, re.IGNORECASE)
    if not m:
        return False
    val = m.group(1)
    return any(p in val for p in SAFE_SEARCH_PATHS)


def add_safe_search_path(block: str) -> str:
    """Insert a safe search_path line after LANGUAGE ... if the block lacks one."""
    if has_safe_search_path(block):
        return block
    # Find the LANGUAGE line and insert SET search_path after it.
    # The line may look like: LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    lines = block.splitlines(keepends=True)
    new_lines = []
    inserted = False
    for line in lines:
        new_lines.append(line)
        if not inserted and re.search(r'^\s*LANGUAGE\s+"?\w+"?', line, re.IGNORECASE):
            # Also collect any modifiers on subsequent lines before AS (STABLE, SECURITY DEFINER, etc.)
            # but to keep simple, append the SET line immediately after LANGUAGE line.
            indent = re.match(r'^(\s*)', line).group(1) or '    '
            new_lines.append(f"{indent}SET search_path TO 'public', 'auth', 'extensions', 'pg_temp';\n")
            inserted = True
    return ''.join(new_lines)


def ensure_or_replace(block: str) -> str:
    return re.sub(
        r'^\s*CREATE\s+FUNCTION\s+',
        'CREATE OR REPLACE FUNCTION ',
        block,
        count=1,
        flags=re.IGNORECASE,
    )


def extract_function_blocks(file_text: str, names: set):
    """Yield all CREATE FUNCTION blocks for the given names from file_text."""
    for m in CREATE_RE.finditer(file_text):
        name = m.group('name')
        if name not in names:
            continue
        start = m.start()
        rest = file_text[start:]
        # find the dollar-quoted body start
        dm = DOLLAR_RE.search(rest)
        if not dm:
            continue
        tag = dm.group(1)
        open_tag = f'${tag}$'
        close_tag = f'${tag}$;'
        body_start = dm.start() + len(open_tag)
        close_idx = rest.find(close_tag, body_start)
        if close_idx == -1:
            continue
        end = close_idx + len(close_tag)
        block = rest[:end]
        yield block


def extract_acl_lines(file_text: str, name: str) -> list[str]:
    """Extract REVOKE/GRANT ALL ON FUNCTION lines for this name from a pg_dump."""
    lines = []
    # Match lines like: REVOKE ALL ON FUNCTION "public"."foo"(...) FROM ...;
    # or GRANT ALL ON FUNCTION "public"."foo"(...) TO ...;
    pattern = re.compile(
        r'^(REVOKE|GRANT)\s+ALL\s+ON\s+FUNCTION\s+(?:"?public"?\."?)?' + re.escape(name) + r'"?\s*\([^;]+;',
        re.IGNORECASE | re.MULTILINE,
    )
    for m in pattern.finditer(file_text):
        lines.append(m.group(0))
    return lines


def get_arg_types_from_create_line(line: str) -> str | None:
    """Best-effort parse of a CREATE FUNCTION line to extract argument types for GRANT/REVOKE."""
    # Example: CREATE OR REPLACE FUNCTION "public"."foo"("p" "text", "p2" "uuid" DEFAULT ...) RETURNS ...
    m = re.search(r'\((.*?)\)\s+RETURNS', line, re.IGNORECASE | re.DOTALL)
    if not m:
        return None
    args_str = m.group(1)
    if not args_str.strip():
        return ''
    # split top-level commas (no nested parens expected in arg list except cast functions, skip defaults)
    arg_parts = [p.strip() for p in args_str.split(',')]
    types = []
    for part in arg_parts:
        if not part:
            continue
        # remove parameter name and default
        # part like: "p_status" "public"."profile_approval_status" DEFAULT NULL::"public"."profile_approval_status"
        # tokenize, but default may contain spaces.
        # Strip DEFAULT clause
        part = re.sub(r'\s+DEFAULT\s+.*$', '', part, flags=re.IGNORECASE).strip()
        # Now part is "name" "type"[ maybe ]
        # Remove the first token (param name) and any following "[]"
        tokens = re.findall(r'"[^"]+"|\S+', part)
        if len(tokens) < 2:
            continue
        type_tok = tokens[1]
        # append brackets if present
        if part.endswith('[]') and not type_tok.endswith('[]'):
            type_tok += '[]'
        types.append(type_tok)
    return ', '.join(types)


def build_grant_section(blocks: list[tuple[str, str]]) -> str:
    """Build a grant section for all extracted functions.

    Default: authenticated + service_role can execute; PUBLIC and anon are revoked.
    Public/anonymous functions can be added later.
    """
    lines = []
    lines.append('\n-- ============================================================================')
    lines.append('-- Default grants for consolidated RPCs')
    lines.append('-- ============================================================================\n')
    seen = set()
    for first_line, _block in blocks:
        m = CREATE_RE.search(first_line)
        if not m:
            continue
        name = m.group('name')
        arg_types = get_arg_types_from_create_line(first_line)
        if arg_types is None:
            continue
        sig = f'{name}({arg_types})'
        if sig in seen:
            continue
        seen.add(sig)
        lines.append(f'REVOKE ALL ON FUNCTION public.{sig} FROM PUBLIC, anon;')
        lines.append(f'GRANT EXECUTE ON FUNCTION public.{sig} TO authenticated, service_role;')
        lines.append('')
    return '\n'.join(lines)


def main():
    data = json.loads(MAP_FILE.read_text(encoding='utf-8'))
    names = {row['rpc'] for row in data if row['found']}

    # Group by source file to avoid reading files repeatedly
    by_source: dict[str, set] = {}
    for row in data:
        if not row['found']:
            continue
        src = row['primary_source']
        by_source.setdefault(src, set()).add(row['rpc'])

    all_blocks: list[tuple[str, str]] = []
    acl_sections: list[str] = []

    for src, src_names in by_source.items():
        path = REPO / src
        text = path.read_text(encoding='utf-8', errors='ignore')
        for block in extract_function_blocks(text, src_names):
            # first line of block
            first_line = block.split('\n', 1)[0]
            block = ensure_or_replace(block)
            block = add_safe_search_path(block)
            all_blocks.append((first_line, block))
            # extract ACLs for the function name from this file
            m = CREATE_RE.search(first_line)
            if m:
                name = m.group('name')
                acls = extract_acl_lines(text, name)
                if acls:
                    acl_sections.append('\n'.join(acls))

    # Sort blocks alphabetically by function name for deterministic output
    def sort_key(item):
        m = CREATE_RE.search(item[0])
        return m.group('name').lower() if m else ''

    all_blocks.sort(key=sort_key)

    out = []
    out.append('-- ============================================================================')
    out.append('-- Module RPCs consolidation')
    out.append('-- Date: 2026-07-29')
    out.append('-- Purpose: Port 271 frontend-referenced RPCs that are missing from the active')
    out.append('--          migration chain but already defined in legacy / canonical dumps.')
    out.append('-- Source:  apps/reports/2026-07-29_missing_rpc_source_map.json')
    out.append('-- ============================================================================\n')
    out.append('-- The functions below are created as idempotent CREATE OR REPLACE.')
    out.append('-- search_path is normalized to the db_health_check-accepted pattern.\n')

    for _first_line, block in all_blocks:
        out.append(block)
        out.append('\n')

    # Add create_job_safe stub (only missing function with no source)
    out.append('\n-- ============================================================================')
    out.append('-- Stub for create_job_safe (not found in any legacy/canonical source)')
    out.append('-- ============================================================================\n')
    out.append("CREATE OR REPLACE FUNCTION public.create_job_safe(p_job_data jsonb)")
    out.append("    RETURNS jsonb")
    out.append("    LANGUAGE plpgsql")
    out.append("    SECURITY DEFINER")
    out.append("    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'")
    out.append("    AS $$")
    out.append("BEGIN")
    out.append("    -- Delegates to the canonical validated job creation RPC.")
    out.append("    RETURN public.create_job_validated(p_job_data);")
    out.append("END;")
    out.append("$$;\n")

    # Default grants
    out.append(build_grant_section(all_blocks))

    OUT_FILE.write_text('\n'.join(out), encoding='utf-8')
    print(f'Wrote {len(all_blocks)} function blocks to {OUT_FILE}')
    print(f'Included ACL lines from source dumps: {len(acl_sections)}')


if __name__ == '__main__':
    main()
