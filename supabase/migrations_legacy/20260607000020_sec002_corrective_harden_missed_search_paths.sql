-- ============================================================================
-- SECURITY FIX: SEC-002 Corrective Migration
-- Description: Harden search_path on 3 overloads missed by previous migrations.
--              Previous migrations hardened some overloads but missed:
--              - create_e2e_test_users()               (no args)
--              - create_e2e_test_profiles()             (no args)
--              - admin_update_profile_approval_temp()   (p_profile_id overload)
-- Risk: MEDIUM -- Mutable search_path allows search_path injection attacks
-- Approval Required: YES -- Human approval required before application
-- Functions Affected: 3 overloads
-- ============================================================================

begin;

-- Fix 1: create_e2e_test_users() -- no args overload
-- Previous status: proconfig = null (no search_path set)
-- Advisor status: still flagged as function_search_path_mutable
ALTER FUNCTION public.create_e2e_test_users()
SET search_path = 'public', 'pg_temp';

-- Fix 2: create_e2e_test_profiles() -- no args overload
-- Previous status: proconfig = null (no search_path set)
-- Advisor status: still flagged as function_search_path_mutable
ALTER FUNCTION public.create_e2e_test_profiles()
SET search_path = 'public', 'pg_temp';

-- Fix 3: admin_update_profile_approval_temp(p_profile_id, p_decision, p_notes)
-- Previous status: proconfig = null (no search_path set)
-- Also has NO_GUARD_FOUND (patched separately in SEC-001 patch migration)
ALTER FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)
SET search_path = 'public', 'pg_temp';

commit;

-- ============================================================================
-- VERIFICATION QUERIES (RUN AFTER MIGRATION)
-- ============================================================================

-- Query 1: Verify all 3 overloads now have search_path set
-- SELECT proname, pg_get_function_identity_arguments(p.oid) as args, proconfig
-- FROM pg_proc p
-- JOIN pg_namespace n ON n.oid = p.pronamespace
-- WHERE n.nspname = 'public'
--   AND p.proname IN ('create_e2e_test_users', 'create_e2e_test_profiles', 'admin_update_profile_approval_temp')
-- ORDER BY proname, args;
-- Expected: All 3 rows show proconfig containing 'search_path=public, pg_temp'

-- Query 2: Verify Security Advisor no longer flags these functions
-- (Run get_advisors and check function_search_path_mutable lint)
-- Expected: No entries for the 3 patched overloads
