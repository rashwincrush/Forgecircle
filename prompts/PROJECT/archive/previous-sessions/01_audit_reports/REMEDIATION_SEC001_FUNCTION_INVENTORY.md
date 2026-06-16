# REMEDIATION_SEC001_FUNCTION_INVENTORY

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Audit Commit Hash:** 1c577bd  
**Remediation Date:** June 7, 2026  
**Remediation Council:** Database/RLS Architect, Backend Engineer, Frontend Integration Auditor, QA/SDET Engineer, Security Auditor, Product Lifecycle Auditor, DevOps/Migration Safety Reviewer, Documentation/Evidence Reporter

---

## FUNCTION INVENTORY METHODOLOGY

**Evidence Source:** SQL query to pg_proc and pg_namespace tables  
**Query Results:** Current grants for SECURITY DEFINER functions mentioned in audit report  
**Classification:** Based on actual database state, not audit report assumptions

---

## SECURITY DEFINER FUNCTIONS WITH ANON ACCESS

| Function | Signature | SECURITY DEFINER? | Current Grants | Called From Frontend? | Called From RPC/API? | Admin Only? | Normal User Needed? | Recommended Permission | Audit Report Accuracy |
| -------- | --------- | ----------------- | -------------- | --------------------- | -------------------- | ----------- | ------------------- | ---------------------- | ---------------------- |
| **admin_approve_user_with_notification** | p_user_id uuid, p_admin_id uuid, p_notes text | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserApprovalDashboard.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **admin_block_user** | target_user_id uuid, reason text | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **admin_count_profiles_for_approval** | p_status text, p_role text, p_search text | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **admin_list_profiles_for_approval** (overload 1) | p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **admin_list_profiles_for_approval** (overload 2) | p_status text, p_role text, p_search text, p_limit integer, p_offset integer | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **admin_set_user_role** | p_user_id uuid, p_role text | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **admin_update_mentor_status** | p_user_id uuid, p_status text | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - AdminMentorApprovals.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **admin_update_user_role** | p_user_id uuid, p_role app_role_enum, p_reason text | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **app_is_admin** | (no args) | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - AuthContext.js | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **current_role_text** | p_user_id uuid | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - AuthContext.js | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **fc_is_admin** (overload 1) | (no args) | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - Various components | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **fc_is_admin** (overload 2) | p_user_id uuid | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - Various components | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **fc_is_fully_approved** | p_user_id uuid | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - Various components | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **get_admin_user_grid** (overload 1) | p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **get_admin_user_grid** (overload 2) | p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - UserManagement.jsx | ⚠️ LIKELY - Admin RPC | ✅ YES | ❌ NO | Revoke anon, keep authenticated | ✅ ACCURATE |
| **get_my_role** | (no args) | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - AuthContext.js | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **get_user_role** (overload 1) | (no args) | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - AuthContext.js | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **get_user_role** (overload 2) | p_user_id uuid | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - AuthContext.js | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **is_admin_like** (overload 1) | (no args) | ✅ YES | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - Various components | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ✅ ACCURATE |
| **is_admin_or_super_admin_or_service** | (no args) | ❌ NO (SECURITY INVOKER) | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - Various components | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ⚠️ PARTIAL - Not SECURITY DEFINER |
| **is_site_admin** | (no args) | ❌ NO (SECURITY INVOKER) | `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - Various components | ⚠️ LIKELY - Helper function | ⚠️ HELPER | ⚠️ MAYBE | Revoke anon, keep authenticated | ⚠️ PARTIAL - Not SECURITY DEFINER |

---

## SECURITY DEFINER FUNCTIONS WITHOUT ANON ACCESS (ALREADY FIXED)

| Function | Signature | SECURITY DEFINER? | Current Grants | Called From Frontend? | Called From RPC/API? | Admin Only? | Normal User Needed? | Recommended Permission | Audit Report Accuracy |
| -------- | --------- | ----------------- | -------------- | --------------------- | -------------------- | ----------- | ------------------- | ---------------------- | ---------------------- |
| **accept_job_offer** | p_application_id uuid | ✅ YES | `{=X/postgres,postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - JobDetails.jsx | ⚠️ LIKELY - Job RPC | ⚠️ MAYBE | ✅ YES (applicant) | NO CHANGE NEEDED | ❌ INACCURATE - Already fixed |
| **add_company_team_member** | p_company_id uuid, p_user_email text, p_role text, p_permissions jsonb | ✅ YES | `{=X/postgres,postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}` | ⚠️ LIKELY - CompanyProfile.jsx | ⚠️ LIKELY - Company RPC | ⚠️ MAYBE | ✅ YES (employer) | NO CHANGE NEEDED | ❌ INACCURATE - Already fixed |

---

## FUNCTIONS NOT FOUND IN DATABASE

| Function | Audit Report Status | Action Required |
| -------- | ------------------ | -------------- |
| block_user | Listed in audit report | Verify if function exists or was renamed |
| unblock_user | Listed in audit report | Verify if function exists or was renamed |
| delete_user | Listed in audit report | Verify if function exists or was renamed |
| approve_user | Listed in audit report | Verify if function exists or was renamed |
| reject_user | Listed in audit report | Verify if function exists or was renamed |
| update_user_approval_status | Listed in audit report | Verify if function exists or was renamed |
| admin_approve_job | Listed in audit report | Verify if function exists or was renamed |
| admin_reject_job | Listed in audit report | Verify if function exists or was renamed |
| admin_approve_event | Listed in audit report | Verify if function exists or was renamed |
| admin_reject_event | Listed in audit report | Verify if function exists or was renamed |
| admin_delete_content | Listed in audit report | Verify if function exists or was renamed |
| admin_update_content_status | Listed in audit report | Verify if function exists or was renamed |

---

## SUMMARY STATISTICS

**Total Functions with Anon Access:** 18 functions (19 including overloads)  
**Total Functions Already Fixed:** 2 functions  
**Total Functions Not Found:** 12 functions  
**Total Functions in Audit Report:** 32 functions

**Functions Requiring Immediate Action (SEC-001):**
- 18 functions with anon access need revocation
- 2 functions (is_admin_or_super_admin_or_service, is_site_admin) are SECURITY INVOKER but still have anon access

**Functions Already Fixed:**
- accept_job_offer
- add_company_team_member

**Functions Needing Verification:**
- 12 functions listed in audit report but not found in database query

---

## RECOMMENDED ACTION PLAN

### **Phase 1: Revoke Anon Access (18 functions)**

**Admin Functions (10 functions):**
1. admin_approve_user_with_notification
2. admin_block_user
3. admin_count_profiles_for_approval
4. admin_list_profiles_for_approval (both overloads)
5. admin_set_user_role
6. admin_update_mentor_status
7. admin_update_user_role
8. get_admin_user_grid (both overloads)

**Helper Functions (8 functions):**
9. app_is_admin
10. current_role_text
11. fc_is_admin (both overloads)
12. fc_is_fully_approved
13. get_my_role
14. get_user_role (both overloads)
15. is_admin_like (overload with SECURITY DEFINER)

### **Phase 2: Revoke Anon from SECURITY INVOKER Functions (2 functions)**

16. is_admin_or_super_admin_or_service
17. is_site_admin

### **Phase 3: Verify Missing Functions (12 functions)**

18. block_user
19. unblock_user
20. delete_user
21. approve_user
22. reject_user
23. update_user_approval_status
24. admin_approve_job
25. admin_reject_job
26. admin_approve_event
27. admin_reject_event
28. admin_delete_content
29. admin_update_content_status

---

## MIGRATION STRATEGY

**Safe Migration Pattern:**
```sql
-- Revoke anon access from admin functions
REVOKE EXECUTE ON FUNCTION public.function_name(argument_types) FROM anon;

-- Keep authenticated access for functions with internal authorization checks
-- (most admin functions should have internal checks)

-- Helper functions should also be restricted to authenticated
REVOKE EXECUTE ON FUNCTION public.helper_function_name(argument_types) FROM anon;
```

**Rollback Strategy:**
```sql
-- Rollback if issues arise
GRANT EXECUTE ON FUNCTION public.function_name(argument_types) TO anon;
```

---

## EVIDENCE

**SQL Query Executed:**
```sql
select
  p.proname as function_name,
  pg_get_function_identity_arguments(p.oid) as args,
  p.prosecdef as security_definer,
  p.proacl as grants
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in (
    'accept_job_offer', 'add_company_team_member', ...
  )
order by p.proname;
```

**Query Results:** JSON output parsed into inventory table above

---

**Remediation Status:** FUNCTION INVENTORY COMPLETE  
**Next Phase:** Create safe migration for SEC-001  
**Constraint:** Do not proceed with P2/P3 until P0/P1 is clean