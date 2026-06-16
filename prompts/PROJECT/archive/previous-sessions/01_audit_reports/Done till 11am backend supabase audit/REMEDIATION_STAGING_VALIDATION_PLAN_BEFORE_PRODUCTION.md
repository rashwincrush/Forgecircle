# REMEDIATION_STAGING_VALIDATION_PLAN_BEFORE_PRODUCTION

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Purpose:** Validate all patch migrations and Batch 1B in staging/local before production

---

## ENVIRONMENT VALIDATION

### 1. Confirm Staging Supabase Project Exists

| Check | How | Status |
|-------|-----|--------|
| Staging project URL | Check if `staging-*.supabase.co` or similar exists in team config | **UNKNOWN** |
| Local Supabase (Docker) | Check if `supabase start` works in project root | **UNKNOWN** |
| Migration replay from baseline | Check if all 230+ migrations can be applied to fresh database | **UNKNOWN** |
| Frontend `.env` staging support | Check if frontend can point to staging URL | **UNKNOWN** |

**Required Action:**
1. Run `supabase status` in project root to check local stack
2. Check team documentation for staging project URL
3. Verify `supabase/migrations` directory contains all historical migrations
4. Check if `NEXT_PUBLIC_SUPABASE_URL` or equivalent can be switched to staging

---

### 2. Confirm Test Users Exist

The `create_e2e_test_users()` and `create_e2e_test_profiles()` functions suggest test users exist. Verify:

| Role | Expected Email | Expected Profile Role |
|------|----------------|---------------------|
| Student | `e2e.student@forgecircle.test` | `student` |
| Alumni | `e2e.alumni@forgecircle.test` | `alumni` |
| Employer | `e2e.employer@forgecircle.test` | `employer` |
| Admin | `e2e.admin@forgecircle.test` | `admin` |
| Super Admin | `e2e.superadmin@forgecircle.test` | `super_admin` |
| Pending | `e2e.pending@forgecircle.test` | `student` (pending approval) |
| Rejected | `e2e.rejected@forgecircle.test` | `student` (rejected) |

**Verification Query:**
```sql
SELECT email, role, approval_status, is_admin
FROM public.profiles
WHERE email LIKE 'e2e.%@forgecircle.test'
ORDER BY email;
```

**Expected:** 7 rows with roles matching above.

---

## PATCH VALIDATION

### Patch 1: admin_update_profile_approval_temp (p_user_id overload)

**Migration:** `supabase/migrations/20260607_sec001_patch_guards.sql` (first function)

#### Blocked Cases

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 1 | Anon calls function | `supabase.rpc('admin_update_profile_approval_temp', {p_user_id: '...', p_status: 'approved', p_admin_id: '...'})` without auth | Error: "not_authenticated" |
| 2 | Normal user calls function | Authenticated as `e2e.student`, calls with own UUID as `p_admin_id` | Error: "admin_access_required" |
| 3 | Normal user spoofs admin UUID | Authenticated as `e2e.student`, calls with `e2e.admin` UUID as `p_admin_id` | Error: "unauthorized_admin_identity_mismatch" |
| 4 | Admin passes wrong p_admin_id | Authenticated as `e2e.admin`, passes `e2e.superadmin` UUID as `p_admin_id` | Error: "unauthorized_admin_identity_mismatch" |

#### Allowed Cases

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 5 | Admin approves with own UUID | Authenticated as `e2e.admin`, passes own UUID as `p_admin_id` | Success: profile approved |
| 6 | Super admin approves with own UUID | Authenticated as `e2e.superadmin`, passes own UUID as `p_admin_id` | Success: profile approved |
| 7 | Admin rejects with own UUID | Authenticated as `e2e.admin`, passes own UUID, p_status='rejected' | Success: profile rejected |

---

### Patch 2: admin_update_profile_approval_temp (p_profile_id overload)

**Migration:** `supabase/migrations/20260607_sec001_patch_guards.sql` (second function)

#### Blocked Cases

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 8 | Anon calls function | Without auth | Error: "not_authenticated" |
| 9 | Normal user approves profile | Authenticated as `e2e.student` | Error: "admin_access_required" |
| 10 | Normal user rejects profile | Authenticated as `e2e.alumni` | Error: "admin_access_required" |

