-- ============================================================================
-- SECURITY FIX: Revoke anon access from SECURITY DEFINER functions
-- Description: Revoke EXECUTE permission from anon role for SECURITY DEFINER
--              admin and helper functions to prevent unauthorized execution
-- Risk: CRITICAL - Unauthorized users can execute sensitive operations
-- Blast Radius: All admin operations, user management, content approval
-- Approval Required: ✅ YES - Human approval required for production deployment
-- ============================================================================

-- ============================================================================
-- MIGRATION STRATEGY
-- ============================================================================
-- 1. Revoke anon access from admin functions (8 functions)
-- 2. Revoke anon access from helper functions (8 functions)
-- 3. Keep authenticated access for all functions (they have internal guards)
-- 4. Do not modify functions already fixed (accept_job_offer, add_company_team_member)
-- 5. Do not modify functions not found in database (12 functions from audit report)
-- ============================================================================

begin;

-- ============================================================================
-- ADMIN FUNCTIONS WITH INTERNAL AUTHORIZATION GUARDS
-- All these functions have internal admin checks and are safe for authenticated
-- ============================================================================

-- Function 1: admin_approve_user_with_notification
-- Guard: IF v_caller_id IS NULL THEN RETURN error; IF NOT v_is_admin THEN RETURN error;
REVOKE EXECUTE ON FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text) FROM anon;

-- Function 2: admin_block_user
-- Guard: IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true) THEN RAISE EXCEPTION 'Unauthorized';
REVOKE EXECUTE ON FUNCTION public.admin_block_user(target_user_id uuid, reason text) FROM anon;

-- Function 3: admin_count_profiles_for_approval
-- Guard: and exists (select 1 from public.profiles where id = auth.uid() and role in ('admin', 'super_admin'));
REVOKE EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(p_status text, p_role text, p_search text) FROM anon;

-- Function 4: admin_list_profiles_for_approval (overload 1)
-- Guard: where public.app_is_admin()
REVOKE EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer) FROM anon;

-- Function 5: admin_list_profiles_for_approval (overload 2)
-- Guard: exists (select 1 from public.profiles where id = auth.uid() and role in ('admin', 'super_admin'))
REVOKE EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status text, p_role text, p_search text, p_limit integer, p_offset integer) FROM anon;

-- Function 6: admin_set_user_role
-- Guard: Delegates to admin_update_user_role which has internal admin check
REVOKE EXECUTE ON FUNCTION public.admin_set_user_role(p_user_id uuid, p_role text) FROM anon;

-- Function 7: admin_update_user_role
-- Guard: IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Only admins can update user roles';
REVOKE EXECUTE ON FUNCTION public.admin_update_user_role(p_user_id uuid, p_role app_role_enum, p_reason text) FROM anon;

-- Function 8: admin_update_mentor_status
-- Guard: if v_current_user_role not in ('admin', 'super_admin') then raise exception 'not_authorized';
REVOKE EXECUTE ON FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text) FROM anon;

-- Function 9: get_admin_user_grid (overload 1)
-- Guard: WHERE public.app_is_admin()
REVOKE EXECUTE ON FUNCTION public.get_admin_user_grid(p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer) FROM anon;

-- Function 10: get_admin_user_grid (overload 2)
-- Guard: WHERE public.app_is_admin()
REVOKE EXECUTE ON FUNCTION public.get_admin_user_grid(p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer) FROM anon;

-- ============================================================================
-- HELPER FUNCTIONS (SAFE FOR AUTHENTICATED, RETURN FALSE/NULL FOR ANON)
-- These functions return safe results for anon (false/null) and correct results for authenticated
-- ============================================================================

-- Function 11: app_is_admin
-- Behavior: Calls app_is_admin_of(auth.uid()) - returns false for anon (auth.uid() is null)
REVOKE EXECUTE ON FUNCTION public.app_is_admin() FROM anon;

-- Function 12: fc_is_admin (overload 1)
-- Behavior: Calls app_is_admin_of(auth.uid()) - returns false for anon
REVOKE EXECUTE ON FUNCTION public.fc_is_admin() FROM anon;

-- Function 13: fc_is_admin (overload 2)
-- Behavior: Calls app_is_admin_of(p_user_id) - returns false for anon if p_user_id is null
REVOKE EXECUTE ON FUNCTION public.fc_is_admin(p_user_id uuid) FROM anon;

-- Function 14: fc_is_fully_approved
-- Behavior: Returns false for anon (p_user_id defaults to auth.uid() which is null)
REVOKE EXECUTE ON FUNCTION public.fc_is_fully_approved(p_user_id uuid) FROM anon;

-- Function 15: get_my_role
-- Behavior: Returns null for anon (auth.uid() is null)
REVOKE EXECUTE ON FUNCTION public.get_my_role() FROM anon;

-- Function 16: get_user_role (overload 1)
-- Behavior: Calls get_user_role(auth.uid()) - returns null for anon
REVOKE EXECUTE ON FUNCTION public.get_user_role() FROM anon;

-- Function 17: get_user_role (overload 2)
-- Behavior: Returns null for anon if p_user_id is null
REVOKE EXECUTE ON FUNCTION public.get_user_role(p_user_id uuid) FROM anon;

