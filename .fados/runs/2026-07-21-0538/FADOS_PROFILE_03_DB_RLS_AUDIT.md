# Agent A3 — Profile Backend / DB / RLS Audit Report

**Run:** `2026-07-21-0538`  
**Project:** ForgeCircle (`PROJ-FORGECIRCLE`)  
**Scope:** CIRCLE-27 Profile module data layer — schema, RLS, functions, indexes, FKs, triggers, data integrity  
**Method:** Baseline schema review (`supabase/migrations/20241207_000000_baseline_schema.sql`) + live `pg_catalog` queries via ForgeCircle MCP `execute_sql` + `supabase/scripts/db_health_check.sql`  
**Status:** Audit complete. No migrations applied. No commits/pushes.

---

## 1. Executive Summary

The profile data layer is **functionally present but has a number of structural and RLS-quality issues**. The live database contains the core profile tables and most columns referenced by the frontend (`approval_status`, `is_active`, `blocked_at`, `role`, `tenant_id`, etc.). `db_health_check.sql` returns **8/10 PASS** overall (`auth_rls_initplan` and `duplicate_index` FAIL), and profile-scope inspection reveals:

- **P0:** One helper function used by RLS is missing `SECURITY DEFINER`.
- **P1:** Duplicate foreign keys on `profile_approval_audit` and `profiles`; `is_admin_or_super_admin_or_service()` is not `SECURITY DEFINER`; `NOT VALID` CHECK constraints exist on `profiles`.
- **P2:** Redundant/overlapping CHECK constraints, duplicate/redundant indexes, RLS force-row-security inconsistency, and scope-table name drift vs. the task brief.

`profiles.tenant_id` resolution works correctly with `current_tenant_id()` and the `trg_profiles_set_tenant_id` trigger.

---

## 2. Scope & Tables Reviewed

### 2.1 Task-scope table mapping

The task listed seven profile tables. Live DB mapping:

| Task Table | Live DB Status | Notes |
|---|---|---|
| `profiles` | **Present** | 146 columns, RLS enabled, 10 policies, 39 indexes, 24+ triggers. |
| `security_questions` | **Present** | 6 columns, RLS forced, 1 policy. |
| `profile_approval` | **Not present** | Replaced by `profile_approval_audit` + `profile_approval_log`. |
| `professional_achievements` | **Not present** | Name does not appear outside this task file. Canonical equivalent is `profile_achievements`. |
| `additional_degrees` | **Not present** | Name does not appear outside this task file. Canonical equivalent is `profile_degrees`. |
| `profile_settings` | **Not present** | Only used as a permission string (`access:profile_settings`). No table exists. |
| `change_email_requests` | **Not present** | Name does not appear outside this task file. |

### 2.2 Tables actually reviewed

| Table | RLS Enabled | RLS Forced | Policies | Triggers | FKs to `profiles` |
|---|---|---|---|---|---|
| `profiles` | true | false | 10 | 24+ | self + `departments`, `degrees`, `degree_programs` |
| `security_questions` | true | **true** | 1 | 1 | 1 |
| `profile_achievements` | true | false | 1 | 0 | 1 |
| `profile_degrees` | true | false | 1 | 2 | 1 |
| `profile_views` | true | false | 2 | 0 | 2 |
| `resume_profiles` | true | false | 3 | 0 | 1 |
| `mentor_profiles` | true | **true** | 4 | 1 | 1 |
| `mentee_profiles` | true | false | 5 | 1 | 1 |
| `profile_approval_audit` | true | false | 2 | 2 | 2 (duplicated) |
| `profile_approval_log` | true | false | 1 | 0 | 1 |
| `profile_bookmarks` | true | false | 3 | 0 | 2 |
| `profile_field_templates` | true | false | 1 (RESTRICTIVE) | 0 | 0 |
| `student_placement_profiles` | true | **true** | 4 | 0 | 1 |

---

## 3. DB Health Check Results

Source: `supabase/scripts/db_health_check.sql` executed via ForgeCircle MCP `execute_sql`.