#### Allowed Cases

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 11 | Admin approves profile | Authenticated as `e2e.admin`, p_decision='approve' | Success: profile approved, reviewer = admin UUID |
| 12 | Super admin rejects profile | Authenticated as `e2e.superadmin`, p_decision='reject' | Success: profile rejected, reviewer = superadmin UUID |
| 13 | Reviewer is auth.uid() | Check `verification_reviewed_by` in profiles table | Equals `auth.uid()`, NOT hardcoded UUID |

#### Regression Test

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 14 | Hardcoded UUID removed | `SELECT proname, prosrc FROM pg_proc WHERE proname = 'admin_update_profile_approval_temp'` | No occurrence of `9909883e-737a-4144-be21-2f07d1cd1535` |

---

### Patch 3: admin_delete_group_post

**Migration:** `supabase/migrations/20260607_sec001_patch_admin_delete_group_post_guard.sql`

#### Blocked Cases

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 15 | Anon calls function | Without auth | Error: "Not authenticated" |
| 16 | Normal user deletes post | Authenticated as `e2e.student`, own UUID as p_admin_id | Error: "Only platform admins or group admins can delete posts" |
| 17 | Normal user spoofs group admin | Authenticated as `e2e.student`, passes group admin UUID as p_admin_id | Error: "Unauthorized: admin identity mismatch" |
| 18 | Unrelated group member deletes | Authenticated as member of Group A, deletes post in Group B | Error: "Only platform admins or group admins can delete posts" |

#### Allowed Cases

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 19 | Platform admin deletes any post | Authenticated as `e2e.admin`, deletes post in any group | Success: post soft-deleted |
| 20 | Super admin deletes any post | Authenticated as `e2e.superadmin`, deletes post in any group | Success: post soft-deleted |
| 21 | Group owner deletes own group post | Authenticated as group owner, deletes post in their group | Success: post soft-deleted |
| 22 | Group admin deletes own group post | Authenticated as group admin (`role='admin'` in group_memberships), deletes post in their group | Success: post soft-deleted |

---

### Patch 4: SEC-002 Corrective Search Path Hardening

**Migration:** `supabase/migrations/20260607_sec002_corrective_harden_missed_search_paths.sql`

**Validation Query:**
```sql
SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) as args,
  p.proconfig
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'create_e2e_test_users',
    'create_e2e_test_profiles',
    'admin_update_profile_approval_temp'
  )
ORDER BY p.proname, args;
```

**Expected Results:**

| Function | Overload | Expected proconfig |
|----------|----------|-------------------|
| `create_e2e_test_users` | `()` | `["search_path=public, pg_temp"]` |
| `create_e2e_test_profiles` | `()` | `["search_path=public, pg_temp"]` |
| `create_e2e_test_profiles` | `(p_count integer)` | `["search_path=public, pg_temp"]` (already hardened) |
| `admin_update_profile_approval_temp` | `(p_profile_id, p_decision, p_notes)` | `["search_path=public, pg_temp"]` |
| `admin_update_profile_approval_temp` | `(p_user_id, p_status, p_admin_id)` | `["search_path=public, pg_temp"]` (already hardened) |

**Security Advisor Check:**
```
Run get_advisors(type: 'security')
Expected: No function_search_path_mutable entries for the 3 patched overloads
```

---

## BATCH 1B VALIDATION

**Prerequisite:** All 4 patches validated and passing.

**Migration:** `supabase/migrations/20260607_sec001_batch_1b_revoke_anon_admin_security_functions.sql`

### Blocked Cases (Anon)

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 23 | Anon calls admin_approve_user | `supabase.rpc('admin_approve_user_with_notification', {...})` without auth | Error or no result (function not callable by anon) |
| 24 | Anon calls admin_block_user | Without auth | Error or no result |
| 25 | Anon calls admin_delete_event | Without auth | Error or no result |
| 26 | Anon calls admin_delete_job | Without auth | Error or no result |
| 27 | Anon calls admin_delete_group_post | Without auth | Error or no result |
| 28 | Anon calls admin_update_user_role | Without auth | Error or no result |
| 29 | Anon calls get_admin_user_grid | Without auth | Error or no result |
| 30 | Anon calls admin_pending_counts | Without auth | Error or no result |
| 31 | Anon calls admin_pending_feed | Without auth | Error or no result |

