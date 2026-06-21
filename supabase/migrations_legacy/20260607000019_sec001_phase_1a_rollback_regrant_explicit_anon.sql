-- ============================================================================
-- ROLLBACK: SEC-001 Phase 1A
-- Description: Re-grant explicit anon EXECUTE to the 21 functions revoked
--              by Phase 1A migration.
--              This ONLY restores explicit 'anon=X/postgres' grants.
--              PUBLIC execute grants (=X/postgres) remain unchanged.
--              Use ONLY if Phase 1A caused admin workflow breakage.
-- Risk: LOW - Restores previous (insecure) state; PUBLIC grants already allow
--              anon execution, so this rollback has minimal security impact.
-- Approval Required: YES - Human approval required before rollback
-- Functions Affected: 21 (same as Phase 1A)
-- ============================================================================

begin;

-- ============================================================================
-- USER APPROVAL FUNCTIONS (10 functions)
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(p_status text, p_role text, p_search text) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status text, p_role text, p_search text, p_limit integer, p_offset integer) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_update_user_role(p_user_id uuid, p_role app_role_enum, p_reason text) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text) TO anon;
GRANT EXECUTE ON FUNCTION public.admin_set_user_role(p_user_id uuid, p_role text) TO anon;

-- ============================================================================
-- USER BLOCKING FUNCTIONS (1 function)
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.admin_block_user(target_user_id uuid, reason text) TO anon;

-- ============================================================================
-- ROLE MANAGEMENT / HELPER FUNCTIONS (9 functions)
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.app_is_admin() TO anon;
GRANT EXECUTE ON FUNCTION public.fc_is_admin() TO anon;
GRANT EXECUTE ON FUNCTION public.fc_is_admin(p_user_id uuid) TO anon;
GRANT EXECUTE ON FUNCTION public.fc_is_fully_approved(p_user_id uuid) TO anon;
GRANT EXECUTE ON FUNCTION public.get_my_role() TO anon;
GRANT EXECUTE ON FUNCTION public.get_user_role() TO anon;
GRANT EXECUTE ON FUNCTION public.get_user_role(p_user_id uuid) TO anon;
GRANT EXECUTE ON FUNCTION public.current_role_text(p_user_id uuid) TO anon;
GRANT EXECUTE ON FUNCTION public.is_admin_like(uuid) TO anon;

-- ============================================================================
-- SECURITY INVOKER FUNCTIONS (2 functions)
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() TO anon;
GRANT EXECUTE ON FUNCTION public.is_site_admin() TO anon;

-- ============================================================================
-- ADMIN DASHBOARD FUNCTIONS (2 overloads already covered above)
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer) TO anon;
GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer) TO anon;

commit;

-- ============================================================================
-- VERIFICATION QUERIES (RUN AFTER ROLLBACK)
-- ============================================================================

-- Query 1: Verify all 21 functions have explicit anon grant
-- SELECT proname, proacl
-- FROM pg_proc p
-- WHERE p.proname IN (
--   'admin_approve_user_with_notification',
--   'admin_block_user',
--   'admin_count_profiles_for_approval',
--   'admin_list_profiles_for_approval',
--   'admin_set_user_role',
--   'admin_update_user_role',
--   'admin_update_mentor_status',
--   'get_admin_user_grid',
--   'app_is_admin',
--   'fc_is_admin',
--   'fc_is_fully_approved',
--   'get_my_role',
--   'get_user_role',
--   'current_role_text',
--   'is_admin_like',
--   'is_admin_or_super_admin_or_service',
--   'is_site_admin'
-- )
-- AND p.proacl::text LIKE '%anon=X/%';
-- Expected: 21 rows

-- Query 2: Verify anon can still execute (via PUBLIC grants)
-- SELECT proname, has_function_privilege('anon', oid, 'EXECUTE') as anon_can
-- FROM pg_proc
-- WHERE proname LIKE 'admin_%'
-- ORDER BY proname;
-- Expected: All true (PUBLIC grants still present)
