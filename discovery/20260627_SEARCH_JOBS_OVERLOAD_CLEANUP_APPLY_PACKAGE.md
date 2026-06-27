# Apply Package — Legacy `search_jobs_with_education` Overload Cleanup

**Status:** source-ready, apply-blocked until explicit approval  
**Date:** 2026-06-27  
**Branch:** `local-source-of-truth-2026-06-25`  
**Governance commit:** `b070cd08dbc92b27d86ba9d7b9b5754595e3f889`  
**Target default:** `PRIMARY_VALIDATION_DB` (`Alumni-Standalone`)  
**Target ref:** `sjksibkuxvduuuvakwqx`  

## What this package does

Removes three legacy overloads of `public.search_jobs_with_education` that do **not** enforce the Placement ↔ Job Portal boundary filter. The active, boundary-aware overload used by the app is preserved.

## Why now

After the boundary migration (`20260627_000000_fix_placement_job_portal_boundary.sql`) was applied to `Alumni-Standalone`, the SQL verify showed:

- `get_jobs_public_v5`: boundary-aware ✅
- `v_jobs_feed_inr`: boundary-aware ✅
- `get_job_details`: exposes placement fields ✅
- `search_jobs_with_education`: 4 overloads total; 1 boundary-aware ✅, 3 legacy overloads missing the boundary filter ⚠️

Source inspection (`frontend/src/components/Jobs/JobListingsPage.js`, `frontend/src/services/jobService.js`, `frontend/src/services/__tests__/jobService.test.js`) proves the app only calls the boundary-aware overload. The three legacy overloads are unused and unsafe, so they should be dropped.

## Files in this package

| File | Purpose |
| ---- | ------- |
| `supabase/migrations/20260627_020000_cleanup_search_jobs_with_education_overloads.sql` | Single forward migration: drops three legacy overloads. |
| `discovery/20260627_SEARCH_JOBS_OVERLOAD_CLEANUP_VERIFY.sql` | Post-apply verify: counts overloads, confirms only one remains, confirms it is boundary-aware. |
| `discovery/20260627_SEARCH_JOBS_OVERLOAD_CLEANUP_ROLLBACK.sql` | Recreates the three legacy overloads from the baseline schema if rollback is needed. |
| `discovery/20260627_SEARCH_JOBS_OVERLOAD_CLEANUP_APPLY_PACKAGE.md` | This package report. |

## Legacy overloads to drop

1. `search_jobs_with_education()` returns `jsonb`
2. `search_jobs_with_education(p_filters jsonb)` returns `jsonb`
3. `search_jobs_with_education(p_match_education boolean, p_limit integer, p_offset integer)` returns `setof jobs`

## Active overload preserved

```text
search_jobs_with_education(
  p_search_query text default null,
  p_sort_by text default 'created_at',
  p_sort_order text default 'desc',
  p_limit integer default 12,
  p_offset integer default 0,
  p_job_type text default null,
  p_experience_level text default null,
  p_salary_min bigint default null,
  p_salary_max bigint default null,
  p_posted_since_days integer default null,
  p_match_my_education boolean default true
) returns jsonb
```

## Apply rules

- Apply only after Ashwin explicitly approves this single migration for `PRIMARY_VALIDATION_DB`.
- Do **not** run `supabase db push`.
- Do **not** apply to `Schoolsphere` (`HISTORICAL / DO_NOT_USE_FOR_ALUMNI_BOUNDARY_APPLY`).
- Do **not** apply to any production target (`PRODUCTION_DB` is `NOT_CONFIGURED`).
- Use single-migration apply method (e.g., `supabase db query --linked --file <migration>` + `supabase migration repair --linked --status applied <version>`).
- Run the verify SQL immediately after apply.
- Run boundary and jobs regression E2E after apply.

## Expected outcome after apply

- `search_jobs_with_education` has exactly one overload.
- The remaining overload is the app-used, boundary-aware signature.
- Verify SQL returns `overload_count = 1`, `boundary_aware_count = 1`, `legacy_unsafe_count = 0`, `active_app_signature_count = 1`.
- Boundary E2E and jobs regression E2E remain green.
