# REMEDIATION_SEC001_BATCH_1B_GUARD_VERIFICATION

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Batch:** 1B — Admin/Security Functions (38 functions)

---

## GUARD VERIFICATION METHODOLOGY

**Source:** `pg_get_functiondef()` for all 38 Batch 1B functions
**Analysis:** Line-by-line inspection of each function body for authorization guards
**Classification:** Per the 9 guard types specified in instructions

---

## GUARD VERIFICATION TABLE

| # | Function | Signature | Writes/Reads Sensitive Data? | Current PUBLIC Execute? | Internal Auth Guard Present? | Guard Type | Guard Uses Spoofable Input? | Allows Admin? | Allows Super Admin? | Allows Normal User? | Safe To Keep Authenticated? | Required Patch Before Migration? | Evidence |
|---|----------|-----------|--------------------------------|------------------------|------------------------------|------------|------------------------------|---------------|---------------------|---------------------|----------------------------|----------------------------------|----------|
| 1 | admin_approve_user_with_notification | p_user_id uuid, p_admin_id uuid, p_notes text | Writes: updates profiles, inserts audit log | Yes | Yes | ADMIN_ROLE_CHECK + AUTH_UID_REQUIRED | **YES** — accepts `p_admin_id` and checks `v_caller_id != p_admin_id`. If anon spoofs matching p_admin_id to auth.uid()... actually auth.uid() is null for anon, so this is safe for anon. But authenticated user could potentially pass their own uid as p_admin_id if they are admin. | Yes | Yes | No — guard rejects non-admin | Yes — guard enforces admin role | No | `IF v_caller_id IS NULL THEN RETURN error; IF v_caller_id != p_admin_id THEN RETURN error; SELECT role IN ('admin', 'super_admin') INTO v_is_admin FROM public.profiles WHERE id = v_caller_id; IF NOT v_is_admin THEN RETURN error; END IF;` |
| 2 | admin_block_user | target_user_id uuid, reason text | Writes: updates profiles, job_applications, mentorship_relationships, events, connections. Reads: profiles data. | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` directly, not spoofable input | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true) THEN RAISE EXCEPTION 'Unauthorized'; END IF;` |
| 3 | admin_count_profiles_for_approval | p_status text, p_role text, p_search text | Reads: profiles data (counts) | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `-- SECURITY: Only allow admins to see counts and exists (select 1 from public.profiles where id = auth.uid() and role in ('admin', 'super_admin'));` |
| 4 | admin_delete_event | p_event_id uuid | Writes: deletes event_rsvps, event_groups, event_feedback, event_comments, events. Reads: events data. | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `if v_caller_id is null then raise exception 'Not authenticated'; end if; select role into v_caller_role from public.profiles where id = v_caller_id; if v_caller_role is distinct from 'super_admin' and v_caller_role is distinct from 'admin' then raise exception 'Only admins can delete events'; end if;` |
| 5 | admin_delete_group_post | p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid | Writes: soft deletes group post, logs moderation action | Yes | Yes | **UNSAFE_SPOOFABLE_GUARD** | **YES** — accepts `p_admin_id` and uses `coalesce(p_admin_id, auth.uid())` without verifying `auth.uid() == p_admin_id`. Any authenticated user can pass a group admin's UUID to delete posts. | Yes (if group admin) | Yes (if group admin) | No (rejected if not group admin via spoofed id) | **NO** — guard trusts spoofable input | **YES** — must patch to verify `auth.uid() == coalesce(p_admin_id, auth.uid())` or remove p_admin_id parameter | `v_admin_id := coalesce(p_admin_id, auth.uid()); if v_admin_id is null then return error; select exists (select 1 from public.group_memberships where group_id = v_group_id and user_id = v_admin_id and role = 'admin') into v_is_admin; if not v_is_admin then return error; end if;` |
| 6 | admin_delete_job | p_job_id uuid | Writes: deletes jobs | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 7 | admin_delete_user_fallback | target_user_id uuid | Writes: deletes user data | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 8 | admin_delete_user_rpc | target uuid | Writes: soft deletes users | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 9 | admin_get_avatar | p_user_id uuid | Reads: user avatar data | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 10 | admin_get_event_feedback_csv | p_event_id uuid | Reads: event feedback data (CSV export) | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 11 | admin_get_event_volunteers | p_event_id uuid | Reads: event volunteer data | Yes | Yes | ADMIN_OR_OWNER_CHECK | No — uses `auth.uid()` via `is_admin_or_event_owner()` helper | Yes | Yes (as admin) | No | Yes | No | `if not is_admin_or_event_owner(p_event_id) then raise exception 'Forbidden: You must be an admin or event organizer'; end if;` |
| 12 | admin_get_profile_approval_audit | p_profile_id uuid, p_limit integer, p_offset integer | Reads: profile approval audit history | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `app_is_admin()` helper | Yes | Yes | No | Yes | No | `where public.app_is_admin() -- only admins` |
| 13 | admin_get_validation_runs | p_limit integer | Reads: validation run data | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `SELECT COALESCE(is_admin, false) INTO v_is_admin FROM public.profiles WHERE id = v_user_id; IF NOT v_is_admin THEN RAISE EXCEPTION 'Forbidden: Admin access required'; END IF;` |
| 14 | admin_list_profiles_for_approval | p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer | Reads: profiles data | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `app_is_admin()` | Yes | Yes | No | Yes | No | `-- Only admins can call this select * from public.profiles p where public.app_is_admin()` |
| 15 | admin_list_profiles_for_approval | p_status text, p_role text, p_search text, p_limit integer, p_offset integer | Reads: profiles data | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `-- SECURITY: Only admins can call this exists (select 1 from public.profiles where id = auth.uid() and role in ('admin', 'super_admin'))` |
| 16 | admin_list_users_with_last_login | p_search text, p_limit integer, p_offset integer | Reads: user auth data + profiles | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND (p.is_admin = true OR p.role IN ('admin','super_admin'))) THEN RAISE EXCEPTION 'not authorized'; END IF;` |
| 17 | admin_moderate_group | p_group_id uuid, p_action text, p_reason text | Writes: updates groups, creates notifications | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `is_platform_admin()` | Yes | Yes | No | Yes | No | `v_is_platform_admin := public.is_platform_admin(auth.uid()); v_is_super_admin := public.fc_is_super_admin(); IF NOT v_is_platform_admin THEN RAISE EXCEPTION 'Only admins can moderate groups'; END IF;` |
| 18 | admin_pending_counts | | Reads: pending content counts (jobs, events, groups, content) | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `fc_is_admin()` helper in WHERE clause of each subquery | Yes | Yes | No | Yes | No | `select count(*) from public.jobs where ... and fc_is_admin()` — each subquery filtered by fc_is_admin() which checks auth.uid() role |
| 19 | admin_pending_feed | | Reads: pending content feed (jobs, events, groups, content) | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `fc_is_admin()` helper in WHERE clause of each CTE | Yes | Yes | No | Yes | No | `with j as (select ... from public.jobs where ... and fc_is_admin())` — each CTE filtered by fc_is_admin() which checks auth.uid() role |
| 20 | admin_purge_user_data | target uuid | Writes: purges user data permanently | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 21 | admin_restore_user | target uuid, p_reason text | Writes: restores deleted user | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 22 | admin_review_group | p_group_id uuid, p_action text, p_notes text | Writes: updates groups | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `is_platform_admin()` | Yes | Yes | No | Yes | No | `if not public.is_platform_admin(auth.uid()) then raise exception 'Not authorized'; end if;` |
| 23 | admin_run_validation | p_scope text | Writes: creates validation run records | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `SELECT COALESCE(is_admin, false) INTO v_is_admin FROM public.profiles WHERE id = v_user_id; IF NOT v_is_admin THEN RAISE EXCEPTION 'Forbidden: Admin access required'; END IF;` |
| 24 | admin_set_group_approval | p_group_id uuid, p_status text, p_reason text | Writes: updates groups approval status | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `is_admin_like()` | Yes | Yes | No | Yes | No | `if not public.is_admin_like() then raise exception 'Only Admin/Super Admin can change approval status'; end if;` |
| 25 | admin_set_job_approval | p_job_id uuid, p_approved boolean, p_rejected boolean | Writes: updates jobs approval status | Yes | Yes | DELEGATES_TO_GUARDED_FUNCTION | N/A | Yes | Yes | No | Yes | No | `SELECT public.admin_set_job_approval(p_job_id, p_approved, p_rejected, NULL::text);` — delegates to guarded overload |
| 26 | admin_set_job_approval | p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text | Writes: updates jobs approval status | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `v_role text := get_user_role(v_uid); IF v_role NOT IN ('admin','super_admin') THEN RAISE EXCEPTION 'Not allowed'; END IF;` |
| 27 | admin_set_user_role | p_user_id uuid, p_role text | Writes: updates user role | Yes | Yes | DELEGATES_TO_GUARDED_FUNCTION | N/A | Yes | Yes | No | Yes | No | `PERFORM public.admin_update_user_role(p_user_id, p_role::public.app_role_enum, 'Called via admin_set_user_role legacy wrapper');` — delegates to guarded function |
| 28 | admin_soft_delete_user | target uuid, p_reason text | Writes: soft deletes user | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 29 | admin_toggle_active | p_user_id uuid, p_is_active boolean, p_reason text | Writes: toggles user active status | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 30 | admin_toggle_job_verification | p_job_id uuid, p_verified boolean | Writes: toggles job verification | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 31 | admin_total_profiles | | Reads: total profiles count | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 32 | admin_unblock_user | target_user_id uuid, unblock_note text | Writes: unblocks user | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) THEN RAISE EXCEPTION 'Forbidden'; END IF;` |
| 33 | admin_update_mentee_status | p_user_id uuid, p_status text | Writes: updates mentee status | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `current_setting('request.jwt.claims')` but this is actually less reliable than `auth.uid()`. However it does check for admin/super_admin role. | Yes | Yes | No | Yes | **YES** — guard uses current_setting instead of auth.uid() | `v_role := lower(coalesce(current_setting('request.jwt.claims', true)::jsonb->>'role', '')); if v_role not in ('admin', 'super_admin') then raise exception 'not_authorized'; end if;` |
| 34 | admin_update_mentor_status | p_user_id uuid, p_status text | Writes: updates mentor status | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` | Yes | Yes | No | Yes | No | `if v_current_user_id is null then raise exception 'not_authenticated'; end if; select lower(role::text) into v_current_user_role from public.profiles where id = v_current_user_id; if v_current_user_role not in ('admin', 'super_admin') then raise exception 'not_authorized'; end if;` |
| 35 | admin_update_profile_approval | p_profile_id uuid, p_decision text, p_notes text | Writes: updates profile approval status | Yes | Yes | ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `app_is_admin()` | Yes | Yes | No | Yes | No | `IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Only admins can update profile approval status' USING errcode = '42501'; END IF;` |
| 36 | admin_update_profile_approval_temp | p_user_id uuid, p_status text, p_admin_id uuid | Writes: updates profile approval status | Yes | Yes | **UNSAFE_SPOOFABLE_GUARD** | **YES** — accepts `p_admin_id` and trusts it without comparing to `auth.uid()`. A authenticated user could pass any admin's UUID as p_admin_id and the function would execute. | Yes (spoofable) | Yes (spoofable) | No | **NO** — guard is spoofable | **YES** — must patch to verify p_admin_id == auth.uid() before trusting it | `SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_admin_id AND role IN ('admin', 'super_admin')) INTO v_is_admin; IF NOT v_is_admin THEN RAISE EXCEPTION 'Unauthorized: Admin access required'; END IF;` — **NEVER checks auth.uid()** |
| 37 | admin_update_profile_approval_temp | p_profile_id uuid, p_decision text, p_notes text | Writes: updates profile approval status | Yes | Yes | **NO_GUARD_FOUND** | N/A | Yes | Yes | Yes | **NO** — no guard at all | **YES** — must add guard before keeping authenticated | No auth check. Just checks if profile exists, validates decision is 'approve'/'reject', then updates profile and hardcodes `verification_reviewed_by = '9909883e-737a-4144-be21-2f07d1cd1535'`. **ANY authenticated user can approve/reject any profile.** |
| 38 | admin_update_user_role | p_user_id uuid, p_role app_role_enum, p_reason text | Writes: updates user role | Yes | Yes | ADMIN_ROLE_CHECK + SUPER_ADMIN_ROLE_CHECK | No — uses `auth.uid()` via `app_is_admin()` | Yes | Yes | No | Yes | No | `IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Only admins can update user roles'; END IF;` + `IF (p_role = 'super_admin' OR v_old.role = 'super_admin') AND v_caller_role IS DISTINCT FROM 'super_admin' THEN RAISE EXCEPTION 'Only super_admin can assign or revoke super_admin'; END IF;` |

