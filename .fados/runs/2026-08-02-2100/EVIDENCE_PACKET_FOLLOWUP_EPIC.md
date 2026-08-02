# FSRD Follow-up Epic — Evidence Packet

**Session:** 2026-08-02 21:00 UTC
**Epic:** FSRD Remaining Conditions (post-epic follow-up)
**Status:** COMPLETE — ALL CONDITIONS RESOLVED

---

## Summary

| # | Story | Severity | Status | Fix |
|---|---|---|---|---|
| 1 | Profiles 406 errors | P1 | FIXED | RLS policy blocked self-read for platform-only users |
| 2 | platform_support enum mismatch | P3 | NON-ISSUE | Enum exists in remote DB |
| 3 | auth_rls_initplan (21 violations) | P2 | FIXED | Wrapped auth.uid() in (SELECT auth.uid() AS uid) |
| 4 | legacy_profile_authz_columns (2 violations) | P2 | FIXED | Dropped profiles.role + profiles.is_admin |
| 5 | tenant_root_nullable_tenant_id (2 violations) | P2 | FIXED | sandbox_sessions.tenant_id NOT NULL |
| 6 | security_definer_unsafe_search_path (1 violation) | P2 | FIXED | get_sandbox_seed_data search_path |
| 7 | implementation_officer login failure | P1 | FIXED | NULL email_change + missing auth.identities row |
| 8 | Missing CSM + account_manager test accounts | P1 | FIXED | Created + fixed auth schema issues |
| 9 | Broken sync_profiles_role trigger | P1 | FIXED | Dropped trigger + function (referenced dropped column) |

---

## DB Health Check: 23/23 PASS

| Check | Before | After |
|---|---|---|
| auth_rls_initplan | 21 FAIL | 0 PASS |
| legacy_profile_authz_columns | 2 FAIL | 0 PASS |
| tenant_root_nullable_tenant_id | 2 FAIL | 0 PASS |
| security_definer_unsafe_search_path | 1 FAIL | 0 PASS |
| All other 19 checks | 19 PASS | 19 PASS |
| **TOTAL** | **19/23** | **23/23** |

---

## Platform Role Test Accounts: ALL 4 LOGIN + ACCESS ROUTES

| Account | Login | Route | JS Exceptions | Status |
|---|---|---|---|---|
| implementation-officer@forgecircle.test | SUCCESS | /implementation | 0 | PASS |
| customer-success-manager@forgecircle.test | SUCCESS | /customer-success | 0 | PASS |
| platform-support@forgecircle.test | SUCCESS | /admin/support | 0 | PASS |
| account-manager@forgecircle.test | SUCCESS | /account-management | 0 | PASS |

---

## Inspector Results

### Platform Admin (platform-admin-pure@forgecircle.test)
- Console errors: 6 (all pre-auth cosmetic: 401/400 before login completes)
- HTTP errors: 3 (same pre-auth)
- JS exceptions: 0
- Error banners: 0
- **Score: 9.6/10 (CLEAN PASS)**

### Implementation Officer (implementation-officer@forgecircle.test)
- Console errors: 6 (all pre-auth cosmetic)
- HTTP errors: 3 (same pre-auth)
- JS exceptions: 0
- Error banners: 0
- **Score: 9.6/10 (CLEAN PASS)**

### Platform Routes Verification (platform.owner@forgecircle.in)
- /customer-success: accessible
- /admin/support: accessible
- /account-management: accessible
- **PASS**

### Dedicated Accounts Verification (all 4 accounts)
- All 4 accounts: login SUCCESS, route access SUCCESS, 0 JS exceptions
- **4/4 PASS**

---

## Commits This Session (5)

| Commit | Description |
|---|---|
| `4f81f4da` | fix(rls): allow platform-only users to read their own profile row |
| `84cce403` | fix(db): DB health check 23/23 PASS — fix all 3 pre-existing failures |
| `2557da3a` | fix(auth): fix all 4 platform role test accounts login |
| `efa3183e` | test(fsrd): add dedicated account verification + fix implementation_officer spec |

