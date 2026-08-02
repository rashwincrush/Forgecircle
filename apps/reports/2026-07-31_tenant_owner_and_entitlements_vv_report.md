# V&V Report: Owner Sign-up + Tenant Entitlements Reconciliation

**Date:** 2026-07-31  
**Project:** PROJ-FORGECIRCLE  
**Scope:** Whole-step verification, validation, and reverse engineering of the two migrations below.

| Migration | Commit | Archive path |
|-----------|--------|--------------|
| `20260731_010000_v1_fix_owner_signup_profile_role.sql` | `7958cc2a` | `supabase/migrations_legacy_archived/20260731_010000_v1_fix_owner_signup_profile_role.sql` |
| `20260731_020000_v1_reconcile_tenant_entitlements.sql` | `fef1df26` | `supabase/migrations_legacy_archived/20260731_020000_v1_reconcile_tenant_entitlements.sql` |

---

## 1. Step 1 — Owner Sign-up Flow

### 1.1 What the migration changed

- `ensure_profile_for_new_user()` now writes `primary_role` (from `raw_user_meta_data->>'role'`) instead of the removed `profiles.role`.
- `handle_new_user_tenant_membership()` now reads `primary_role` / `account_type` and the `raw_app_meta_data->>'tenant_role'` or `raw_user_meta_data->>'tenant_role'` to create the `tenant_memberships` row.
- `get_admin_recipient_ids()` now pulls active `platform_memberships` (`platform_owner`, `platform_admin`) instead of `profiles.role`.
- `accumulate_notification_digest()` gained a 5th `p_tenant_id uuid` parameter (defaults to `COALESCE(p_tenant_id, current_tenant_id(), '000...001')`) so that `notification_digest_queue.tenant_id` (NOT NULL) is always populated.
- `notify_admins_new_user_pending()` now passes `NEW.tenant_id` to the 5-argument overload.

### 1.2 Direct verification

Simulation: inserted a synthetic `auth.users` row with owner metadata in a transaction and rolled it back.

```sql
INSERT INTO auth.users (
  id, email,
  raw_user_meta_data,
  raw_app_meta_data
) VALUES (
  '000...888',
  'verification-owner2@example.com',
  '{"first_name":"Verify2","last_name":"Owner2","role":"admin","tenant_id":"000...999"}',
  '{"tenant_role":"institute_owner"}'
);
```

| Result | Row | Verified |
|--------|-----|----------|
| `profiles` | `primary_role = 'admin'`, `tenant_id = 000...999` | PASS |
| `tenant_memberships` | `tenant_role = 'institute_owner'`, `is_active = true`, `is_default = true` | PASS |
| `notification_digest_queue` | 22 `profile_approval` rows with `tenant_id = 000...999` | PASS |

### 1.3 Function review

| Function | Status | Notes |
|----------|--------|-------|
| `ensure_profile_for_new_user` | OK | Uses `primary_role` |
| `handle_new_user_tenant_membership` | OK | Uses `NEW.tenant_id` fallback, `primary_role` |
| `get_admin_recipient_ids` | OK | Uses `platform_memberships` |
| `accumulate_notification_digest` (5-arg) | OK | Accepts `p_tenant_id` |
| `notify_admins_new_user_pending` | OK | Calls 5-arg `accumulate_notification_digest` |

### 1.4 Open finding: old 4-arg overload still callable by `anon`

```sql
SELECT has_function_privilege('anon', p.oid, 'EXECUTE')
FROM pg_proc p WHERE proname = 'accumulate_notification_digest'
```

| overload | anon | authenticated | service_role |
|----------|------|---------------|--------------|
| 4-arg | true | true | true |
| 5-arg | false | true | true |

The 4-arg overload is no longer called by the fixed trigger chain, but it remains `EXECUTE` on `anon`, which `db_health_check` flags. A `REVOKE ... FROM PUBLIC, anon` and explicit `GRANT ... TO authenticated, service_role` is needed.

---

## 2. Step 2 — Tenant Entitlements Column Reconciliation

### 2.1 What the migration changed