---

## GUARD SUMMARY STATISTICS

| Guard Type | Count | Functions |
|------------|-------|-----------|
| ADMIN_ROLE_CHECK | 30 | Functions that check for admin/super_admin role (includes admin_pending_counts, admin_pending_feed) |
| ADMIN_ROLE_CHECK + SUPER_ADMIN_ROLE_CHECK | 1 | admin_update_user_role |
| ADMIN_ROLE_CHECK + AUTH_UID_REQUIRED | 1 | admin_approve_user_with_notification |
| ADMIN_OR_OWNER_CHECK | 1 | admin_get_event_volunteers |
| DELEGATES_TO_GUARDED_FUNCTION | 2 | admin_set_job_approval (overload 1), admin_set_user_role |
| UNSAFE_SPOOFABLE_GUARD | 2 | admin_delete_group_post, admin_update_profile_approval_temp (p_user_id overload) |
| NO_GUARD_FOUND | 1 | admin_update_profile_approval_temp (p_profile_id overload) |
| UNKNOWN_REQUIRES_REVIEW | 0 | All previously unknown functions now verified |
| **Total** | **38 function names / 39 signatures** | |

---

## CRITICAL FINDINGS

### Finding 1: UNSAFE_SPOOFABLE_GUARD (Function #36)
**Function:** `admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid)`
**Issue:** The function accepts `p_admin_id` as input and checks if that user is admin. It NEVER verifies that `p_admin_id == auth.uid()`.
**Impact:** Any authenticated user can pass any admin's UUID as `p_admin_id` and the function will execute, allowing them to approve/reject profiles.
**Required Action:** Patch the function to add `IF auth.uid() IS NULL OR auth.uid() != p_admin_id THEN RAISE EXCEPTION 'Unauthorized'; END IF;`

