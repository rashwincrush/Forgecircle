# Legacy Auth Functions — Full List (183 functions)

**Generated:** 2026-07-26 (live DB verification)

Every function in `public` schema that references `profiles.role`, `profiles.is_admin`, `tenant_memberships.role`, `super_admin`, or `placement_officer`. These must all be rewritten or wrapped to use canonical authorization helpers.

## Summary

| Category | Count |
|---|---|
| Functions referencing `super_admin` | 178 |
| Functions referencing `placement_officer` | 31 |
| Functions reading `profiles.role` directly | 8 |
| SECURITY DEFINER functions | 170 |
| **Total** | **183** |

## Full list

| # | Function | SD | search_path | profiles.role | profiles.is_admin | tm.role | super_admin | placement_officer |
|---|---|---|---|---|---|---|---|---|
| 1 | `_is_admin(uid uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 2 | `add_tenant_member(p_tenant_id uuid, p_user_id uuid, p_role text DEFAULT 'me...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 3 | `admin_approve_event(p_event_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 4 | `admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text DEFAULT NUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 5 | `admin_block_user(target_user_id uuid, reason text DEFAULT 'Policy violatio...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 6 | `admin_bulk_resolve_message_reports(p_report_ids uuid[], p_status text, p_notes text DEFAULT ...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 7 | `admin_count_profiles_for_approval(p_status text DEFAULT NULL::text, p_role text DEFAULT NUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 8 | `admin_delete_event(p_event_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 9 | `admin_delete_group_post(p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 10 | `admin_delete_job(p_job_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 11 | `admin_delete_user_fallback(target_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 12 | `admin_delete_user_rpc(target uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 13 | `admin_export_message_reports(p_status text DEFAULT NULL::text, p_search text DEFAULT N...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 14 | `admin_force_mentor_unavailable(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 15 | `admin_get_avatar(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 16 | `admin_list_profiles_for_approval(p_status text DEFAULT NULL::text, p_role text DEFAULT NUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 17 | `admin_list_users_with_last_login(p_search text DEFAULT NULL::text, p_limit integer DEFAULT...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 18 | `admin_message_report_stats()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 19 | `admin_message_reports_paginated(p_status text DEFAULT NULL::text, p_search text DEFAULT N...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 20 | `admin_moderate_group(p_group_id uuid, p_action text, p_reason text DEFAULT NUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 21 | `admin_reject_event(p_event_id uuid, p_reason text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 22 | `admin_resolve_message_report(p_report_id uuid, p_status text, p_notes text DEFAULT NUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 23 | `admin_restore_user(target uuid, p_reason text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 24 | `admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean DEF...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 25 | `admin_soft_delete_user(target uuid, p_reason text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 26 | `admin_toggle_active(p_user_id uuid, p_is_active boolean, p_reason text DEFAUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 27 | `admin_toggle_job_verification(p_job_id uuid, p_verified boolean)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 28 | `admin_total_profiles()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 29 | `admin_unblock_user(target_user_id uuid, unblock_note text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 30 | `admin_update_mentee_status(p_user_id uuid, p_status text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 31 | `admin_update_mentor_status(p_user_id uuid, p_status text, p_reason text DEFAULT NULL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 32 | `admin_update_profile_approval_temp(p_user_id uuid, p_status text, p_admin_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 33 | `admin_update_user_role(p_user_id uuid, p_new_role text)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 34 | `admin_warn_user(p_target_user_id uuid, p_reason text, p_report_id uuid DE...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 35 | `app_is_admin_of(p_user uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 36 | `app_is_placement_officer_of(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  |  | Y |
| 37 | `approve_event(p_event_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 38 | `approve_export_request(p_request_id uuid, p_approved boolean)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 39 | `approve_group(p_group_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 40 | `approve_job(p_job_id uuid, p_approved boolean)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 41 | `approve_super_admin_change(p_request_id uuid, p_rejection_reason text DEFAULT NULL::...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 42 | `archive_group(p_group_id uuid, p_archived boolean DEFAULT true)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 43 | `assign_tenant_entitlement(p_tenant_id uuid, p_package_key text, p_billing_cycle tex...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 44 | `authorize(p_permission text, p_tenant_id uuid DEFAULT NULL::uuid, p...)` | SD | search_path=public |  |  |  | Y |  |
| 45 | `auto_suggest_batch_chapter()` | SD | search_path=public, pg_temp |  |  |  |  | Y |
| 46 | `can_access_feature(p_feature_key text, p_action text DEFAULT 'view'::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 47 | `can_comment_on_post(p_post_id uuid, p_user_id uuid DEFAULT auth.uid())` |  | search_path=public |  |  |  | Y |  |
| 48 | `can_read_resume(p_path text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 49 | `can_view_applications(p_job_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 50 | `can_view_profile_avatar(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 51 | `check_eligibility_on_profile_update()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 52 | `count_super_admins()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 53 | `create_event_safe(p_event_data jsonb)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 54 | `create_group_and_add_admin(group_description text, group_is_private boolean, group_n...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 55 | `create_institution(p_name text, p_slug text, p_domain text DEFAULT NULL::tex...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 56 | `create_notification(p_recipient_id uuid, p_type text, p_title text, p_body te...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 57 | `create_notification(target_profile_id uuid, notif_title text, notif_message t...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 58 | `create_notification(recipient_id uuid, sender_id uuid, event_id uuid, type te...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 59 | `create_report(p_source text, p_target_user_id uuid, p_reason text, p_de...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 60 | `create_tenant(p_slug text, p_name text, p_plan text DEFAULT 'starter'::...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 61 | `create_tenant_invitation(p_tenant_id uuid, p_email text, p_role text DEFAULT 'memb...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 62 | `debug_can_edit_job(p_job_id uuid, p_user uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 63 | `delete_group_secure(p_group_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 64 | `dm_export_user_data(p_user_id uuid DEFAULT NULL::uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 65 | `enforce_admin_moderation_fields()` |  | search_path=public, auth, extensions |  |  |  | Y |  |
| 66 | `enforce_event_admin_only_fields()` |  | search_path=public, auth, extensions |  |  |  | Y |  |
| 67 | `enforce_job_admin_columns()` |  | search_path=public, auth, extensions |  |  |  | Y |  |
| 68 | `enforce_job_admin_only_fields()` |  | search_path=public, auth, extensions | Y |  |  | Y |  |
| 69 | `enforce_profile_admin_only_fields()` |  | search_path=public, auth, extensions |  |  |  | Y |  |
| 70 | `enqueue_user_hard_delete(target_user_id uuid, reason text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 71 | `execute_approved_export(p_request_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 72 | `export_admin_metrics(p_format text DEFAULT 'json'::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 73 | `export_table_data(p_table_name text, p_max_rows integer DEFAULT 10000)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 74 | `fc_is_placement_admin(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 75 | `fc_is_placement_admin()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 76 | `fc_is_placement_officer()` | SD | search_path=public, pg_temp |  |  |  |  | Y |
| 77 | `fc_is_placement_officer(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  |  | Y |
| 78 | `fc_is_placement_staff(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 79 | `fc_is_placement_staff()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 80 | `fc_is_super_admin()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 81 | `fc_is_super_admin(p_user_id uuid)` |  | search_path=public |  |  |  | Y |  |
| 82 | `get_active_smtp_settings()` | SD | search_path=public, pg_temp | Y |  |  | Y |  |
| 83 | `get_activity_logs(p_limit integer DEFAULT 100, p_offset integer DEFAULT 0, ...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 84 | `get_admin_analytics_summary(p_period text DEFAULT '30d'::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 85 | `get_admin_dashboard_metrics(p_admin_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 86 | `get_admin_dashboard_metrics()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 87 | `get_admin_recipient_ids()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 88 | `get_admin_registration_chart(p_days integer DEFAULT 30)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 89 | `get_admin_unread_count()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 90 | `get_admin_users()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 91 | `get_all_profiles_count_by_role_admin()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 92 | `get_alumni_engagement_scores(p_academic_year text DEFAULT NULL::text, p_limit integer ...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 93 | `get_applicants_needing_ranking(p_job_id uuid)` | SD | search_path=public, pg_temp |  |  |  |  | Y |
| 94 | `get_applications_for_job_v2(p_job_id uuid, p_limit integer DEFAULT 50, p_offset integ...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 95 | `get_cohort_tracking(p_graduation_year integer DEFAULT NULL::integer)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 96 | `get_dashboard_stats()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 97 | `get_data_subject_requests_for_admin()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 98 | `get_department_placement_summary(p_academic_year text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 99 | `get_event_analytics(p_start_date date DEFAULT NULL::date, p_end_date date DEF...)` | SD | search_path=public, pg_temp | Y |  |  | Y |  |
| 100 | `get_expired_jobs_admin(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 101 | `get_export_audit_logs()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 102 | `get_export_requests_for_approval()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 103 | `get_group_analytics(p_start_date date DEFAULT NULL::date, p_end_date date DEF...)` | SD | search_path=public, pg_temp | Y |  |  | Y |  |
| 104 | `get_job_analytics(p_start_date date DEFAULT NULL::date, p_end_date date DEF...)` | SD | search_path=public, pg_temp | Y |  |  | Y |  |
| 105 | `get_job_applications_for_owner(p_job_id uuid, p_limit integer DEFAULT 50, p_offset integ...)` |  | search_path=public, auth, extensions |  |  |  | Y |  |
| 106 | `get_job_details(p_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 107 | `get_job_posting_funnel(p_job_id uuid DEFAULT NULL::uuid)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 108 | `get_jobs_admin_v1(p_search_query text DEFAULT NULL::text, p_sort_by text DE...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 109 | `get_jobs_feed(p_search_query text DEFAULT NULL::text, p_sort_by text DE...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 110 | `get_jobs_with_bookmarks(p_search_query text DEFAULT ''::text, p_sort_by text DEFA...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 111 | `get_jobs_with_bookmarks_v2(p_search_query text DEFAULT ''::text, p_sort_by text DEFA...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 112 | `get_mentorship_analytics(p_start_date date DEFAULT NULL::date, p_end_date date DEF...)` | SD | search_path=public, pg_temp | Y |  |  | Y |  |
| 113 | `get_mentorship_progress(p_relationship_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 114 | `get_my_permissions(p_tenant_id uuid DEFAULT NULL::uuid)` | SD | search_path=public |  |  |  | Y |  |
| 115 | `get_my_posted_jobs_v2(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 116 | `get_naac_alumni_outcome_report(p_academic_year text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 117 | `get_nirf_placement_report(p_academic_year text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 118 | `get_offer_letter_signed_url(p_file_path text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 119 | `get_outcome_leadership_summary()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 120 | `get_outcome_leadership_summary_filtered(p_start_date date DEFAULT NULL::date, p_end_date date DEF...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 121 | `get_pending_approvals(content_type text DEFAULT 'all'::text, limit_count intege...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 122 | `get_pending_content()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 123 | `get_placement_funnel(p_academic_year text DEFAULT NULL::text, p_drive_id uuid ...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 124 | `get_profile_by_id_admin(p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 125 | `get_role_counts_for_user()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 126 | `get_user_analytics(p_user_id uuid DEFAULT NULL::uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 127 | `get_user_analytics_old_109720()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 128 | `guard_job_approval_fields()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 129 | `has_permission(user_id uuid, permission_name text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 130 | `is_admin_like(p_user_id uuid DEFAULT auth.uid())` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 131 | `is_admin_like()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 132 | `is_admin_or_super_admin_or_service()` | SD | search_path=public, pg_temp, row_security=off |  |  |  | Y |  |
| 133 | `is_bell_worthy(p_role text, p_type text, p_metadata jsonb DEFAULT '{}'::...)` |  | search_path=public, auth, extensions |  |  |  | Y |  |
| 134 | `is_internal_feature_flag(p_key text)` |  | search_path=public |  |  |  | Y |  |
| 135 | `is_site_admin()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 136 | `is_tenant_admin()` | SD | search_path=public, pg_temp, row_security=off |  |  |  | Y |  |
| 137 | `list_active_alumni_giving_items_with_stats()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 138 | `list_admin_and_po_profiles()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 139 | `log_high_value_payment_alert(p_payment_id uuid, p_event_id uuid, p_user_id uuid, p_amo...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 140 | `moderate_content(p_content_id uuid, p_content_type text, p_action text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 141 | `moderate_content(content_table text, content_id uuid, is_approved boolean,...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 142 | `notify_admin(p_type text, p_title text, p_message text, p_link text DE...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 143 | `notify_admins_new_job()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 144 | `notify_admins_on_event()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 145 | `notify_admins_on_group_post_report()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 146 | `notify_drive_linked_job_deactivation()` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 147 | `notify_user(p_recipient_id uuid, p_type text, p_title text, p_message...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 148 | `prevent_export_audit_log_mutation()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 149 | `protect_admin_only_profile_fields()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 150 | `protect_jobs_admin_columns()` |  | search_path=public, auth, extensions |  |  |  | Y | Y |
| 151 | `protect_mentors_admin_columns()` |  | search_path=public, auth, extensions |  |  |  | Y |  |
| 152 | `protect_profile_admin_columns()` |  | search_path=public, pg_temp |  |  |  | Y |  |
| 153 | `purge_notifications_admin(p_user_id uuid DEFAULT NULL::uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 154 | `recommend_mentors_for_user(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 155 | `reject_group(p_group_id uuid, p_reason text DEFAULT NULL::text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 156 | `remove_package_feature_mapping(p_package_key text, p_feature_key text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 157 | `remove_tenant_member(p_tenant_id uuid, p_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 158 | `request_export(p_module text, p_scope text, p_filters jsonb DEFAULT NULL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 159 | `request_module_export(p_module text, p_scope text, p_reason text, p_filters jso...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 160 | `request_super_admin_change(p_target_user_id uuid, p_old_role text, p_new_role text, ...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 161 | `require_super_admin()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 162 | `review_campaign(p_campaign_id uuid, p_decision text, p_notes text DEFAULT...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 163 | `review_job_application(p_application_id uuid, p_status text, p_notes text DEFAUL...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 164 | `revoke_tenant_entitlement(p_entitlement_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 165 | `safe_admin_delete_user(p_target_user_id uuid)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 166 | `save_mentor_profile(p_mentoring_capacity_hours_per_month integer, p_expertise...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 167 | `send_drive_bulk_message(p_drive_id uuid, p_subject text, p_message text, p_recipi...)` | SD | search_path=public, pg_temp |  |  |  | Y | Y |
| 168 | `set_tenant_second_locale(p_locale text)` | SD | search_path=public |  |  |  | Y |  |
| 169 | `should_send_via_channel_v2(p_recipient_id uuid, p_notification_type text, p_channel ...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 170 | `start_impersonation(p_target_user_id uuid, p_ip_address text DEFAULT NULL::te...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 171 | `submit_mentorship_feedback(p_relationship_id uuid, p_feedback text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 172 | `test_email_configuration(p_test_email text)` | SD | search_path=public, pg_temp | Y |  |  | Y |  |
| 173 | `toggle_goal_achieved(p_relationship_id uuid, p_goal_id text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 174 | `trg_check_connection_before_message()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 175 | `trg_event_owner_admin_notify()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 176 | `trg_jobs_lifecycle_notifications()` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 177 | `update_data_subject_request(p_request_id uuid, p_status text, p_admin_notes text DEFA...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 178 | `update_event_safe(p_event_id uuid, p_event_data jsonb)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 179 | `update_institution_branding(p_tenant_id uuid DEFAULT NULL::uuid, p_name text DEFAULT ...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 180 | `update_package_feature_mapping(p_package_key text, p_feature_key text, p_is_included boo...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 181 | `update_tenant(p_tenant_id uuid, p_name text DEFAULT NULL::text, p_plan ...)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 182 | `update_user_role(user_id uuid, new_role text)` | SD | search_path=public, pg_temp |  |  |  | Y |  |
| 183 | `upsert_smtp_settings(p_provider_name text, p_is_active boolean, p_smtp_host te...)` | SD | search_path=public, pg_temp | Y |  |  | Y |  |