-- Function 18: current_role_text
-- Behavior: Returns null for anon (p_user_id defaults to auth.uid() which is null)
REVOKE EXECUTE ON FUNCTION public.current_role_text(p_user_id uuid) FROM anon;

-- Function 19: is_admin_like (overload with SECURITY DEFINER)
-- Behavior: Returns false for anon (auth.uid() is null)
REVOKE EXECUTE ON FUNCTION public.is_admin_like(uuid) FROM anon;

-- ============================================================================
-- SECURITY INVOKER FUNCTIONS (NOT SECURITY DEFINER BUT STILL HAVE ANON ACCESS)
-- These are SECURITY INVOKER but still have anon access - revoke for consistency
-- ============================================================================

-- Function 20: is_admin_or_super_admin_or_service
-- Behavior: SECURITY INVOKER, but revoke anon for consistency
REVOKE EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() FROM anon;

-- Function 21: is_site_admin
-- Behavior: SECURITY INVOKER, but revoke anon for consistency
REVOKE EXECUTE ON FUNCTION public.is_site_admin() FROM anon;

-- ============================================================================
-- FUNCTIONS ALREADY FIXED (NO CHANGE NEEDED)
-- These functions already do not have anon access
-- ============================================================================
-- accept_job_offer - Already has only authenticated access
-- add_company_team_member - Already has only authenticated access

-- ============================================================================
-- FUNCTIONS NOT FOUND IN DATABASE (DO NOT MODIFY)
-- These functions were listed in audit report but not found in database query
-- ============================================================================
-- block_user, unblock_user, delete_user, approve_user, reject_user
-- update_user_approval_status, admin_approve_job, admin_reject_job
-- admin_approve_event, admin_reject_event, admin_delete_content, admin_update_content_status

commit;

-- ============================================================================
-- ROLLBACK MIGRATION (USE ONLY IF ISSUES ARISE)
-- ============================================================================
-- This rollback migration re-grants anon access to all functions
-- Use only if admin workflows break after permission revocation
-- ============================================================================

-- begin;

-- -- Re-grant anon access to admin functions
-- GRANT EXECUTE ON FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text) TO anon;
-- GRANT EXECUTE ON FUNCTION public.admin_block_user(target_user_id uuid, reason text) TO anon;
-- GRANT EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(p_status text, p_role text, p_search text) TO anon;
-- GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer) TO anon;
-- GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status text, p_role text, p_search text, p_limit integer, p_offset integer) TO anon;
-- GRANT EXECUTE ON FUNCTION public.admin_set_user_role(p_user_id uuid, p_role text) TO anon;
-- GRANT EXECUTE ON FUNCTION public.admin_update_user_role(p_user_id uuid, p_role app_role_enum, p_reason text) TO anon;
-- GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text) TO anon;
-- GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer) TO anon;
-- GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer) TO anon;

-- -- Re-grant anon access to helper functions
-- GRANT EXECUTE ON FUNCTION public.app_is_admin() TO anon;
-- GRANT EXECUTE ON FUNCTION public.fc_is_admin() TO anon;
-- GRANT EXECUTE ON FUNCTION public.fc_is_admin(p_user_id uuid) TO anon;
-- GRANT EXECUTE ON FUNCTION public.fc_is_fully_approved(p_user_id uuid) TO anon;
-- GRANT EXECUTE ON FUNCTION public.get_my_role() TO anon;
-- GRANT EXECUTE ON FUNCTION public.get_user_role() TO anon;
-- GRANT EXECUTE ON FUNCTION public.get_user_role(p_user_id uuid) TO anon;
-- GRANT EXECUTE ON FUNCTION public.current_role_text(p_user_id uuid) TO anon;
-- GRANT EXECUTE ON FUNCTION public.is_admin_like() TO anon;

-- -- Re-grant anon access to SECURITY INVOKER functions
-- GRANT EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() TO anon;
-- GRANT EXECUTE ON FUNCTION public.is_site_admin() TO anon;

-- commit;

-- ============================================================================
-- VERIFICATION QUERIES (RUN AFTER MIGRATION)
-- ============================================================================
-- Query 1: Verify anon no longer has access to admin functions
-- SELECT proname, proacl FROM pg_proc 
-- WHERE prosecdef = true 
-- AND proacl::text LIKE '%anon%'
-- ORDER BY proname;
-- Expected: Empty set (no SECURITY DEFINER functions with anon access)

-- Query 2: Verify authenticated still has access to admin functions
-- SELECT proname, proacl FROM pg_proc 
-- WHERE prosecdef = true 
-- AND proname IN ('admin_approve_user_with_notification', 'admin_block_user', ...)
-- AND proacl::text LIKE '%authenticated%'
-- ORDER BY proname;
-- Expected: All functions have authenticated access

-- Query 3: Verify helper functions return safe results for anon
-- SELECT public.app_is_admin();
-- Expected: false (returns false for anon)

-- Query 4: Verify helper functions return correct results for authenticated
-- (Run as authenticated user)
-- SELECT public.app_is_admin();
-- Expected: true/false based on actual user role