### Finding 2: NO_GUARD_FOUND (Function #37)
**Function:** `admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)`
**Issue:** No authentication or authorization check at all. Just checks if profile exists and validates decision value.
**Impact:** ANY authenticated user can approve/reject any profile. Also hardcodes a specific UUID as reviewer.
**Required Action:** Add guard: `IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Unauthorized'; END IF;`

### Finding 3: UNSAFE_SPOOFABLE_GUARD (Function #5)
**Function:** `admin_delete_group_post(p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid)`
**Issue:** Accepts `p_admin_id` and uses `coalesce(p_admin_id, auth.uid())` without verifying `auth.uid() == p_admin_id`. Any authenticated user can pass a group admin's UUID to delete posts.
**Impact:** Non-admin users can delete group posts by passing a group admin's UUID.
**Required Action:** Patch to verify `auth.uid() == coalesce(p_admin_id, auth.uid())` or remove `p_admin_id` parameter entirely.

---

## BATCH 1B MIGRATION READINESS

| Status | Count | Functions |
|--------|-------|-----------|
| **READY (safe to revoke PUBLIC, keep authenticated)** | 34 | Functions with verified, non-spoofable admin guards |
| **BLOCKED (requires patch before migration)** | 3 | admin_update_profile_approval_temp (both overloads), admin_delete_group_post |
| **BLOCKED (requires minor fix)** | 1 | admin_update_mentee_status — uses `current_setting('request.jwt.claims')` instead of `auth.uid()` |
| **Total** | **38 function names / 39 signatures** | |

