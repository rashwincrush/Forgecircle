# Object Disposition Inventory — Part 9: Functions

| object_name | object_type | kind | proposed_disposition | validation_rule |
|-------------|-------------|------|----------------------|-----------------|
| _check_sq_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| _conn_max | function | non-SECURITY DEFINER | api_rpc_review |  |
| _conn_min | function | non-SECURITY DEFINER | api_rpc_review |  |
| _http_request_compat | function | non-SECURITY DEFINER | api_rpc_review |  |
| _is_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| _ja_fill_resume_path | function | non-SECURITY DEFINER | api_rpc_review |  |
| _record_sq_attempt | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| _safe_delete_user_where | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| _touch_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| accept_group_invitation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| accept_group_invite | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| accept_group_invite | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| accept_job_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| accept_transition_suggestion | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| accumulate_notification_digest | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| add_company_team_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| add_creator_to_group_members | function | non-SECURITY DEFINER | api_rpc_review |  |
| add_support_ticket_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| add_tenant_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_approve_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_approve_user_with_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_assign_support_ticket | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_block_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_count_profiles_for_approval | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_create_invitation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_delete_group_post | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_delete_user_fallback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_delete_user_rpc | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_force_mentor_unavailable | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_get_avatar | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_get_event_feedback_csv | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_get_event_volunteers | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_get_profile_approval_audit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_get_validation_runs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_list_invitations | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_list_profiles_for_approval | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_list_reports | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_list_support_tickets | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_list_users_with_last_login | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_moderate_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_pending_counts | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_pending_feed | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_reject_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_resend_invitation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_resolve_report | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_restore_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_review_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_revoke_invitation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_run_validation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_set_group_approval | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_set_job_approval | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_set_job_approval | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_soft_delete_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_toggle_active | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_toggle_job_verification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_total_profiles | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_unblock_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_update_mentee_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_update_mentor_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_update_profile_approval | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_update_profile_approval_temp | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_update_profile_approval_temp | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_update_support_ticket_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_update_user_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| admin_warn_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| advance_onboarding_step | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| advance_recurring_schedule | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_can_manage_job_applications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_is_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_is_admin_of | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_is_placement_officer_of | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_profile_is_approved | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_profile_is_deleted_or_inactive | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_profile_is_rejected | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| app_role_of | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| apply_default_link_to_upcoming_sessions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| apply_job_ratelimited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| apply_to_placement_drive_secure | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| approve_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| approve_export_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| approve_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| approve_group_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| approve_job | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| archive_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| are_connected | function | non-SECURITY DEFINER | api_rpc_review |  |
| are_users_connected | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| assert_no_bypass_rls_grants_anon | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| assign_role_bypass_rls | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| assign_tenant_entitlement | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| assign_tenant_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| assign_user_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| attach_user_to_batch_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| audit_offer_letter_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| audit_rbac_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| audit_sensitive_config_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| authorize | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_assign_batch_group_for_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_assign_batch_group_for_profile_trg | function | non-SECURITY DEFINER | api_rpc_review |  |
| auto_close_expired_drives | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_confirm_email | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_conversation_on_match | function | non-SECURITY DEFINER | api_rpc_review |  |
| auto_expire_invitations | function | non-SECURITY DEFINER | api_rpc_review |  |
| auto_expire_offer_letters | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_expire_offers | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_provision_starter_entitlement | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_suggest_batch_chapter | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| auto_suppress_hard_bounce | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| backfill_legacy_event_payments | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| backfill_legacy_group_campaigns | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| backfill_profile_emails | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| block_applications_for_quick_link | function | non-SECURITY DEFINER | api_rpc_review |  |
| block_direct_profile_delete | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| block_direct_role_updates | function | non-SECURITY DEFINER | api_rpc_review |  |
| bulk_set_application_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| bump_conversation_last_message | function | non-SECURITY DEFINER | api_rpc_review |  |
| calculate_profile_completeness_score | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_access_feature | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_comment_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_comment_on_post | function | non-SECURITY DEFINER | api_rpc_review |  |
| can_employer_view_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_manage_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_post_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_read_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_read_post | function | non-SECURITY DEFINER | api_rpc_review |  |
| can_read_resume | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_submit_event_feedback | function | non-SECURITY DEFINER | api_rpc_review |  |
| can_submit_event_feedback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_view_applications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_view_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| can_view_profile_avatar | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cancel_group_invite | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cancel_group_join_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cancel_mentorship_session | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cancel_recurring_schedule | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_account_lockout | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_bookmark_limit | function | non-SECURITY DEFINER | api_rpc_review |  |
| check_dashboard_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_dpdp_grievance_sla | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_eligibility_on_profile_update | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_event_completed | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_group_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_ip_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_job_alert_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_job_deadlines | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_job_posting_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_mentor_capacity | function | non-SECURITY DEFINER | api_rpc_review |  |
| check_message_attachment_size | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_news_comment_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_notification_rate_limit_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_password_history | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_payment_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_phone_taken | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_rate_limit_db | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_reunion_reminders | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_student_eligibility | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_student_eligibility_for_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_user_permission_bypass_rls | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| check_user_role_bypass_rls | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| claim_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_expired_data_exports | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_expired_impersonation_sessions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_expired_reset_data | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_expired_revoked_sessions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_expired_telegram_tokens | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_ip_rate_limits | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_old_digests | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_old_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_old_rate_limit_buckets | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cleanup_payment_rate_limits | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| clear_failed_logins | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| coalesce_application_url | function | non-SECURITY DEFINER | api_rpc_review |  |
| companies_set_created_by | function | non-SECURITY DEFINER | api_rpc_review |  |
| confirm_alumni_giving_contribution | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| confirm_campaign_contribution | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| confirm_event_payment | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| connection_accept | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| connections_enforce_status_transitions | function | non-SECURITY DEFINER | api_rpc_review |  |
| connections_fill_defaults | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| connections_notify | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| connections_prevent_new_if_blocked | function | non-SECURITY DEFINER | api_rpc_review |  |
| convert_trial_to_paid | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| count_matching_job_alerts | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| count_super_admins | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_alumni_giving_item | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_connection_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_controlled_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_conversation_for_mentorship | function | non-SECURITY DEFINER | api_rpc_review |  |
| create_email_action_token | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_email_template | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_event_safe | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_event_with_agenda | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_group_and_add_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_group_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_group_notification_once | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_institution | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_job_alert | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_job_alert_ratelimited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_job_validated | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_new_event | function | non-SECURITY DEFINER | api_rpc_review |  |
| create_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_or_update_mentor_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_placement_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_recurring_schedule | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_relationship_on_accept | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_report | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_session_history_from_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_support_ticket | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_tenant | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| create_tenant_invitation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cron_health_check | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| cron_health_check_with_alert | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| current_role_text | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| current_tenant_id | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| current_tenant_id_legacy | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| debug_can_edit_job | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| decline_job_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| decrypt_oauth_token | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| decrypt_secret | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_email_template | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_event_safe | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_expired_archived_groups | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_group_post | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_group_secure | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_job_alert | function | non-SECURITY DEFINER | api_rpc_review |  |
| delete_my_achievement | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_my_degree | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| delete_user_avatar | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| deny_employer_directory | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| deny_full_export_attempt | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| derive_job_state | function | non-SECURITY DEFINER | api_rpc_review |  |
| derive_notification_link | function | non-SECURITY DEFINER | api_rpc_review |  |
| detect_risky_job_actions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| detect_security_anomalies | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| disable_job_secure | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| dm_get_or_create_thread | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| dm_get_or_create_thread_with | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| dm_mark_thread_read | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| dm_threads_insert_participants | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| dm_threads_touch_after_message | function | non-SECURITY DEFINER | api_rpc_review |  |
| drop_all_policies | function | non-SECURITY DEFINER | api_rpc_review |  |
| echo_test | function | non-SECURITY DEFINER | api_rpc_review |  |
| encrypt_oauth_token | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| encrypt_oauth_tokens_trigger | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| encrypt_secret | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| end_impersonation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_admin_moderation_fields | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_at_least_one_admin | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_at_least_one_admin_deferred | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_avatar_upload_rate | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_drive_status_transitions | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_event_admin_only_fields | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_event_attendees_capacity | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_event_capacity_lock | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_event_registration_deadline | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_feedback_after_end | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_group_pin_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_group_poll_vote_option_match | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_job_admin_columns | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_job_admin_only_fields | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_job_posting_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_profile_admin_only_fields | function | non-SECURITY DEFINER | api_rpc_review |  |
| enforce_profile_privilege_guard | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_requester_guard | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_retention_policies | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enforce_role_readonly | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enqueue_notification_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enqueue_notification_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| enqueue_user_hard_delete | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_alumni_giving_item_for_event_payment | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_alumni_giving_item_for_group_campaign | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_connection_on_mentorship_accept | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_dm_thread_for_mentorship | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_dm_thread_with | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_dm_thread_with | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_employer_company | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_jsonb_array_from_text | function | non-SECURITY DEFINER | api_rpc_review |  |
| ensure_not_last_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_profile_for_new_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| ensure_thread_for_connection | function | non-SECURITY DEFINER | api_rpc_review |  |
| event_changes_broadcast | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| events_set_owner | function | non-SECURITY DEFINER | api_rpc_review |  |
| execute_approved_export | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| expire_expired_offers | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| expire_stale_event_payments | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| export_admin_metrics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| export_alumni_giving_analytics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| export_alumni_giving_audit_events | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| export_user_data | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_assert_not_employer_for_directory | function | non-SECURITY DEFINER | api_rpc_review |  |
| fc_has_applied_to_job | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_employer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_employer_approved | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_fully_approved | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_placement_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_placement_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_placement_officer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_placement_officer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_placement_staff | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_placement_staff | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_is_super_admin | function | non-SECURITY DEFINER | api_rpc_review |  |
| fc_is_super_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_tenant_visible | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fc_user_approval_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| find_or_create_conversation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| fn_notifications_audit_insert | function | non-SECURITY DEFINER | api_rpc_review |  |
| format_inr | function | non-SECURITY DEFINER | api_rpc_review |  |
| generate_application_checksum | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| generate_contribution_checksum | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| generate_support_ticket_number | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_active_impersonation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_active_smtp_settings | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_activity_logs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_actor_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_admin_analytics_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_admin_dashboard_metrics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_admin_dashboard_metrics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_admin_recipient_ids | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_admin_registration_chart | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_admin_unread_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_admin_users | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_alert_performance_stats | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_all_profiles_count_by_role_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_alumni_approved_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_alumni_at_company | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_alumni_engagement_scores | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_alumni_giving_admin_queue | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_alumni_giving_items_for_entity | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_alumni_giving_leaderboard | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_app_context | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_applicants_needing_ranking | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_application_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_application_insights | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_application_with_feedback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_applications_for_job | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_applications_for_job_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_avg_session_rating | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_avg_time_to_fill | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_batch_placement_report | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_bell_unread_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_career_trajectory_jobs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_cohort_tracking | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_company_hiring_report | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_company_jobs_with_bookmarks | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_company_team_members | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_connection_peers | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_connection_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_connections_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_current_user_flags | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_dashboard_stats | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_dashboard_summary_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_data_subject_requests_for_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_department_placement_report | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_department_placement_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_cards | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_plan_features | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles_advanced | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles_advanced | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles_search | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles_secure | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles_secure | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_directory_profiles_secure_count | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_directory_role_counts | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_dpo_contact | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_drive_applicants | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_drive_applicants | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_drives_matching_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_email_delivery_health | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_email_template | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_email_template_by_id | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_email_template_versions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_email_templates | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_entitled_features | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_event_analytics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_event_attendance_counts | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_event_feedback_details | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_event_feedback_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_event_payment_info | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_event_satisfaction | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_expired_jobs_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_export_audit_logs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_export_requests_for_approval | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_feature_flags | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_group_analytics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_group_details_secure | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_group_engagement_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_group_poll_option_counts | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_insight_for_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_analytics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_application_resume_path_for_viewer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_application_timeline_for_candidate | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_applications_for_owner | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_job_deadline_alerts | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_details | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_for_edit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_funnel_chart | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_posting_funnel | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_job_success_rate | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_admin_v1 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_feed | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_public_v5 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_public_v5 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_public_v5_ratelimited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_with_bookmark_flag | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_with_bookmarks | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_jobs_with_bookmarks_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_latest_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_membership_map | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_mentor_contact | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_mentors_for_current_mentee | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_mentorship_analytics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_mentorship_effectiveness_report | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_mentorship_program_metrics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_mentorship_progress | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_mentorship_requests_this_month | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_mentorship_success_rate | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_message_attachment_signed_url | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_achievements | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_alumni_giving_contributions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_cookie_consent_history | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_data_subject_requests | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_degrees | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_event_feedback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_expired_jobs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_export_download_url | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_export_requests | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_permissions | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_posted_jobs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_posted_jobs | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_my_posted_jobs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_posted_jobs | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_my_posted_jobs_for | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_posted_jobs_paged | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_posted_jobs_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_posted_jobs_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_profile_full | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_recurring_schedules | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_referral_impact | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_my_security_question | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_naac_alumni_outcome_report | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_news_admin_stats | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_news_category_stats | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_news_views_over_time | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_nirf_placement_report | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_notification_analytics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_notifications_paginated | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_offer_letter_for_applicant | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_offer_letter_signed_url | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_or_create_conversation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_or_create_conversation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_or_create_conversation_id | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_or_create_dm_thread | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_outcome_leadership_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_outcome_leadership_summary_filtered | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_pending_admin_actions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_pending_admin_actions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_pending_approvals | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_pending_connections_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_pending_content | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_pending_transition_suggestions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_people_you_may_know | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_placement_drive_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_placement_funnel | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_placement_funnel_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_placement_outcome_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_placement_prediction | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_popular_news | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_profile_achievements | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_profile_bookmarks | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_profile_by_id_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_profile_contact_details | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_profile_field_templates | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_profile_for_employer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_profile_view_stats | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_recent_activity | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_role_by_name | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_role_counts_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_role_id_by_name | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_role_priority | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_roles | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_rsvp_rate | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_security_question_for_email | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_signed_avatar_url | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_signed_avatar_urls | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_support_ticket_detail | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_table_columns | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_tenant_available_locales | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_tenant_customization | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_tenant_feature_flags | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_tenant_language_pack | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_tenant_second_locale | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_total_alumni | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_total_attendees | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_types | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_unplaced_students | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_unread_message_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_unread_notification_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_unread_notifications_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_unread_notifications_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_unread_notifications_count_by_type | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_unread_notifications_count_by_type | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_analytics | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_analytics_old_109720 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_conversations | function | non-SECURITY DEFINER | api_rpc_review |  |
| get_user_conversations_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_permissions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_platform_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_role_safe | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_roles_bypass_rls | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_sessions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_user_tenant_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| get_view_columns | function | non-SECURITY DEFINER | api_rpc_review |  |
| group_admin_risk_notify | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| group_admin_set_membership | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| group_membership_notify_pending | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| groups_sync_visibility | function | non-SECURITY DEFINER | api_rpc_review |  |
| guard_groups_moderation_columns | function | non-SECURITY DEFINER | api_rpc_review |  |
| guard_job_approval_fields | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| guard_jobs_protected_columns | function | non-SECURITY DEFINER | api_rpc_review |  |
| guard_news_insert_by_feature_flag | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| handle_jobs_defaults | function | non-SECURITY DEFINER | api_rpc_review |  |
| handle_mentor_rejection | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| handle_new_user_tenant_membership | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| handle_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| hard_delete_group_post | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| hard_delete_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_any_tenant_permission | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_any_tenant_permission_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_application_insight | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_parental_consent | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_permission | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_platform_permission | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_platform_permission_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_tenant_permission | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| has_tenant_permission_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| health_check | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| in_app_applicant_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| increment_group_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| increment_job_view_count | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| increment_rate_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| increment_version | function | non-SECURITY DEFINER | api_rpc_review |  |
| init_my_notification_prefs | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| initiate_gdpr_breach_report | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| inventory_legacy_alumni_giving_data | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| invite_institute_owner | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| invite_member_by_email | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| invite_member_by_email_rate_limited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_active_approved_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_admin_like | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_admin_like | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_admin_or_event_owner | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_admin_or_super_admin_or_service | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_bell_worthy | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_connected | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_conversation_participant | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_employer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_employer_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_feature_enabled | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_group_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_group_eligible_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_group_manager | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_group_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_group_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_group_moderator | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_implementation_officer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_institute_owner | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_internal_feature_flag | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_member_of_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_mentee_below_program_limit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_mentor_selectable | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_minor | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_mock_payment_allowed | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_offer_letter_applicant | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_offer_letter_employer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_platform_admin | function | SECURITY DEFINER | canonical_authorization_migrate_unchanged | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_platform_owner | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_profile_bookmarked | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_profile_verified | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_safe_url | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_service_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_session_revoked | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_site_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_super_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_super_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_tenant_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_user_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_user_blocked | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_user_warned | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| is_valid_application_status | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_valid_application_target | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_valid_drive_status_transition | function | non-SECURITY DEFINER | api_rpc_review |  |
| is_valid_status_transition | function | non-SECURITY DEFINER | api_rpc_review |  |
| job_apply | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| job_is_owned_by_me | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| job_is_owned_by_user | function | non-SECURITY DEFINER | api_rpc_review |  |
| job_portal_health_check | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| job_source_type | function | non-SECURITY DEFINER | api_rpc_review |  |
| jobs_before_insert | function | non-SECURITY DEFINER | api_rpc_review |  |
| jobs_before_insert_company | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| jobs_normalize_external_targets | function | non-SECURITY DEFINER | api_rpc_review |  |
| jobs_set_creator | function | non-SECURITY DEFINER | api_rpc_review |  |
| jobs_set_logo_url | function | non-SECURITY DEFINER | api_rpc_review |  |
| jobs_set_owner | function | non-SECURITY DEFINER | api_rpc_review |  |
| jobs_set_salary_range | function | non-SECURITY DEFINER | api_rpc_review |  |
| jobs_sync_flags_from_status | function | non-SECURITY DEFINER | api_rpc_review |  |
| join_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| join_group_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| jsonb_deep_merge | function | non-SECURITY DEFINER | api_rpc_review |  |
| leave_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| leave_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| list_active_alumni_giving_items_with_stats | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| list_admin_and_po_profiles | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| list_all_alumni_giving_items_with_stats | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| list_group_members | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| list_groups_for_current_user | function | non-SECURITY DEFINER | api_rpc_review |  |
| list_groups_for_current_user_paged | function | non-SECURITY DEFINER | api_rpc_review |  |
| list_my_support_tickets | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| list_pending_members | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| list_tables | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_breach_access | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_calendar_consent_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_connection_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_connection_changes_activity | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_cookie_consent | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_cross_user_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_directory_action | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_event_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_event_rsvp_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_group_action | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_group_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_group_leave | function | non-SECURITY DEFINER | api_rpc_review |  |
| log_group_membership_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_high_value_payment_alert | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_job_alert_delete | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_job_application_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_job_application_delete | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_job_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_mentorship_audit | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_mentorship_request_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_mentorship_schedule_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_placement_profile_update | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_profile_approval_change | function | non-SECURITY DEFINER | api_rpc_review |  |
| log_profile_approval_changes | function | non-SECURITY DEFINER | api_rpc_review |  |
| log_profile_changes | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_profile_view | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| log_role_assignment | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| lookup_profiles_by_email | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| manual_eligibility_override | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| map_legacy_notification_type | function | non-SECURITY DEFINER | api_rpc_review |  |
| map_notification_type_to_category | function | non-SECURITY DEFINER | api_rpc_review |  |
| mark_all_my_notifications_as_read | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mark_all_notifications_read | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mark_conversation_as_read | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mark_invitation_accepted | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mark_messages_summary_as_read | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mark_notification_as_read | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mark_notification_read | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mark_notification_unread | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| match_job_to_alerts | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentor_block_status_update | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentors_enforce_status_admin_only | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentors_upsert_current | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_end_all_between | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_full_disconnect | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_mark_user_unavailable | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_on_mentor_status_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_open_chat | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_relationship_end | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_request_cancel | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_request_create | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_request_create_ratelimited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_request_respond | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_request_respond_safe | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_request_respond_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_request_update_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_soft_delete_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| mentorship_toggle_availability | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| moderate_content | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| moderate_content | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| normalize_experience_level | function | non-SECURITY DEFINER | api_rpc_review |  |
| normalize_group_name | function | non-SECURITY DEFINER | api_rpc_review |  |
| normalize_job_fields | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| normalize_job_type | function | non-SECURITY DEFINER | api_rpc_review |  |
| normalize_social_link | function | non-SECURITY DEFINER | api_rpc_review |  |
| notifications_ensure_recipient | function | non-SECURITY DEFINER | api_rpc_review |  |
| notify | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admin_new_mentor_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admin_on_event_create | function | non-SECURITY DEFINER | api_rpc_review |  |
| notify_admins_new_job | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admins_new_mentor | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admins_new_user_pending | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admins_on_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admins_on_event_created | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_admins_on_group_post_report | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_applicant_status_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_chat_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_connection_approved | function | non-SECURITY DEFINER | api_rpc_review |  |
| notify_connection_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_dm_participants | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_drive_linked_job_deactivation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_employer_job_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_employer_of_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_event_approved_broadcast | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_event_reminders_24h | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_event_rsvp | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_events_due_in_24h | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_interview_invite | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_job_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_job_application_submitted | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_job_applied | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_job_approved | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_job_rejected | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_mentee_response | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_mentor_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_mentorship_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_mentorship_sessions_due_in_2h | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_new_connection_request | function | non-SECURITY DEFINER | api_rpc_review |  |
| notify_new_job_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_new_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_on_job_application | function | non-SECURITY DEFINER | api_rpc_review |  |
| notify_on_request_update | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_profile_verification | function | non-SECURITY DEFINER | api_rpc_review |  |
| notify_referral_conversion | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_request_status_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_requests_on_rejection | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_unread_messages_summary | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| notify_validated | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| on_job_deadline_passed | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| on_mentorship_request_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| pgrst_ddl_watch_empty | function | non-SECURITY DEFINER | api_rpc_review |  |
| policy_exists | function | non-SECURITY DEFINER | api_rpc_review |  |
| populate_alumni_referral_on_apply | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| predict_placement_outcome | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| prevent_activity_logs_mutation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| prevent_audit_modification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| prevent_early_event_feedback | function | non-SECURITY DEFINER | api_rpc_review |  |
| prevent_export_audit_log_mutation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| prevent_job_invalidate_with_active_apps | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| prevent_last_admin | function | non-SECURITY DEFINER | api_rpc_review |  |
| prevent_last_admin_removal | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| prevent_no_admins | function | non-SECURITY DEFINER | api_rpc_review |  |
| prevent_student_mentor | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| prevent_withdraw_after_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| process_email_action | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| process_email_queue | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| process_event_reminders | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| process_notification_digests | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| process_notification_digests | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| process_notification_event_mentorship_v1 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| process_test_emails | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| profiles_after_update_avatar | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| profiles_normalize_names | function | non-SECURITY DEFINER | api_rpc_review |  |
| profiles_set_full_name | function | non-SECURITY DEFINER | api_rpc_review |  |
| promote_waitlist_on_cancel | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| protect_admin_only_profile_fields | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| protect_jobs_admin_columns | function | non-SECURITY DEFINER | api_rpc_review |  |
| protect_mentors_admin_columns | function | non-SECURITY DEFINER | api_rpc_review |  |
| protect_profile_admin_columns | function | non-SECURITY DEFINER | api_rpc_review |  |
| public_directory_count | function | non-SECURITY DEFINER | api_rpc_review |  |
| publish_scheduled_news | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| purge_expired_job_data | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| purge_expired_job_data_monitored | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| purge_notifications_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| purge_old_logs | function | non-SECURITY DEFINER | api_rpc_review |  |
| purge_user_data | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| queue_email | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| recommend_events_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| recommend_jobs_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| recommend_mentors_for_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| record_failed_login | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| record_interview_feedback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| record_password_history | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| record_support_search | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| redact_activity_events_pii | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| redact_admin_actions_pii | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| redact_pii_metadata | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| register_user_session | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| registration_check_identity | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reject_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reject_group_invitation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reject_group_invite | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reject_group_invite | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reject_group_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reject_transition_suggestion | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_connection | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_connection | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_package_feature_mapping | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_role_bypass_rls | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_team_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_tenant_member | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_user_group_reactions | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| remove_user_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reqskills_to_jsonb | function | non-SECURITY DEFINER | api_rpc_review |  |
| reqskills_to_jsonb | function | non-SECURITY DEFINER | api_rpc_review |  |
| reqskills_to_jsonb | function | non-SECURITY DEFINER | api_rpc_review |  |
| request_account_deletion | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| request_connection | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| request_connection_for_job | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| request_connection_to_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| request_export | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| request_module_export | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| request_parental_consent | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| request_super_admin_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| require_admin_or_service_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| require_feature_flag | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| require_plan_tier | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| require_super_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| reset_password_with_security_token | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| resolve_sso_provider | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| respond_connection | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| respond_to_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| respond_to_placement_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| review_campaign | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| review_job_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| revoke_my_session | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| revoke_oauth_tokens | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| revoke_tenant_entitlement | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| revoke_tenant_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| revoke_user_session | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| rls_auto_enable | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| rollback_email_template_version | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| rsvp_to_event | function | non-SECURITY DEFINER | api_rpc_review |  |
| rsvp_to_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| run_phase5a2_rpc_checks | function | non-SECURITY DEFINER | api_rpc_review |  |
| safe_admin_delete_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| safe_to_jsonb | function | non-SECURITY DEFINER | api_rpc_review |  |
| sanitize_activity_description | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sanitize_job_text_fields | function | non-SECURITY DEFINER | api_rpc_review |  |
| sanitize_job_urls | function | non-SECURITY DEFINER | api_rpc_review |  |
| sanitize_profile_role | function | non-SECURITY DEFINER | api_rpc_review |  |
| save_employer_pipeline_stages | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| save_mentor_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| schedule_interview | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| schedule_mentorship_video_session | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| search_events | function | non-SECURITY DEFINER | api_rpc_review |  |
| search_events | function | non-SECURITY DEFINER | api_rpc_review |  |
| search_jobs_with_education | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| search_support_articles | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| self_delete_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_archive_expiry_warnings | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_cron_failure_alert | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_dm_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_dm_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_dm_message_rate_limited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_drive_bulk_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_event_reminders | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_external_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_group_invite | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_group_invite_rate_limited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_incident_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_message_to_applicant | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_message_to_applicant_rate_limited | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_offer_letter | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| send_offer_letter | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_application_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_application_status_basic | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_comment_author_and_guard | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_company_logo_from_poster | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_company_on_job_insert | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_current_tenant | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_dashboard_preferences_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_grievance_deadline | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_group_admin_only_posts | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_group_alumni_only | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_group_creator_as_admin | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_group_member_user_id | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_job_alerts_user_id | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_job_owner | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_job_owner_default | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_member_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_my_security_question | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_own_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_primary_resume | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_support_updated_at | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_tenant_second_locale | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| set_timestamps | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| set_user_preferred_locale | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| should_deliver_in_app | function | non-SECURITY DEFINER | api_rpc_review |  |
| should_notify_telegram | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| should_notify_user | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| should_send_via_channel_v2 | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| start_impersonation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| start_or_get_conversation | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| submit_data_subject_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| submit_event_feedback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| submit_event_payment | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| submit_mentorship_feedback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_company_logo_from_avatar | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_company_logo_from_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_event_is_approved | function | non-SECURITY DEFINER | api_rpc_review |  |
| sync_is_approved_from_status | function | non-SECURITY DEFINER | api_rpc_review |  |
| sync_is_approved_with_approval_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_job_deadlines | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_membership_to_members | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_offer_status_to_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_primary_degree_to_profile | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| sync_resume_profile_to_job_alert | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| test_email_configuration | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| test_resend_email | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| test_send_email_template | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| tg_connections_timestamps | function | non-SECURITY DEFINER | api_rpc_review |  |
| tg_set_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| tgr_alumni_giving_recurring_schedules_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| toggle_goal_achieved | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| toggle_job_bookmark | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| toggle_job_visibility | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| toggle_maintenance_mode | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| toggle_profile_bookmark | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| touch_sso_config_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| touch_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| transfer_tenant_ownership | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_attach_user_to_batch_group | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_block_alumni_giving_contribution_when_disabled | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_block_dm_message_when_disabled | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_block_dm_thread_when_disabled | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_block_event_rsvp_when_disabled | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_block_group_comment_when_disabled | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_block_group_post_when_disabled | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_check_connection_before_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_check_feedback_window | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_connection_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_contact_submissions_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_ensure_default_membership | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_event_attendee_cancel_notify | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_event_attendee_invite_or_rsvp_notify | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_event_feedback_notify | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_event_owner_admin_notify | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_events_update_broadcast | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_feature_catalog_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_fn_notify_admins_new_event | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_fn_notify_admins_new_job | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_fn_notify_mentor_new_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_group_join_request_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_groups_add_owner_membership | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_groups_set_created_by | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_groups_set_name_norm | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_groups_stamp_approval | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_job_applications_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_jobs_lifecycle_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_jobs_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_mentorship_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_mentorship_relationships_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_mentorship_requests_notifications | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_news_audit | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_news_comment_audit | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_news_comments_touch | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_news_count_views | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_packages_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_process_notification_event_mentorship | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_profiles_set_tenant_id | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_protect_feedback_columns | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_send_telegram_notification | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_set_group_comments_tenant | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_set_group_members_tenant | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_set_group_posts_tenant | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_support_ticket_status_history | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_sync_approval_columns | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| trg_tenant_customizations_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| trg_tenant_entitlements_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| trigger_send_email | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_alumni_giving_item_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_alumni_referral_outcome | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_application_pipeline_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_application_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_calendar_consent | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_connection_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_conversation_last_message | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_conversation_last_message_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_conversation_last_message_timestamp | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_conversation_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_data_subject_request | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_email_template | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_event_published_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_event_safe | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_event_status_rpc | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_full_name | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_group_avatar | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_institution_branding | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_job_alert | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_job_application_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_job_validated | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_mentorship_goals | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_mentorship_google_meet_details | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_mentorship_meeting_link | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_offer_letters_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_package_feature_mapping | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_placement_drive_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_profile_timestamp_on_avatar_change | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_security_questions_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_session_feedback | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_support_article_search_vector | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_team_member_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_tenant | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_timestamp | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_updated_at_column | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_user_avatar | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| update_user_invitations_updated_at | function | non-SECURITY DEFINER | api_rpc_review |  |
| update_user_role | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| upsert_degree_by_code | function | non-SECURITY DEFINER | api_rpc_review |  |
| upsert_my_achievement | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| upsert_my_degree | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| upsert_notification_digest | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| upsert_smtp_settings | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| user_activity_logs_sync | function | non-SECURITY DEFINER | api_rpc_review |  |
| validate_backfill_status | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| validate_impersonation_token | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| validate_invitation_token | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| validate_job_deadlines | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| validate_notification_metadata | function | non-SECURITY DEFINER | api_rpc_review |  |
| validate_profile_fields | function | non-SECURITY DEFINER | api_rpc_review |  |
| validate_social_links | function | non-SECURITY DEFINER | api_rpc_review |  |
| verify_alumni_giving_contribution | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| verify_and_reset_password_combined | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| verify_campaign_contribution | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| verify_event_payment | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| verify_my_security_answer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| verify_parental_consent | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| verify_security_answer_for_reset | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| withdraw_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| withdraw_job_application | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| withdraw_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| withdraw_offer_letter | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |
| withdraw_placement_offer | function | SECURITY DEFINER | protected_rpc_review_search_path | SET search_path TO 'public', 'auth', 'extensions', 'pg_temp' |