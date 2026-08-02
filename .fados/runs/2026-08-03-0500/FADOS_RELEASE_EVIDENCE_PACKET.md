# FADOS Release Evidence Packet — Fix profiles.role Column References

## Session: 2026-08-03 0500
## Epic: Fix 6 RPCs referencing dropped profiles.role column
## Status: COMPLETE

---

## Problem

6 RPCs referenced the dropped `profiles.role` column (replaced by `profiles.primary_role`), causing 400 HTTP errors in student and alumni inspector tests.

## Root Cause

The `profiles.role` column was dropped in the SSOT migration and replaced by `profiles.primary_role`. However, 6 RPCs were not updated and continued to reference `p.role` / `ap.role`, causing `column p.role does not exist` (error code 42703) at runtime.

## RPCs Fixed

| # | RPC | Fix |
|---|---|---|
| 1 | `predict_placement_outcome` | `p.role = 'alumni'` → `p.primary_role = 'alumni'` (2 places) |
| 2 | `get_dashboard_summary_for_user` | `COALESCE(p.primary_role, p.role)` → `p.primary_role` (4 places) |
| 3 | `recommend_mentors_for_user` | `p.role IN ('alumni', 'admin', 'super_admin')` → `p.primary_role IN ('alumni', 'admin', 'platform_admin')` |
| 4 | `recommend_jobs_for_user` | `ap.role = 'alumni'` → `ap.primary_role = 'alumni'` |
| 5 | `get_alumni_at_company` | `p.role = 'alumni'` → `p.primary_role = 'alumni'` |
| 6 | `get_people_you_may_know` | `p.role` → `p.primary_role` (3 places: SELECT, WHERE, output) |

## Verification Results

| Inspector | Before | After |
|---|---|---|
| Student | 64 HTTP errors | **0 HTTP errors** |
| Alumni | 26 HTTP errors | **0 HTTP errors** |
| Platform-admin | 0 HTTP errors | 0 HTTP errors (no regression) |
| Admin | 0 HTTP errors | 0 HTTP errors (no regression) |

All 4 inspector tests now have **0 JS exceptions** and **0 HTTP errors**.

## Commits

| Commit | Description |
|---|---|
| `69ab88ac` | fix(db): replace dropped profiles.role with primary_role in 6 RPCs |

## Migrations

| Migration | Status |
|---|---|
| `20260803_050000_fix_role_column_refs_in_rpcs.sql` | Applied, archived |
| `20260803_050100_fix_get_people_you_may_know_role_ref.sql` | Applied, archived |

## Verdict: GO

All 6 RPCs fixed. All 4 inspector tests now have 0 HTTP errors and 0 JS exceptions.
