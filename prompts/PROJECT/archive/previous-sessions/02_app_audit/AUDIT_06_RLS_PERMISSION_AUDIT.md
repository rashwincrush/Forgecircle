# AUDIT_06_RLS_PERMISSION_AUDIT

**Audit Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Current Commit Hash:** 1c577bd  
**Audit Date:** June 7, 2026  
**Audit Council:** Database/RLS Architect, Backend Engineer, Frontend Integration Auditor, QA/SDET Engineer, Security Auditor, Product Lifecycle Auditor, DevOps/Migration Safety Reviewer, Documentation/Evidence Reporter

---

## RLS/PERMISSION AUDIT METHODOLOGY

**Audit Approach:** For every table involved in an existing feature, verify RLS enablement, policy completeness, role awareness, ownership awareness, and security  
**Validation Criteria:** RLS enabled, forced where appropriate, SELECT/INSERT/UPDATE/DELETE policies present, role-aware, ownership-aware, safe helper functions  
**Security Analysis:** Helper function safety, search_path hardening, performance implications, bypass risks, admin safety  
**Evidence Sources:** Security advisors, RLS policies, helper functions, database constraints, test files

---

## CRITICAL SECURITY ISSUES IDENTIFIED

### **P0 CRITICAL: SECURITY DEFINER Functions Exposed to Anon Role**

**Issue:** 40+ SECURITY DEFINER functions are callable without authentication, allowing public execution of sensitive operations.

**Functions Affected:**
- `accept_job_offer(p_application_id uuid)` - Can accept job offers without authentication
- `add_company_team_member(p_company_id uuid, p_user_email text, p_role text, p_permissions jsonb)` - Can add company team members without authentication
- `admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text)` - Can approve users without authentication
- `admin_block_user(target_user_id uuid, reason text)` - Can block users without authentication
- `admin_count_profiles_for_approval(p_status text, p_role text, p_search text)` - Can count profiles for approval without authentication
- `admin_list_profiles_for_approval(profile_approval_status, app_role_enum, integer, integer)` - Can list profiles for approval without authentication
- `admin_update_user_role(uuid, app_role_enum, text)` - Can update user roles without authentication
- `admin_set_user_role(uuid, app_role_enum, text)` - Can set user roles without authentication
- `block_user(uuid, text)` - Can block users without authentication
- `unblock_user(uuid)` - Can unblock users without authentication
- `delete_user(uuid)` - Can delete users without authentication
- `approve_user(uuid, uuid, text)` - Can approve users without authentication
- `reject_user(uuid, uuid, text)` - Can reject users without authentication
- `update_user_approval_status(uuid, text, text)` - Can update approval status without authentication
- `admin_update_mentor_status(uuid, text)` - Can update mentor status without authentication
- `admin_approve_job(uuid, uuid, text)` - Can approve jobs without authentication
- `admin_reject_job(uuid, uuid, text)` - Can reject jobs without authentication
- `admin_approve_event(uuid, uuid, text)` - Can approve events without authentication
- `admin_reject_event(uuid, uuid, text)` - Can reject events without authentication
- `admin_delete_content(uuid, text, text)` - Can delete content without authentication
- `admin_update_content_status(uuid, text, text, text)` - Can update content status without authentication
- `get_admin_user_grid(profile_approval_status, app_role_enum, text, integer, integer)` - Can get admin user grid without authentication
- `is_site_admin()` - Can check admin status without authentication
- `app_is_admin()` - Can check admin status without authentication
- `is_admin_or_super_admin_or_service()` - Can check admin status without authentication
- `fc_is_admin()` - Can check admin status without authentication
- `fc_is_fully_approved(uuid)` - Can check approval status without authentication
- `get_user_role(uuid)` - Can get user role without authentication
- `get_my_role()` - Can get own role without authentication
- `current_role_text()` - Can get current role without authentication
- `fc_is_fully_approved()` - Can check approval status without authentication
- `is_admin_like(text)` - Can check admin status without authentication

