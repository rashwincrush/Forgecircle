# Object Disposition Inventory — Part 7: Review Required

Auto-generated from `supabase/scripts/object_disposition_inventory_generator.sql`.


| object_name | object_type | kind | rls_enabled | has_tenant_id | has_id | column_count | proposed_disposition | validation_rule |
|-------------|-------------|------|-------------|---------------|--------|--------------|----------------------|-----------------|
| admin_bell_notifications | table | view | False | False | True | 14 | review_required |  |
| admin_profiles_view | table | view | False | False | True | 8 | review_required |  |
| alumni_directory_public | table | view | False | False | True | 40 | review_required |  |
| basic_event_metrics | table | view | False | False | True | 5 | review_required |  |
| bell_notifications | table | view | False | False | True | 10 | review_required |  |
| contact_submissions | table | ordinary table | True | False | True | 9 | review_required |  |
| data_classifications | table | ordinary table | True | False | True | 10 | review_required |  |
| data_transfer_assessment | table | ordinary table | True | False | True | 11 | review_required |  |
| degree_programs | table | ordinary table | True | False | False | 2 | review_required |  |
| degrees | table | ordinary table | True | False | False | 2 | review_required |  |
| detailed_event_feedback | table | view | False | False | False | 9 | review_required |  |
| directory_profiles_base | table | view | False | False | True | 60 | review_required |  |
| directory_profiles_public | table | view | False | False | True | 32 | review_required |  |
| dpa_execution_records | table | ordinary table | True | False | True | 11 | review_required |  |
| email_webhook_events | table | ordinary table | True | False | True | 10 | review_required |  |
| environment_marker | table | ordinary table | True | False | True | 6 | review_required |  |
| event_attendance_counts | table | view | False | False | False | 2 | review_required |  |
| event_attendees_with_profiles | table | view | False | False | True | 11 | review_required |  |
| event_stats | table | view | False | False | False | 14 | review_required |  |
| events_count_by_status | table | view | False | False | False | 2 | review_required |  |
| events_moderation_queue | table | view | False | False | True | 56 | review_required |  |
| feature_dependencies | table | ordinary table | True | False | True | 6 | review_required |  |
| feature_flags | table | ordinary table | True | False | False | 2 | review_required |  |
| feature_role_permissions | table | ordinary table | True | False | True | 5 | review_required |  |
| gdpr_breach_reports | table | ordinary table | True | False | True | 12 | review_required |  |
| group_moderation_state | table | view | False | False | True | 5 | review_required |  |
| incident_notifications | table | ordinary table | True | False | True | 8 | review_required |  |
| ip_rate_limits | table | ordinary table | True | False | False | 5 | review_required |  |
| job_postings | table | view | False | False | True | 29 | review_required |  |
| language_packs | table | ordinary table | True | False | False | 6 | review_required |  |
| maintenance_mode | table | ordinary table | True | False | True | 6 | review_required |  |
| mentors_directory | table | view | False | False | True | 8 | review_required |  |
| mentorship_stats | table | view | False | False | False | 3 | review_required |  |
| module_templates | table | ordinary table | True | False | True | 14 | review_required |  |
| news_categories | table | ordinary table | True | False | True | 5 | review_required |  |
| notification_stats | table | view | False | False | False | 6 | review_required |  |
| oauth_tokens | table | ordinary table | True | False | True | 12 | review_required |  |
| password_history | table | ordinary table | True | False | True | 4 | review_required |  |
| password_reset_tokens | table | ordinary table | True | False | True | 6 | review_required |  |
| payment_settings | table | ordinary table | True | False | False | 6 | review_required |  |
| pending_institution_requests | table | ordinary table | True | False | True | 15 | review_required |  |
| permissions | table | ordinary table | True | False | True | 5 | review_required |  |
| placement_funnel_mv | table | view | False | False | False | 19 | review_required |  |
| processing_activities | table | ordinary table | True | False | True | 13 | review_required |  |
| profile_about_view | table | view | False | False | True | 2 | review_required |  |
| profile_achievements_view | table | view | False | False | True | 3 | review_required |  |
| profile_education_view | table | view | False | False | True | 2 | review_required |  |
| profile_experience_view | table | view | False | False | False | 2 | review_required |  |
| profile_field_templates | table | ordinary table | True | False | True | 21 | review_required |  |
| profile_social_links | table | view | False | False | True | 2 | review_required |  |
| public_profiles_view | table | view | False | False | True | 6 | review_required |  |
| public_profiles_view_old | table | view | False | False | True | 14 | review_required |  |
| public_profiles_view_v2 | table | view | False | False | True | 6 | review_required |  |
| push_mock_outbox | table | ordinary table | True | False | True | 7 | review_required |  |
| records_of_processing_activities | table | ordinary table | True | False | True | 16 | review_required |  |
| registration_rate_limits | table | ordinary table | True | False | False | 5 | review_required |  |
| retention_policies | table | ordinary table | True | False | True | 9 | review_required |  |
| roles | table | ordinary table | True | False | True | 6 | review_required |  |
| sso_provider_configs | table | ordinary table | True | False | True | 10 | review_required |  |
| storage_backup_summaries | table | ordinary table | True | False | True | 6 | review_required |  |
| sub_processors | table | ordinary table | True | False | True | 10 | review_required |  |
| table_disposition_map | table | ordinary table | True | False | True | 10 | review_required |  |
| template_pack_items | table | ordinary table | True | False | True | 5 | review_required |  |
| template_packs | table | ordinary table | True | False | True | 15 | review_required |  |
| user_jobs_with_bookmark | table | view | False | False | True | 32 | review_required |  |
| user_sessions | table | ordinary table | True | False | True | 7 | review_required |  |
| v_auth_anomaly_summary | table | view | False | False | False | 5 | review_required |  |
| v_degree_department_groups | table | view | False | False | False | 3 | review_required |  |
| v_degrees | table | view | False | False | False | 2 | review_required |  |
| v_departments | table | view | False | False | True | 5 | review_required |  |
| v_directory_connection_states | table | view | False | False | False | 4 | review_required |  |
| v_event_feedback_detailed | table | view | False | False | False | 7 | review_required |  |
| v_event_organizer | table | view | False | False | False | 9 | review_required |  |
| v_events_with_end_at | table | view | False | False | True | 58 | review_required |  |
| v_groups_for_list | table | view | False | False | True | 14 | review_required |  |
| v_job_error_codes | table | view | False | False | False | 2 | review_required |  |
| v_jobs_feed | table | view | False | False | True | 20 | review_required |  |
| v_jobs_feed_all | table | view | False | False | True | 19 | review_required |  |
| v_jobs_feed_inr | table | view | False | False | True | 24 | review_required |  |
| v_jobs_public | table | view | False | False | True | 45 | review_required |  |
| v_jobs_public_left | table | view | False | False | True | 45 | review_required |  |
| v_jobs_public_with_qualification | table | view | False | False | True | 21 | review_required |  |
| v_mentors_public | table | view | False | False | True | 20 | review_required |  |
| v_my_applications | table | view | False | False | True | 9 | review_required |  |
| v_my_dm_threads | table | view | False | False | False | 15 | review_required |  |
| v_my_event_rsvp | table | view | False | False | False | 4 | review_required |  |
| v_my_groups | table | view | False | False | True | 13 | review_required |  |
| v_my_mentorship_dashboard | table | view | False | False | True | 12 | review_required |  |
| v_my_mentorship_relationships | table | view | False | False | True | 17 | review_required |  |
| v_my_mentorship_requests | table | view | False | False | True | 12 | review_required |  |
| v_notification_prefs | table | view | False | False | False | 6 | review_required |  |
| v_profile_degrees_education | table | view | False | False | False | 2 | review_required |  |
| v_profile_degrees_summary | table | view | False | False | False | 3 | review_required |  |
| v_profiles_directory_card | table | view | False | False | True | 10 | review_required |  |
| v_programs | table | view | False | False | True | 3 | review_required |  |
| v_public_legacy_probe | table | view | False | False | False | 3 | review_required |  |
| v_recent_activities | table | view | False | False | False | 5 | review_required |  |
| v_rls_denial_summary | table | view | False | False | False | 4 | review_required |  |
| v_role_permission_matrix | table | view | False | False | False | 5 | review_required |  |
| v_ssot_invariant_status | table | view | False | False | False | 2 | review_required |  |
| vw_job_alerts | table | view | False | False | True | 14 | review_required |  |
| whatsapp_mock_outbox | table | ordinary table | True | False | True | 7 | review_required |  |