# FADOS Profile 03 Fix Report — CIRCLE-27

**Run:** `.fados/runs/2026-07-21-0538`  
**Migration:** `20260721_064500_profile_admin_functions_security_definer.sql`  
**Date applied:** 2026-07-21  
**Applied via:** ForgeCircle MCP `apply_migration`  
**Archived at:** `supabase/migrations_legacy_archived/20260721_064500_profile_admin_functions_security_definer.sql`

## Purpose

Make the two profile admin helper functions `SECURITY DEFINER` with `row_security=off` so that RLS policies evaluating them run with the function owner's privileges, not the caller's:

- `public.is_admin_like(p_user_id uuid DEFAULT auth.uid())` — used by the RESTRICTIVE RLS policy `profile_field_templates_governed`; must read `public.profiles` regardless of caller visibility.
- `public.is_admin_or_super_admin_or_service()` — guards the `profile_approval_log` `ALL` policy; must read `public.profiles` regardless of caller visibility.

Both functions also had `EXECUTE` revoked from `anon` and `PUBLIC`, and granted to `authenticated` and `service_role`.

## Migration file reference

The full SQL body is recorded in:

- `supabase/migrations_legacy_archived/20260721_064500_profile_admin_functions_security_definer.sql`
- `supabase/applied_migrations_log.sql` (appended after archiving)

## Verification queries

### 1. Function security flags

```sql
SELECT
  p.proname,
  p.prosecdef,
  p.proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN ('is_admin_like', 'is_admin_or_super_admin_or_service');
```

**Result:**

- `is_admin_like(uuid)`: `prosecdef = true`, `proconfig` includes `'row_security=off'`
- `is_admin_or_super_admin_or_service()`: `prosecdef = true`, `proconfig` includes `'row_security=off'`

### 2. Execute privileges

```sql
SELECT
  p.proname,
  has_function_privilege('anon', p.oid, 'EXECUTE') AS anon,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated,
  has_function_privilege('service_role', p.oid, 'EXECUTE') AS service_role
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN ('is_admin_like', 'is_admin_or_super_admin_or_service');
```

**Result:** `anon = false` for both; `authenticated = true` and `service_role = true` for both.

## DB health check result

Source: `supabase/scripts/db_health_check.sql` executed via ForgeCircle MCP `execute_sql`.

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

**Profile-relevant checks:** `anon_executable_sd`, `anon_executable_non_sd`, `placement_officer_in_is_admin_like` all PASS.

**Pre-existing failures (not fixed in this pass):**

- `auth_rls_initplan`: 14 occurrences — all on non-profile tables per `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §7.
- `duplicate_index`: 2 occurrences (`resume_profiles`, `mentor_availability`) per `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §5.2/§6.

These are outside the scope of the two-function fix and remain on the fix queue.

## Apps/web validation

- `pnpm lint` in `apps/web`: 0 errors, 40 pre-existing warnings.
- `pnpm build` in `apps/web`: green.

## Queue update

`FADOS_PROFILE_FIX_QUEUE.md` updated:

- `P0-1` — `done`
- `P1-1` — `done`

## Remaining items (DB/RLS)

| Item | Issue | Evidence |
|---|---|---|
| P1-2 | Duplicate FKs on `profile_approval_audit` (`admin_id`, `profile_id`) and `profiles` (`degree_code`) | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §5.3 |
| P1-3 | `profiles` CHECK constraints `chk_avatar_url_length` and `profiles_role_check` are `NOT VALID` | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 |
| P1-4 | Duplicate indexes on `resume_profiles` (`idx_resume_profiles_user_id` / `resume_profiles_user_idx`) and `mentor_availability` | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §5.2 |
| P2-1 | Redundant/overlapping CHECK constraints on `profiles` | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 |
| P2-2 | Redundant indexes: `profiles_id_idx` duplicates `profiles_pkey` | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §5.2 |
| P2-3 | `profiles` and related profile tables do not have `FORCE ROW LEVEL SECURITY` | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 |

Frontend/UI and environment/test findings remain queued as documented in `FADOS_PROFILE_FIX_QUEUE.md`.

## Rollback notes

If the change must be reverted, recreate the functions without `SECURITY DEFINER` and `row_security=off`, and restore the previous grants. The archived file contains the hardened version; a rollback migration should mirror the pre-hardened definition captured in `supabase/main_schema.sql` or the prior `applied_migrations_log.sql` entry.

## Handoff

- Migration archived and logged.
- P0-1 and P1-1 verified PASS against `db_health_check.sql`.
- Two pre-existing health-check failures remain and are queued separately.
- No commits or pushes performed; files are staged/untracked as shown in `git status`.