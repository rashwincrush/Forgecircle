-- ============================================================================
-- ROLLBACK: SEC-001 Batch 1B
-- Description: Re-grant PUBLIC execute to all 38 admin/security functions
--              Use ONLY if Batch 1B migration causes admin workflow breakage.
-- Risk: LOW - Restores previous (insecure) state
-- Approval Required: YES - Human approval required before rollback
-- ============================================================================

begin;

-- ============================================================================
-- USER APPROVAL FUNCTIONS
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(p_status text, p_role text, p_search text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status text, p_role text, p_search text, p_limit integer, p_offset integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(p_status profile_approval_status, p_role app_role_enum, p_limit integer, p_offset integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp(p_profile_id uuid, p_decision text, p_notes text) TO PUBLIC;

-- ============================================================================
-- USER BLOCKING FUNCTIONS
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.admin_block_user(target_user_id uuid, reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_unblock_user(target_user_id uuid, unblock_note text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_toggle_active(p_user_id uuid, p_is_active boolean, p_reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_soft_delete_user(target uuid, p_reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_user_rpc(target uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_user_fallback(target_user_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_restore_user(target uuid, p_reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_purge_user_data(target uuid) TO PUBLIC;

-- ============================================================================
-- ROLE MANAGEMENT FUNCTIONS
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.admin_update_user_role(p_user_id uuid, p_role app_role_enum, p_reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_user_role(p_user_id uuid, p_role text) TO PUBLIC;

-- ============================================================================
-- MENTOR MANAGEMENT FUNCTIONS
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(p_user_id uuid, p_status text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_mentee_status(p_user_id uuid, p_status text) TO PUBLIC;

-- ============================================================================
-- CONTENT MODERATION FUNCTIONS
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.admin_delete_event(p_event_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_job(p_job_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_group_post(p_post_id uuid, p_admin_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_moderate_group(p_group_id uuid, p_action text, p_reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_group_approval(p_group_id uuid, p_status text, p_reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_toggle_job_verification(p_job_id uuid, p_verified boolean) TO PUBLIC;

-- ============================================================================
-- ADMIN DASHBOARD/ANALYTICS FUNCTIONS
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_search text, p_role app_role_enum, p_status text, p_limit integer, p_offset integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_admin_user_grid(p_status profile_approval_status, p_role app_role_enum, p_search text, p_limit integer, p_offset integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_list_users_with_last_login(p_search text, p_limit integer, p_offset integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_pending_counts() TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_pending_feed() TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_total_profiles() TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_profile_approval_audit(p_profile_id uuid, p_limit integer, p_offset integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_validation_runs(p_limit integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_run_validation(p_scope text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_event_volunteers(p_event_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_event_feedback_csv(p_event_id uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_get_avatar(p_user_id uuid) TO PUBLIC;

commit;

-- ============================================================================
-- VERIFICATION QUERIES (RUN AFTER ROLLBACK)
-- ============================================================================

-- Query 1: Verify admin functions have PUBLIC execute
-- SELECT proname, proacl
-- FROM pg_proc p
-- WHERE p.proname LIKE 'admin_%'
--   AND p.proacl::text LIKE '%=X/%'
-- ORDER BY proname;
-- Expected: All 38 functions have =X/postgres

-- Query 2: Verify anon can execute admin functions
-- SELECT proname, has_function_privilege('anon', oid, 'EXECUTE') as anon_can
-- FROM pg_proc
-- WHERE proname LIKE 'admin_%'
-- ORDER BY proname;
-- Expected: All rows show anon_can = true