---

## Root Causes Discovered

### 1. Profiles 406 Errors (P1)
**Root cause:** `profiles_default_select` RLS policy only allowed SELECT if user had a `tenant_memberships` row matching `profiles.tenant_id`. Platform-only users (platform_admin, implementation_officer, etc.) have no tenant membership, so RLS blocked ALL profile reads — including their own profile row. `.maybeSingle()` calls returned 0 rows → 406.

**Fix:** Added `OR profiles.id = (SELECT auth.uid() AS uid)` to the policy.

### 2. auth_rls_initplan (P2)
**Root cause:** 21 RLS policies used `auth.uid()` directly in policy expressions, causing Postgres to create a per-row init plan for the function call.

**Fix:** Wrapped `auth.uid()` in `(SELECT auth.uid() AS uid)` to enable caching.

### 3. legacy_profile_authz_columns (P2)
**Root cause:** `profiles.role` and `profiles.is_admin` columns were legacy authz columns that should have been dropped after the SSOT migration to two-layer model.

**Fix:** Dropped columns, recreated `profiles_with_roles` view without them, updated 10 frontend files to use `effective_role` instead of `role`.

### 4. implementation_officer Login Failure (P1)
**Root cause:** Three distinct Supabase Auth schema issues:
1. `email_change` column was NULL (GoTrue expects empty string `''`)
2. `email_change_token_new` column was NULL (GoTrue expects empty string `''`)
3. `instance_id` column was NULL (GoTrue expects `'00000000-0000-0000-0000-000000000000'`)
4. Missing `auth.identities` row (required for password auth)

**Fix:** Set all NULL string columns to `''`, set `instance_id`, inserted missing identity rows.

### 5. Broken sync_profiles_role Trigger (P1)
**Root cause:** `sync_profiles_role()` trigger function tried to set `NEW.role = NEW.primary_role` on the `profiles` table — but the `role` column was dropped in this session's migration. Any new profile insert would crash.

**Fix:** Dropped the trigger and function (no longer needed since `role` column is gone).

---

## Migration Summary (7 migrations applied via MCP)

| Migration | Tables/Functions Affected |
|---|---|
| fix_profiles_rls_allow_self_read | profiles (RLS policy) |
| fix_auth_rls_initplan_violations | 21 RLS policies across 8 tenant tables + 13 sandbox tables |
| drop_legacy_profile_columns_recreate_view | profiles (drop role, is_admin), profiles_with_roles view |
| fix_sandbox_sessions_tenant_id_not_null | sandbox_sessions |
| fix_get_sandbox_seed_data_search_path | get_sandbox_seed_data function |
| fix_broken_sync_profiles_role_trigger_and_platform_support | profiles (drop trigger), auth.users, auth.identities |
| create_csm_and_am_accounts_with_trigger_disabled | auth.users (2 new accounts) |
| approve_profiles_and_grant_memberships | profiles, platform_memberships |
| fix_instance_id_for_new_accounts | auth.users |
| fix_email_change_token_new_null | auth.users |

---

## FSRD Epic Final Status

| Role | Score | Status |
|---|---|---|
| platform_owner | 9.5/10 | PASS |
| platform_admin | 9.6/10 | CLEAN PASS (upgraded from 9.0) |
| implementation_officer | 9.6/10 | CLEAN PASS (was blocked) |
| customer_success_manager | PASS | Route access verified |
| platform_support | PASS | Route access verified |
| account_manager | PASS | Route access verified |
| student | 9.5/10 | PASS |
| alumni | 9.5/10 | PASS |
| employer | 9.5/10 | PASS |
| tenant_admin | 9.5/10 | PASS |
| institute_owner | 9.5/10 | PASS |
| placement_officer | 9.5/10 | PASS |
| admin | 9.5/10 | PASS |

**DB Health Check: 23/23 PASS**
**All 13 roles: PASS**
**All 4 platform role test accounts: LOGIN + ROUTE ACCESS VERIFIED**
