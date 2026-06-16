# REMEDIATION_SEC001_SCOPE_DISCOVERY

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Audit Commit Hash:** 1c577bd  
**Remediation Date:** June 7, 2026  
**Remediation Council:** Database/RLS Architect, Backend Engineer, Frontend Integration Auditor, QA/SDET Engineer, Security Auditor, Product Lifecycle Auditor, DevOps/Migration Safety Reviewer, Documentation/Evidence Reporter

---

## CRITICAL SCOPE DISCOVERY

### **Initial Audit Report Assumption**
- **Reported Scope:** 40+ SECURITY DEFINER functions with anon access
- **Source:** AUDIT_06_RLS_PERMISSION_AUDIT.md
- **Functions Listed:** 32 specific functions in audit report

### **Actual Database State (Post-Migration Verification)**
- **Actual Scope:** **469 SECURITY DEFINER functions** with anon access
- **Source:** Database query after initial migration
- **Discovery Method:** `SELECT COUNT(*) FROM pg_proc p WHERE p.prosecdef = true AND p.proacl::text LIKE '%anon%'`
- **Result:** 469 functions

### **Scope Increase**
- **Increase Factor:** 14.7x (469 / 32)
- **Risk Level:** CRITICAL - Massive scope increase requires reassessment

---

## INITIAL MIGRATION APPLIED

### **Migration Applied:** 20260607_revoke_anon_from_security_definer_functions.sql
- **Functions Targeted:** 21 functions
- **Functions Actually Revoked:** 21 functions
- **Status:** ✅ Successfully applied
- **Verification:** Partial - only 21 of 469 functions addressed

### **Functions Revoked (21):**
1. admin_approve_user_with_notification
2. admin_block_user
3. admin_count_profiles_for_approval
4. admin_list_profiles_for_approval (overload 1)
5. admin_list_profiles_for_approval (overload 2)
6. admin_set_user_role
7. admin_update_user_role
8. admin_update_mentor_status
9. get_admin_user_grid (overload 1)
10. get_admin_user_grid (overload 2)
11. app_is_admin
12. fc_is_admin (overload 1)
13. fc_is_admin (overload 2)
14. fc_is_fully_approved
15. get_my_role
16. get_user_role (overload 1)
17. get_user_role (overload 2)
18. current_role_text
19. is_admin_like (overload with SECURITY DEFINER)
20. is_admin_or_super_admin_or_service
21. is_site_admin

### **Remaining Functions with Anon Access:** 448 functions (469 - 21)

---

## SAMPLE OF REMAINING FUNCTIONS WITH ANON ACCESS

### **Admin Functions (Partial List):**
- admin_delete_event
- admin_delete_group_post
- admin_delete_job
- admin_delete_user_fallback
- admin_delete_user_rpc
- admin_get_avatar
- admin_get_event_feedback_csv
- admin_get_event_volunteers
- admin_get_profile_approval_audit
- admin_get_validation_runs
- admin_list_users_with_last_login
- admin_moderate_group
- admin_pending_counts
- admin_pending_feed
- admin_purge_user_data
- admin_review_group
- admin_run_validation
- admin_set_group_approval
- admin_set_job_approval (multiple overloads)
- admin_soft_delete_user
- admin_toggle_active
- admin_toggle_job_verification
- admin_total_profiles
- admin_unblock_user
- admin_update_mentee_status
- admin_update_profile_approval
- admin_update_profile_approval_temp

### **Helper Functions (Partial List):**
- app_is_admin_of
- app_profile_is_approved
- app_profile_is_deleted_or_inactive
- app_profile_is_rejected
- app_role_of
- apply_default_link_to_upcoming_sessions
- approve_event
- approve_group
- approve_group_member
- approve_job
- archive_group
- are_users_connected
- assert_no_bypass_rls_grants_anon
- assert_security_invariants_v2
- assign_role_bypass_rls
- assign_user_role
- attach_user_to_batch_group
- auto_assign_batch_group_for_profile
- auto_confirm_email
- auto_suppress_hard_bounce
- backfill_profile_emails
- bulk_set_application_status
- can_comment_group
- can_employer_view_profile
- can_post_group
- can_read_group
- can_read_resume
- can_submit_event_feedback
- can_view_applications
- ... (400+ more functions)

---

## RISK ASSESSMENT

### **Risk of Continuing with Current Approach**
- **Risk Level:** CRITICAL
- **Reason:** Revoking anon access from 469 functions without individual analysis could break critical workflows
- **Blast Radius:** Unknown - too many functions to assess individually in single migration
- **Test Impact:** Massive - would require comprehensive testing of all features

### **Risk of Not Completing SEC-001**
- **Risk Level:** CRITICAL
- **Reason:** 448 SECURITY DEFINER functions still exposed to anon
- **Impact:** Unauthorized users can execute sensitive operations
- **Compliance:** Security advisor will continue flagging anon_security_definer_function_executable

---

## RECOMMENDED APPROACH

### **Option 1: Categorize and Batch Revocation (RECOMMENDED)**
1. Categorize 469 functions by type:
   - Admin functions (high risk, require careful testing)
   - Helper functions (medium risk, return safe defaults for anon)
   - Feature-specific functions (medium risk, require feature testing)
   - Test/utility functions (low risk, may be safe to revoke)
2. Create separate migrations for each category
3. Test each category independently
4. Proceed iteratively with human approval at each stage

### **Option 2: Broad Revocation with Rollback Plan (HIGH RISK)**
1. Create single migration to revoke anon from all 469 functions
2. Apply in controlled environment
3. Comprehensive testing of all features
4. Rollback if critical workflows break
5. **Risk:** Too high - potential for widespread breakage

### **Option 3: Supabase Security Advisor-Guided Approach (SAFEST)**
1. Run Supabase Security Advisor to get specific function recommendations
2. Follow advisor guidance on which functions to revoke
3. Focus on advisor-flagged functions only
4. Iterative approach based on advisor feedback

---

## IMMEDIATE ACTION REQUIRED

### **STOP AND ASSESS**
- ✅ Initial migration applied successfully (21 functions)
- ⚠️ Discovery: 469 total functions with anon access
- ⚠️ 448 functions remaining with anon access
- ❌ Cannot proceed without human guidance

### **DECISION POINT**
**Human Approval Required:**
1. Should we proceed with Option 1 (Categorize and Batch)?
2. Should we proceed with Option 2 (Broad Revocation)?
3. Should we proceed with Option 3 (Advisor-Guided)?
4. Should we pause and reassess the entire SEC-001 approach?

---

## EVIDENCE

**Query 1 - Total Count:**
```sql
SELECT COUNT(*) as total_functions_with_anon 
FROM pg_proc p 
WHERE p.prosecdef = true 
AND p.proacl::text LIKE '%anon%';
```
**Result:** 469 functions

**Query 2 - Sample Functions:**
```sql
SELECT p.proname, pg_get_function_identity_arguments(p.oid) as args, p.proacl 
FROM pg_proc p 
WHERE p.prosecdef = true 
AND p.proacl::text LIKE '%anon%' 
ORDER BY p.proname;
```
**Result:** 469 functions with anon access (truncated output due to size)

---

**Remediation Status:** ⚠️ SCOPE DISCOVERY - AWAITING HUMAN GUIDANCE  
**Next Phase:** Human decision on remediation approach  
**Constraint:** Do not proceed with P2/P3 until P0/P1 is clean