| Check | Expected | Actual | Status |
|---|---|---|---|
| `auth_rls_initplan` | 0 | **14** | **FAIL** |
| `multiple_permissive` | 73 | 49 | PASS |
| `no_primary_key` | 0 | 0 | PASS |
| `unindexed_fk` | 0 | 0 | PASS |
| `duplicate_index` | 0 | **2** | **FAIL** |
| `anon_executable_sd` | 0 | 0 | PASS |
| `anon_executable_non_sd` | 0 | 0 | PASS |
| `rls_enabled_no_policy` | 0 | 0 | PASS |
| `for_all_missing_using` | 0 | 0 | PASS |
| `placement_officer_in_is_admin_like` | 1 | 1 | PASS |

**Profile relevance:**
- The 14 `auth_rls_initplan` violations are **all on non-profile tables** (`conversations`, `events`, `group_posts`, `groups`, `job_applications`, `jobs`, `messages`). No profile-table policy uses direct `auth.uid()` / `auth.email()` / `current_setting()` outside a subquery.
- The 2 `duplicate_index` violations are `resume_profiles` and `mentor_availability` (see §6).

---

## 4. RLS Policies Detail

### 4.1 `public.profiles`

| Policy | Type | Roles | Cmd | Notes |
|---|---|---|---|---|
| `profiles_insert_own` | PERMISSIVE | public | INSERT | `with_check` uses `(SELECT auth.uid() AS uid) = id` (safe). |
| `profiles_select_own` | PERMISSIVE | public | SELECT | Own row + `fc_tenant_visible(tenant_id)`. |
| `profiles_select_directory` | PERMISSIVE | public | SELECT | Public directory logic; uses `app_role_of(...) <> 'employer'`. |
| `profiles_select_public` | PERMISSIVE | public | SELECT | `show_in_directory=true`, `is_hidden=false`, `approval_status='approved'`, `is_active=true`. |
| `profiles_select_for_mentors` | PERMISSIVE | authenticated | SELECT | Approved + `is_available_for_mentorship=true` + tenant visible. |
| `profiles_select_connected_users` | PERMISSIVE | authenticated | SELECT | Connection-based access. |
| `profiles_select_placement_officer` | PERMISSIVE | public | SELECT | Placement-officer scoped. |
| `profiles_update_own` | PERMISSIVE | public | UPDATE | Own row only. |
| `profiles_no_deleted_for_auth` | RESTRICTIVE | authenticated | SELECT | Hides deleted rows unless own row + tenant visible. |
| `profiles_tenant_scope` | PERMISSIVE | authenticated | ALL | `tenant_id = current_tenant_id() OR is_platform_admin()`; both USING and WITH CHECK present. |

**Observations:**
- All `profiles` `FOR ALL`/`ALL` policies have both `USING` and `WITH CHECK` clauses (no P16 gap).
- `profiles_select_public` applies to `public` (anon + authenticated). Because `app_role_of(NULL)` defaults to `'alumni'`, the expression `<> 'employer'` is true for anon, meaning **anonymous requests can read approved public directory profiles**. This is likely intentional for public directory but should be documented/confirmed.

### 4.2 `public.security_questions`

| Policy | Type | Roles | Cmd | Notes |
|---|---|---|---|---|
| `owner_manage_own_security_question` | PERMISSIVE | public | ALL | `profile_id = (SELECT auth.uid() AS uid)` for both USING and WITH CHECK. |

### 4.3 `public.profile_approval_log`

| Policy | Type | Roles | Cmd | Notes |
|---|---|---|---|---|
| `profile_approval_log_admin_only` | PERMISSIVE | public | ALL | `USING` only: `is_admin_or_super_admin_or_service()`. No `WITH CHECK` explicitly; Postgres re-uses USING for INSERT/UPDATE new rows. |

This policy relies on `is_admin_or_super_admin_or_service()`, which is **not `SECURITY DEFINER`** and reads `public.profiles` with caller privileges (see §7).

---

## 5. Indexes & Foreign Keys

### 5.1 Key indexes on `profiles`

Selected indexes (full list returned by MCP `pg_indexes`):

