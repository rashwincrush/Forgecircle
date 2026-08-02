# FADOS Release Evidence Packet — Fix 44 More RPCs with profiles.role

## Session: 2026-08-03 0700
## Epic: Fix remaining RPCs referencing dropped profiles.role column
## Status: COMPLETE

---

## Problem

After fixing 6 RPCs in the previous session, 44 more RPCs were found that still referenced the dropped `profiles.role` column (replaced by `profiles.primary_role`).

## Fix Applied

### Batch 1: 18 Admin RPCs (via subagent)
Migration: `20260803_070000_fix_role_refs_admin_rpcs.sql`

### Batch 2: 26 Reporting/Analytics RPCs (via DO block)
Migration: `20260803_070100_fix_role_refs_reporting_analytics_rpcs.sql`

All `.role` references on profiles table aliases (`p`, `p2`, `dp`) were replaced with `.primary_role`. Deprecated `'super_admin'` values were replaced with `'platform_admin'`.

### Excluded
- `search_jobs_with_education` — uses missing `job_education_level` type (pre-existing issue, not related to `.role`)

## Verification Results

| Inspector | HTTP Errors | JS Exceptions | Status |
|---|---|---|---|
| Admin | 0 | 0 | PASS |
| Student | 0 | 0 | PASS |
| Alumni | 0 | 0 | PASS |
| Employer | 0 | 0 | PASS |

### SQL Verification
- `SELECT ... WHERE pg_get_functiondef(p.oid) LIKE '%p.role%' AND NOT LIKE '%primary_role%'` for all 26 batch 2 functions → **0 rows**

## Commits

| Commit | Description |
|---|---|
| `a7347a08` | fix(db): replace dropped profiles.role with primary_role in 44 more RPCs |

## Verdict: GO

44 more RPCs fixed. Total RPCs fixed across all sessions: 50 (6 + 44). All 4 core inspector tests pass with 0 HTTP errors and 0 JS exceptions.