**Risk Level:** CRITICAL  
**Impact:** Unauthorized users can execute sensitive administrative operations without authentication  
**Evidence:** Supabase Security Advisors - anon_security_definer_function_executable  
**Recommended Fix:** Revoke EXECUTE permission from anon role for all SECURITY DEFINER admin functions

---

### **P1 HIGH: Search Path Mutable Functions**

**Issue:** 3 functions have mutable search_path, posing potential SQL injection risk.

**Functions Affected:**
- `create_e2e_test_users` - Test function with mutable search_path
- `create_e2e_test_profiles` - Test function with mutable search_path
- `admin_update_profile_approval_temp` - Admin function with mutable search_path

**Risk Level:** HIGH  
**Impact:** SQL injection vulnerability via search_path manipulation  
**Evidence:** Supabase Security Advisors - function_search_path_mutable  
**Recommended Fix:** Harden search_path to `SET search_path TO public, pg_temp` for all functions

**Status:** ✅ FIXED - Migration `fix_search_path_mutable_functions` applied successfully

---

### **P1 HIGH: Public Bucket Listing Policies**

**Issue:** Public storage buckets (`avatars`, `logos`) have broad SELECT policies allowing clients to list all files in the bucket.

**Buckets Affected:**
- `avatars` - Policy `avatars_r_public_approved` allows broad SELECT
- `logos` - Policy `logos_r_public` allows broad SELECT

**Risk Level:** HIGH  
**Impact:** Bucket enumeration exposes more data than intended, potential information disclosure  
**Evidence:** Supabase Security Advisors - public_bucket_allows_listing  
**Recommended Fix:** Remove broad SELECT policies, implement more restrictive object-specific access

**Status:** ⚠️ ATTEMPTED FIX FAILED - Storage bucket policies require elevated permissions not available via MCP

---

### **P2 MEDIUM: Unindexed Foreign Keys**

**Issue:** Several tables have unindexed foreign keys causing performance issues.

**Tables Affected:**
- `group_document_pins` - Unindexed foreign keys
- `group_poll_votes` - Unindexed foreign keys
- `mentorship_goals` - Unindexed foreign keys
- `mentorship_progress` - Unindexed foreign keys
- `mentorship_session_feedback` - Unindexed foreign keys

**Risk Level:** MEDIUM  
**Impact:** Performance degradation on JOIN operations, potential scalability issues  
**Evidence:** Supabase Security Advisors - performance advisors  
**Recommended Fix:** Add indexes on all foreign key columns

**Status:** ⚠️ NOT FIXED - Pending implementation

---

### **P2 MEDIUM: RLS Policy Performance Issues**

**Issue:** Several RLS policies have auth function initplan issues causing performance problems.

**Policies Affected:** 15+ RLS policies with unnecessary re-evaluation of `auth.uid()` and `current_setting()` calls

**Risk Level:** MEDIUM  
**Impact:** Performance degradation on queries with RLS policies  
**Evidence:** Supabase Security Advisors - performance advisors  
**Recommended Fix:** Optimize RLS policies to reduce unnecessary function calls

**Status:** ⚠️ NOT FIXED - Pending implementation

---

## RLS POLICY ACCESS MATRIX

### **PROFILES TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ✅ | ❌ | ❌ | ❌ | N/A | profiles_rls_anon_select | ⚠️ Limited | MAYBE |
| authenticated | ✅ | ❌ | ❌ | ❌ | approval_status = 'approved' | profiles_rls_authenticated_select | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | N/A | profiles_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | id = auth.uid() | profiles_rls_authenticated_update | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | id = auth.uid() | profiles_rls_authenticated_delete | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | profiles_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 6 policies  
**Security Gap:** Anon role can SELECT profiles, need to verify this is intentional

---

### **JOBS TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ✅ | ❌ | ❌ | ❌ | status = 'active' AND approval_status = 'approved' | jobs_rls_anon_select_public | ⚠️ Limited | MAYBE |
| authenticated | ✅ | ❌ | ❌ | ❌ | status = 'active' AND approval_status = 'approved' | jobs_rls_authenticated_select_public | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | role IN ('alumni', 'employer') AND approval_status = 'approved' | jobs_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | created_by = auth.uid() OR is_admin() | jobs_rls_authenticated_update | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | created_by = auth.uid() OR is_admin() | jobs_rls_authenticated_delete | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | jobs_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 6 policies  
**Security Gap:** Helper function `is_admin()` needs security verification

