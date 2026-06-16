# REMEDIATION_01_APPROVAL_REQUEST

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Audit Commit Hash:** 1c577bd  
**Remediation Date:** June 7, 2026  
**Remediation Council:** Database/RLS Architect, Backend Engineer, Frontend Integration Auditor, QA/SDET Engineer, Security Auditor, Product Lifecycle Auditor, DevOps/Migration Safety Reviewer, Documentation/Evidence Reporter

---

## APPROVAL REQUEST MATRIX

| Fix ID | Planned Change | Risk | Data Impact | Feature Impact | Rollback Available | Approval Required | Classification |
| ------ | -------------- | ---- | ----------- | -------------- | ------------------ | ----------------- | -------------- |
| SEC-001 | Revoke EXECUTE from anon role for 40+ SECURITY DEFINER admin functions | CRITICAL - Admin workflows may break if functions incorrectly revoked | NONE - Only permission changes, no data changes | HIGH - All admin operations (user management, content approval, role management) | YES - Re-grant EXECUTE to anon role if issues arise | ✅ YES - Human approval required | REQUIRES_PRODUCTION_APPROVAL |
| SEC-002 | Verify search_path hardening remains in place (already fixed) | LOW - Verify no regression | NONE - Already fixed | LOW - Helper functions used throughout application | YES - Revert migration if issues arise | ❌ NO - Already completed successfully | SAFE_TO_RUN_LOCALLY |
| SEC-003 | Remove broad SELECT policies from avatars and logos storage buckets | HIGH - File upload/download operations may fail if policies incorrectly configured | NONE - Only policy changes, no data changes | HIGH - All file upload/download functionality (avatars, logos, resumes, offer letters, etc.) | YES - Restore original policies if issues arise | ✅ YES - Manual Supabase dashboard intervention required | REQUIRES_MANUAL_SUPABASE_DASHBOARD_ACTION |

---

## DETAILED FIX DESCRIPTIONS

### **SEC-001: Revoke Anon Access from SECURITY DEFINER Functions**

**Planned Change:**
- Revoke EXECUTE permission from anon role for 40+ SECURITY DEFINER admin functions
- Grant EXECUTE to authenticated role where appropriate (with internal admin checks)
- Ensure all admin functions have proper internal authorization guards

**Functions Affected (40+):**
- accept_job_offer, add_company_team_member, admin_approve_user_with_notification, admin_block_user, admin_count_profiles_for_approval, admin_list_profiles_for_approval, admin_update_user_role, admin_set_user_role, block_user, unblock_user, delete_user, approve_user, reject_user, update_user_approval_status, admin_update_mentor_status, admin_approve_job, admin_reject_job, admin_approve_event, admin_reject_event, admin_delete_content, admin_update_content_status, get_admin_user_grid, is_site_admin, app_is_admin, is_admin_or_super_admin_or_service, fc_is_admin, fc_is_fully_approved, get_user_role, get_my_role, current_role_text, fc_is_fully_approved, is_admin_like

**Risk Assessment:**
- **Risk Level:** CRITICAL
- **Potential Issues:** Admin workflows may fail if functions are incorrectly revoked
- **Blast Radius:** All admin operations, user management, content approval, role management
- **Testing Required:** Comprehensive admin workflow testing after revocation

**Data Impact:**
- **Impact:** NONE - Only permission changes, no data changes
- **Migration Type:** Permission revocation only
- **Rollback:** Re-grant EXECUTE to anon role if issues arise

**Feature Impact:**
- **Affected Features:** User Management (approve/reject/block users), Content Approval (approve/reject jobs, events), Role Management (update user roles), Admin Dashboard (all admin operations)
- **Affected Roles:** Admin, Super Admin, Authenticated users (indirectly)
- **User Experience:** Admin users may experience temporary issues if revocation breaks workflows

**Rollback Strategy:**
1. Create migration to re-grant EXECUTE to anon role
2. Test rollback migration in development environment
3. Have rollback migration ready for immediate deployment if needed
4. Monitor admin workflows closely after initial deployment

**Approval Required:** ✅ YES - Human approval required due to critical nature of admin operations

**Classification:** REQUIRES_PRODUCTION_APPROVAL

---

### **SEC-002: Verify Search Path Hardening Remains Fixed**

**Planned Change:**
- Verify that migration `fix_search_path_mutable_functions` remains in place
- Confirm no regression in search_path hardening
- Re-apply migration if needed

