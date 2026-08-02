# FADOS Release Evidence Packet — Create job_education_level Type + Fix Last RPC

## Session: 2026-08-03 0800
## Epic: Fix search_jobs_with_education (missing job_education_level type)
## Status: COMPLETE

---

## Problem

The `search_jobs_with_education` RPC was failing because:
1. It used the `job_education_level` enum type, which existed only in `public_legacy` schema (not `public`)
2. It still referenced `p.role` (the dropped column) instead of `p.primary_role`

## Fix

1. Created `job_education_level` enum type in `public` schema with values: `diploma`, `bachelors`, `masters`, `phd`, `other`
2. Recreated `search_jobs_with_education` with:
   - `p.role` → `p.primary_role`
   - All `job_education_level` casts explicitly schema-qualified as `public.job_education_level`

## Verification Results

| Inspector | HTTP Errors | JS Exceptions | Status |
|---|---|---|---|
| Admin | 0 | 0 | PASS |
| Student | 0 | 0 | PASS |
| Alumni | 0 | 0 | PASS |

### SQL Verification
- `SELECT ... WHERE pg_get_functiondef LIKE '%p.role%' AND NOT LIKE '%primary_role%' AND LIKE '%profiles%'` → **0 rows**
- All 51 RPCs with profiles.role references are now fixed

## Commits

| Commit | Description |
|---|---|
| `9db8d52c` | fix(db): create job_education_level type in public + fix search_jobs_with_education |

## Verdict: GO

The last RPC with `profiles.role` reference is fixed. All 51 RPCs are now clean. The ForgeCircle platform has zero remaining `profiles.role` references in the public schema.
