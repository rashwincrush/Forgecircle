-- ============================================================================
-- SECURITY FIX: SEC-001 Batch 1B
-- Description: Revoke PUBLIC execute from admin/security functions
--              These functions should never be callable by anonymous users.
--              They are kept callable by authenticated users because internal
--              guards enforce admin/super_admin role requirements.
-- Risk: CRITICAL - Admin functions exposed to anon
-- Blast Radius: All admin operations
-- Approval Required: YES - Human approval required
-- Functions Affected: 38 admin/security functions
-- ============================================================================

begin;

-- ============================================================================
-- USER APPROVAL FUNCTIONS (Admin approves/rejects users)
-- Internal Guard: Checks caller is admin/super_admin
-- ============================================================================

-- Approves user profile with notification
-- Guard: IF v_caller_id IS NULL THEN RETURN error; IF NOT v_is_admin THEN RETURN error;
REVOKE EXECUTE ON FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text) TO authenticated;

-- Counts profiles pending approval
-- Guard: exists (select 1 from public.profiles where id = auth.uid() and role in ('admin', 'super_admin'));
REVOKE EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(p_status text, p_role text, p_search text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(p_status text, p_role text, p_search text) TO authenticated;

-- Lists profiles pending approval (overload 1)
-- Guard: exists (select 1 from public.profiles where id = auth.uid() and role in ('admin', 'super_admin'));
REVOKE EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status text, p_role text, p_search text, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status text, p_role text, p_search text, p_limit integer, p_offset integer) TO authenticated;

-- Lists profiles pending approval (overload 2)
-- Guard: public.app_is_admin()
REVOKE EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer) TO authenticated;

-- Updates profile approval status
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text) TO authenticated;

-- Updates profile approval status (temp version, overload 1)
-- Guard: NEEDS VERIFICATION - also has mutable search_path
REVOKE EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid) TO authenticated;

-- Updates profile approval status (temp version, overload 2)
-- Guard: NEEDS VERIFICATION - also has mutable search_path
REVOKE EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text) TO authenticated;

-- ============================================================================
-- USER BLOCKING FUNCTIONS (Admin blocks/unblocks users)
-- Internal Guard: Checks caller is admin
-- ============================================================================

