# REMEDIATION_SEC001_FUNCTION_CATEGORIZATION

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Total Anon-Executable SECURITY DEFINER Functions:** 503

---

## METHODOLOGY

**Query:** Used `has_function_privilege('anon', p.oid, 'EXECUTE')` to identify actually executable functions
**Categorization:** Based on function name patterns, return types, and intended use
**Evidence:** Database query results with function names, arguments, and return types

---

## CATEGORY SUMMARY

| Category | Description | Count | Risk Level | Default Action |
|----------|-------------|-------|------------|----------------|
| **A** | Admin/Security functions | 38 | CRITICAL | Revoke anon, keep authenticated with admin guard |
| **B** | User Write functions | 66 | HIGH | Revoke anon, keep authenticated with ownership guard |
| **C** | Public Read functions | 125 | MEDIUM | Review - may need to keep anon for public feeds |
| **D** | Helper/RLS functions | 48 | MEDIUM | Revoke anon, keep authenticated if app needs direct RPC |
| **E** | Trigger-only functions | 56 | LOW | Revoke anon direct execution |
| **F** | Test/Dev/Utility functions | 3 | LOW | Revoke anon and authenticated, keep service_role only |
| **G** | Unknown/Needs Review | 167 | UNKNOWN | Do not change yet, document for manual review |
| **Total** | | **503** | | |

---

## CATEGORY A — ADMIN/SECURITY FUNCTIONS (38 functions)

**Risk Level:** CRITICAL
**Default Action:** Revoke anon. Keep authenticated only if internal admin/super_admin guard is proven.
**Rationale:** These functions perform administrative operations that should never be callable by anonymous users.

### Functions:

| # | Function | Args | Return Type | Internal Guard? | Notes |
|---|----------|------|-------------|-----------------|-------|
| 1 | admin_approve_user_with_notification | p_user_id uuid, p_admin_id uuid, p_notes text | jsonb | YES - checks admin role | Phase 1A targeted |
| 2 | admin_block_user | target_user_id uuid, reason text | jsonb | YES - checks is_admin | Phase 1A targeted |
| 3 | admin_count_profiles_for_approval | p_status text, p_role text, p_search text | bigint | YES - checks admin role | Phase 1A targeted |
| 4 | admin_delete_event | p_event_id uuid | void | NEEDS VERIFICATION | |
| 5 | admin_delete_group_post | p_post_id uuid, p_admin_id uuid | jsonb | NEEDS VERIFICATION | |
| 6 | admin_delete_job | p_job_id uuid | void | NEEDS VERIFICATION | |
| 7 | admin_delete_user_fallback | target_user_id uuid | jsonb | NEEDS VERIFICATION | |
| 8 | admin_delete_user_rpc | target uuid | jsonb | NEEDS VERIFICATION | |
| 9 | admin_get_avatar | p_user_id uuid | text | NEEDS VERIFICATION | |
| 10 | admin_get_event_feedback_csv | p_event_id uuid | text | NEEDS VERIFICATION | |
| 11 | admin_get_event_volunteers | p_event_id uuid | jsonb | NEEDS VERIFICATION | |
| 12 | admin_get_profile_approval_audit | p_profile_id uuid, p_limit integer, p_offset integer | profile_approval_audit | NEEDS VERIFICATION | |
| 13 | admin_get_validation_runs | p_limit integer | jsonb | NEEDS VERIFICATION | |
| 14 | admin_list_profiles_for_approval | p_status text, p_role text, p_search text, p_limit integer, p_offset integer | profiles | YES - checks admin | Phase 1A targeted |
| 15 | admin_list_profiles_for_approval | p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer | profiles | YES - checks admin | Phase 1A targeted |
| 16 | admin_list_users_with_last_login | p_search text, p_limit integer, p_offset integer | record | NEEDS VERIFICATION | |
| 17 | admin_moderate_group | p_group_id uuid, p_action text, p_reason text | void | NEEDS VERIFICATION | |
| 18 | admin_pending_counts | | jsonb | NEEDS VERIFICATION | |
| 19 | admin_pending_feed | | jsonb | NEEDS VERIFICATION | |
| 20 | admin_purge_user_data | target uuid | void | NEEDS VERIFICATION | |
| 21 | admin_restore_user | target uuid, p_reason text | profiles | NEEDS VERIFICATION | |
| 22 | admin_review_group | p_group_id uuid, p_action text, p_notes text | void | NEEDS VERIFICATION | |
| 23 | admin_run_validation | p_scope text | jsonb | NEEDS VERIFICATION | |
| 24 | admin_set_group_approval | p_group_id uuid, p_status text, p_reason text | void | NEEDS VERIFICATION | |
| 25 | admin_set_job_approval | p_job_id uuid, p_approved boolean, p_rejected boolean | void | NEEDS VERIFICATION | |
| 26 | admin_set_job_approval | p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text | void | NEEDS VERIFICATION | |
| 27 | admin_set_user_role | p_user_id uuid, p_role text | void | DELEGATES to admin_update_user_role | Phase 1A targeted |
| 28 | admin_soft_delete_user | target uuid, p_reason text | void | NEEDS VERIFICATION | |
| 29 | admin_toggle_active | p_user_id uuid, p_is_active boolean, p_reason text | profiles | NEEDS VERIFICATION | |
| 30 | admin_toggle_job_verification | p_job_id uuid, p_verified boolean | void | NEEDS VERIFICATION | |
| 31 | admin_total_profiles | | integer | NEEDS VERIFICATION | |
| 32 | admin_unblock_user | target_user_id uuid, unblock_note text | jsonb | NEEDS VERIFICATION | |
| 33 | admin_update_mentee_status | p_user_id uuid, p_status text | void | NEEDS VERIFICATION | |
| 34 | admin_update_mentor_status | p_user_id uuid, p_status text | void | YES - checks admin | Phase 1A targeted |
| 35 | admin_update_profile_approval | p_profile_id uuid, p_decision text, p_notes text | profiles | NEEDS VERIFICATION | |
| 36 | admin_update_profile_approval_temp | p_user_id uuid, p_status text, p_admin_id uuid | boolean | NEEDS VERIFICATION | search_path mutable |
| 37 | admin_update_profile_approval_temp | p_profile_id uuid, p_decision text, p_notes text | profiles | NEEDS VERIFICATION | search_path mutable |
| 38 | admin_update_user_role | p_user_id uuid, p_role app_role_enum, p_reason text | profiles | YES - checks app_is_admin | Phase 1A targeted |

**Batch Assignment:** Batch 1B (Immediate priority)

---

## CATEGORY B — USER WRITE FUNCTIONS (66 functions)

**Risk Level:** HIGH
**Default Action:** Revoke anon. Keep authenticated only if ownership/role/RLS guard is proven.
**Rationale:** These functions allow authenticated users to create, update, or delete resources. Anon should never be able to call them.

### Notable Functions:

| # | Function | Args | Return Type | Category Note |
|---|----------|------|-------------|---------------|
| 1 | accept_job_offer | p_application_id uuid | jsonb | Job applicant action |
| 2 | add_company_team_member | p_company_id uuid, p_user_email text, p_role text, p_permissions jsonb | jsonb | Employer action |
| 3 | create_job_validated | | | Job creation |
| 4 | join_group | p_group_id uuid | text | Group membership |
| 5 | join_group_v2 | p_group_id uuid | text | Group membership |
| 6 | leave_group | p_group_id uuid, p_user_id uuid | jsonb | Group membership |
| 7 | leave_group | p_group_id uuid | void | Group membership |
| 8 | send_dm_message | | | Messaging |
| 9 | update_job_application_status | | | Application status |
| 10 | update_user_avatar | | | Profile update |

**Also Includes:** create_* functions, update_* functions, delete_* functions, send_* functions, post_* functions

**Batch Assignment:** Batch 1E (After admin functions)

---

## CATEGORY C — PUBLIC READ FUNCTIONS (125 functions)