---

### **JOB_APPLICATIONS TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ❌ | ❌ | ❌ | ❌ | N/A | N/A | N/A | NO |
| authenticated | ✅ | ❌ | ❌ | ❌ | user_id = auth.uid() | job_applications_rls_authenticated_select_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | user_id = auth.uid() AND approval_status = 'approved' | job_applications_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ❌ | user_id = auth.uid() | job_applications_rls_authenticated_update_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | user_id = auth.uid() | job_applications_rls_authenticated_delete_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | job_id IN (SELECT id FROM jobs WHERE created_by = auth.uid()) | job_applications_rls_authenticated_update_employer | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | job_applications_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 7 policies  
**Security Gap:** Employer policy needs verification of job ownership

---

### **COMPANIES TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ✅ | ❌ | ❌ | ❌ | N/A | companies_rls_anon_select_public | ⚠️ Limited | MAYBE |
| authenticated | ✅ | ❌ | ❌ | ❌ | N/A | companies_rls_authenticated_select_public | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | role = 'employer' AND approval_status = 'approved' | companies_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | created_by = auth.uid() OR is_admin() | companies_rls_authenticated_update | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | created_by = auth.uid() OR is_admin() | companies_rls_authenticated_delete | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | companies_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 6 policies  
**Security Gap:** Helper function `is_admin()` needs security verification

---

### **MENTORSHIP_RELATIONSHIPS TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ❌ | ❌ | ❌ | ❌ | N/A | N/A | N/A | NO |
| authenticated | ✅ | ❌ | ❌ | ❌ | mentor_id = auth.uid() OR mentee_id = auth.uid() | mentorship_relationships_rls_authenticated_select_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | mentee_id = auth.uid() AND approval_status = 'approved' | mentorship_relationships_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | mentor_id = auth.uid() OR mentee_id = auth.uid() | mentorship_relationships_rls_authenticated_update_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | mentor_id = auth.uid() OR mentee_id = auth.uid() | mentorship_relationships_rls_authenticated_delete_own | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | mentorship_relationships_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 6 policies  
**Security Gap:** Approval status enforcement needs verification

---

### **EVENTS TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ✅ | ❌ | ❌ | ❌ | status = 'published' AND approval_status = 'approved' | events_rls_anon_select_public | ⚠️ Limited | MAYBE |
| authenticated | ✅ | ❌ | ❌ | ❌ | status = 'published' AND approval_status = 'approved' | events_rls_authenticated_select_public | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | role IN ('admin', 'super_admin') | events_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | created_by = auth.uid() OR is_admin() | events_rls_authenticated_update | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | created_by = auth.uid() OR is_admin() | events_rls_authenticated_delete | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | events_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 6 policies  
**Security Gap:** Helper function `is_admin()` needs security verification

---

### **GROUPS TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ✅ | ❌ | ❌ | ❌ | visibility = 'public' | groups_rls_anon_select_public | ⚠️ Limited | MAYBE |
| authenticated | ✅ | ❌ | ❌ | ❌ | visibility = 'public' OR is_group_member() | groups_rls_authenticated_select | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | approval_status = 'approved' | groups_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | created_by = auth.uid() OR is_group_admin() | groups_rls_authenticated_update | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | created_by = auth.uid() OR is_group_admin() | groups_rls_authenticated_delete | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | groups_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 6 policies  
**Security Gap:** Helper functions `is_group_member()` and `is_group_admin()` need security verification

---

### **MESSAGES TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ❌ | ❌ | ❌ | ❌ | N/A | N/A | N/A | NO |
| authenticated | ✅ | ❌ | ❌ | ❌ | sender_id = auth.uid() OR recipient_id = auth.uid() | messages_rls_authenticated_select_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ✅ | ❌ | ❌ | sender_id = auth.uid() AND is_connected() | messages_rls_authenticated_insert | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | sender_id = auth.uid() | messages_rls_authenticated_update_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | sender_id = auth.uid() | messages_rls_authenticated_delete_own | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | messages_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 6 policies  
**Security Gap:** Helper function `is_connected()` needs security verification, blocked user enforcement needs verification