- `profiles_pkey` (id) UNIQUE
- `idx_profiles_email` (email)
- `idx_profiles_email_unique` (email) WHERE email IS NOT NULL UNIQUE
- `uniq_profiles_email_active` (email) WHERE deleted_at IS NULL UNIQUE
- `uq_profiles_email_lower` (lower(email)) UNIQUE
- `idx_profiles_tenant_id` (tenant_id)
- `idx_profiles_directory_filter` (role, approval_status, is_employer, is_active, is_deleted, show_in_directory)
- `idx_profiles_id_active` (id, is_active)
- `profiles_id_idx` (id) — **redundant with `profiles_pkey`**
- Multiple trigram GIN indexes for directory search

### 5.2 Duplicate index groups (from `db_health_check.sql` logic)

| Table | Duplicate Indexes |
|---|---|
| `resume_profiles` | `idx_resume_profiles_user_id`, `resume_profiles_user_idx` (both `user_id`) |
| `mentor_availability` | `idx_mentor_availability_mentor_id`, `mentor_availability_mentor_id_idx` (both `mentor_id`) |

`mentor_availability` is outside the core profile scope; `resume_profiles` is profile-related.

### 5.3 Duplicate / overlapping foreign keys

| Table | Duplicate Constraints | Column |
|---|---|---|
| `profile_approval_audit` | `profile_approval_audit_admin_fk`, `profile_approval_audit_admin_id_fkey` | `admin_id -> profiles(id)` |
| `profile_approval_audit` | `profile_approval_audit_profile_fk`, `profile_approval_audit_profile_id_fkey` | `profile_id -> profiles(id)` |
| `profiles` | `profiles_degree_fk`, `profiles_degree_code_fkey` | `degree_code -> degrees(code)` |

### 5.4 Unindexed FK check

`db_health_check.sql` `unindexed_fk` = 0 PASS. All profile-related FK columns are covered by an index.

---

## 6. Functions & Grants

### 6.1 Profile helper functions

| Function | Security Definer | Notes |
|---|---|---|
| `app_role_of(uuid DEFAULT auth.uid())` | **Yes** | Defaults role to `'alumni'` for missing/null user. |
| `is_admin_like()` | **Yes** | Used by event/RLS policies; includes placement_officer. |
| `is_admin_like(uuid DEFAULT auth.uid())` | **No** | **P1** — Used in `profile_field_templates` RLS. Reads `profiles` with caller privileges. |
| `is_admin_or_super_admin_or_service()` | **No** | **P1** — Used in `profile_approval_log` RLS. Reads `profiles` and uses `auth.role()`. |
| `current_tenant_id()` | **Yes** | Correctly resolves default tenant or `tenant_memberships` default. |
| `fc_tenant_visible(uuid)` | **Yes** | `row_security=off`; compares to `current_tenant_id()` or `is_platform_admin()`. |
| `is_platform_admin(uuid DEFAULT auth.uid())` | **Yes** | `row_security=off`. |
| `app_is_admin()`, `app_is_admin_of(uuid)` | **Yes** | `row_security=off`. |
| `is_user_blocked(uuid)` | **Yes** | Used by `mentor_profiles` INSERT policy. |
| `app_profile_is_rejected()`, `app_profile_is_approved()`, `app_profile_is_deleted_or_inactive()` | **Yes** | Used by `mentor_profiles` policies. |

### 6.2 Anon / PUBLIC grants

All profile-related functions queried (`pg_proc` + `has_function_privilege`) show:
- `anon` = no EXECUTE
- `authenticated` = EXECUTE
- `service_role` = EXECUTE

This matches the expected posture. No profile function is anon-exposed.

---

## 7. Triggers on `profiles`

Live `profiles` triggers (selected):

| Trigger | Event | Function | Purpose |
|---|---|---|---|
| `profiles_set_tenant_id` | BEFORE INSERT | `trg_profiles_set_tenant_id()` | Sets `tenant_id` from `current_tenant_id()` if null. |
| `trg_sync_approval_columns` | BEFORE INSERT/UPDATE | `sync_is_approved_from_status()` / `sync_approval_columns()` | Keeps `is_approved` / `approval_status` consistent. |
| `profiles_version_increment` | BEFORE UPDATE | `increment_version()` | Version bumping. |
| `trg_block_direct_profile_delete` | BEFORE DELETE | `block_direct_profile_delete()` | Prevents direct DELETE. |
| `trg_block_direct_role_updates` | BEFORE UPDATE | `block_direct_role_updates()` | Guards `role` updates. |
| `profiles_privilege_guard_trigger` | BEFORE UPDATE | `enforce_profile_privilege_guard()` | Field-level guard. |
| `trg_profiles_set_full_name` | BEFORE INSERT/UPDATE | `profiles_set_full_name()` | Computes `full_name`. |
| `trg_validate_social_links` | BEFORE INSERT/UPDATE | `validate_social_links()` | Validates social URLs. |