-- Blocks user and related cleanup
-- Guard: IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true) THEN RAISE EXCEPTION 'Unauthorized';
REVOKE EXECUTE ON FUNCTION public.admin_block_user(target_user_id uuid, reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_block_user(target_user_id uuid, reason text) TO authenticated;

-- Unblocks user
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_unblock_user(target_user_id uuid, unblock_note text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_unblock_user(target_user_id uuid, unblock_note text) TO authenticated;

-- Toggles user active status
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_toggle_active(p_user_id uuid, p_is_active boolean, p_reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_toggle_active(p_user_id uuid, p_is_active boolean, p_reason text) TO authenticated;

-- Soft deletes user
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_soft_delete_user(target uuid, p_reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_soft_delete_user(target uuid, p_reason text) TO authenticated;

-- Deletes user via RPC
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_delete_user_rpc(target uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_user_rpc(target uuid) TO authenticated;

-- Fallback user deletion
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_delete_user_fallback(target_user_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_user_fallback(target_user_id uuid) TO authenticated;

-- Restores deleted user
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_restore_user(target uuid, p_reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_restore_user(target uuid, p_reason text) TO authenticated;

-- Purges user data
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_purge_user_data(target uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_purge_user_data(target uuid) TO authenticated;

-- ============================================================================
-- ROLE MANAGEMENT FUNCTIONS (Admin updates user roles)
-- Internal Guard: Checks caller is admin/super_admin
-- ============================================================================

-- Updates user role
-- Guard: IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'Only admins can update user roles';
REVOKE EXECUTE ON FUNCTION public.admin_update_user_role(p_user_id uuid, p_role app_role_enum, p_reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_user_role(p_user_id uuid, p_role app_role_enum, p_reason text) TO authenticated;

-- Sets user role (delegates to admin_update_user_role)
-- Guard: Delegates to admin_update_user_role
REVOKE EXECUTE ON FUNCTION public.admin_set_user_role(p_user_id uuid, p_role text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_user_role(p_user_id uuid, p_role text) TO authenticated;

-- ============================================================================
-- MENTOR MANAGEMENT FUNCTIONS (Admin manages mentors)
-- Internal Guard: Checks caller is admin
-- ============================================================================

-- Updates mentor status
-- Guard: if v_current_user_role not in ('admin', 'super_admin') then raise exception 'not_authorized';
REVOKE EXECUTE ON FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text) TO authenticated;

-- Updates mentee status
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_update_mentee_status(p_user_id uuid, p_status text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_mentee_status(p_user_id uuid, p_status text) TO authenticated;

-- ============================================================================
-- CONTENT MODERATION FUNCTIONS (Admin moderates content)
-- Internal Guard: NEEDS VERIFICATION for each
-- ============================================================================

-- Deletes event
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_delete_event(p_event_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_event(p_event_id uuid) TO authenticated;

-- Deletes job
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_delete_job(p_job_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_job(p_job_id uuid) TO authenticated;

-- Deletes group post
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_delete_group_post(p_post_id uuid, p_admin_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_group_post(p_post_id uuid, p_admin_id uuid) TO authenticated;

-- Moderates group
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_moderate_group(p_group_id uuid, p_action text, p_reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_moderate_group(p_group_id uuid, p_action text, p_reason text) TO authenticated;

-- Reviews group
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text) TO authenticated;

-- Sets group approval
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_set_group_approval(p_group_id uuid, p_status text, p_reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_group_approval(p_group_id uuid, p_status text, p_reason text) TO authenticated;

-- Sets job approval (overload 1)
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean) TO authenticated;

-- Sets job approval (overload 2)
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text) TO authenticated;

-- Toggles job verification
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_toggle_job_verification(p_job_id uuid, p_verified boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_toggle_job_verification(p_job_id uuid, p_verified boolean) TO authenticated;

-- ============================================================================
-- ADMIN DASHBOARD/ANALYTICS FUNCTIONS
-- Internal Guard: NEEDS VERIFICATION for each
-- ============================================================================

-- Gets admin user grid (overload 1)
-- Guard: WHERE public.app_is_admin()
REVOKE EXECUTE ON FUNCTION public.get_admin_user_grid(p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer) TO authenticated;

-- Gets admin user grid (overload 2)
-- Guard: WHERE public.app_is_admin()
REVOKE EXECUTE ON FUNCTION public.get_admin_user_grid(p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer) TO authenticated;

-- Gets admin users list
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_list_users_with_last_login(p_search text, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_users_with_last_login(p_search text, p_limit integer, p_offset integer) TO authenticated;

-- Gets admin dashboard metrics
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_pending_counts() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_pending_counts() TO authenticated;

-- Gets admin pending feed
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_pending_feed() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_pending_feed() TO authenticated;

-- Gets admin total profiles count
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_total_profiles() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_total_profiles() TO authenticated;

-- Gets profile approval audit
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_get_profile_approval_audit(p_profile_id uuid, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_profile_approval_audit(p_profile_id uuid, p_limit integer, p_offset integer) TO authenticated;

-- Gets validation runs
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_get_validation_runs(p_limit integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_validation_runs(p_limit integer) TO authenticated;

-- Runs validation
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_run_validation(p_scope text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_run_validation(p_scope text) TO authenticated;

-- Gets event volunteers
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_get_event_volunteers(p_event_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_event_volunteers(p_event_id uuid) TO authenticated;

-- Gets event feedback CSV
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_get_event_feedback_csv(p_event_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_event_feedback_csv(p_event_id uuid) TO authenticated;

-- Gets admin avatar
-- Guard: NEEDS VERIFICATION
REVOKE EXECUTE ON FUNCTION public.admin_get_avatar(p_user_id uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_avatar(p_user_id uuid) TO authenticated;

commit;

-- ============================================================================
-- ROLLBACK MIGRATION (USE ONLY IF ISSUES ARISE)
-- ============================================================================
-- Uncomment and run this section to restore PUBLIC execute grants
-- ============================================================================

-- begin;

-- -- USER APPROVAL FUNCTIONS
-- GRANT EXECUTE ON FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(p_status text, p_role text, p_search text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status text, p_role text, p_search text, p_limit integer, p_offset integer) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text) TO PUBLIC;

-- -- USER BLOCKING FUNCTIONS
-- GRANT EXECUTE ON FUNCTION public.admin_block_user(target_user_id uuid, reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_unblock_user(target_user_id uuid, unblock_note text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_toggle_active(p_user_id uuid, p_is_active boolean, p_reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_soft_delete_user(target uuid, p_reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_delete_user_rpc(target uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_delete_user_fallback(target_user_id uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_restore_user(target uuid, p_reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_purge_user_data(target uuid) TO PUBLIC;

-- -- ROLE MANAGEMENT FUNCTIONS
-- GRANT EXECUTE ON FUNCTION public.admin_update_user_role(p_user_id uuid, p_role app_role_enum, p_reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_set_user_role(p_user_id uuid, p_role text) TO PUBLIC;

-- -- MENTOR MANAGEMENT FUNCTIONS
-- GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_update_mentee_status(p_user_id uuid, p_status text) TO PUBLIC;

-- -- CONTENT MODERATION FUNCTIONS
-- GRANT EXECUTE ON FUNCTION public.admin_delete_event(p_event_id uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_delete_job(p_job_id uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_delete_group_post(p_post_id uuid, p_admin_id uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_moderate_group(p_group_id uuid, p_action text, p_reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_set_group_approval(p_group_id uuid, p_status text, p_reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_toggle_job_verification(p_job_id uuid, p_verified boolean) TO PUBLIC;

-- -- ADMIN DASHBOARD/ANALYTICS FUNCTIONS
-- GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_list_users_with_last_login(p_search text, p_limit integer, p_offset integer) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_pending_counts() TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_pending_feed() TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_total_profiles() TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_get_profile_approval_audit(p_profile_id uuid, p_limit integer, p_offset integer) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_get_validation_runs(p_limit integer) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_run_validation(p_scope text) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_get_event_volunteers(p_event_id uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_get_event_feedback_csv(p_event_id uuid) TO PUBLIC;
-- GRANT EXECUTE ON FUNCTION public.admin_get_avatar(p_user_id uuid) TO PUBLIC;

-- commit;

-- ============================================================================
-- VERIFICATION QUERIES (RUN AFTER MIGRATION)
-- ============================================================================

-- Query 1: Verify no admin function has PUBLIC execute
-- SELECT proname, proacl
-- FROM pg_proc p
-- WHERE p.proname LIKE 'admin_%'
--   AND p.proacl::text LIKE '%=X/%'
-- ORDER BY proname;
-- Expected: Empty set

-- Query 2: Verify admin functions have authenticated execute
-- SELECT proname, proacl
-- FROM pg_proc p
-- WHERE p.proname LIKE 'admin_%'
--   AND NOT (p.proacl::text LIKE '%authenticated=X/%')
-- ORDER BY proname;
-- Expected: Empty set (all admin functions have authenticated grant)

-- Query 3: Verify anon cannot execute admin functions
-- SELECT proname, has_function_privilege('anon', oid, 'EXECUTE') as anon_can
-- FROM pg_proc
-- WHERE proname LIKE 'admin_%'
-- ORDER BY proname;
-- Expected: All rows show anon_can = false

-- Query 4: Verify authenticated can execute admin functions
-- SELECT proname, has_function_privilege('authenticated', oid, 'EXECUTE') as auth_can
-- FROM pg_proc
-- WHERE proname LIKE 'admin_%'
-- ORDER BY proname;
-- Expected: All rows show auth_can = true
