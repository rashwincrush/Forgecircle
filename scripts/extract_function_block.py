#!/usr/bin/env python3
"""Robustly extract a single CREATE FUNCTION block from a SQL dump or migration."""
from __future__ import annotations
import re
from pathlib import Path


def extract_function(sql_text: str, func_name: str) -> str | None:
    """Return the raw CREATE [OR REPLACE] FUNCTION block for func_name, or None."""
    # Find the start: CREATE [OR REPLACE] FUNCTION [schema.]name(
    # Allow optional quotes around identifiers.
    start_pat = re.compile(
        r'CREATE\s+(?:OR\s+REPLACE\s+)?FUNCTION\s+(?:"?public"?\.)?"?%s"?\s*\('
        % re.escape(func_name),
        re.IGNORECASE,
    )
    m = start_pat.search(sql_text)
    if not m:
        return None
    start = m.start()

    # The function definition runs until the matching terminator of the AS body.
    # The header ends with AS followed by a dollar-quoted tag or single quote.
    text = sql_text[start:]
    # Find 'AS' introducing the body.  We search from the start; the first AS
    # after the signature is the body start.
    as_match = re.search(r'\bAS\s+', text, re.IGNORECASE)
    if not as_match:
        return None
    body_prefix = text[: as_match.end()]
    body = text[as_match.end() :]

    # Determine the quoting style: dollar-quote ($tag$), single quote ('), or nothing
    if body.startswith('$'):
        # dollar quote.  Find tag.
        tag_m = re.match(r'\$([A-Za-z0-9_]*)\$', body)
        if not tag_m:
            return None
        tag = tag_m.group(1)
        close = '$' + tag + '$'
        # find the close that ends the function, i.e. followed by ; or end
        # use a regex that is not inside another string.
        pattern = re.escape(close) + r'\s*;'
        end_m = re.search(pattern, body)
        if not end_m:
            return None
        end_offset = as_match.end() + end_m.end()
    elif body.startswith("'"):
        # single-quoted SQL body; find closing unescaped quote followed by ;
        # This is rare and can contain doubled quotes.  Use simple state scan.
        i = 1
        while i < len(body):
            if body[i] == "'" and (i + 1 < len(body) and body[i + 1] == "'"):
                i += 2
                continue
            if body[i] == "'":
                # end of string
                semi = body.find(';', i + 1)
                end_offset = as_match.end() + (semi + 1 if semi != -1 else len(body))
                break
            i += 1
        else:
            return None
    else:
        # Some migrations use AS $$ but body starts immediately?  Not typical.
        return None

    return text[:end_offset]


def normalize_function_block(raw: str) -> str | None:
    """Reformat header clauses into a canonical Postgres order."""
    # Split raw into header (before AS) and body (AS ...)
    m = re.search(r'\bAS\s+', raw, re.IGNORECASE)
    if not m:
        return None
    header = raw[: m.start()].strip()
    body = raw[m.start():].strip()

    # header ends with trailing whitespace/newlines; compact it.
    header = re.sub(r'\s+', ' ', header)

    # Extract signature + returns.
    # CREATE [OR REPLACE] FUNCTION <signature> [RETURNS ...] [clauses]
    # We can use a regex to pull out the signature up to RETURNS or LANGUAGE.
    sig_match = re.match(
        r'(CREATE\s+(?:OR\s+REPLACE\s+)?FUNCTION\s+(?:"?public"?\.)?"?\w+"?\s*\([^)]*\)\s*(?:RETURNS\s+(?:TABLE\s*\([^)]*\)|[^\s]+))?)\s*(.*)',
        header,
        re.IGNORECASE,
    )
    if not sig_match:
        # Could be a table function with RETURNS TABLE spanning multiple lines; fallback.
        return raw
    signature = sig_match.group(1).strip()
    rest = sig_match.group(2)

    # Parse clauses from rest.
    clauses: dict[str, str] = {}
    # Use regex to find LANGUAGE, SECURITY DEFINER/INVOKER, STABLE/IMMUTABLE/VOLATILE, SET search_path
    lang_m = re.search(r'LANGUAGE\s+["\']?[A-Za-z0-9_]+["\']?', rest, re.IGNORECASE)
    sec_m = re.search(r'SECURITY\s+(DEFINER|INVOKER)', rest, re.IGNORECASE)
    vol_m = re.search(r'\b(IMMUTABLE|STABLE|VOLATILE)\b', rest, re.IGNORECASE)
    # SET search_path can appear multiple times; keep the last or merge.
    set_matches = re.finditer(r'SET\s+search_path\s+TO\s+[^;\n]+', rest, re.IGNORECASE)
    set_clause = None
    for sm in set_matches:
        set_clause = sm.group(0)

    # Rebuild header
    parts = [signature]
    if lang_m:
        parts.append(lang_m.group(0))
    if vol_m:
        parts.append(vol_m.group(0))
    if sec_m:
        parts.append(sec_m.group(0))
    if set_clause:
        # normalize quote style and add pg_temp if missing
        sp = set_clause.upper().replace('TO', 'TO').strip()
        # Ensure search_path includes public and pg_temp
        if 'public' not in sp.lower():
            sp = re.sub(r'TO\s+', 'TO public, ', sp, flags=re.IGNORECASE)
        if 'pg_temp' not in sp.lower():
            sp += ", pg_temp"
        parts.append(sp)
    parts.append(body)
    return '\n'.join(parts) + '\n'


if __name__ == '__main__':
    import sys
    if len(sys.argv) < 3:
        print('usage: extract_function_block.py <file.sql> <func_name>', file=sys.stderr)
        sys.exit(1)
    raw = Path(sys.argv[1]).read_text(encoding='utf-8', errors='ignore')
    block = extract_function(raw, sys.argv[2])
    if block:
        print(normalize_function_block(block))
    else:
        print('-- not found --')