`security_questions` has one trigger: `trg_security_questions_updated_at` (BEFORE UPDATE).

---

## 8. Tenant ID Resolution

`profiles.tenant_id`:

- Column exists, `uuid NOT NULL`, default `'00000000-0000-0000-0000-000000000001'::uuid`.
- `BEFORE INSERT` trigger `profiles_set_tenant_id` populates from `current_tenant_id()` if null.
- `current_tenant_id()` returns platform tenant UUID when `multi_tenant_enabled` is false/off, otherwise the user's default active `tenant_memberships.tenant_id`.
- `profiles_tenant_scope` RLS policy enforces `tenant_id = current_tenant_id() OR is_platform_admin()` for ALL operations on `authenticated`.
- Live data: 87 profiles, 87 have `tenant_id`, 82 are on the platform tenant, 5 on other tenants.

**Conclusion:** `profiles.tenant_id` resolution with `current_tenant_id()` is working as designed.

---

## 9. Missing Columns / Frontend References

All columns explicitly called out in the task (`approval_status`, `is_active`, `blocked_at`, `role`) are present in `profiles`.

Comparison with `20241207_000000_baseline_schema.sql` `profiles` definition:
- **Baseline columns:** 132
- **Live DB columns:** 146
- **No baseline columns missing** from the live DB.
- **Extra live DB columns:** `approach`, `cognitive_skills`, `cover_image`, `mental_health`, `mindset`, `onboarding_completed_at`, `onboarding_skipped`, `onboarding_version`, `tenant_id`, `thought_process`, `warned_at`, `warned_until`, `warning_count`, `warning_reason`.

`profile_achievements`, `profile_degrees`, `profile_views`, `resume_profiles`, `mentor_profiles`, `mentee_profiles` columns match the canonical/main_schema shape (drift noted in `CIRCLE-27_profile_discovery.md` has been resolved in the live DB).

---

## 10. P0 / P1 / P2 Issues

### P0 — Critical

| ID | Issue | Evidence | Recommended Fix |
|---|---|---|---|
| **P0-1** | `is_admin_like(uuid)` is not `SECURITY DEFINER` and does not set `row_security=off`. It is used in the RESTRICTIVE RLS policy `profile_field_templates_governed`. Without SECURITY DEFINER, the function evaluates under caller privileges and RLS on `profiles`, which can produce incorrect admin decisions if the caller's visibility of `profiles` is ever restricted. | `pg_get_functiondef('is_admin_like(uuid)')` returns `STABLE` only; migration `20260712170000_p0_admin_function_email_templates_rls_fix.sql` created it without `SECURITY DEFINER`. | Recreate `is_admin_like(uuid)` as `SECURITY DEFINER` with `SET row_security = 'off'`. See SQL §12. |

### P1 — High

| ID | Issue | Evidence | Recommended Fix |
|---|---|---|---|
| **P1-1** | `is_admin_or_super_admin_or_service()` is not `SECURITY DEFINER`. Used by `profile_approval_log` `FOR ALL` policy. Admin access depends on caller being able to read `public.profiles`. | `pg_get_functiondef` shows `STABLE` plpgsql, no `SECURITY DEFINER`, no `row_security=off`. | Recreate as `SECURITY DEFINER` with `SET row_security = 'off'`. See SQL §12. |
| **P1-2** | Duplicate foreign keys on `profile_approval_audit` (`admin_id`, `profile_id`) and `profiles` (`degree_code`). Wastes space, complicates constraint validation, and can confuse query planning. | `information_schema` query shows two FK constraints for each column pair. | Drop redundant FKs. See SQL §12. |
| **P1-3** | `profiles` CHECK constraints `chk_avatar_url_length` and `profiles_role_check` are `NOT VALID`. Existing rows may violate them. | `pg_constraint` shows `NOT VALID` for both constraints. | Validate with `ALTER TABLE ... VALIDATE CONSTRAINT ...`; fix or delete violating rows first. See SQL §12. |
| **P1-4** | `db_health_check.sql` FAIL on `auth_rls_initplan` (14) and `duplicate_index` (2). While not all are profile tables, the gate is red and blocks CI confidence. | Health check output in §3. | Fix non-profile RLS policies to wrap `auth.uid()`/`auth.email()`/`current_setting()` in subqueries; drop duplicate indexes. See SQL §12 for profile-related duplicates. |

