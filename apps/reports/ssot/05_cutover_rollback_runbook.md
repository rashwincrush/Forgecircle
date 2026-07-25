# Cutover and Rollback Runbook

**Status:** Draft — Phase 0A (corrected per Ashwin's audit 2026-07-26)
**Approval required:** Ashwin must sign off before Phase D execution

## Critical safety principle (corrected)

**The rollback window is only safe while writes are frozen.** Once the promoted `public` schema accepts writes, a direct schema rename back to `public_legacy` abandons those new writes.

The safer default is:

```
cut over
→ run immediate integrity/security/application acceptance tests
→ keep writes frozen
→ either accept the promoted schema and restore writes
→ or roll back before writes resume
```

A later rollback after writes resume needs a separate, rehearsed reverse-delta recovery process — not only schema renames. That process is out of scope for this runbook and must be designed, rehearsed, and approved separately if extended rollback windows are required.

## Pre-cutover checklist (must all be ✅ before starting)

- [ ] Phase 0A complete: all authorization-bearing objects classified
- [ ] Phase 0B complete: full 6,380-object disposition inventory signed off
- [ ] Phase B complete: `forgecircle_ssot` schema built, RLS helpers work, two-tenant isolation tests pass
- [ ] Phase C complete: data migration rehearsal passes with zero cross-tenant leaks
- [ ] All 25 split-brain membership rows reconciled per `03_split_brain_reconciliation.md`
- [ ] All 17 legacy RLS policies rewritten to use canonical helpers
- [ ] All 183 legacy functions rewritten or wrapped
- [ ] All 90 frontend files updated to use `get_app_context()` / `get_my_permissions()`
- [ ] All 31 Edge Functions audited and updated
- [ ] All 26 cron jobs updated (function references + search_paths)
- [ ] All 14 realtime publication members verified in target schema
- [ ] Storage policies updated (1 policy with `profiles.role` reference)
- [ ] Auth trigger `on_auth_user_created → ensure_profile_for_new_user()` rebuilt in target schema
- [ ] **Rehearsal-generated object manifest produced** (see Section 7 below)
- [ ] Ashwin sign-off on cutover date and maintenance window

## Cutover sequence (Phase D)

### Step 0: Announce maintenance window (T-24h)
- Set `maintenance_mode` table flag
- Send user notification email
- Notify all active sessions

### Step 1: Freeze writes (T-5min)
```sql
-- Revoke write access from application roles
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM authenticated;
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public FROM anon;
```

### Step 2: Final backup (T-2min)
```bash
# Full database backup
supabase db dump --schema public --data-only > backup_pre_cutover.sql
# Also take a Supabase project snapshot via dashboard
```

### Step 3: Final data sync (T-0)
```sql
-- Sync any remaining data from public to forgecircle_ssot
-- (per data reconciliation spec — to be written in Phase 0B)
```

### Step 4: Atomic cutover transaction (T+0)
```sql
BEGIN;

-- 4a: Rename old public to public_legacy
ALTER SCHEMA public RENAME TO public_legacy;

-- 4b: Rename forgecircle_ssot to public
ALTER SCHEMA forgecircle_ssot RENAME TO public;

-- 4c: Update search_path on all SECURITY DEFINER functions
-- IMPORTANT: Use the rehearsal-generated manifest (Section 7), NOT dynamic SQL
-- The manifest contains exact function identities (schema.oid, proname, arg types)
-- and the exact search_path replacement to apply.
-- Each function is updated by its schema-qualified identity:
--   ALTER FUNCTION public.<proname>(<arg types>) SET search_path = public, pg_temp;
-- (See Section 7 for the manifest format and generation process)

-- 4d: Recreate Supabase Realtime publication
-- IMPORTANT: Use the rehearsal-generated publication-membership diff (Section 7)
-- The diff contains the exact list of tables to SET in the publication.
-- Do not use a hardcoded list — verify against the rehearsal manifest.
ALTER PUBLICATION supabase_realtime SET TABLE
  -- <exact table list from rehearsal manifest>
  ;

-- 4e: Re-grant application access on promoted public schema
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT USAGE ON SCHEMA public TO anon;
GRANT USAGE ON SCHEMA public TO service_role;
-- (table/function/sequence grants per default Supabase pattern)

-- 4f: Lock down public_legacy (read-only, no app access)
REVOKE ALL ON SCHEMA public_legacy FROM authenticated;
REVOKE ALL ON SCHEMA public_legacy FROM anon;
REVOKE ALL ON SCHEMA public_legacy FROM PUBLIC;
GRANT USAGE ON SCHEMA public_legacy TO service_role; -- for rollback only

-- 4g: REBIND auth trigger to the new function (CRITICAL)
-- PostgreSQL triggers bind by OID, not by name. The old trigger still points
-- to the old function OID in what is now public_legacy. Must explicitly rebind.
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.ensure_profile_for_new_user();

COMMIT;
```

### Step 5: DO NOT restore writes yet (corrected)

**Writes remain frozen.** The application is still in maintenance mode. Do NOT run:
```sql
-- DO NOT RUN THIS YET:
-- GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
```

### Step 6: Run acceptance tests (T+1min to T+15min)

**Integrity tests:**
```sql
-- All 7 zero-count gates
SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.prokind='f' AND p.prosrc ~ 'profiles\.role';
-- Expected: 0

SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.prokind='f' AND p.prosrc ~ 'tenant_memberships\.role';
-- Expected: 0

SELECT COUNT(*) FROM pg_policies WHERE schemaname='public'
AND (qual ~ 'profiles\.role|profiles\.is_admin|tenant_memberships\.role'
  OR with_check ~ 'profiles\.role|profiles\.is_admin|tenant_memberships\.role');
-- Expected: 0

SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.prokind='f' AND p.prosecdef=true
AND (p.prosrc ~ 'profiles\.role|profiles\.is_admin|tenant_memberships\.role');
-- Expected: 0

-- Auth trigger function resolves correctly
SELECT proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.proname='ensure_profile_for_new_user';
-- Expected: 1 row

-- Realtime publication has correct membership
SELECT COUNT(*) FROM pg_publication_tables WHERE pubname='supabase_realtime' AND schemaname='public';
-- Expected: 14 (or whatever the rehearsal manifest specifies)

-- Storage policies have 0 profiles.role references
SELECT COUNT(*) FROM pg_policies WHERE schemaname='storage'
  AND (qual ~ 'profiles\.role' OR with_check ~ 'profiles\.role');
-- Expected: 0

-- Auth trigger is bound to the NEW function (not the old one in public_legacy)
SELECT t.tgname, t.tgfoid, p.proname, n.nspname AS func_schema
FROM pg_trigger t
JOIN pg_proc p ON t.tgfoid = p.oid
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE t.tgname = 'on_auth_user_created';
-- Expected: func_schema = 'public' (NOT public_legacy)
```

**Security tests:**
- Two-tenant isolation test (10 scenarios from data reconciliation spec)

**Application tests (read-only):**
- Login as platform_owner → verify `get_app_context()` returns correct context
- Login as institute_owner → verify tenant-scoped access
- Login as student → verify student features
- Login as employer → verify employer features
- Login as placement_officer → verify placement features
- Verify tenant switching
- Verify feature access per package
- Verify RLS isolation between tenants

### Step 7: Decision point (T+15min)

**If ALL acceptance tests pass:**
→ Proceed to Step 8 (restore writes)

**If ANY acceptance test fails:**
→ Proceed to Rollback (Section 6 below)

### Step 8: Restore writes (T+15min, only after acceptance)
```sql
-- ONLY after all acceptance tests pass
GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
```

### Step 9: Clear maintenance mode (T+20min)
```sql
UPDATE maintenance_mode SET is_enabled = false;
```

### Step 10: Post-restoration smoke tests (T+25min)
- Create a test record as each role type (verify writes work)
- Verify new user signup (auth trigger test)
- Verify cron job next execution
- Verify realtime subscriptions work

## Rollback runbook (only while writes are frozen)

### Trigger conditions
- Any of the 7 zero-count gates fails
- Any acceptance test fails for any role
- Cross-tenant data leak detected
- Auth trigger function not found in promoted schema

### Rollback sequence (must execute BEFORE writes are restored)

```sql
BEGIN;

-- Revoke app access to promoted public (should already be read-only)
REVOKE ALL ON SCHEMA public FROM authenticated;
REVOKE ALL ON SCHEMA public FROM anon;

-- Rename promoted public back to forgecircle_ssot
ALTER SCHEMA public RENAME TO forgecircle_ssot;

-- Restore public_legacy as public
ALTER SCHEMA public_legacy RENAME TO public;

-- Restore app access
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT USAGE ON SCHEMA public TO anon;
GRANT USAGE ON SCHEMA public TO service_role;
-- (table/function/sequence grants)

-- Restore realtime publication
-- (use the rehearsal-generated manifest for the exact table list)
ALTER PUBLICATION supabase_realtime SET TABLE
  -- <exact table list from pre-cutover manifest>
  ;

-- REBIND auth trigger back to the restored function (CRITICAL)
-- The trigger was rebound to the promoted function in Step 4g.
-- After rollback, must rebind to the restored public function.
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.ensure_profile_for_new_user();

COMMIT;
```

### Post-rollback
- Set maintenance_mode = false
- Notify users of restored service
- Begin root cause analysis
- Do NOT re-attempt cutover until root cause is fixed and re-validated in staging

### Rollback after writes are restored (NOT supported by this runbook)

If writes have been restored (Step 8 completed) and a rollback is needed, a direct schema rename is **unsafe** — new writes to the promoted schema would be lost. A separate reverse-delta recovery process must be designed, rehearsed, and approved. This is out of scope for the current runbook.

**Mitigation:** Keep the write-freeze window as long as needed for acceptance tests. Do not restore writes until you are confident the cutover is correct.

## Burn-in and `public_legacy` drop (Phase E)

- Keep `public_legacy` for **30 days** minimum
- Monitor for any issues
- After 30 days with zero rollback needs:
  - [ ] Ashwin sign-off to drop
  - [ ] Final backup of `public_legacy`
  - [ ] `DROP SCHEMA public_legacy CASCADE;`
  - [ ] Update decision record

## Evidence checklist (for sign-off)

- [ ] Pre-cutover backup verified
- [ ] Cutover transaction log
- [ ] All 7 zero-count gate query results (post-cutover)
- [ ] Auth trigger function resolution verified
- [ ] Realtime publication membership verified (matches rehearsal manifest)
- [ ] Acceptance test results for all 5 roles
- [ ] Two-tenant isolation test results (post-cutover)
- [ ] Cron job execution verified (next run)
- [ ] Storage policy verification
- [ ] Edge Function execution verified
- [ ] Rehearsal-generated manifest used (not dynamic SQL)
- [ ] Ashwin sign-off

## 7. Rehearsal-generated object manifest (required before cutover)

**Correction per Ashwin's audit:** Do not use generic dynamic SQL for function search_path updates or realtime publication membership. Instead, produce a rehearsal-generated manifest with exact object identities.

### 7a. Function search_path manifest

During Phase C rehearsal, generate a manifest of every SECURITY DEFINER function in `forgecircle_ssot` that has `search_path = forgecircle_ssot, pg_temp`:

```sql
-- Run during Phase C rehearsal, output to a file
SELECT
  p.oid AS function_oid,
  n.nspname AS schema_name,
  p.proname AS function_name,
  pg_get_function_arguments(p.oid) AS arg_types,
  pg_get_function_identity_arguments(p.oid) AS identity_args,
  p.proconfig AS current_search_path
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'forgecircle_ssot'
  AND p.prosecdef = true
  AND p.proconfig @> ARRAY['search_path=forgecircle_ssot, pg_temp']
ORDER BY p.proname;
```

This manifest is the input for Step 4c of the cutover. Each row becomes:
```sql
ALTER FUNCTION public.<function_name>(<identity_args>) SET search_path = public, pg_temp;
```

### 7b. Realtime publication membership manifest

During Phase C rehearsal, capture the exact publication membership:

```sql
-- Run during Phase C rehearsal, output to a file
SELECT tablename FROM pg_publication_tables
WHERE pubname = 'supabase_realtime' AND schemaname = 'forgecircle_ssot'
ORDER BY tablename;
```

This manifest is the input for Step 4d of the cutover. The exact table list (schema-qualified as `public.<tablename>`) is used in the `ALTER PUBLICATION ... SET TABLE` statement.

### 7c. Pre-cutover publication membership manifest

Before cutover, capture the current publication membership for rollback:

```sql
SELECT tablename FROM pg_publication_tables
WHERE pubname = 'supabase_realtime' AND schemaname = 'public'
ORDER BY tablename;
```

This manifest is the input for the rollback `ALTER PUBLICATION ... SET TABLE` statement.

### 7d. Auth trigger manifest

Capture the auth trigger definition before cutover:

```sql
SELECT tgname, pg_get_triggerdef(oid) AS trigger_def
FROM pg_trigger
WHERE tgname = 'on_auth_user_created';
```

Verify post-cutover that the trigger still resolves to the correct function:
```sql
SELECT proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace=n.oid
WHERE n.nspname='public' AND p.proname='ensure_profile_for_new_user';
```