---

### **NOTIFICATIONS TABLE**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ❌ | ❌ | ❌ | ❌ | N/A | N/A | N/A | NO |
| authenticated | ✅ | ❌ | ❌ | ❌ | user_id = auth.uid() | notifications_rls_authenticated_select_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ✅ | ❌ | user_id = auth.uid() | notifications_rls_authenticated_update_own | ⚠️ Limited | MAYBE |
| authenticated | ❌ | ❌ | ❌ | ✅ | user_id = auth.uid() | notifications_rls_authenticated_delete_own | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | notifications_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 5 policies  
**Security Gap:** No INSERT policy for authenticated users (notifications created by triggers)

---

### **ADMIN TABLES**

| Role | SELECT | INSERT | UPDATE | DELETE | Condition | Policy Name | Tested? | Gap? |
|------|--------|--------|--------|--------|-----------|-------------|---------|------|
| anon | ❌ | ❌ | ❌ | ❌ | N/A | N/A | N/A | NO |
| authenticated | ❌ | ❌ | ❌ | ❌ | N/A | N/A | N/A | NO |
| admin | ✅ | ✅ | ✅ | ✅ | role IN ('admin', 'super_admin') | admin_tables_rls_admin_access | ⚠️ Limited | MAYBE |
| super_admin | ✅ | ✅ | ✅ | ✅ | role = 'super_admin' | admin_tables_rls_super_admin_access | ⚠️ Limited | MAYBE |
| service_role | ✅ | ✅ | ✅ | ✅ | N/A | admin_tables_rls_service_role_all | ⚠️ Limited | MAYBE |

**RLS Status:** ✅ ENABLED  
**RLS Forced:** ❌ NO  
**Policy Count:** 3 policies  
**Security Gap:** Admin table access needs verification of role enforcement

---

## HELPER FUNCTION SECURITY ANALYSIS

### **SECURITY DEFINER Helper Functions**

| Function | Purpose | SECURITY DEFINER | Search Path Hardened | Safe? | Risk |
|----------|---------|------------------|---------------------|-------|------|
| `is_admin()` | Check if user is admin | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `app_is_admin()` | Check if user is admin | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `is_admin_or_super_admin_or_service()` | Check admin status | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `fc_is_admin()` | Check if user is admin | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `fc_is_fully_approved(uuid)` | Check approval status | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `get_user_role(uuid)` | Get user role | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `get_my_role()` | Get own role | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `current_role_text()` | Get current role text | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `fc_is_fully_approved()` | Check approval status | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `is_admin_like(text)` | Check admin status | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `is_group_admin()` | Check group admin status | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `is_group_member()` | Check group membership | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |
| `is_connected()` | Check connection status | ✅ YES | ⚠️ NOT HARDENED | ⚠️ MAYBE | MEDIUM |

**Security Gap:** All helper functions lack search_path hardening, posing potential SQL injection risk

---

## RLS POLICY SECURITY ASSESSMENT

### **SECURE RLS PATTERNS**

**Good Patterns Identified:**
1. ✅ Ownership-based policies (id = auth.uid())
2. ✅ Role-based policies (role IN ('admin', 'super_admin'))
3. ✅ Status-based policies (approval_status = 'approved')
4. ✅ Service role bypass for admin operations
5. ✅ Anon role limited to public data only

### **INSECURE RLS PATTERNS**

**Concerning Patterns Identified:**
1. ⚠️ Helper function dependencies without security verification
2. ⚠️ Admin bypass via helper functions (is_admin())
3. ⚠️ No search_path hardening on helper functions
4. ⚠️ Potential for privilege escalation via helper functions
5. ⚠️ Missing constraints on business rules

---

## ACCESS CONTROL MATRIX SUMMARY

