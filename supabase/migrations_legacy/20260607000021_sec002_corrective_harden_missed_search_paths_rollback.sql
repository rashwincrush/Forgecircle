-- ============================================================================
-- ROLLBACK: SEC-002 Corrective Migration
-- Description: Remove search_path hardening from 3 overloads.
--              WARNING: Reverting search_path hardening is NOT recommended.
--              Only use if hardened functions cause unexpected compatibility
--              issues with existing code or extensions.
--              This restores the mutable search_path state (security risk).
-- Risk: MEDIUM -- Restores search_path injection vulnerability
-- Approval Required: YES -- Human approval required
-- ============================================================================

begin;

-- Rollback 1: create_e2e_test_users() -- no args overload
-- Removes explicit search_path, restoring mutable default
ALTER FUNCTION public.create_e2e_test_users()
RESET search_path;

-- Rollback 2: create_e2e_test_profiles() -- no args overload
ALTER FUNCTION public.create_e2e_test_profiles()
RESET search_path;

-- Rollback 3: admin_update_profile_approval_temp(p_profile_id, p_decision, p_notes)
ALTER FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text)
RESET search_path;

commit;

-- ============================================================================
-- VERIFICATION QUERIES (RUN AFTER ROLLBACK)
-- ============================================================================

-- Query 1: Verify all 3 overloads now have null proconfig (mutable search_path)
-- SELECT proname, pg_get_function_identity_arguments(p.oid) as args, proconfig
-- FROM pg_proc p
-- JOIN pg_namespace n ON n.oid = p.pronamespace
-- WHERE n.nspname = 'public'
--   AND p.proname IN ('create_e2e_test_users', 'create_e2e_test_profiles', 'admin_update_profile_approval_temp')
-- ORDER BY proname, args;
-- Expected: All 3 rows show proconfig = null