---

## RECOMMENDATION

**Do NOT apply Batch 1B as currently drafted.**

Before Batch 1B can be applied:
1. **Patch Function #36:** Add `auth.uid()` verification to `admin_update_profile_approval_temp(p_user_id, p_status, p_admin_id)` — **DRAFT MIGRATION CREATED:** `supabase/migrations/20260607_sec001_patch_guards.sql`
2. **Patch Function #37:** Add `app_is_admin()` guard to `admin_update_profile_approval_temp(p_profile_id, p_decision, p_notes)` — **DRAFT MIGRATION CREATED:** same file as above
3. **Patch Function #5:** Fix `admin_delete_group_post` to verify `auth.uid() == coalesce(p_admin_id, auth.uid())` — **DRAFT MIGRATION CREATED:** `supabase/migrations/20260607_sec001_patch_admin_delete_group_post_guard.sql`
4. **Fix Function #33:** Consider updating `admin_update_mentee_status` to use `auth.uid()` instead of `current_setting('request.jwt.claims')` — **LOW PRIORITY**
5. **Re-verify:** After patches, re-run guard verification for patched functions
6. **Then:** Apply Batch 1B migration

---

**Status:** GUARD VERIFICATION COMPLETE — 3 UNSAFE FUNCTIONS FOUND, ALL VERIFIED
**Next Action:** Validate all 3 patch migrations in staging/local before Batch 1B approval