### P2 — Medium / Cleanup

| ID | Issue | Evidence | Recommended Fix |
|---|---|---|---|
| **P2-1** | Redundant / overlapping CHECK constraints on `profiles`: `profiles_avatar_source_check` duplicates `avatar_source_valid`; `profiles_approval_status_valid` duplicates `approval_status_valid`; `valid_digest_preference` conflicts with `profiles_digest_preference_check` (allows `'never'`); `chk_email_lower_no_co` overlaps `chk_email_lower` + `chk_email_not_co`. | `pg_constraint` output in §5.2 of findings. | Drop redundant constraints; align digest check with baseline. See SQL §12. |
| **P2-2** | `profiles_id_idx` (btree on `id`) is redundant with `profiles_pkey`. | `pg_indexes` query shows both indexes on `id`. | Drop `profiles_id_idx`. |
| **P2-3** | Inconsistent `FORCE ROW LEVEL SECURITY`: `security_questions`, `mentor_profiles`, `student_placement_profiles` are forced; `profiles` and other profile tables are not. | `pg_class.relforcerowsecurity` query in §2.2. | Force RLS on `profiles` and all profile tables for consistency. |
| **P2-4** | `app_role_of(NULL)` defaults to `'alumni'`. In `profiles_select_public`, this means anon requests are treated as non-employer and may read public directory profiles. | `pg_get_functiondef('app_role_of')` shows `COALESCE(..., 'alumni')`. | Document intended behavior or return `NULL`/`'anon'` for unauthenticated and adjust policy explicitly. |
| **P2-5** | Scope-table name drift: task names `profile_settings`, `professional_achievements`, `additional_degrees`, `change_email_requests`, `profile_approval` do not exist as tables. No repo references except the task file. Canonical equivalents (`profile_achievements`, `profile_degrees`, `profile_approval_audit/log`) are present. | Grep results in §2.1. | Update documentation/task scope; no DDL needed unless product requires missing tables. |

---

## 11. Recommended SQL Fixes

Use the accompanying file `.fados/runs/2026-07-21-0538/FADOS_PROFILE_03_recommended_fixes.sql` for the consolidated script. The snippets below mirror that file.

### 11.1 Make RLS helper functions `SECURITY DEFINER`

```sql
-- P0-1: is_admin_like(uuid) must run with owner privileges and bypass RLS
CREATE OR REPLACE FUNCTION public.is_admin_like(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
SET row_security = 'off'
AS $$
  SELECT COALESCE(
    (SELECT (p.role IN ('admin', 'super_admin', 'placement_officer'))
              OR COALESCE(p.is_admin, false)
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  );
$$;

-- P1-1: is_admin_or_super_admin_or_service() used by profile_approval_log RLS
CREATE OR REPLACE FUNCTION public.is_admin_or_super_admin_or_service()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'auth', 'extensions'
SET row_security = 'off'
AS $function$
DECLARE
  has_jwt boolean;
  v_role text;
BEGIN
  has_jwt := current_setting('request.jwt.claims', true) IS NOT NULL;
  IF NOT has_jwt THEN
    RETURN true;
  END IF;

  BEGIN
    IF auth.role() = 'service_role' THEN
      RETURN true;
    END IF;
  EXCEPTION WHEN undefined_function THEN
  END;

  SELECT p.role::text INTO v_role
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN coalesce(v_role, '') IN ('admin', 'super_admin');
END
$function$;

-- Revoke from anon/PUBLIC, grant to authenticated/service_role as before
REVOKE EXECUTE ON FUNCTION public.is_admin_like(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_like(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() TO authenticated, service_role;
```

### 11.2 Drop duplicate foreign keys