**Risk Level:** MEDIUM
**Default Action:** Review - may need to keep anon for public feeds
**Rationale:** These functions return data that may be intended for public consumption (directory, job feeds, events). Need to verify each one exposes only public data.

### Notable Functions:

| # | Function | Args | Return Type | Public? |
|---|----------|------|-------------|---------|
| 1 | get_directory_profiles | | | Public directory |
| 2 | get_directory_profiles_search | | | Public directory |
| 3 | get_jobs_feed | | | Public job feed |
| 4 | get_jobs_public_v5 | | | Public job feed |
| 5 | get_event_analytics | | | May be admin-only |
| 6 | get_user_analytics | | | Likely admin-only |
| 7 | get_admin_* | Various | | Likely admin-only, miscategorized |

**Note:** Many functions prefixed with `get_admin_*` are likely admin-only and should be reclassified to Category A. This needs manual review.

**Batch Assignment:** Batch 1G (Review only - do not revoke without explicit documentation)

---

## CATEGORY D — HELPER/RLS FUNCTIONS (48 functions)

**Risk Level:** MEDIUM
**Default Action:** Revoke anon direct execution. Keep authenticated if app needs direct RPC.
**Rationale:** These are permission helper functions used in RLS policies and other functions. They should not be directly callable by anon.

### Notable Functions:

| # | Function | Args | Return Type | Used In RLS? |
|---|----------|------|-------------|--------------|
| 1 | app_is_admin | | boolean | Yes - admin checks |
| 2 | app_is_admin_of | p_user uuid | boolean | Yes - admin checks |
| 3 | fc_is_admin | | boolean | Yes - admin checks |
| 4 | fc_is_admin | p_user_id uuid | boolean | Yes - admin checks |
| 5 | fc_is_fully_approved | p_user_id uuid | boolean | Yes - approval checks |
| 6 | is_admin_like | | boolean | Yes - admin checks |
| 7 | is_group_admin | | | Yes - group checks |
| 8 | is_group_member | | | Yes - group checks |
| 9 | can_read_group | | | Yes - group checks |
| 10 | can_post_group | | | Yes - group checks |

**Batch Assignment:** Batch 1F (After user write functions)

---

## CATEGORY E — TRIGGER-ONLY FUNCTIONS (56 functions)

**Risk Level:** LOW
**Default Action:** Revoke anon direct execution.
**Rationale:** These are trigger functions that should only be called by database triggers, not directly by users.

### Notable Functions:

| # | Function | Type | Trigger? |
|---|----------|------|----------|
| 1 | notify_admins_new_job | | Trigger notification |
| 2 | notify_job_application | | Trigger notification |
| 3 | notify_mentor_request | | Trigger notification |
| 4 | trg_fn_notify_admins_new_event | | Trigger function |
| 5 | trg_fn_notify_admins_new_job | | Trigger function |
| 6 | trg_fn_notify_mentor_new_request | | Trigger function |
| 7 | trg_sync_approval_columns | | Trigger function |
| 8 | trg_sync_is_admin_from_role | | Trigger function |

**Batch Assignment:** Batch 1C (Early priority - safe to revoke)

---

## CATEGORY F — TEST/DEV/UTILITY FUNCTIONS (3 functions)

**Risk Level:** LOW
**Default Action:** Revoke anon and authenticated. Keep service_role only.
**Rationale:** These are maintenance, testing, and assertion functions not meant for production users.

### Functions:

| # | Function | Args | Return Type | Purpose |
|---|----------|------|-------------|---------|
| 1 | assert_no_bypass_rls_grants_anon | | | Security assertion |
| 2 | assert_security_invariants_v2 | | | Security assertion |
| 3 | backfill_profile_emails | | | Data backfill |

**Batch Assignment:** Batch 1D (Early priority - safe to revoke)

---

## CATEGORY G — UNKNOWN/NEEDS REVIEW (167 functions)

**Risk Level:** UNKNOWN
**Default Action:** Do not change yet. Document for manual review.
**Rationale:** These functions don't fit clear naming patterns and need individual analysis.

### Notable Patterns:

| Pattern | Examples |
|---------|----------|
| archive_* | archive_group |
| are_* | are_users_connected |
| assign_* | assign_role_bypass_rls, assign_user_role |
| auto_* | auto_assign_batch_group_for_profile, auto_confirm_email, auto_suppress_hard_bounce |
| bulk_* | bulk_set_application_status |
| check_* | check_event_completed, check_group_rate_limit, check_job_alert_rate_limit |
| cleanup_* | cleanup_expired_data_exports, cleanup_expired_impersonation_sessions |
| remove_* | remove_connection, remove_member, remove_role_bypass_rls |
| set_* | set_application_status |
| Various | Many other functions without clear prefixes |

**Batch Assignment:** Batch 1G (Last - manual review required)

---

## CATEGORIZATION ISSUES IDENTIFIED

### Issue 1: Miscategorized Admin Functions in Category C
Many `get_admin_*` functions are in Category C (Public Read) but should be in Category A (Admin). Examples:
- get_admin_analytics_summary
- get_admin_dashboard_metrics
- get_admin_profile_metrics
- get_admin_unread_count
- get_admin_users

**Action:** Reclassify to Category A during Batch 1B review.

### Issue 2: Test Functions in Category B
- create_e2e_test_profiles
- create_e2e_test_users
- create_test_users

These are in Category B (User Write) but should be in Category F (Test/Dev).

**Action:** Reclassify to Category F.

### Issue 3: Security Assertion Functions in Category G
- assert_no_bypass_rls_grants_anon
- assert_security_invariants_v2

These are in Category F but some may be in Category G. Need to verify.

**Action:** Keep in Category F.

---

## EVIDENCE

**Categorization Query:**
```sql
WITH categorized AS (
  SELECT 
    p.proname as function_name,
    pg_get_function_identity_arguments(p.oid) as args,
    p.prorettype::regtype::text as return_type,
    p.prokind,
    CASE 
      WHEN p.proname LIKE 'admin_%' THEN 'A - Admin/Security'
      WHEN p.proname LIKE 'assert_%' THEN 'F - Test/Dev/Utility'
      WHEN p.proname LIKE 'backfill_%' THEN 'F - Test/Dev/Utility'
      WHEN p.proname LIKE 'trg_%' OR p.proname LIKE 'trigger_%' OR p.proname LIKE 'notify_%' THEN 'E - Trigger-only'
      WHEN p.proname LIKE 'is_%' OR p.proname LIKE 'can_%' OR p.proname LIKE 'has_%' OR p.proname LIKE 'app_%' OR p.proname LIKE 'fc_%' THEN 'D - Helper/RLS'
      WHEN p.proname LIKE 'get_%' OR p.proname LIKE 'list_%' OR p.proname LIKE 'search_%' THEN 'C - Public Read'
      WHEN p.proname LIKE 'create_%' OR p.proname LIKE 'add_%' OR p.proname LIKE 'update_%' OR p.proname LIKE 'delete_%' OR p.proname LIKE 'remove_%' THEN 'B - User Write'
      WHEN p.proname LIKE 'accept_%' OR p.proname LIKE 'reject_%' OR p.proname LIKE 'approve_%' OR p.proname LIKE 'join_%' OR p.proname LIKE 'leave_%' THEN 'B - User Write'
      WHEN p.proname LIKE 'send_%' OR p.proname LIKE 'post_%' THEN 'B - User Write'
      ELSE 'G - Unknown'
    END as category
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prosecdef = true
    AND has_function_privilege('anon', p.oid, 'EXECUTE')
)
SELECT category, COUNT(*) as function_count
FROM categorized
GROUP BY category
ORDER BY category;
```

**Results:**
- A - Admin/Security: 38
- B - User Write: 66
- C - Public Read: 125
- D - Helper/RLS: 48
- E - Trigger-only: 56
- F - Test/Dev/Utility: 3
- G - Unknown: 167
- Total: 503

---

**Status:** CATEGORIZATION COMPLETE
**Next Action:** Create batch plan based on categories
