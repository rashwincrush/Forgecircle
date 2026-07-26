# Object Disposition Inventory — Functions of Interest

Total functions in public+forge: 1111

## Counts by Schema

| Schema | Total | SECURITY DEFINER | Uses public. | Uses forge. |
|--------|------:|-----------------:|-------------:|------------:|
| forge | 133 | 129 | 0 | 120 |
| public | 978 | 807 | 773 | 0 |

## Cross-Schema References (must be resolved before rename)

Functions in `forge` that reference `public.` or `public` functions that reference `forge.`: 0

| Schema | Function | SD | Lang | Uses public. | Uses forge. |
|--------|----------|----|------|--------------|-------------|

## Sample public-schema Self-References (will need re-qualification after promotion)

Total public functions containing "public.": 773. Showing first 200.

| Function | SD | Lang |
|----------|----|------|
| _check_sq_rate_limit | True | plpgsql |
| _is_admin | True | plpgsql |
| _record_sq_attempt | True | plpgsql |
| accept_group_invitation | True | plpgsql |
| accept_group_invite | True | plpgsql |
| accept_group_invite | True | plpgsql |
| accumulate_notification_digest | True | plpgsql |
| add_company_team_member | True | plpgsql |
| add_support_ticket_message | True | plpgsql |
| add_tenant_member | True | plpgsql |
| admin_approve_event | True | plpgsql |
| admin_approve_user_with_notification | True | plpgsql |
| admin_assign_support_ticket | True | plpgsql |
| admin_block_user | True | plpgsql |
| admin_bulk_resolve_message_reports | True | plpgsql |
| admin_count_profiles_for_approval | True | sql |
| admin_create_invitation | True | plpgsql |
| admin_delete_event | True | plpgsql |
| admin_delete_group_post | True | plpgsql |
| admin_delete_job | True | plpgsql |
| admin_delete_user_rpc | True | plpgsql |
| admin_export_message_reports | True | plpgsql |
| admin_force_mentor_unavailable | True | plpgsql |
| admin_get_avatar | True | plpgsql |
| admin_get_event_feedback_csv | True | plpgsql |
| admin_get_event_volunteers | True | plpgsql |
| admin_get_profile_approval_audit | True | sql |
| admin_get_validation_runs | True | plpgsql |
| admin_list_invitations | True | plpgsql |
| admin_list_profiles_for_approval | True | sql |
| admin_list_reports | True | plpgsql |
| admin_list_support_tickets | True | plpgsql |
| admin_list_users_with_last_login | True | plpgsql |
| admin_message_report_stats | True | plpgsql |
| admin_message_reports_paginated | True | plpgsql |
| admin_moderate_group | True | plpgsql |
| admin_pending_counts | True | sql |
| admin_pending_feed | True | sql |
| admin_reject_event | True | plpgsql |
| admin_resend_invitation | True | plpgsql |
| admin_resolve_message_report | True | plpgsql |
| admin_resolve_report | True | plpgsql |
| admin_restore_user | True | plpgsql |
| admin_review_group | True | plpgsql |
| admin_revoke_invitation | True | plpgsql |
| admin_run_validation | True | plpgsql |
| admin_set_group_approval | True | plpgsql |
| admin_set_job_approval | True | plpgsql |
| admin_set_job_approval | True | plpgsql |
| admin_soft_delete_user | True | plpgsql |
| admin_toggle_active | True | plpgsql |
| admin_toggle_job_verification | True | plpgsql |
| admin_total_profiles | True | plpgsql |
| admin_update_mentee_status | True | plpgsql |
| admin_update_mentor_status | True | plpgsql |
| admin_update_profile_approval | True | plpgsql |
| admin_update_profile_approval_temp | True | plpgsql |
| admin_update_profile_approval_temp | True | plpgsql |
| admin_update_support_ticket_status | True | plpgsql |
| admin_warn_user | True | plpgsql |
| app_can_manage_job_applications | True | sql |
| app_is_admin | True | sql |
| app_is_admin_of | True | plpgsql |
| app_is_placement_officer_of | True | plpgsql |
| app_profile_is_approved | True | sql |
| app_profile_is_deleted_or_inactive | True | sql |
| app_profile_is_rejected | True | sql |
| app_role_of | True | sql |
| apply_default_link_to_upcoming_sessions | True | sql |
| apply_job_ratelimited | True | plpgsql |
| apply_to_placement_drive_secure | True | plpgsql |
| approve_event | True | plpgsql |
| approve_export_request | True | plpgsql |
| approve_group | True | plpgsql |
| approve_group_member | True | plpgsql |
| approve_job | True | plpgsql |
| archive_group | True | plpgsql |
| are_connected | False | sql |
| are_users_connected | True | plpgsql |
| assign_role_bypass_rls | True | plpgsql |
| assign_tenant_entitlement | True | plpgsql |
| assign_user_role | True | plpgsql |
| attach_user_to_batch_group | True | plpgsql |
| auto_assign_batch_group_for_profile | True | plpgsql |
| auto_assign_batch_group_for_profile_trg | False | plpgsql |
| auto_close_expired_drives | True | plpgsql |
| auto_conversation_on_match | False | plpgsql |
| auto_expire_invitations | False | plpgsql |
| auto_expire_offer_letters | True | plpgsql |
| auto_expire_offers | True | plpgsql |
| auto_provision_starter_entitlement | True | plpgsql |
| auto_suggest_batch_chapter | True | plpgsql |
| backfill_legacy_event_payments | True | plpgsql |
| backfill_legacy_group_campaigns | True | plpgsql |
| backfill_profile_emails | True | plpgsql |
| block_applications_for_quick_link | False | plpgsql |
| bulk_set_application_status | True | plpgsql |
| calculate_profile_completeness_score | True | plpgsql |
| can_access_feature | True | plpgsql |
| can_comment_group | True | sql |
| can_comment_on_post | False | sql |
| can_employer_view_profile | True | sql |
| can_post_group | True | sql |
| can_read_group | True | sql |
| can_read_post | False | sql |
| can_read_resume | True | sql |
| can_submit_event_feedback | True | plpgsql |
| can_submit_event_feedback | False | sql |
| can_view_applications | True | sql |
| can_view_group | True | sql |
| can_view_profile_avatar | True | plpgsql |
| cancel_group_invite | True | plpgsql |
| cancel_group_join_request | True | plpgsql |
| cancel_mentorship_session | True | plpgsql |
| check_bookmarked_jobs_limit | False | plpgsql |
| check_dashboard_rate_limit | True | plpgsql |
| check_eligibility_on_profile_update | True | plpgsql |
| check_event_completed | True | plpgsql |
| check_group_rate_limit | True | plpgsql |
| check_ip_rate_limit | True | plpgsql |
| check_job_deadlines | True | plpgsql |
| check_mentor_capacity | True | plpgsql |
| check_news_comment_rate_limit | True | sql |
| check_notification_rate_limit_v2 | True | plpgsql |
| check_payment_rate_limit | True | plpgsql |
| check_phone_taken | True | sql |
| check_rate_limit | True | plpgsql |
| check_reunion_reminders | True | plpgsql |
| check_student_eligibility | True | plpgsql |
| check_student_eligibility_for_profile | True | plpgsql |
| check_user_permission_bypass_rls | True | plpgsql |
| check_user_role_bypass_rls | True | plpgsql |
| cleanup_expired_data_exports | True | plpgsql |
| cleanup_expired_impersonation_sessions | True | plpgsql |
| cleanup_expired_reset_data | True | plpgsql |
| cleanup_expired_revoked_sessions | True | plpgsql |
| cleanup_expired_telegram_tokens | True | sql |
| cleanup_ip_rate_limits | True | plpgsql |
| cleanup_old_digests | True | plpgsql |
| cleanup_old_notifications | True | plpgsql |
| cleanup_old_rate_limit_buckets | True | plpgsql |
| cleanup_payment_rate_limits | True | plpgsql |
| confirm_alumni_giving_contribution | True | plpgsql |
| confirm_campaign_contribution | True | plpgsql |
| confirm_event_payment | True | plpgsql |
| connection_accept | True | plpgsql |
| connections_prevent_new_if_blocked | False | plpgsql |
| count_super_admins | True | sql |
| create_alumni_giving_item | True | plpgsql |
| create_connection_notification | True | plpgsql |
| create_controlled_notification | True | plpgsql |
| create_conversation_for_mentorship | False | plpgsql |
| create_email_action_token | True | plpgsql |
| create_email_template | True | plpgsql |
| create_event_safe | True | plpgsql |
| create_event_with_agenda | True | plpgsql |
| create_group_and_add_admin | True | plpgsql |
| create_group_notification | True | plpgsql |
| create_group_notification_once | True | plpgsql |
| create_institution | True | plpgsql |
| create_job_alert | True | plpgsql |
| create_job_alert_ratelimited | True | plpgsql |
| create_job_validated | True | plpgsql |
| create_new_event | False | sql |
| create_notification | True | plpgsql |
| create_notification | True | plpgsql |
| create_notification | True | plpgsql |
| create_notification | True | sql |
| create_or_update_mentor_profile | True | plpgsql |
| create_placement_offer | True | plpgsql |
| create_report | True | plpgsql |
| create_session_history_from_request | True | plpgsql |
| create_support_ticket | True | plpgsql |
| create_tenant | True | plpgsql |
| create_tenant_invitation | True | plpgsql |
| create_test_users | True | plpgsql |
| cron_health_check | True | plpgsql |
| cron_health_check_with_alert | True | plpgsql |
| current_role_text | True | plpgsql |
| current_tenant_id | True | sql |
| delete_email_template | True | plpgsql |
| delete_event_safe | True | plpgsql |
| delete_expired_archived_groups | True | plpgsql |
| delete_group_post | True | plpgsql |
| delete_group_secure | True | plpgsql |
| delete_my_achievement | True | plpgsql |
| delete_my_degree | True | plpgsql |
| delete_user_avatar | True | plpgsql |
| deny_full_export_attempt | True | plpgsql |
| detect_risky_job_actions | True | plpgsql |
| disable_job_secure | True | plpgsql |
| dm_export_user_data | True | plpgsql |
| dm_get_or_create_thread | True | plpgsql |
| dm_get_or_create_thread_with | True | sql |
| dm_mark_thread_read | True | plpgsql |
| dm_threads_insert_participants | True | plpgsql |
| dm_threads_touch_after_message | False | plpgsql |
| end_impersonation | True | plpgsql |
| enforce_admin_moderation_fields | False | plpgsql |
| enforce_at_least_one_admin | False | plpgsql |