# Supabase Migration Security Audit — 2026-06-16

**Personas:** @DatabaseRLS + @SecurityAudit + @DebugDeep + @SaaSArchitect  
**Scope:** All `.sql` migration files in `supabase/migrations/`  
**Method:** Discovery Mode + automated grep patterns + manual file inspection  
**Files Audited:** 278 migration files  
**Status:** STAGE-SAFE (Discovery only; no edits made)

---

## 1. Executive Summary

| Metric | Value |
|--------|-------|
| Total migration files | **278** |
| `SECURITY DEFINER` occurrences | 590 |
| `SET search_path` occurrences | 548 |
| `SECURITY DEFINER` functions **missing** `SET search_path` | **2 confirmed** (1 false positive corrected) |
| `GRANT ALL ON TABLE ... TO anon` | **3 instances** across 2 files |
| `GRANT EXECUTE ON FUNCTION ... TO anon` (admin funcs) | **2 rollback migrations** re-grant admin funcs to anon/PUBLIC |
| Direct `auth.users` modifications | **2 migrations** |
| `FORCE ROW LEVEL SECURITY` usage | **26 occurrences** (positive hardening) |
| Placeholder secrets in migrations | **1 file** (placeholders, not live secrets) |

---

## 2. Critical Findings (P0)

### P0-1: Rollback migration re-grants anon access to 21 admin functions
**File:** `supabase/migrations/20260607_sec001_phase_1a_rollback_regrant_explicit_anon.sql`
- Re-grants `EXECUTE` on admin functions (e.g., `admin_approve_user_with_notification`, `admin_block_user`, `admin_update_user_role`, `get_admin_user_grid`) to the `anon` role.
- **Impact:** If this migration is ever applied in production, unauthenticated users can invoke admin-only RPCs.
- **Mitigation:** Remove this file from the production migration pipeline or rename it so it cannot be accidentally run.

### P0-2: Rollback migration grants PUBLIC execute on 38 admin/security functions
**File:** `supabase/migrations/20260607_sec001_batch_1b_rollback_regrant_anon_admin_security_functions.sql`
- Grants `EXECUTE ... TO PUBLIC` on 38 functions including `admin_delete_user_rpc`, `admin_purge_user_data`, `admin_soft_delete_user`, `admin_toggle_active`, `admin_set_job_approval`, `admin_moderate_group`, etc.
- **Impact:** PUBLIC includes `anon`. Any client could call these functions.
- **Mitigation:** Same as P0-1 — quarantine or delete the rollback file from prod pipelines.

---

## 3. High Findings (P1)

### P1-1: `SECURITY DEFINER` without `SET search_path` — `update_application_status()`
**File:** `supabase/migrations/20260616_master_rpc_schema_repair.sql` (line 320)
```sql
CREATE OR REPLACE FUNCTION public.update_application_status(...)
  RETURNS JSONB
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $$          -- <-- missing SET search_path
```
- The function does include `auth.uid()` and `is_site_admin()` checks, and uses schema-qualified names (`public.job_applications`), which partially mitigates search-path injection.
- **Risk:** Search-path injection if any unqualified object references are added later.
- **Fix:** Add `SET search_path = 'public', 'pg_temp'` immediately after `SECURITY DEFINER`.

### P1-2: `SECURITY DEFINER` without `SET search_path` AND without internal auth guard
**File:** `supabase/migrations/20260607_sec001_patch_guards_rollback.sql` (line 60)
```sql
CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(...)
  RETURNS profiles
  LANGUAGE plpgsql
  SECURITY DEFINER
  AS $function$  -- <-- missing SET search_path AND missing auth check
```
- This function updates `public.profiles` approval status with **no `auth.uid()` check** and **no admin check**.
- If combined with the rollback migration (P0-2), an unauthenticated caller can approve or reject any user.
- **Fix:** Add `SET search_path = 'public', 'pg_temp'` and add an internal admin authorization guard before the `UPDATE`.

### P1-3: `GRANT ALL` on user-data table to `anon`
**File:** `supabase/migrations/20260614_job_alerts_transition_suggestions.sql` (line 170)
```sql
GRANT ALL ON TABLE public.alert_transition_suggestions TO anon;
```
- Table has RLS enabled (`ENABLE ROW LEVEL SECURITY`) and policies restrict SELECT/UPDATE to own records.
- **Risk:** If any RLS policy has a flaw or is bypassed via a `SECURITY DEFINER` function, `anon` has full table privileges waiting to be exploited.
- **Fix:** Reduce to `GRANT SELECT, INSERT, UPDATE, DELETE` only if needed, or better, rely on `authenticated` + service_role only.

### P1-4: Direct `auth.users` mutation — password reset flow
**File:** `supabase/migrations/20251212070000_security_question_reset_flow.sql` (line 492)
```sql
UPDATE auth.users
SET encrypted_password = crypt(p_new_password, gen_salt('bf'))
WHERE id = v_user_id;
```
- Inside a `SECURITY DEFINER` function (`reset_password_with_security_token`) with rate limiting and token validation.
- **Risk:** Any bug in token validation or race condition could allow password resets on arbitrary accounts. The function also uses `bf` (bcrypt) which is standard.
- **Fix:** Ensure the function has `SET search_path = 'public', 'pg_temp'` (it does). Review token entropy and expiration logic.

### P1-5: Direct `auth.users` mutation — E2E seed data
**File:** `supabase/migrations/20260615_approve_employer_forgeash83.sql`
```sql
UPDATE auth.users
SET raw_user_meta_data = ...
WHERE email = 'forgeash83@gmail.com';
```
- Hardcoded email address in a migration.
- **Risk:** PII leakage in repo; production environment may accidentally run seed-specific migrations.
- **Fix:** Move E2E data mutations into seed scripts, not migrations.

