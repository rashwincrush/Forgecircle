# Boundary Migration Single-File Apply Package

**Date:** 2026-06-27  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `2ee82370afb2dff5b26e0a6451aa38e64daedf13`  
**Migration:** `supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql`

## Source hash

```
9e7ea69cdb40cf2d44716e5739f3e5df04e92ec9a036a60248c0df6e059e7f07  supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql
```

## Apply package hash

```
9e7ea69cdb40cf2d44716e5739f3e5df04e92ec9a036a60248c0df6e059e7f07  /tmp/20260627_boundary_apply_package.sql
```

**Hashes match.** The apply package is a byte-for-byte copy of the source migration.

## Apply history

- Initial source: `772e826f...` — had a column-order bug in `get_jobs_public_v5` (select * returned placement columns before `total_count`, causing a return-type mismatch).
- Fixed source: `9e7ea69c...` — explicit column list in the final select, verified against Alumni-Standalone.

## Target

- Local Supabase development stack running on `127.0.0.1`.
- Not production.
- Not the remote staging project.
- Apply only to this local test database.

## Manual apply instruction

1. Ensure the local Supabase stack is running:
   ```bash
   supabase status
   ```
2. Apply only this single migration file:
   ```bash
   psql -h 127.0.0.1 -p 54322 -U postgres -d postgres -f supabase/migrations/20260627_000000_fix_placement_job_portal_boundary.sql
   ```
   The password is the default local password.
3. Do not run `supabase db push` — it would apply all local-only migrations.
4. Do not apply this file to the remote staging or production database without a separate approval gate.

## Post-apply verification

Run the verification SQL in `20260627_BOUNDARY_SINGLE_MIGRATION_VERIFY.sql`.

## Backfill impact

- All jobs with `placement_drive_id IS NOT NULL` and `placement_visibility = 'all'` (or NULL) will be updated to `placement_visibility = 'drive_only'`.
- Those jobs will disappear from the public Job Portal until explicitly marked `placement_visibility = 'all'`.
- Any drive-linked job that was intentionally public must be re-marked manually.

## Rollback plan

1. Restore the previous definitions of the four affected objects from the active source files:
   - `get_jobs_public_v5` — `supabase/migrations_legacy/20251214000003_fix_job_logos_exposure.sql`
   - `search_jobs_with_education` — `supabase/migrations_legacy/202512140001_match_education_rpc.sql`
   - `v_jobs_feed_inr` — `supabase/migrations_legacy/20251214000003_fix_job_logos_exposure.sql`
   - `get_job_details` — `supabase/migrations/20241207_000000_baseline_schema.sql`
2. The backfill update is not lossless unless the prior `placement_visibility` values were captured. For a clean rollback, restore from a pre-apply snapshot or re-mark public drive jobs manually.

## Safety checklist

- [x] Single migration file only.
- [x] No `supabase db push`.
- [x] No production target.
- [x] No secrets in package.
- [x] Verification SQL included.
- [x] Rollback notes included.
- [x] Backfill impact documented.
