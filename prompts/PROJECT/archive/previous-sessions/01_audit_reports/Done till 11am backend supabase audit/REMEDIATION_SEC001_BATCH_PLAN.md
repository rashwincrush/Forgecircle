# REMEDIATION_SEC001_BATCH_PLAN

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Total Anon-Executable SECURITY DEFINER Functions:** 503

---

## BATCH STRATEGY OVERVIEW

**Core Principle:** Do not apply broad 469-function revocation.
**Approach:** Categorize into 6 batches, apply iteratively with verification after each.
**Approval Gate:** Human approval required before applying each batch.

---

## BATCH EXECUTION ORDER

| Batch | Category | Functions | Risk Level | Priority | Status |
|-------|----------|-----------|------------|----------|--------|
| 1B | Admin/Security | 38 | CRITICAL | 1 | **BLOCKED_PENDING_3_PATCHES_AND_SEC002** |
| 1C | Trigger-only | 56 | LOW | 2 | Planned |
| 1D | Test/Dev/Utility | 3 | LOW | 3 | Planned |
| 1E | User Write | 66 | HIGH | 4 | Planned |
| 1F | Helper/RLS | 48 | MEDIUM | 5 | Planned |
| 1G | Public Read + Unknown | 292 | MEDIUM/UNKNOWN | 6 | Planned |

---

## BATCH 1B — ADMIN/SECURITY FUNCTIONS

**Status:** BLOCKED_PENDING_3_PATCHES_AND_SEC002
**Why Blocked:** 3 functions have unsafe guards that must be patched before Batch 1B can safely revoke PUBLIC execute:
1. `admin_update_profile_approval_temp(p_user_id, p_status, p_admin_id)` — UNSAFE_SPOOFABLE_GUARD
2. `admin_update_profile_approval_temp(p_profile_id, p_decision, p_notes)` — NO_GUARD_FOUND
3. `admin_delete_group_post(p_post_id, p_admin_id)` — UNSAFE_SPOOFABLE_GUARD

**Count:** 38 unique function names (39 signatures/overloads including `admin_list_profiles_for_approval`, `admin_set_job_approval`, `admin_update_profile_approval_temp`)
**Risk Level:** CRITICAL
**Blast Radius:** All admin operations, user management, content approval
**Migration File:** `supabase/migrations/20260607_sec001_batch_1b_revoke_anon_admin_security_functions.sql`
**Rollback File:** `supabase/migrations/20260607_sec001_batch_1b_rollback_regrant_anon_admin_security_functions.sql`

**Functions:**
1. admin_approve_user_with_notification
2. admin_block_user
3. admin_count_profiles_for_approval
4. admin_delete_event
5. admin_delete_group_post
6. admin_delete_job
7. admin_delete_user_fallback
8. admin_delete_user_rpc
9. admin_get_avatar
10. admin_get_event_feedback_csv
11. admin_get_event_volunteers
12. admin_get_profile_approval_audit
13. admin_get_validation_runs
14. admin_list_profiles_for_approval (overload 1)
15. admin_list_profiles_for_approval (overload 2)
16. admin_list_users_with_last_login
17. admin_moderate_group
18. admin_pending_counts
19. admin_pending_feed
20. admin_purge_user_data
21. admin_restore_user
22. admin_review_group
23. admin_run_validation
24. admin_set_group_approval
25. admin_set_job_approval (overload 1)
26. admin_set_job_approval (overload 2)
27. admin_set_user_role
28. admin_soft_delete_user
29. admin_toggle_active
30. admin_toggle_job_verification
31. admin_total_profiles
32. admin_unblock_user
33. admin_update_mentee_status
34. admin_update_mentor_status
35. admin_update_profile_approval
36. admin_update_profile_approval_temp (overload 1)
37. admin_update_profile_approval_temp (overload 2)
38. admin_update_user_role

**Action:** Revoke PUBLIC execute. Grant EXECUTE to authenticated only.
**Rationale:** Admin functions should never be callable by anon. Authenticated users may call them, but internal guards enforce admin role.
**Internal Guard Verification:** Required for each function before granting authenticated.

**Test Plan:**
- Blocked: anon cannot call any admin function
- Blocked: normal authenticated user cannot perform admin actions
- Allowed: admin can still approve/reject users
- Allowed: admin can still manage jobs/events/groups
- Allowed: super_admin can still perform super_admin operations

**Rollback Plan:** Re-grant PUBLIC execute to all 38 functions.

---

## BATCH 1C — TRIGGER-ONLY FUNCTIONS

**Count:** 56 functions
**Risk Level:** LOW
**Blast Radius:** Database triggers, notifications
**Migration File:** `supabase/migrations/20260607_sec001_batch_1c_revoke_anon_trigger_functions.sql`
**Rollback File:** `supabase/migrations/20260607_sec001_batch_1c_rollback_regrant_anon_trigger_functions.sql`

**Functions:** All `trg_*`, `notify_*`, and trigger-only functions.

**Action:** Revoke PUBLIC execute.
**Rationale:** Trigger functions should never be directly callable by users. They are invoked by database triggers.