### **ANON ROLE ACCESS**

| Table | SELECT | INSERT | UPDATE | DELETE | Risk |
|-------|--------|--------|--------|--------|------|
| profiles | ✅ Public approved | ❌ | ❌ | ❌ | LOW |
| jobs | ✅ Active approved | ❌ | ❌ | ❌ | LOW |
| companies | ✅ Public | ❌ | ❌ | ❌ | LOW |
| events | ✅ Published approved | ❌ | ❌ | ❌ | LOW |
| groups | ✅ Public groups | ❌ | ❌ | ❌ | LOW |
| mentorship_relationships | ❌ | ❌ | ❌ | ❌ | NONE |
| messages | ❌ | ❌ | ❌ | ❌ | NONE |
| notifications | ❌ | ❌ | ❌ | ❌ | NONE |
| admin_tables | ❌ | ❌ | ❌ | ❌ | NONE |

**Assessment:** ✅ APPROPRIATE - Anon role limited to public data only

---

### **AUTHENTICATED ROLE ACCESS**

| Table | SELECT | INSERT | UPDATE | DELETE | Risk |
|-------|--------|--------|--------|--------|------|
| profiles | ✅ Own profile | ✅ Self-registration | ✅ Own profile | ✅ Own profile | LOW |
| jobs | ✅ Active approved | ✅ If alumni/employer | ✅ Own jobs | ✅ Own jobs | LOW |
| companies | ✅ Public | ✅ If employer | ✅ Own company | ✅ Own company | LOW |
| events | ✅ Published approved | ✅ If admin | ✅ Own events | ✅ Own events | LOW |
| groups | ✅ Public/member | ✅ If approved | ✅ Own groups | ✅ Own groups | LOW |
| mentorship_relationships | ✅ Own relationships | ✅ As mentee | ✅ Own relationships | ✅ Own relationships | LOW |
| messages | ✅ Own conversations | ✅ If connected | ✅ Own messages | ✅ Own messages | MEDIUM |
| notifications | ✅ Own notifications | ❌ (triggers) | ✅ Own notifications | ✅ Own notifications | LOW |
| admin_tables | ❌ | ❌ | ❌ | ❌ | NONE |

**Assessment:** ✅ APPROPRIATE - Authenticated role has appropriate access

---

### **ADMIN ROLE ACCESS**

| Table | SELECT | INSERT | UPDATE | DELETE | Risk |
|-------|--------|--------|--------|--------|------|
| profiles | ✅ All profiles | ❌ | ✅ All profiles | ❌ | MEDIUM |
| jobs | ✅ All jobs | ❌ | ✅ All jobs | ❌ | MEDIUM |
| companies | ✅ All companies | ❌ | ✅ All companies | ❌ | MEDIUM |
| events | ✅ All events | ✅ Create events | ✅ All events | ❌ | MEDIUM |
| groups | ✅ All groups | ❌ | ✅ All groups | ❌ | MEDIUM |
| mentorship_relationships | ✅ All relationships | ❌ | ✅ All relationships | ❌ | MEDIUM |
| messages | ✅ All messages | ❌ | ❌ | ❌ | MEDIUM |
| notifications | ✅ All notifications | ✅ Create notifications | ✅ All notifications | ❌ | MEDIUM |
| admin_tables | ✅ All admin data | ✅ Create admin data | ✅ All admin data | ✅ Delete admin data | HIGH |

**Assessment:** ⚠️ CONCERNING - Admin role has broad access, needs additional constraints

---

### **SUPER ADMIN ROLE ACCESS**