---

## 4. Medium Findings (P2)

### P2-1: `GRANT ALL` on reference tables to `anon`
**File:** `supabase/migrations/20260611160000_add_degrees_departments_catalog.sql` (lines 171, 175)
```sql
GRANT ALL ON TABLE public.degrees TO anon;
GRANT ALL ON TABLE public.departments TO anon;
```
- RLS is enabled with a `SELECT USING (true)` policy, but `GRANT ALL` includes INSERT/UPDATE/DELETE.
- **Fix:** Reduce to `GRANT SELECT ON TABLE ... TO anon;`.

### P2-2: `GRANT ALL` on `ai_usage_logs` to `authenticated`
**File:** `supabase/migrations/20260614_schema_sync_job_alerts_ai.sql` (lines 61, 195)
```sql
GRANT ALL ON TABLE public.ai_usage_logs TO authenticated;
GRANT ALL ON TABLE public.alert_transition_suggestions TO authenticated;
```
- Both tables have RLS, but `GRANT ALL` is broader than necessary.
- **Fix:** Restrict to required operations only.

### P2-3: Placeholder secrets in pg_cron migration
**File:** `supabase/migrations/20250429_pg_cron_job_alerts_and_digest.sql`
```sql
'Authorization', 'Bearer SERVICE_ROLE_KEY_PLACEHOLDER'
'x-cron-secret', 'CRON_SECRET_PLACEHOLDER'
```
- These are placeholders, not live secrets, but the migration requires manual post-deployment configuration.
- **Risk:** Developer may accidentally replace with real secrets and commit them.
- **Fix:** Document required env vars in a deployment runbook; do not store real values in migrations.

---

## 5. Low / Informational (P3)

### P3-1: Large migration surface area
- **278 migration files** create a large maintenance and review burden. Consider consolidation or a canonical `schema.sql` snapshot with periodic squashing.

### P3-2: Widespread `ON DELETE CASCADE`
- ~100 occurrences of `ON DELETE CASCADE` across foreign keys. Generally acceptable for relational integrity, but audit tables and soft-delete tables should prefer `ON DELETE SET NULL` to preserve history.

### P3-3: Positive hardening patterns observed
- `FORCE ROW LEVEL SECURITY` is used correctly in 26 places.
- Most recent `SECURITY DEFINER` RPCs do include `SET search_path = 'public', 'pg_temp'`.
- `DROP FUNCTION/POLICY/TRIGGER IF EXISTS` patterns are safe and idempotent.

---

## 6. ClaimSafety Checkpoint

| Category | Assessment |
|----------|------------|
| **Proven** | 278 migration files exist; 590 SECURITY DEFINER occurrences; 2 functions lack SET search_path; 2 rollback migrations re-grant admin access to anon/PUBLIC; 3 files contain `GRANT ALL TO anon` on tables; 2 files modify `auth.users` directly. |
| **Assumed** | The rollback migrations have never been applied to production. |
| **Unknown** | Whether any `SECURITY DEFINER` functions without search_path have been exploited. Runtime verification of RLS policies is required. |
| **Contradicted** | Rollback migration P0-1 claims "Risk: LOW" but re-granting anon access to admin functions is **CRITICAL** risk. |
| **Not tested** | No runtime E2E tests were executed during this audit. |
| **Blocked** | None. |
| **Allowed claim** | There are **at least 2 confirmed search-path vulnerabilities** and **2 confirmed rollback migrations that open admin functions to anon/PUBLIC**. |
| **Forbidden claim** | Cannot claim the migration suite is "secure" or "enterprise-ready" without fixing P0 and P1 items. |
| **Next action** | Fix Mode requires explicit human approval. Recommended: (1) quarantine rollback files, (2) patch missing `SET search_path`, (3) tighten `GRANT ALL` on anon, (4) move E2E seed data out of migrations. |
| **Gate tag** | **CONDITIONAL** — P0 and P1 findings must be resolved before production readiness. |

---

## 7. Recommended Fix Plan

| Priority | File(s) | Action | Effort |
|----------|---------|--------|--------|
| P0 | `20260607_sec001_phase_1a_rollback_regrant_explicit_anon.sql` | Quarantine / remove from prod pipeline. | 5 min |
| P0 | `20260607_sec001_batch_1b_rollback_regrant_anon_admin_security_functions.sql` | Quarantine / remove from prod pipeline. | 5 min |
| P1 | `20260616_master_rpc_schema_repair.sql` line 320 | Add `SET search_path = 'public', 'pg_temp'`. | 5 min |
| P1 | `20260607_sec001_patch_guards_rollback.sql` line 60 | Add `SET search_path` + internal admin guard. | 15 min |
| P1 | `20260614_job_alerts_transition_suggestions.sql` line 170 | Revoke `ALL` from anon; grant only `SELECT` (or nothing). | 5 min |
| P1 | `20260615_approve_employer_forgeash83.sql` | Move to seed script; do not run in production. | 10 min |
| P2 | `20260611160000_add_degrees_departments_catalog.sql` | Reduce `anon` grants to `SELECT` only. | 5 min |
| P2 | `20260614_schema_sync_job_alerts_ai.sql` | Reduce `GRANT ALL` to minimum required operations. | 10 min |

---

*Generated by FADOS V4 Discovery Mode — 2026-06-16*  
*Personas: @DatabaseRLS + @SecurityAudit + @DebugDeep + @SaaSArchitect*
