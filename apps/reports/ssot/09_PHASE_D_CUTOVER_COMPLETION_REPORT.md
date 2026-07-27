# Phase D — SSOT Cutover Completion Report

**Date:** 2026-07-27  
**Status:** COMPLETE  
**New live schema:** `public` (formerly `forgecircle_ssot`)  
**Retired schema:** `public_legacy` (formerly `public`)

## Executive Summary

The Single Source of Truth (SSOT) authorization-model migration has reached the final cutover milestone. The `forgecircle_ssot` schema has been promoted to `public`, the legacy `public` schema has been renamed to `public_legacy`, and the web/landing applications build and pass unit tests against the new `public` surface.

## Cutover Actions Performed

1. **Copied missing public views to `forgecircle_ssot`**
   - 52 public views that did not exist in the target schema were copied with definitions rewritten to resolve unqualified references to the target schema.

2. **Schema rename**
   - `ALTER SCHEMA public RENAME TO public_legacy;`
   - `ALTER SCHEMA forgecircle_ssot RENAME TO public;`
   - Granted `USAGE` on the new `public` schema to `anon`, `authenticated`, and `service_role`.

3. **Function `search_path` reset**
   - 1,042 public functions had `search_path` updated to `public, auth, extensions, pg_temp` so they no longer reference the renamed-away `forgecircle_ssot` schema.

4. **Storage RLS policies recreated**
   - All `storage.objects` and `storage.buckets` RLS policies were dropped and recreated so their expressions lock onto the new `public.*` objects (`profiles`, `app_role_enum`, `is_admin`, `app_is_admin`, `can_read_resume`, etc.).

5. **Realtime publication re-pointed**
   - `supabase_realtime` now tracks the new `public.*` tables; `public_legacy.*` tables were removed from the publication.

6. **Grants re-locked**
   - `USAGE` on `public` granted to `anon`, `authenticated`, `service_role`.
   - `ALL` on all public tables and sequences granted to `authenticated` and `service_role`.
   - Default privileges set for future objects.
   - `EXECUTE` on public functions: revoked from `anon` and `PUBLIC`, granted to `authenticated` and `service_role`.

7. **Schema cache reload**
   - `NOTIFY pgrst, 'reload schema';` sent to PostgREST.
   - `NOTIFY realtime, 'schema_change';` sent to Realtime.

8. **Landing lint fixes**
   - Fixed 4 pre-existing ESLint errors in `apps/landing` that blocked root `pnpm lint`:
     - `apps/landing/src/app/login/page.tsx`: escaped apostrophe (`Don&apos;t`)
     - `apps/landing/src/components/sections/Footer.tsx`: replaced `any` props with `SVGProps<SVGSVGElement>` for social icon components

9. **Edge Function schema reconciliation**
   - The Edge Functions and shared helpers were hardcoded to `db: { schema: 'forge' }` and `.schema('forge')`.
   - `forge` schema does not exist in the live project; all runtime schema references would have failed against the new public surface.
   - Replaced `schema: 'forge'` with `schema: 'public'` across all `supabase/functions/**/*.ts` files.
   - Replaced `.schema('forge')` with `.schema('public')` across all `supabase/functions/**/*.ts` files.
   - Updated `supabase/config.toml` to remove the non-existent `forge` schema from `api.schemas` and `api.extra_search_path`.

10. **Web client schema reconciliation**
    - Replaced all `.schema('forge')` calls with `.schema('public')` in `apps/web/src/**/*.js`, `.jsx`, `.ts`, `.tsx`.
    - Replaced realtime `schema: 'forge'` with `schema: 'public'` in `apps/web/src/contexts/AuthContext.js`, `apps/web/src/api/news.js`, and `apps/web/src/utils/notificationRealtime.ts`.
    - Updated `apps/web/tests/e2e/_v2-pilot-helpers.ts` admin client to use `public`.

11. **Cron job cleanup**
    - Unscheduled 3 cron jobs that referenced dead functions or were redundant:
      - `auto-create-incidents-from-anomalies` → `public.auto_create_incidents_from_anomalies()` (dead)
      - `enforce-data-retention-daily` → `public.enforce_data_retention()` (dead)
      - `process-notification-digests-legacy` (duplicate of `process-notification-digests`)
    - Verified all remaining 22 cron jobs reference functions that exist in the new `public` schema.

## Verification Results

### Database