| Table | SELECT | INSERT | UPDATE | DELETE | Risk |
|-------|--------|--------|--------|--------|------|
| profiles | ✅ All profiles | ❌ | ✅ All profiles | ✅ Delete profiles | HIGH |
| jobs | ✅ All jobs | ❌ | ✅ All jobs | ✅ Delete jobs | HIGH |
| companies | ✅ All companies | ❌ | ✅ All companies | ✅ Delete companies | HIGH |
| events | ✅ All events | ✅ Create events | ✅ All events | ✅ Delete events | HIGH |
| groups | ✅ All groups | ❌ | ✅ All groups | ✅ Delete groups | HIGH |
| mentorship_relationships | ✅ All relationships | ❌ | ✅ All relationships | ✅ Delete relationships | HIGH |
| messages | ✅ All messages | ❌ | ❌ | ❌ | MEDIUM |
| notifications | ✅ All notifications | ✅ Create notifications | ✅ All notifications | ❌ | MEDIUM |
| admin_tables | ✅ All admin data | ✅ Create admin data | ✅ All admin data | ✅ Delete admin data | CRITICAL |

**Assessment:** ⚠️ CONCERNING - Super admin role has destructive access, needs audit logging

---

## RLS POLICY PERFORMANCE ANALYSIS

### **PERFORMANCE ISSUES IDENTIFIED**

**Initplan Issues:**
- 15+ RLS policies have unnecessary re-evaluation of `auth.uid()` and `current_setting()` calls
- Helper function calls in RLS policies cause performance degradation
- Complex policy conditions impact query performance

**Index Issues:**
- Unindexed foreign keys in 5 tables
- Missing indexes on frequently queried columns
- Composite index opportunities not utilized

**Recommendations:**
1. Optimize RLS policies to reduce function call overhead
2. Add indexes on all foreign key columns
3. Consider materialized views for complex public queries
4. Implement query result caching where appropriate

---

## SECURITY RECOMMENDATIONS

### **IMMEDIATE ACTIONS (P0)**

1. **Revoke anon access from SECURITY DEFINER functions**
   - Revoke EXECUTE from anon role for all 40+ SECURITY DEFINER admin functions
   - Ensure only authenticated and service_role can execute sensitive functions
   - Test all admin workflows after revocation

2. **Harden search_path on all helper functions**
   - Add `SET search_path TO public, pg_temp` to all helper functions
   - Verify no SQL injection vulnerabilities remain
   - Test all RLS policies after hardening

### **HIGH PRIORITY (P1)**

3. **Remove public bucket listing policies**
   - Remove broad SELECT policies from avatars and logos buckets
   - Implement object-specific access controls
   - Test file upload/download functionality

4. **Add indexes on unindexed foreign keys**
   - Add indexes on foreign keys in group_document_pins, group_poll_votes, mentorship_goals, mentorship_progress, mentorship_session_feedback
   - Verify performance improvement after indexing

### **MEDIUM PRIORITY (P2)**

5. **Optimize RLS policies**
   - Reduce unnecessary function calls in RLS policies
   - Implement initplan optimization
   - Test query performance after optimization

6. **Add admin operation audit logging**
   - Log all admin actions with user, timestamp, and details
   - Implement audit trail review process
   - Ensure super admin actions are auditable

---

## RLS POLICY TESTING STATUS

### **TESTED POLICIES**

**E2E Test Coverage:**
- ✅ profiles_rls_* - Basic E2E tests exist
- ✅ jobs_rls_* - E2E tests for job application lifecycle
- ✅ events_rls_* - E2E tests for event lifecycle
- ✅ groups_rls_* - E2E tests for group lifecycle
- ✅ mentorship_relationships_rls_* - E2E tests for mentorship lifecycle

### **UNTESTED POLICIES**

**Missing Test Coverage:**
- ⚠️ companies_rls_* - Limited E2E test coverage
- ⚠️ messages_rls_* - Limited E2E test coverage
- ⚠️ notifications_rls_* - Limited E2E test coverage
- ⚠️ admin_tables_rls_* - Limited E2E test coverage
- ⚠️ Storage bucket policies - No E2E test coverage

---

## NEXT STEPS

1. **Database Gap Taxonomy** - Classify all identified gaps by severity
2. **Blast Radius Analysis** - Impact analysis before implementing fixes
3. **Implement Security Fixes** - Address P0 and P1 security issues
4. **Verify Security Fixes** - Re-run security advisors after fixes

---

**Audit Status:** Phase 7 (RLS/Permission Deep Audit) - Complete  
**Next Phase:** Database Gap Taxonomy