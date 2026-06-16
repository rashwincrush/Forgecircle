# REMEDIATION_SEC001_PRE_BATCH_1B_PATCH_SET

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Purpose:** All patches that must be validated before Batch 1B can be approved

---

## PATCH SUMMARY TABLE

| # | Patch | Function(s) | Problem | Migration File | Rollback File | Applied? | Safe For Staging? | Safe For Production? |
|---|-------|-------------|---------|---------------|---------------|----------|-------------------|----------------------|
| 1 | admin_update_profile_approval_temp (p_user_id overload) | `admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid)` | **UNSAFE_SPOOFABLE_GUARD**: Accepts `p_admin_id` and checks if that user is admin, but NEVER verifies `auth.uid() == p_admin_id`. Any authenticated user can pass an admin's UUID to approve/reject profiles. | `supabase/migrations/20260607_sec001_patch_guards.sql` | `supabase/migrations/20260607_sec001_patch_guards_rollback.sql` | **NO** | **YES** (after admin approval workflow test) | **NO** (must validate in staging first) |
| 2 | admin_update_profile_approval_temp (p_profile_id overload) | `admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)` | **NO_GUARD_FOUND**: No authentication or authorization check at all. Hardcodes reviewer UUID `9909883e-737a-4144-be21-2f07d1cd1535`. Any authenticated user can approve/reject profiles. Also has mutable search_path. | `supabase/migrations/20260607_sec001_patch_guards.sql` (same file as patch #1) | `supabase/migrations/20260607_sec001_patch_guards_rollback.sql` | **NO** | **YES** (after admin approval workflow test) | **NO** (must validate in staging first) |
| 3 | admin_delete_group_post | `admin_delete_group_post(p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid)` | **UNSAFE_SPOOFABLE_GUARD**: Uses `coalesce(p_admin_id, auth.uid())` without verifying `auth.uid() == p_admin_id`. Any authenticated user can pass a group admin's UUID to delete posts. | `supabase/migrations/20260607_sec001_patch_admin_delete_group_post_guard.sql` | `supabase/migrations/20260607_sec001_patch_admin_delete_group_post_guard_rollback.sql` | **NO** | **YES** (after group admin workflow test) | **NO** (must validate in staging first) |
| 4 | SEC-002 missed search_path overloads | `create_e2e_test_users()`, `create_e2e_test_profiles()`, `admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)` | **Mutable search_path**: 3 overloads were missed by previous migrations. `proconfig` is null (no search_path set). Advisor still flags as `function_search_path_mutable`. | `supabase/migrations/20260607_sec002_corrective_harden_missed_search_paths.sql` | `supabase/migrations/20260607_sec002_corrective_harden_missed_search_paths_rollback.sql` | **NO** | **YES** (low risk, additive hardening) | **YES** (low risk, but still validate in staging) |

---

## PATCH DEPENDENCIES

```
Patch 4 (SEC-002) can be applied independently.
Patches 1, 2, 3 (SEC-001) should be applied together.
Batch 1B should only be applied AFTER Patches 1, 2, 3, 4 are validated.
```

---

## PATCH 1 DETAILS: admin_update_profile_approval_temp (p_user_id overload)

**Migration File:** `supabase/migrations/20260607_sec001_patch_guards.sql` (first function in file)

**Changes:**
- Added `IF auth.uid() IS NULL THEN RAISE EXCEPTION 'not_authenticated'; END IF;`
- Added `IF auth.uid() <> p_admin_id THEN RAISE EXCEPTION 'unauthorized_admin_identity_mismatch'; END IF;`
- Added explicit admin role check using `auth.uid()` (not `p_admin_id`)
- Preserved existing UPDATE behavior
- Set `search_path = 'public', 'pg_temp'`

**Before (vulnerable):**
```sql
SELECT EXISTS (
  SELECT 1 FROM public.profiles WHERE id = p_admin_id AND role IN ('admin', 'super_admin')
) INTO v_is_admin;
-- NEVER checks auth.uid()
```

**After (safe):**
```sql
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'not_authenticated'; END IF;
IF auth.uid() <> p_admin_id THEN RAISE EXCEPTION 'unauthorized_admin_identity_mismatch'; END IF;
SELECT EXISTS (
  SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin', 'super_admin')
) INTO v_is_admin;
```

---

## PATCH 2 DETAILS: admin_update_profile_approval_temp (p_profile_id overload)

**Migration File:** `supabase/migrations/20260607_sec001_patch_guards.sql` (second function in file)

**Changes:**
- Added `IF auth.uid() IS NULL THEN RAISE EXCEPTION 'not_authenticated'; END IF;`
- Added `IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin_access_required'; END IF;`
- Replaced hardcoded reviewer UUID `9909883e-737a-4144-be21-2f07d1cd1535` with `v_admin_id` (which is `auth.uid()`)
- Preserved existing decision validation (`approve`/`reject`)
- Set `search_path = 'public', 'pg_temp'`

**Before (vulnerable):**
```sql
-- No auth check at all
verification_reviewed_by = '9909883e-737a-4144-be21-2f07d1cd1535',
```

**After (safe):**
```sql
v_admin_id uuid := auth.uid();
IF v_admin_id IS NULL THEN RAISE EXCEPTION 'not_authenticated'; END IF;
IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin_access_required'; END IF;
verification_reviewed_by = v_admin_id,
```

---

## PATCH 3 DETAILS: admin_delete_group_post

**Migration File:** `supabase/migrations/20260607_sec001_patch_admin_delete_group_post_guard.sql`

**Changes:**
- Added `IF p_admin_id IS NOT NULL AND p_admin_id <> auth.uid() THEN ... END IF;` (prevent spoofing)
- Changed admin check to use `auth.uid()` exclusively (never `p_admin_id`)
- Added platform admin check (`profiles.role IN ('admin', 'super_admin')`)
- Added group admin check using `auth.uid()` with `group_memberships.role IN ('owner', 'admin')`
- Preserved existing soft-delete + audit logging behavior
- Set `search_path = 'public', 'pg_temp'`

**Before (vulnerable):**
```sql
v_admin_id := coalesce(p_admin_id, auth.uid());
select exists (
  select 1 from public.group_memberships
  where group_id = v_group_id and user_id = v_admin_id and role = 'admin' and status = 'approved'
) into v_is_admin;
```

**After (safe):**
```sql
if p_admin_id is not null and p_admin_id <> auth.uid() then
  return jsonb_build_object('success', false, 'error', 'Unauthorized: admin identity mismatch');
end if;

select exists (
  select 1 from public.profiles where id = auth.uid() and role in ('admin', 'super_admin')
) into v_is_platform_admin;

if v_is_platform_admin then v_is_admin := true;
else
  select exists (
    select 1 from public.group_memberships
    where group_id = v_group_id and user_id = auth.uid()
      and role in ('owner', 'admin') and status = 'approved'
  ) into v_is_admin;
end if;
```

---

## PATCH 4 DETAILS: SEC-002 Corrective Search Path Hardening

**Migration File:** `supabase/migrations/20260607_sec002_corrective_harden_missed_search_paths.sql`

**Changes:**
- `ALTER FUNCTION public.create_e2e_test_users() SET search_path = 'public', 'pg_temp';`
- `ALTER FUNCTION public.create_e2e_test_profiles() SET search_path = 'public', 'pg_temp';`
- `ALTER FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text) SET search_path = 'public', 'pg_temp';`

**Risk Level:** LOW — These are additive hardening changes. They don't change function behavior, only prevent search_path injection.

---

## VALIDATION ORDER

```
Step 1: Apply Patch 4 (SEC-002) in staging/local
  -> Verify: SELECT proconfig FROM pg_proc WHERE proname IN (...)
  -> Expected: All 3 overloads show search_path=public, pg_temp

Step 2: Apply Patches 1-3 (SEC-001) in staging/local
  -> Test: anon cannot execute any of the 3 functions
  -> Test: normal authenticated user cannot execute any of the 3 functions
  -> Test: admin can execute all 3 functions with correct parameters
  -> Test: super_admin can execute all 3 functions with correct parameters
  -> Test: group admin can execute admin_delete_group_post for their group

Step 3: Apply Batch 1B in staging/local
  -> Test: anon cannot execute any of the 38 admin functions
  -> Test: admin workflows still function correctly
  -> Test: super_admin workflows still function correctly
  -> Test: user approval/rejection works
  -> Test: job/event/group moderation works

Step 4: Request production approval
```

---

## BLOCKER SUMMARY

| Blocker | Severity | Resolution Required |
|---------|----------|---------------------|
| Patch 1 not validated | CRITICAL | Apply to staging, test admin approval workflow |
| Patch 2 not validated | CRITICAL | Apply to staging, test admin approval workflow |
| Patch 3 not validated | HIGH | Apply to staging, test group admin + platform admin workflows |
| Patch 4 not validated | MEDIUM | Apply to staging, verify search_path hardened |
| Batch 1B not validated | CRITICAL | Apply to staging only after patches 1-4 pass |

---

**Status:** 4 PATCHES DRAFTED, NONE APPLIED
**Next Action:** Staging/local validation of all 4 patches before Batch 1B approval