| Check | Result |
|---|---|
| `db_health_check.sql` (new `public`) | **10/10 PASS** |
| Public functions with `public_legacy.<name>` references | **0** |
| Public functions with `forgecircle_ssot.<name>` references | **0** |
| Public table columns using `public_legacy` enum types | **0** |
| Core auth: `get_app_context()->>'platform_role'` | `platform_owner` |
| Core auth: `authorize('job_posting')` | `true` |
| Core auth: `get_my_profile_full()` | returns expected profile |
| Core auth: `admin_list_profiles_for_approval()` | 50 rows |
| Directory: `get_directory_cards('', 10, 0)` | 10 rows |
| Realtime publication `supabase_realtime` | tracks `public.*` tables |

### Web Applications

| Check | Command | Result |
|---|---|---|
| Root build | `pnpm build` | **PASS** — both web and landing built |
| Root unit tests | `pnpm test` | **PASS** — 186 tests, 7 suites |
| Root lint | `pnpm -r lint` | **PASS** — 0 errors (49 warnings remain) |
| Static preview | `pnpm preview` | **PASS** — `index.html` and JS assets return `HTTP 200` |

### PostgREST Smoke

- `GET https://<project>.supabase.co/rest/v1/profiles?select=id&limit=1` with anon key returned `401 permission denied for table profiles`.
- This confirms PostgREST has loaded the new `public.profiles` relation and the permission model is intact (anon is correctly denied direct table access).

### E2E Tests

- **Blocked** without `apps/web/.env.e2e.local` / root `.env.e2e.local`.
- Required credentials: `SUPABASE_SERVICE_ROLE_KEY` (or `E2E_SUPABASE_SERVICE_ROLE_KEY`), `REACT_APP_SUPABASE_URL`, `CANONICAL_TEST_PASSWORD`.
- These are not available in this session.

## Commits

| Commit | Description |
|---|---|
| `1ae47027` | SSOT Phase D final cutover: rename schemas, update search paths, recreate storage policies, re-point realtime, relock grants |
| `04d30438` | fix(landing): resolve ESLint errors in login and footer |
| `592ac38c` | docs(ssot): add Phase D cutover completion report |
| `HEAD` | fix(ssot): reconcile Edge Functions and web clients from `forge` schema to `public`, unschedule dead/redundant cron jobs |

## Code-Level Findings

- **Stale `forge` schema references:** 285+ occurrences of `schema: 'forge'` / `.schema('forge')` across `supabase/functions` and `apps/web` would have directed traffic to a non-existent schema after the SSOT cutover.
- **Dead cron jobs:** Two cron jobs (`auto-create-incidents-from-anomalies`, `enforce-data-retention-daily`) called functions dropped in the migration; one (`process-notification-digests-legacy`) was a redundant wrapper.

## Rollback

If the cutover must be reverted, run:

```sql
ALTER SCHEMA public RENAME TO forgecircle_ssot;
ALTER SCHEMA public_legacy RENAME TO public;
-- Then restore function search_path values and re-point storage/realtime references back to the legacy public schema.
```

## Next Steps

1. **Run E2E smoke suite** with `.env.e2e.local` in place:
   - `cd apps/web && pnpm test:e2e:smoke` (or `npx playwright test tests/e2e/`)
   - Exercises real login, directory, and admin flows against the live project.
2. **Deploy the built web and landing bundles** to the hosting environment.
3. **Monitor PostgREST/Realtime error rates** for any stale schema references.
4. **Schedule cleanup** of `public_legacy` after a stabilization window (e.g. 7-14 days).

## Artifacts

- `supabase/migrations_legacy_archived/20260727_153300_copy_public_views_to_ssot.sql`
- `supabase/migrations_legacy_archived/20260727_153400_rename_schemas.sql`
- `supabase/migrations_legacy_archived/20260727_153500_update_function_search_paths.sql`
- `supabase/migrations_legacy_archived/20260727_153600_recreate_storage_policies_after_cutover.sql`
- `supabase/migrations_legacy_archived/20260727_153700_update_realtime_publication_after_cutover.sql`
- `supabase/migrations_legacy_archived/20260727_153800_relock_grants_after_cutover.sql`
- `supabase/applied_migrations_log.sql` (updated with final state and rollback notes)
- `apps/reports/ssot/09_PHASE_D_CUTOVER_COMPLETION_REPORT.md` (this report)