- Added `source`, `is_active`, `starts_at`, `expires_at`, `configured_by`, `configured_at` to `public.tenant_entitlements`.
- Backfilled from `status`, `current_period_start`, `current_period_end`, `trial_ends_at`, `updated_at` / `created_at`.
- Fixed `tenant_id` default from `public_legacy.current_tenant_id()` to `public.current_tenant_id()`.
- Created `trg_tenant_entitlements_sync` (BEFORE INSERT OR UPDATE) for bidirectional sync of `status`/`is_active`, `current_period_start`/`starts_at`, `current_period_end`/`expires_at`.
- Added partial index `idx_tenant_entitlements_is_active` on `(tenant_id, package_id) WHERE is_active = true`.
- Updated 14 public functions that reference `tenant_entitlements` to use the canonical columns with an expiry guard `is_active = true AND (expires_at IS NULL OR expires_at > now())`.

### 2.2 Column verification

```sql
SELECT column_name, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema='public' AND table_name='tenant_entitlements'
ORDER BY ordinal_position;
```

| column | is_nullable | default |
|--------|-------------|---------|
| ... | | |
| `source` | NO | `'manual'` |
| `is_active` | NO | `true` |
| `starts_at` | YES | |
| `expires_at` | YES | |
| `configured_by` | YES | |
| `configured_at` | NO | `now()` |

`tenant_id` default is now `current_tenant_id()` (was `public_legacy.current_tenant_id()`).

### 2.3 Backfill consistency

```sql
SELECT is_active, status,
       (starts_at = current_period_start) AS start_sync,
       (expires_at = current_period_end) AS end_sync
FROM public.tenant_entitlements;
```

Result: `is_active` matches `status` for all 10 rows; `starts_at`/`current_period_start` and `expires_at`/`current_period_end` are synchronized.

### 2.4 Trigger bidirectional sync test (transaction/rollback)

| Stage | `is_active` | `status` | `start_sync` | `end_sync` |
|-------|-------------|----------|--------------|------------|
| After INSERT legacy-only | true | active | true | true |
| After UPDATE canonical | false | cancelled | true | true |
| After UPDATE legacy | true | active | true | true |

### 2.5 Function review

```sql
SELECT p.proname,
       pg_get_functiondef(p.oid) ~* 'te.is_active\s*=\s*true' AS uses_is_active,
       pg_get_functiondef(p.oid) ~* 'te.expires_at' AS uses_expires_at,
       pg_get_functiondef(p.oid) ~* 'te.status\s*=\s*''active''' AS has_legacy_status,
       pg_get_functiondef(p.oid) ~* 'te.current_period_end' AS has_legacy_period_end
FROM pg_proc p
WHERE p.proname IN (the 14 functions)
```

All 14 functions now use `is_active` / `expires_at` in predicates. Selected columns still include `current_period_start` / `current_period_end` in `get_tenant_detail` and `get_platform_dashboard_summary` (intentional legacy output for API compatibility; the trigger keeps them in sync).

### 2.6 `get_app_context()` and `can_access_feature()` test

Set `request.jwt.claims` for platform admin `a000...002`:

```sql
SET LOCAL "request.jwt.claims" = '{"sub":"a0000000-0000-0000-0000-000000000002"}';
SELECT public.get_app_context();
SELECT public.can_access_feature('admin_console_enabled','view');
```

| Call | Result | Status |
|------|--------|--------|
| `get_app_context()` | Returns `authenticated`, `user_id`, `platform_role='platform_admin'`, `tenant_role='admin'`, `permissions[]`, `entitlements[]`, `entitlement_version` | PASS |
| `can_access_feature('admin_console_enabled','view')` | `true` | PASS |
| `can_access_feature('job_portal_referral','view')` | `true` | PASS |
| `can_access_feature('mentorship','view')` | `true` | PASS |

### 2.7 Open finding: `revoke_tenant_entitlement` is broken

```sql
SET LOCAL "request.jwt.claims" = '{"sub":"a0000000-0000-0000-0000-000000000002"}';
SELECT public.revoke_tenant_entitlement('b36c3b32-d69e-47a4-a6e7-09562d4b335c');
```

Error:

```
ERROR: 42703: column "is_admin" does not exist
CONTEXT: SQL function "get_user_role" during startup
PL/pgSQL function revoke_tenant_entitlement(uuid) line 10 at assignment
```

Root cause: `revoke_tenant_entitlement` calls `get_user_role(v_user_id)`, and `get_user_role` still selects `is_admin`/`role` from `profiles`, which no longer exist. This breaks the entire admin path that depends on `get_user_role`.