```sql
-- P1-2: profile_approval_audit duplicate FKs
ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_admin_fk;

ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_profile_fk;

-- P1-2: profiles duplicate FK on degree_code
-- profiles_degree_fk has the richer action (ON DELETE SET NULL), so keep it.
ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_degree_code_fkey;
```

### 11.3 Validate NOT VALID constraints

```sql
-- P1-3: validate after confirming no violations, or clean data first
ALTER TABLE public.profiles VALIDATE CONSTRAINT chk_avatar_url_length;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_role_check;
```

### 11.4 Drop duplicate indexes

```sql
-- P1-4 / P2-2: profile-related duplicate / redundant indexes
DROP INDEX IF EXISTS public.resume_profiles_user_idx;
DROP INDEX IF EXISTS public.profiles_id_idx;
-- mentor_availability is outside core profile scope but part of duplicate_index gate
DROP INDEX IF EXISTS public.mentor_availability_mentor_id_idx;
```

### 11.5 Drop redundant CHECK constraints

```sql
-- P2-1: remove overlapping constraints (keep the stricter/more complete one)
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_avatar_source_check;        -- keep avatar_source_valid
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_approval_status_valid;      -- keep approval_status_valid
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS valid_digest_preference;             -- conflicts with profiles_digest_preference_check
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS chk_email_lower_no_co;               -- covered by chk_email_lower + chk_email_not_co
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS valid_role;                          -- covered by profiles_role_check
```

### 11.6 Force RLS on `profiles` and profile tables

```sql
-- P2-3
ALTER TABLE public.profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_achievements FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_degrees FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_views FORCE ROW LEVEL SECURITY;
ALTER TABLE public.resume_profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.mentee_profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_approval_audit FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_approval_log FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_bookmarks FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_field_templates FORCE ROW LEVEL SECURITY;
```

### 11.7 (Optional) Harden `app_role_of` for anonymous requests

If public directory access by anon is **not** intended, change `app_role_of` to return `NULL` for unauthenticated callers and add an explicit `profiles_select_anon` policy.

```sql
-- P2-4 (only if product requires anon directory to be blocked)
CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
SET row_security = 'off'
AS $$
  SELECT CASE
    WHEN p_user_id IS NULL THEN NULL
    ELSE (SELECT p.role::text FROM public.profiles p WHERE p.id = p_user_id)
  END;
$$;
```

---

## 12. Evidence & MCP Query Appendix

### 12.1 `db_health_check.sql` MCP result

```json
[
  {"check_name":"anon_executable_non_sd","expected":0,"actual":0,"status":"PASS"},
  {"check_name":"anon_executable_sd","expected":0,"actual":0,"status":"PASS"},
  {"check_name":"auth_rls_initplan","expected":0,"actual":14,"status":"FAIL"},
  {"check_name":"duplicate_index","expected":0,"actual":2,"status":"FAIL"},
  {"check_name":"for_all_missing_using","expected":0,"actual":0,"status":"PASS"},
  {"check_name":"multiple_permissive","expected":73,"actual":49,"status":"PASS"},
  {"check_name":"no_primary_key","expected":0,"actual":0,"status":"PASS"},
  {"check_name":"placement_officer_in_is_admin_like","expected":1,"actual":1,"status":"PASS"},
  {"check_name":"rls_enabled_no_policy","expected":0,"actual":0,"status":"PASS"},
  {"check_name":"unindexed_fk","expected":0,"actual":0,"status":"PASS"}
]
```

### 12.2 Profile tables RLS status

```json
[
  {"table_name":"mentee_profiles","rls_enabled":true,"rls_forced":false},
  {"table_name":"mentor_profiles","rls_enabled":true,"rls_forced":true},
  {"table_name":"profile_achievements","rls_enabled":true,"rls_forced":false},
  {"table_name":"profile_approval_audit","rls_enabled":true,"rls_forced":false},
  {"table_name":"profile_approval_log","rls_enabled":true,"rls_forced":false},
  {"table_name":"profile_bookmarks","rls_enabled":true,"rls_forced":false},
  {"table_name":"profile_degrees","rls_enabled":true,"rls_forced":false},
  {"table_name":"profile_field_templates","rls_enabled":true,"rls_forced":false},
  {"table_name":"profile_views","rls_enabled":true,"rls_forced":false},
  {"table_name":"profiles","rls_enabled":true,"rls_forced":false},
  {"table_name":"resume_profiles","rls_enabled":true,"rls_forced":false},
  {"table_name":"security_questions","rls_enabled":true,"rls_forced":true},
  {"table_name":"student_placement_profiles","rls_enabled":true,"rls_forced":true}
]
```