### Blocked Cases (Normal Authenticated User)

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 32 | Student calls admin_approve_user | Authenticated as `e2e.student` | Guard returns error (not admin) |
| 33 | Alumni calls admin_block_user | Authenticated as `e2e.alumni` | Guard returns error (not admin) |
| 34 | Employer calls admin_delete_job | Authenticated as `e2e.employer` | Guard returns error (not admin) |

### Allowed Cases (Admin Workflows)

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 35 | Admin approves pending user | Authenticated as `e2e.admin`, calls `admin_approve_user_with_notification` with e2e.pending user_id | Success: user approved |
| 36 | Admin blocks active user | Authenticated as `e2e.admin`, calls `admin_block_user` with e2e.student user_id | Success: user blocked |
| 37 | Admin counts pending profiles | Authenticated as `e2e.admin`, calls `admin_count_profiles_for_approval` | Returns count > 0 |
| 38 | Admin lists pending profiles | Authenticated as `e2e.admin`, calls `admin_list_profiles_for_approval` | Returns list with pending profiles |
| 39 | Admin deletes event | Authenticated as `e2e.admin`, calls `admin_delete_event` | Success: event deleted |
| 40 | Admin deletes job | Authenticated as `e2e.admin`, calls `admin_delete_job` | Success: job deleted |
| 41 | Admin updates user role | Authenticated as `e2e.admin`, calls `admin_update_user_role` | Success: role updated |
| 42 | Admin views dashboard | Authenticated as `e2e.admin`, calls `get_admin_user_grid` | Returns user grid data |
| 43 | Admin gets pending counts | Authenticated as `e2e.admin`, calls `admin_pending_counts` | Returns pending counts |
| 44 | Admin gets pending feed | Authenticated as `e2e.admin`, calls `admin_pending_feed` | Returns pending feed |

### Allowed Cases (Super Admin Workflows)

| # | Test Case | Method | Expected Result |
|---|-----------|--------|-----------------|
| 45 | Super admin assigns super_admin role | Authenticated as `e2e.superadmin`, calls `admin_update_user_role` to grant super_admin | Success: role updated |
| 46 | Super admin deletes any event | Authenticated as `e2e.superadmin`, calls `admin_delete_event` | Success: event deleted |

---

## REQUIRED OUTPUT AFTER VALIDATION

Create: `REMEDIATION_STAGING_TEST_RESULTS.md`

Include:

| # | Test | Environment | Status | Evidence |
|---|------|-------------|--------|----------|
| ... | ... | staging / local | PASS / FAIL | Screenshot / query result |

Only after ALL tests PASS in staging/local should production approval be requested.

---

## VALIDATION DECISION TREE

```
Start
  |
  v
Environment exists? (staging or local)
  |-- NO --> Create local Supabase stack (supabase start)
  |-- YES --> Continue
  |
  v
Test users exist?
  |-- NO --> Run create_e2e_test_users() + create_e2e_test_profiles()
  |-- YES --> Continue
  |
  v
Apply Patch 4 (SEC-002)
  |
  v
Verify search_path hardened? --> Query proconfig
  |-- FAIL --> Debug, fix, retry
  |-- PASS --> Continue
  |
  v
Apply Patches 1-3 (SEC-001)
  |
  v
Run all blocked-case tests (1-18)
  |-- ANY FAIL --> Debug, fix, rollback, retry
  |-- ALL PASS --> Continue
  |
  v
Run all allowed-case tests (5-22)
  |-- ANY FAIL --> Debug, fix, rollback, retry
  |-- ALL PASS --> Continue
  |
  v
Apply Batch 1B
  |
  v
Run all Batch 1B blocked-case tests (23-34)
  |-- ANY FAIL --> Rollback Batch 1B, debug, retry
  |-- ALL PASS --> Continue
  |
  v
Run all Batch 1B allowed-case tests (35-46)
  |-- ANY FAIL --> Rollback Batch 1B, debug, retry
  |-- ALL PASS --> Continue
  |
  v
Create REMEDIATION_STAGING_TEST_RESULTS.md
  |
  v
Request production approval
```

---

**Status:** VALIDATION PLAN DRAFTED, NO TESTS RUN
**Next Action:** Set up staging/local environment and execute validation plan