---

## 3. Full `db_health_check.sql` result

```sql
-- SET LOCAL db_health.target_schema = 'public'; then full CTE
```

| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| `auth_rls_initplan` | 0 | 0 | PASS |
| `multiple_permissive` | 0 | 0 | PASS |
| `no_primary_key` | 0 | 0 | PASS |
| `unindexed_fk` | 0 | 0 | PASS |
| `duplicate_index` | 0 | 0 | PASS |
| `anon_executable_sd` | 0 | 1 | **FAIL** |
| `anon_executable_non_sd` | 0 | 1 | **FAIL** |
| `rls_enabled_no_policy` | 0 | 0 | PASS |
| `for_all_missing_using` | 0 | 0 | PASS |
| `is_admin_like_uses_canonical_perms` | 1 | 1 | PASS |
| `legacy_profile_authz_columns` | 0 | 0 | PASS |
| `generic_membership_role_column` | 0 | 0 | PASS |
| `rls_with_legacy_role_read` | 0 | 0 | PASS |
| `storage_policy_with_legacy_role_read` | 0 | 0 | PASS |
| `security_definer_unsafe_search_path` | 0 | 0 | PASS |
| `tenant_root_nullable_tenant_id` | 0 | 0 | PASS |
| `public_legacy_app_accessible` | 0 | 1 | **FAIL** |
| `get_app_context_uses_entitlements` | 1 | 1 | PASS |
| `can_access_feature_uses_canonical` | 1 | 1 | PASS |
| `legacy_role_functions_exist` | 0 | 0 | PASS |
| `feature_role_permissions_in_rls` | 0 | 0 | PASS |

### 3.1 FAIL drill-down

1. **`anon_executable_sd` = 1**
   - Function: `public.accumulate_notification_digest` (4-arg overload)
   - `has_function_privilege('anon', ..., 'EXECUTE') = true`

2. **`anon_executable_non_sd` = 1**
   - Function: `public.trg_tenant_entitlements_sync`
   - Trigger functions should not be directly executable by `anon`.

3. **`public_legacy_app_accessible` = 1**
   - Procedure: `public_legacy.upsert_department(text, text, text)`
   - `has_function_privilege('authenticated', ..., 'EXECUTE') = true`

---

## 4. Reverse Engineering / Drift Findings

### 4.1 `get_user_role` family is broken and blocks `revoke_tenant_entitlement`

```sql
SELECT pg_get_functiondef(p.oid) FROM pg_proc p WHERE p.proname = 'get_user_role';
```

```sql
SELECT
  CASE
    WHEN is_admin IS TRUE THEN 'admin'
    WHEN role IS NULL THEN NULL
    WHEN role::text = 'user' THEN 'alumni'
    ELSE role::text
  END
FROM profiles
WHERE id = p_user_id
```

- `profiles.is_admin` and `profiles.role` were removed during canonicalization.
- `get_user_role(uuid)` is an SQL function and therefore references missing columns; it fails at call time.
- `get_user_role_safe(uuid)` does `SELECT role FROM profiles WHERE id = p_user_id` and is also broken.
- `app_role_of(uuid)`, `current_role_text(uuid)`, `get_actor_role(uuid)` all have the same pattern and will fail.
- `revoke_tenant_entitlement` depends on `get_user_role` and therefore fails.

### 4.2 Surface area of `profiles.role` / `is_admin` references

```sql
SELECT p.proname
FROM pg_proc p
WHERE p.prosrc ~* 'FROM\s+(public\.)?profiles'
  AND (p.prosrc ~* '\mis_admin\M' OR p.prosrc ~* '\mrole\M')
ORDER BY p.proname;
```

Returned **~110 public functions**. This is an over-broad grep (some use `role` as a local parameter or refer to `company_team_members.role`, `user_invitations.role`, etc.), but a large subset are genuinely selecting `role`/`is_admin` from `profiles` and will error at runtime. Confirmed broken:

- `get_user_role`, `get_user_role_safe`
- `app_role_of`, `current_role_text`, `get_actor_role`
- `admin_count_profiles_for_approval`, `admin_list_profiles_for_approval`
- `admin_approve_event`, `admin_block_user`, `admin_reject_event`
- `admin_update_user_role`, `admin_toggle_active`, `admin_restore_user`, `admin_soft_delete_user`
- `admin_create_invitation`, `admin_resend_invitation`, `admin_revoke_invitation`
- `get_all_profiles_count_by_role_admin`, `get_directory_role_counts`
- `get_tenant_detail` is **not** in this set (it only uses `primary_role`)
- `create_institution` is **not** in this set

A full remediation requires a dedicated migration that either:
1. Re-points every `SELECT role/is_admin FROM profiles` to `primary_role`/`tenant_memberships`/`platform_memberships`; or
2. Replaces those inline checks with the canonical helper `get_user_role()` / `is_platform_admin()` / `is_admin_like()`.

### 4.3 Schema drift in `package_features`

Canonical baseline in `20260728000006_fix_get_app_context.sql` expects:

- `package_features.feature_id` (uuid) -> `feature_catalog.id`

Live schema:

- `package_features.feature_key` (text), `is_included`, `is_addon`
- `feature_catalog.feature_key` (text), `id` (uuid)

Current `get_app_context()` joins `package_features.feature_key = feature_catalog.feature_key` and uses `package_features.is_included`. This works but is not the canonical model in the active migration chain. The `db_health_check` regex (`tenant_entitlements.*package_features.*feature_catalog`) does not catch this column-level drift.

### 4.4 `tenant_entitlements` still has legacy columns

This is intentional per the reconciliation design: legacy `status`, `billing_cycle`, `current_period_*`, `trial_ends_at`, `is_addon`, `metadata` remain for billing and reporting that has not been cut over. The trigger keeps the two surfaces in sync.

---

## 5. Draft Remediation

A draft migration is in `supabase/migrations/20260731_030000_v1_fix_role_resolution_and_grants.sql`. It addresses:

1. Canonical role resolution:
   - `get_user_role(uuid)` and `get_user_role()`
   - `get_user_role_safe(uuid)`
   - `app_role_of(uuid)`
   - `current_role_text(uuid)`
   - `get_actor_role(uuid)`
2. Two admin approval SQL functions:
   - `admin_count_profiles_for_approval`
   - `admin_list_profiles_for_approval`
3. `revoke_tenant_entitlement` admin check (uses platform admin + tenant admin membership in the target tenant, instead of the broken `get_user_role`).
4. Grant lockdown:
   - `accumulate_notification_digest` both overloads: `REVOKE ... FROM PUBLIC, anon` and `GRANT ... TO authenticated, service_role`
   - `trg_tenant_entitlements_sync`: `REVOKE ... FROM PUBLIC, anon` and `GRANT ... TO authenticated, service_role`
   - `public_legacy.upsert_department`: `REVOKE ... FROM PUBLIC, anon, authenticated`

This draft does **not** cover the full list of ~110 functions that still contain raw `profiles.role` / `is_admin` references. That is a follow-up remediation.

---

## 6. Recommendations

1. **Apply the draft migration** `20260731_030000_v1_fix_role_resolution_and_grants.sql` to restore `get_user_role`, fix `revoke_tenant_entitlement`, and close the three `db_health_check` failures.
2. **Run a second reverse-engineering pass** on the ~110 functions that match `FROM profiles` + `role`/`is_admin` to determine which are actually broken and either fix inline or replace with `get_user_role()` / canonical permission helpers.
3. **Decide on `package_features.feature_id` vs `feature_key` drift**: either align the live schema to the canonical `feature_id` foreign key or update the canonical baseline to match the live `feature_key` design.
4. **End-to-end owner sign-up test** through the `provision-tenant-owner` Edge Function once the `get_user_role` family is fixed and a test admin JWT/service role is available.

---

## 7. Evidence Summary

- Step 1 trigger chain verified in transaction/rollback.
- Step 2 column sync verified with INSERT/UPDATE/ROLLBACK.
- `get_app_context()` and `can_access_feature()` verified with a real platform admin JWT.
- `revoke_tenant_entitlement()` shown to fail with the `get_user_role` column error.
- Full `db_health_check.sql` run; 3 FAILs identified and mapped to concrete objects.
- ~110 public functions identified for `profiles.role` / `is_admin` review.

---

*Report generated by Devin. Forge-router was not available in the shell (`which forge-router` failed), so this verification was performed directly against the live Supabase project via the ForgeCircle MCP.*