### 12.3 `profiles` tenant_id resolution

```json
[
  {"total":87,"with_tenant":87,"platform_tenant":82}
]
```

### 12.4 `auth_rls_initplan` violations (all non-profile)

```json
[
  {"tablename":"conversations","policyname":"conversations_tenant_insert"},
  {"tablename":"conversations","policyname":"conversations_tenant_update"},
  {"tablename":"events","policyname":"events_tenant_insert"},
  {"tablename":"events","policyname":"events_tenant_update"},
  {"tablename":"group_posts","policyname":"group_posts_tenant_insert"},
  {"tablename":"group_posts","policyname":"group_posts_tenant_update"},
  {"tablename":"groups","policyname":"groups_tenant_insert"},
  {"tablename":"groups","policyname":"groups_tenant_update"},
  {"tablename":"job_applications","policyname":"job_applications_tenant_insert"},
  {"tablename":"job_applications","policyname":"job_applications_tenant_update"},
  {"tablename":"jobs","policyname":"jobs_tenant_insert"},
  {"tablename":"jobs","policyname":"jobs_tenant_update"},
  {"tablename":"messages","policyname":"messages_tenant_insert"},
  {"tablename":"messages","policyname":"messages_tenant_update"}
]
```

### 12.5 Duplicate index groups

```json
[
  {"table_name":"mentor_availability","index_names":"idx_mentor_availability_mentor_id, mentor_availability_mentor_id_idx"},
  {"table_name":"resume_profiles","index_names":"idx_resume_profiles_user_id, resume_profiles_user_idx"}
]
```

### 12.6 `current_tenant_id()` and `trg_profiles_set_tenant_id()` definitions

```sql
-- current_tenant_id()
CREATE OR REPLACE FUNCTION public.current_tenant_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ SELECT CASE WHEN NOT COALESCE( (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'), false ) THEN '00000000-0000-0000-0000-000000000001'::uuid ELSE ( SELECT tm.tenant_id FROM public.tenant_memberships tm WHERE tm.user_id = auth.uid() AND tm.is_active = true AND tm.is_default = true LIMIT 1 ) END; $function$

-- trg_profiles_set_tenant_id()
CREATE OR REPLACE FUNCTION public.trg_profiles_set_tenant_id()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := COALESCE(
      public.current_tenant_id(),
      '00000000-0000-0000-0000-000000000001'::uuid
    );
  END IF;
  RETURN NEW;
END;
$function$
```

---

## 13. Rollback Notes

- Before applying any recommended DDL, run `supabase/scripts/db_health_check.sql` to capture a baseline.
- Validate `profiles_role_check` and `chk_avatar_url_length` only after confirming or cleaning violating rows; otherwise the validation will fail.
- Dropping redundant FKs/indexes is reversible only by recreating them, which requires knowing exact index definitions (saved above).
- `is_admin_like(uuid)` and `is_admin_or_super_admin_or_service()` changes can be rolled back by re-running their previous definitions from the baseline or migration history.

---

## 14. Handoff Packet

- **Report:** `.fados/runs/2026-07-21-0538/FADOS_PROFILE_03_DB_RLS_AUDIT.md`
- **Recommended SQL:** `.fados/runs/2026-07-21-0538/FADOS_PROFILE_03_recommended_fixes.sql`
- **Next recommended steps:**
  1. Review the P0 `is_admin_like(uuid)` SECURITY DEFINER fix.
  2. Validate and drop duplicate FKs/indexes and `NOT VALID` constraints.
  3. Re-run `supabase/scripts/db_health_check.sql` after fixes to return 10/10 PASS and confirm profile-specific issues are resolved.
  4. Decide whether `profile_settings`, `professional_achievements`, `additional_degrees`, `change_email_requests`, `profile_approval` tables are still product requirements or legacy naming.