**Functions Affected (3):**
- create_e2e_test_users, create_e2e_test_profiles, admin_update_profile_approval_temp

**Risk Assessment:**
- **Risk Level:** LOW
- **Potential Issues:** None identified
- **Blast Radius:** Test functions and admin approval functions
- **Testing Required:** Basic functionality testing

**Data Impact:**
- **Impact:** NONE - Migration already applied successfully
- **Migration Type:** Verification only
- **Rollback:** Revert migration if issues arise

**Feature Impact:**
- **Affected Features:** All features using helper functions (most features)
- **Affected Roles:** All Roles
- **User Experience:** Minimal impact expected

**Rollback Strategy:**
1. Migration already applied successfully
2. No issues identified during testing
3. Rollback not required unless issues arise

**Approval Required:** ❌ NO - Already completed successfully

**Classification:** SAFE_TO_RUN_LOCALLY

---

### **SEC-003: Remove Public Bucket Listing Policies**

**Planned Change:**
- Remove broad SELECT policies from avatars and logos storage buckets
- Implement more restrictive object-specific access controls
- Document manual Supabase dashboard steps if MCP cannot apply

**Buckets Affected:**
- avatars (policy: avatars_r_public_approved)
- logos (policy: logos_r_public)

**Risk Assessment:**
- **Risk Level:** HIGH
- **Potential Issues:** File upload/download operations may fail if policies incorrectly configured
- **Blast Radius:** All file upload/download functionality
- **Testing Required:** Comprehensive file upload/download testing after policy changes

**Data Impact:**
- **Impact:** NONE - Only policy changes, no data changes
- **Migration Type:** Storage policy changes
- **Rollback:** Restore original policies if issues arise

**Feature Impact:**
- **Affected Features:** Profile Management (avatar upload), Company Management (logo upload), Job Applications (resume upload, offer letter upload), Events (event image upload), Messaging (message attachment upload)
- **Affected Roles:** All Roles (all users can upload/download files)
- **User Experience:** File upload/download operations may fail if policies incorrectly configured

**Rollback Strategy:**
1. Document current bucket policies before changes
2. Test policy changes in development environment
3. Have rollback procedure documented for manual execution
4. Monitor file operations closely after initial deployment

**Approval Required:** ✅ YES - Manual Supabase dashboard intervention required

**Classification:** REQUIRES_MANUAL_SUPABASE_DASHBOARD_ACTION

---

## APPROVAL CLASSIFICATION SUMMARY

### **SAFE_TO_RUN_LOCALLY (1 fix)**
- SEC-002: Verify search path hardening remains fixed

### **REQUIRES_PRODUCTION_APPROVAL (1 fix)**
- SEC-001: Revoke anon access from SECURITY DEFINER functions

### **REQUIRES_MANUAL_SUPABASE_DASHBOARD_ACTION (1 fix)**
- SEC-003: Remove public bucket listing policies

### **BLOCKED_BY_ACCESS (0 fixes)**
- None

---

## HUMAN APPROVAL REQUIRED

**Status:** ⏳ PENDING HUMAN APPROVAL

**Required Approvals:**
1. ✅ SEC-001 - Human approval required for production deployment
2. ❌ SEC-002 - No approval required (already completed)
3. ✅ SEC-003 - Human approval required for manual Supabase dashboard intervention

**Approval Process:**
- Review blast radius analysis in AUDIT_08_FIX_BLAST_RADIUS_PLAN.md
- Review security impact in AUDIT_06_RLS_PERMISSION_AUDIT.md
- Review gap details in AUDIT_07_DATABASE_GAP_REGISTER.md
- Approve or reject each fix based on risk assessment

**Next Steps After Approval:**
1. If SEC-001 approved: Create function inventory and safe migration
2. If SEC-003 approved: Create manual dashboard runbook
3. If both approved: Proceed with Phase 1 remediation

---

## BLOCKER STATUS

**Current Blocker:** ⏳ AWAITING HUMAN APPROVAL FOR P0 FIXES

**Blocker Details:**
- SEC-001 requires human approval before production deployment
- SEC-003 requires human approval for manual Supabase dashboard intervention
- Cannot proceed with P0 fixes until approval is granted

**Workaround:** None - Approval is mandatory for P0 security fixes

---

**Remediation Status:** AWAITING APPROVAL  
**Next Phase:** Function Inventory (SEC-001) after approval  
**Constraint:** Do not proceed with P2/P3 until P0/P1 is clean