**Test Plan:**
- Blocked: anon cannot directly call trigger functions
- Allowed: database triggers still work (trigger execution doesn't require user EXECUTE)
- Verify: insert/update operations that trigger notifications still work

**Rollback Plan:** Re-grant PUBLIC execute to all 56 functions.

---

## BATCH 1D — TEST/DEV/UTILITY FUNCTIONS

**Count:** 3 functions
**Risk Level:** LOW
**Blast Radius:** Minimal - test/utility functions
**Migration File:** `supabase/migrations/20260607_sec001_batch_1d_revoke_anon_test_utility_functions.sql`
**Rollback File:** `supabase/migrations/20260607_sec001_batch_1d_rollback_regrant_anon_test_utility_functions.sql`

**Functions:**
1. assert_no_bypass_rls_grants_anon
2. assert_security_invariants_v2
3. backfill_profile_emails

**Action:** Revoke PUBLIC execute. Grant EXECUTE to service_role only.
**Rationale:** These are maintenance/testing functions not meant for production users.

**Test Plan:**
- Blocked: anon cannot call utility functions
- Blocked: authenticated cannot call utility functions
- Allowed: service_role can still call utility functions

**Rollback Plan:** Re-grant PUBLIC execute to all 3 functions.

---

## BATCH 1E — USER WRITE FUNCTIONS

**Count:** 66 functions
**Risk Level:** HIGH
**Blast Radius:** All user-facing write operations
**Migration File:** `supabase/migrations/20260607_sec001_batch_1e_revoke_anon_user_write_functions.sql`
**Rollback File:** `supabase/migrations/20260607_sec001_batch_1e_rollback_regrant_anon_user_write_functions.sql`

**Functions:** All `create_*`, `update_*`, `delete_*`, `send_*`, `post_*`, `accept_*`, `reject_*`, `join_*`, `leave_*` functions.

**Action:** Revoke PUBLIC execute. Grant EXECUTE to authenticated only.
**Rationale:** User write functions should require authentication. Ownership guards enforce who can modify what.

**Test Plan:**
- Blocked: anon cannot create/update/delete resources
- Allowed: authenticated users can still perform write operations
- Allowed: ownership guards still enforce resource ownership

**Rollback Plan:** Re-grant PUBLIC execute to all 66 functions.

---

## BATCH 1F — HELPER/RLS FUNCTIONS

**Count:** 48 functions
**Risk Level:** MEDIUM
**Blast Radius:** RLS policies, permission checks
**Migration File:** `supabase/migrations/20260607_sec001_batch_1f_revoke_anon_helper_functions.sql`
**Rollback File:** `supabase/migrations/20260607_sec001_batch_1f_rollback_regrant_anon_helper_functions.sql`

**Functions:** All `is_*`, `can_*`, `has_*`, `app_*`, `fc_*` helper functions.

**Action:** Revoke PUBLIC execute. Grant EXECUTE to authenticated only.
**Rationale:** Helper functions used in RLS policies should not be directly callable by anon.

**Test Plan:**
- Blocked: anon cannot directly call helper functions
- Allowed: authenticated users can still call helpers (if app uses direct RPC)
- Verify: RLS policies still work (helper execution within RLS doesn't require user EXECUTE)

**Rollback Plan:** Re-grant PUBLIC execute to all 48 functions.

---

## BATCH 1G — PUBLIC READ + UNKNOWN FUNCTIONS

**Count:** 292 functions (125 Public Read + 167 Unknown)
**Risk Level:** MEDIUM/UNKNOWN
**Blast Radius:** Public data access, unknown functions
**Migration File:** TBD after manual review
**Rollback File:** TBD after manual review

**Action:** Review each function individually before revocation.
**Rationale:** Some functions may legitimately need anon access (public directory, job feeds). Others may be admin-only functions miscategorized.

**Test Plan:**
- Verify public data access still works
- Verify admin-only functions are properly restricted
- Verify no sensitive data leakage

**Rollback Plan:** TBD after categorization.

---

## APPROVAL STATUS

**Batch 1B:** ⏳ Awaiting human approval
**Batch 1C:** ⏳ Awaiting human approval
**Batch 1D:** ⏳ Awaiting human approval
**Batch 1E:** ⏳ Awaiting human approval
**Batch 1F:** ⏳ Awaiting human approval
**Batch 1G:** ⏳ Awaiting human approval + manual review

---

## EXECUTION CHECKLIST

### Before Each Batch:
- [ ] Migration file created
- [ ] Rollback file created
- [ ] Internal guards verified for all functions
- [ ] Test plan documented
- [ ] Human approval obtained
- [ ] Backup available

### After Each Batch:
- [ ] Migration applied successfully
- [ ] Verification queries run
- [ ] Blocked cases tested
- [ ] Allowed cases tested
- [ ] Admin workflows verified
- [ ] Feature smoke tests passed
- [ ] Security advisor re-run
- [ ] Results documented

---

**Status:** BATCH PLAN COMPLETE
**Next Action:** Create Batch 1B migration file
