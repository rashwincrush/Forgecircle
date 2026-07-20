# CIRCLE-27 Profile Module — Compatibility Patch Report

**Patch file:** `supabase/scripts/local_fix_circle27_profile.sql`  
**Local DB:** `postgresql://postgres:postgres@127.0.0.1:54322/postgres`  
**Applied:** 2026-07-21  
**Scope:** P0/P1 blockers only; no source code edits, commits, or pushes.

---

## 1. What Was Applied

### 1.1 Feature flag
- Inserted `profiles_enabled = true` into `public.feature_flags` (ON CONFLICT UPDATE).

### 1.2 Missing profiles columns for approval workflow
Added to `public.profiles`:
- `approval_reason`
- `rejection_reason`
- `rejected_by`
- `rejection_date`
- `verification_notes`
- `verification_reviewed_by`
- `verification_reviewed_at`

### 1.3 Profile approval audit/log
- Created `public.profile_approval_audit` table with PK, decision CHECK, and RLS policies restricted to admin/super-admin.
- Created `public.profile_approval_log` as a read-only view alias over `profile_approval_audit`.

### 1.4 Missing helpers
- `public.app_is_admin()`
- `public.app_is_admin_of(p_user uuid)`
- `public.get_user_role()` (no-arg wrapper over existing `get_user_role(uuid)`)
- `public.job_is_owned_by_user(p_job_id uuid, p_user uuid)` — adapted to local `jobs`/`companies` columns (`created_by`) for `can_employer_view_profile`.

### 1.5 RPCs
- `public.admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text)` — updates `profiles`, writes audit row, returns the updated profile.
- `public.admin_list_profiles_for_approval(...)` — returns `SETOF public.profiles`.
- `public.admin_count_profiles_for_approval(...)` — returns `integer`.
- `public.admin_get_profile_approval_audit(...)` — bonus RPC used by `apps/web/src/api/admin.js`.
- `public.get_directory_profile(p_id uuid)`.
- `public.can_employer_view_profile(p_target_id uuid, p_user uuid)`.
- `public.get_directory_profiles_secure(...)`:
  - Dropped the two mis-shaped local overloads.
  - Recreated canonical 5-arg and 3-arg signatures with the column set expected by `useDirectorySecure.js` / `directoryApi.js`:
    `id, first_name, last_name, full_name, graduation_year, degree_program, department, current_job_title, company_name, location, location_city, location_country, avatar_url, role, approval_status, is_active, is_deleted, show_in_directory, total_count`.

### 1.6 Directory public view
- Created `public.directory_profiles_public` view over `public.profiles` so `fetchProfile()` and `AlumniProfile` components can `select('*')` safely.

### 1.7 Mentor / mentee compatibility aliases
- `public.mentor_profiles` view over `public.v2_mentor_profiles`.
- `public.mentee_profiles` view over `public.v2_mentee_profiles`.

Both map JSON/array fields from the v2 schema where possible and expose canonical column names. They are read-only; no INSTEAD OF triggers were added.

### 1.8 Security grants
- All new functions and views: `REVOKE ALL ... FROM PUBLIC, anon;` and `GRANT EXECUTE/SELECT TO authenticated`.

---

## 2. Verification

Applied with:

```bash
psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" \
  -v ON_ERROR_STOP=1 \
  -f "/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/scripts/local_fix_circle27_profile.sql"
```

Spot checks executed in `psql`:

| Object | Check | Result |
|--------|-------|--------|
| `feature_flags` | `SELECT key, enabled WHERE key='profiles_enabled'` | `enabled = true` |
| `profile_approval_audit` | `\dt` | table present |
| `profile_approval_log` | `\dv` | view present |
| `directory_profiles_public` | `\dv` + `SELECT count(*)` | 26 rows |
| `mentor_profiles` / `mentee_profiles` | `\dv` | views present |
| `get_directory_profiles_secure(3-arg)` | `SELECT count(*)` | 10 rows |
| `get_directory_profiles_secure(5-arg)` | `SELECT id, full_name, total_count ... LIMIT 1` | returned expected columns |
| `get_directory_profile` | `SELECT get_directory_profile(id) ... LIMIT 1` | returned tuple |
| `admin_update_profile_approval` | `BEGIN; SET LOCAL request.jwt.claim.sub = <admin>; SELECT admin_update_profile_approval(...); ROLLBACK;` | executed and returned profile row |
| `admin_list_profiles_for_approval` / `admin_count_profiles_for_approval` | called in same tx | 27 rows / count 27 |
| `can_employer_view_profile` | called with admin JWT sub | returned `f` (no job application for target) |
| `admin_get_profile_approval_audit` | called with admin JWT sub | returned 0 rows (no audit rows in rollback tx) |
| `get_directory_profiles_secure('Anita', ...)` | search param | returned matching profile |

### 2.1 DB health check

```bash
psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" \
  -v ON_ERROR_STOP=1 \
  -f "/Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/scripts/db_health_check.sql"
```

Result: **10/10 PASS**

```
anon_executable_non_sd             | 0 | 0 | PASS
anon_executable_sd                 | 0 | 0 | PASS
auth_rls_initplan                  | 0 | 0 | PASS
duplicate_index                    | 0 | 0 | PASS
for_all_missing_using              | 0 | 0 | PASS
multiple_permissive                | 73 | 8 | PASS
no_primary_key                     | 0 | 0 | PASS
placement_officer_in_is_admin_like | 1 | 1 | PASS
rls_enabled_no_policy              | 0 | 0 | PASS
unindexed_fk                       | 0 | 0 | PASS
```

---

## 3. Remaining P2/P3 Gaps (not addressed)

This patch intentionally closed only the P0/P1 manifest blockers. The following mis-shapes from the discovery report remain:

- `profiles` is still text-typed for `role` and `approval_status`; canonical uses `app_role_enum` and `profile_approval_status`. Many canonical columns are still missing and were supplied as `NULL` in the compatibility views.
- `profile_achievements`, `profile_degrees`, `profile_views`, `resume_profiles` remain mis-shaped vs. `supabase/main_schema.sql`.
- No `trg_sync_primary_degree` or `trg_sync_resume_profile_to_job_alert` triggers were added; canonical columns for them are missing.
- `mentor_profiles` / `mentee_profiles` are read-only views. The `MenteeRegistrationForm.js` does `upsert` on `mentee_profiles`; writes will fail unless an INSTEAD OF trigger or v2 upsert rewrite is added.
- `profile_approval_log` is a view alias, not a separate table, because `admin_update_profile_approval` writes to `profile_approval_audit`.
- RLS policies on `profiles` and related tables still differ from canonical and continue to use local helpers (`fc_tenant_visible`, `is_tenant_admin`, etc.).
- `get_directory_profiles_secure` local implementation uses `public.profiles` directly for the admin branch and a simplified `directory_profiles_public` view for the non-admin branch instead of the full canonical `directory_profiles_base`/`directory_profiles_public` stack.

---

## 4. Rollback Notes

- The patch is wrapped in `BEGIN; ... COMMIT;`; re-running the script is idempotent (`IF NOT EXISTS`, `CREATE OR REPLACE`, `DROP ... IF EXISTS`).
- To roll back selectively:
  - `DROP VIEW IF EXISTS public.directory_profiles_public, public.profile_approval_log, public.mentor_profiles, public.mentee_profiles;`
  - `DROP FUNCTION IF EXISTS ...` for the new RPCs/helpers.
  - `DROP TABLE IF EXISTS public.profile_approval_audit;` (will also remove the view alias).
  - Remove the added `profiles` columns if they cause downstream issues; however, they are nullable and safe to retain.

---

## 5. Handoff

- No source code, secrets, or git operations were touched.
- `db_health_check.sql` passes.
- The P0 manifest blockers (`profiles_enabled` flag, missing RPCs/helpers, `profile_approval_audit/log`, `mentor_profiles`/`mentee_profiles` aliases, and canonical-shaped `get_directory_profiles_secure`) are resolved.
- P2/P3 schema alignment work remains for a follow-up schema-migration pass.
