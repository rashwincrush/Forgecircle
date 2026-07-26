# Object Disposition Inventory — Phase 0

## Summary

| Schema | Object Count | Disposition Counts |
|--------|-------------:|---------------------|
| public | 288 | archive_only: 15; merge: 56; migrate_redesigned: 139; replace_with_canonical_projection: 2; retire: 10; tbd: 66 |
| forge | 157 | archive_only: 2; create_canonical: 21; merge: 22; migrate_redesigned: 109; retire: 3 |

## Table / View / Sequence Inventory

| Schema | Object | Type | RLS | Policies | Cols | Indexes | Constraints | ~Rows | Disposition | Target | Wave | Note |
|--------|--------|------|-----|----------|------|---------|-------------|-------:|-------------|--------|------|------|
| forge | activity_events | view | False | 0 | 20 | 0 | 0 | -1 | merge | activity_events | 2 |  |
| forge | admin_actions | table | True | 2 | 10 | 5 | 3 | 0 | merge | admin_actions | 2 |  |
| forge | admin_analytics_audit_log | table | True | 3 | 6 | 4 | 3 | 0 | merge | admin_analytics_audit_log | 2 |  |
| forge | ai_usage_logs | table | True | 3 | 15 | 5 | 3 | 0 | migrate_redesigned | ai_usage_logs | 2 |  |
| forge | alert_transition_suggestions | table | True | 4 | 15 | 5 | 5 | 0 | retire | alert_transition_suggestions | 3 |  |
| forge | alumni_profiles | table | True | 2 | 11 | 4 | 4 | 0 | create_canonical | alumni_profiles | 2 |  |
| forge | alumni_referrals | table | True | 4 | 11 | 1 | 1 | 0 | migrate_redesigned | alumni_referrals | 2 |  |
| forge | api_versions | table | True | 2 | 8 | 2 | 2 | 0 | migrate_redesigned | api_versions | 2 |  |
| forge | audit_events | table | True | 4 | 16 | 7 | 4 | 0 | create_canonical | audit_events | 2 |  |
| forge | bell_notifications | view | False | 0 | 10 | 0 | 0 | -1 | migrate_redesigned | bell_notifications | 2 |  |
| forge | campaign_contributions | table | True | 4 | 17 | 6 | 6 | 0 | archive_only | campaign_contributions | 3 |  |
| forge | companies | table | True | 4 | 11 | 4 | 3 | 0 | migrate_redesigned | companies | 2 |  |
| forge | company_team_members | table | True | 4 | 9 | 5 | 5 | 0 | migrate_redesigned | company_team_members | 2 |  |
| forge | consent_versions | table | True | 2 | 10 | 3 | 2 | 0 | migrate_redesigned | consent_versions | 2 |  |
| forge | contact_submissions | table | True | 3 | 10 | 2 | 2 | 0 | migrate_redesigned | contact_submissions | 2 |  |
| forge | content_approvals | table | True | 2 | 10 | 5 | 4 | 0 | migrate_redesigned | content_approvals | 2 |  |
| forge | content_approvals_id_seq | sequence | False | 0 | 0 | 0 | 0 | 1 | migrate_redesigned | content_approvals_id_seq | 2 |  |
| forge | content_moderation | table | True | 4 | 12 | 6 | 5 | 0 | create_canonical | content_moderation | 2 |  |
| forge | conversation_members | table | True | 4 | 7 | 4 | 4 | 0 | merge | conversation_members | 2 |  |
| forge | conversation_participants | table | True | 4 | 7 | 4 | 4 | 12 | migrate_redesigned | conversation_participants | 2 |  |
| forge | conversations | table | True | 4 | 9 | 3 | 3 | 10 | migrate_redesigned | conversations | 2 |  |
| forge | csv_import_history | table | True | 2 | 10 | 5 | 4 | 0 | migrate_redesigned | csv_import_history | 2 |  |
| forge | degree_programs | table | True | 2 | 9 | 3 | 3 | 9 | migrate_redesigned | degree_programs | 2 |  |
| forge | degrees | table | True | 2 | 8 | 2 | 2 | 1 | migrate_redesigned | degrees | 2 |  |
| forge | departments | table | True | 2 | 8 | 4 | 4 | 0 | migrate_redesigned | departments | 2 |  |
| forge | dm_messages | table | True | 4 | 6 | 4 | 3 | 0 | migrate_redesigned | dm_messages | 2 |  |
| forge | dm_participants | table | True | 3 | 4 | 4 | 4 | 4 | migrate_redesigned | dm_participants | 2 |  |
| forge | dm_threads | table | True | 4 | 5 | 3 | 3 | 2 | migrate_redesigned | dm_threads | 2 |  |
| forge | education_history | table | True | 2 | 13 | 2 | 3 | 0 | migrate_redesigned | education_history | 2 |  |
| forge | email_action_tokens | table | True | 1 | 10 | 3 | 4 | 0 | migrate_redesigned | email_action_tokens | 2 |  |
| forge | email_consent_audit | table | True | 2 | 10 | 2 | 2 | 0 | merge | email_consent_audit | 2 |  |
| forge | email_logs | table | True | 2 | 28 | 6 | 5 | 0 | migrate_redesigned | email_logs | 2 |  |
| forge | email_preferences | table | True | 2 | 16 | 2 | 3 | 0 | merge | email_preferences | 2 |  |
| forge | email_queue | table | True | 2 | 23 | 7 | 6 | 0 | migrate_redesigned | email_queue | 2 |  |
| forge | email_rate_limits | table | True | 1 | 7 | 2 | 1 | 0 | merge | email_rate_limits | 2 |  |
| forge | email_suppression | table | True | 1 | 9 | 4 | 5 | 0 | migrate_redesigned | email_suppression | 2 |  |
| forge | email_template_versions | table | True | 2 | 11 | 3 | 3 | 0 | migrate_redesigned | email_template_versions | 2 |  |
| forge | email_templates | table | True | 2 | 11 | 3 | 2 | 0 | migrate_redesigned | email_templates | 2 |  |
| forge | email_webhook_events | table | True | 2 | 10 | 2 | 2 | 0 | migrate_redesigned | email_webhook_events | 2 |  |
| forge | employer_pipeline_stages | table | True | 4 | 9 | 4 | 4 | 0 | migrate_redesigned | employer_pipeline_stages | 2 |  |
| forge | event_attendees | table | True | 2 | 8 | 5 | 6 | 0 | merge | event_attendees | 2 |  |
| forge | event_feedback | table | True | 4 | 8 | 4 | 4 | 0 | migrate_redesigned | event_feedback | 2 |  |
| forge | event_groups | table | True | 4 | 6 | 5 | 5 | 0 | migrate_redesigned | event_groups | 2 |  |
| forge | event_payment_records | table | True | 2 | 10 | 3 | 4 | 0 | migrate_redesigned | event_payment_records | 2 |  |
| forge | event_payment_settings | table | True | 2 | 8 | 4 | 4 | 0 | migrate_redesigned | event_payment_settings | 2 |  |
| forge | event_rsvps | table | True | 4 | 7 | 4 | 5 | 0 | migrate_redesigned | event_rsvps | 2 |  |
| forge | events | table | True | 4 | 56 | 9 | 11 | 0 | migrate_redesigned | events | 2 |  |
| forge | feature_catalog | table | True | 2 | 6 | 2 | 2 | 0 | merge | feature_catalog | 1 |  |
| forge | feature_dependencies | table | True | 2 | 6 | 3 | 4 | 0 | migrate_redesigned | feature_dependencies | 2 |  |
| forge | feature_flags | table | True | 3 | 4 | 2 | 1 | 15 | migrate_redesigned | feature_flags | 2 |  |
| forge | feature_permission_requirements | table | True | 2 | 5 | 4 | 4 | 0 | create_canonical | feature_permission_requirements | 1 |  |
| forge | group_audit_log | table | False | 0 | 8 | 4 | 3 | 0 | merge | group_audit_log | 2 |  |
| forge | group_campaigns | table | True | 4 | 18 | 6 | 7 | 0 | migrate_redesigned | group_campaigns | 2 |  |
| forge | group_comments | table | True | 2 | 9 | 4 | 4 | 0 | migrate_redesigned | group_comments | 2 |  |
| forge | group_documents | table | True | 2 | 9 | 3 | 3 | 0 | migrate_redesigned | group_documents | 2 |  |
| forge | group_invitations | table | True | 2 | 8 | 4 | 5 | 0 | migrate_redesigned | group_invitations | 2 |  |
| forge | group_members | table | False | 4 | 10 | 3 | 5 | 0 | migrate_redesigned | group_members | 2 |  |
| forge | group_memberships | table | True | 4 | 9 | 5 | 6 | 0 | merge | group_memberships | 2 |  |
| forge | group_poll_options | table | True | 2 | 7 | 3 | 2 | 0 | migrate_redesigned | group_poll_options | 2 |  |
| forge | group_poll_votes | table | True | 2 | 7 | 6 | 6 | 0 | migrate_redesigned | group_poll_votes | 2 |  |
| forge | group_polls | table | True | 2 | 13 | 4 | 5 | 0 | migrate_redesigned | group_polls | 2 |  |
| forge | group_post_reactions | table | True | 2 | 6 | 4 | 5 | 0 | migrate_redesigned | group_post_reactions | 2 |  |
| forge | group_post_reports | table | True | 3 | 7 | 4 | 4 | 0 | create_canonical | group_post_reports | 2 |  |
| forge | group_posts | table | True | 4 | 14 | 6 | 7 | 0 | migrate_redesigned | group_posts | 2 |  |
| forge | group_rate_limits | table | True | 3 | 8 | 1 | 1 | 0 | merge | group_rate_limits | 2 |  |
| forge | group_resources | table | True | 2 | 20 | 4 | 6 | 0 | migrate_redesigned | group_resources | 2 |  |
| forge | groups | table | False | 4 | 22 | 6 | 7 | 0 | migrate_redesigned | groups | 2 |  |
| forge | import_batch_rows | table | True | 4 | 9 | 4 | 3 | 0 | migrate_redesigned | import_batch_rows | 2 |  |
| forge | import_batches | table | True | 4 | 17 | 4 | 4 | 0 | migrate_redesigned | import_batches | 2 |  |
| forge | invitations | table | True | 4 | 13 | 8 | 8 | 0 | create_canonical | invitations | 2 |  |
| forge | job_alert_matches | table | True | 3 | 5 | 4 | 4 | 0 | migrate_redesigned | job_alert_matches | 2 |  |
| forge | job_alerts | table | True | 4 | 8 | 2 | 2 | 0 | migrate_redesigned | job_alerts | 2 |  |
| forge | job_applications | table | True | 4 | 11 | 6 | 5 | 0 | migrate_redesigned | job_applications | 2 |  |
| forge | job_bookmarks | table | True | 3 | 4 | 4 | 4 | 0 | migrate_redesigned | job_bookmarks | 2 |  |
| forge | job_offer_responses | table | True | 4 | 8 | 3 | 3 | 0 | migrate_redesigned | job_offer_responses | 2 |  |
| forge | jobs | table | True | 4 | 49 | 13 | 19 | 0 | migrate_redesigned | jobs | 2 |  |
| forge | legacy_support_ticket_status_history | view | False | 0 | 13 | 0 | 0 | -1 | create_canonical | legacy_support_ticket_status_history | 2 |  |
| forge | mentee_profiles | table | True | 4 | 8 | 4 | 4 | 0 | migrate_redesigned | mentee_profiles | 2 |  |
| forge | mentees | table | True | 2 | 8 | 3 | 3 | 0 | migrate_redesigned | mentees | 2 |  |
| forge | mentor_availability | table | True | 4 | 9 | 2 | 2 | 0 | migrate_redesigned | mentor_availability | 2 |  |
| forge | mentor_calendar_auth | table | True | 4 | 11 | 3 | 3 | 0 | migrate_redesigned | mentor_calendar_auth | 2 |  |
| forge | mentor_profiles | table | True | 4 | 11 | 4 | 4 | 0 | migrate_redesigned | mentor_profiles | 2 |  |
| forge | mentors | table | True | 2 | 14 | 4 | 3 | 4 | migrate_redesigned | mentors | 2 |  |
| forge | mentorship_appointments | table | True | 4 | 9 | 2 | 2 | 0 | merge | mentorship_appointments | 2 |  |
| forge | mentorship_feedback | table | True | 3 | 7 | 4 | 4 | 0 | migrate_redesigned | mentorship_feedback | 2 |  |
| forge | mentorship_goals | table | True | 4 | 9 | 3 | 3 | 0 | migrate_redesigned | mentorship_goals | 2 |  |
| forge | mentorship_messages | table | True | 4 | 6 | 3 | 3 | 0 | migrate_redesigned | mentorship_messages | 2 |  |
| forge | mentorship_plans | table | True | 4 | 10 | 3 | 3 | 0 | migrate_redesigned | mentorship_plans | 2 |  |
| forge | mentorship_programs | table | True | 4 | 12 | 5 | 4 | 2 | migrate_redesigned | mentorship_programs | 2 |  |
| forge | mentorship_progress | table | True | 4 | 8 | 2 | 2 | 0 | migrate_redesigned | mentorship_progress | 2 |  |
| forge | mentorship_relationships | table | True | 4 | 7 | 2 | 2 | 2 | migrate_redesigned | mentorship_relationships | 2 |  |
| forge | mentorship_requests | table | True | 4 | 16 | 8 | 8 | 6 | migrate_redesigned | mentorship_requests | 2 |  |
| forge | mentorship_session_feedback | table | True | 3 | 6 | 3 | 3 | 0 | merge | mentorship_session_feedback | 2 |  |
| forge | mentorship_sessions | table | True | 4 | 10 | 4 | 3 | 0 | migrate_redesigned | mentorship_sessions | 2 |  |
| forge | mentorships | table | True | 4 | 9 | 6 | 5 | 2 | merge | mentorships | 2 |  |
| forge | messages | table | True | 4 | 6 | 4 | 3 | 0 | migrate_redesigned | messages | 2 |  |
| forge | module_catalog | table | True | 2 | 6 | 2 | 2 | 0 | create_canonical | module_catalog | 2 |  |
| forge | module_templates | table | True | 2 | 10 | 3 | 3 | 0 | merge | module_templates | 2 |  |
| forge | networking_group_members | table | True | 2 | 7 | 4 | 4 | 0 | merge | networking_group_members | 2 |  |
| forge | networking_groups | table | True | 4 | 7 | 3 | 3 | 0 | merge | networking_groups | 2 |  |
| forge | news | table | True | 2 | 21 | 6 | 5 | 0 | migrate_redesigned | news | 2 |  |
| forge | news_categories | table | True | 2 | 6 | 2 | 2 | 1 | migrate_redesigned | news_categories | 2 |  |
| forge | news_comments | table | True | 2 | 8 | 5 | 4 | 0 | migrate_redesigned | news_comments | 2 |  |
| forge | news_views | table | True | 2 | 6 | 4 | 3 | 0 | migrate_redesigned | news_views | 2 |  |
| forge | notification_delivery_log | table | True | 2 | 12 | 3 | 2 | 0 | migrate_redesigned | notification_delivery_log | 2 |  |
| forge | notification_digest_queue | table | True | 2 | 10 | 4 | 3 | 0 | migrate_redesigned | notification_digest_queue | 2 |  |
| forge | notification_digests | table | True | 2 | 10 | 4 | 4 | 0 | migrate_redesigned | notification_digests | 2 |  |
| forge | notification_events | table | True | 2 | 9 | 4 | 3 | 0 | migrate_redesigned | notification_events | 2 |  |
| forge | notification_preferences | table | True | 3 | 10 | 4 | 4 | 0 | migrate_redesigned | notification_preferences | 2 |  |
| forge | notification_provider_configs | table | True | 2 | 9 | 4 | 4 | 0 | migrate_redesigned | notification_provider_configs | 2 |  |
| forge | notifications | table | True | 4 | 15 | 5 | 4 | 936 | migrate_redesigned | notifications | 2 |  |
| forge | oauth_tokens | table | True | 2 | 9 | 4 | 3 | 0 | create_canonical | oauth_tokens | 2 |  |
| forge | offer_letters | table | True | 4 | 11 | 3 | 3 | 0 | migrate_redesigned | offer_letters | 2 |  |
| forge | package_features | table | True | 2 | 4 | 4 | 4 | 0 | merge | package_features | 1 |  |
| forge | packages | table | True | 2 | 6 | 2 | 2 | 0 | merge | packages | 1 |  |
| forge | permission_catalog | table | True | 2 | 6 | 2 | 2 | 0 | create_canonical | permission_catalog | 1 |  |
| forge | placement_drives | table | True | 4 | 10 | 4 | 3 | 0 | migrate_redesigned | placement_drives | 2 |  |
| forge | placement_eligibility_overrides | table | True | 4 | 8 | 5 | 5 | 0 | migrate_redesigned | placement_eligibility_overrides | 2 |  |
| forge | placement_eligibility_rules | table | True | 4 | 9 | 3 | 3 | 0 | migrate_redesigned | placement_eligibility_rules | 2 |  |
| forge | platform_memberships | table | True | 4 | 9 | 6 | 5 | 0 | create_canonical | platform_memberships | 1 |  |
| forge | profile_achievements | table | True | 2 | 10 | 2 | 3 | 0 | migrate_redesigned | profile_achievements | 2 |  |
| forge | profile_approval_workflow | table | True | 4 | 10 | 5 | 6 | 0 | create_canonical | profile_approval_workflow | 2 |  |
| forge | profile_bookmarks | table | True | 4 | 5 | 4 | 5 | 0 | migrate_redesigned | profile_bookmarks | 2 |  |
| forge | profile_degrees | table | True | 2 | 11 | 2 | 3 | 0 | migrate_redesigned | profile_degrees | 2 |  |
| forge | profile_field_templates | table | True | 2 | 11 | 4 | 4 | 0 | migrate_redesigned | profile_field_templates | 2 |  |
| forge | profile_views | table | True | 3 | 5 | 3 | 4 | 0 | migrate_redesigned | profile_views | 2 |  |
| forge | profiles | table | True | 5 | 49 | 4 | 6 | 0 | migrate_redesigned | profiles | 1 |  |
| forge | programs | table | True | 4 | 11 | 3 | 3 | 2 | migrate_redesigned | programs | 2 |  |
| forge | push_mock_outbox | table | True | 2 | 7 | 2 | 2 | 0 | retire | push_mock_outbox | 3 |  |
| forge | push_tokens | table | True | 3 | 10 | 4 | 4 | 0 | migrate_redesigned | push_tokens | 2 |  |
| forge | rate_limit_buckets | table | True | 1 | 6 | 3 | 2 | 0 | migrate_redesigned | rate_limit_buckets | 2 |  |
| forge | rate_limits | table | True | 1 | 10 | 5 | 4 | 0 | create_canonical | rate_limits | 2 |  |
| forge | resume_profiles | table | True | 2 | 10 | 3 | 4 | 0 | migrate_redesigned | resume_profiles | 2 |  |
| forge | role_catalog | table | True | 2 | 11 | 2 | 2 | 0 | create_canonical | role_catalog | 1 |  |
| forge | role_permissions | table | True | 2 | 4 | 4 | 4 | 2 | archive_only | role_permissions | 1 |  |
| forge | security_events | table | True | 2 | 7 | 5 | 3 | 0 | create_canonical | security_events | 2 |  |
| forge | smtp_settings | table | True | 2 | 20 | 5 | 4 | 0 | migrate_redesigned | smtp_settings | 2 |  |
| forge | social_links | table | True | 2 | 7 | 2 | 4 | 0 | migrate_redesigned | social_links | 2 |  |
| forge | storage_backup_log | table | True | 1 | 10 | 3 | 2 | 0 | create_canonical | storage_backup_log | 2 |  |
| forge | storage_backup_summaries | table | True | 1 | 8 | 3 | 2 | 0 | create_canonical | storage_backup_summaries | 2 |  |
| forge | student_placement_profiles | table | True | 4 | 11 | 4 | 4 | 0 | migrate_redesigned | student_placement_profiles | 2 |  |
| forge | sub_processors | table | True | 2 | 8 | 1 | 1 | 0 | migrate_redesigned | sub_processors | 2 |  |
| forge | support_access_sessions | table | True | 7 | 10 | 4 | 5 | 0 | create_canonical | support_access_sessions | 2 |  |
| forge | support_ticket_messages | table | True | 3 | 7 | 3 | 3 | 0 | migrate_redesigned | support_ticket_messages | 2 |  |
| forge | support_tickets | table | True | 3 | 14 | 5 | 4 | 0 | migrate_redesigned | support_tickets | 2 |  |
| forge | template_approvals | table | True | 2 | 8 | 4 | 4 | 0 | migrate_redesigned | template_approvals | 2 |  |
| forge | template_pack_items | table | True | 2 | 7 | 4 | 4 | 0 | migrate_redesigned | template_pack_items | 2 |  |
| forge | template_packs | table | True | 2 | 8 | 2 | 2 | 0 | migrate_redesigned | template_packs | 2 |  |
| forge | tenant_customizations | table | True | 2 | 9 | 5 | 4 | 0 | migrate_redesigned | tenant_customizations | 2 |  |
| forge | tenant_entitlements | table | True | 2 | 9 | 5 | 5 | 0 | merge | tenant_entitlements | 1 |  |
| forge | tenant_memberships | table | True | 4 | 10 | 8 | 6 | 0 | migrate_redesigned | tenant_memberships | 1 |  |
| forge | tenant_module_entitlements | table | True | 2 | 7 | 5 | 5 | 0 | create_canonical | tenant_module_entitlements | 2 |  |
| forge | tenants | table | True | 4 | 17 | 2 | 4 | 0 | migrate_redesigned | tenants | 2 |  |
| forge | user_consents | table | True | 3 | 10 | 6 | 4 | 0 | create_canonical | user_consents | 2 |  |
| forge | user_resumes | table | True | 2 | 9 | 2 | 3 | 0 | merge | user_resumes | 2 |  |
| forge | whatsapp_mock_outbox | table | True | 2 | 7 | 2 | 2 | 0 | retire | whatsapp_mock_outbox | 3 |  |
| forge | whatsapp_webhook_log | table | True | 1 | 7 | 5 | 3 | 0 | create_canonical | whatsapp_webhook_log | 2 |  |
| public | _migration_staging | table | False | 0 | 3 | 1 | 1 | 0 | retire | drop | 3 | Staging table used for migrations; not a live V2 table. |
| public | account_deletion_requests | table | True | 1 | 10 | 3 | 4 | 0 | migrate_redesigned | account_deletion_requests | 2 | User-initiated account deletion workflow; identity/admin. |
| public | achievements | table | True | 3 | 9 | 2 | 3 | 0 | migrate_redesigned | achievements | 2 | Achievement catalog for alumni/student profiles. |
| public | activity_events | table | True | 7 | 21 | 8 | 3 | 0 | merge | audit_events | 2 | Canonical audit trail data; fold into V2 canonical audit_events. |
| public | activity_log | table | True | 4 | 7 | 3 | 1 | 0 | merge | audit_events | 2 | Older audit log; merge into audit_events. |
| public | activity_logs | table | True | 4 | 8 | 6 | 2 | 0 | merge | audit_events | 2 | Duplicate audit log variant; merge into audit_events. |
| public | admin_actions | table | True | 4 | 10 | 4 | 3 | 0 | merge | audit_events | 2 | Privileged admin actions; merge into audit_events. |
| public | admin_analytics_audit_log | table | True | 4 | 7 | 4 | 3 | 0 | merge | audit_events | 2 | Admin analytics audit data; merge into audit_events. |
| public | admin_bell_notifications | view | False | 0 | 14 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | admin_deletion_audit_log | table | True | 4 | 9 | 2 | 2 | 0 | merge | audit_events | 2 | Deletion audit records; merge into audit_events. |
| public | admin_impersonation_sessions | table | True | 4 | 12 | 5 | 4 | 0 | migrate_redesigned | support_access_sessions | 2 | Admin impersonation/support sessions; migrate to V2 support_access_sessions. |
| public | admin_invalid_degree_programs_audit | table | True | 1 | 3 | 1 | 1 | 0 | merge | audit_events | 2 | Audit of invalid degree programs; merge into audit_events. |
| public | admin_narratives | table | True | 4 | 7 | 3 | 3 | 0 | archive_only | archive | 3 | Admin narrative notes; historical, not on active V2 path. |
| public | admin_notifications | table | True | 4 | 9 | 2 | 2 | 0 | replace_with_canonical_projection | notifications | 2 | Admin-only notifications; expose as a compatibility view over V2 notifications w |
| public | admin_profiles_view | view | False | 0 | 8 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | admin_user_logins | view | False | 0 | 4 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | ai_rate_limit_windows | table | True | 1 | 6 | 3 | 1 | 0 | merge | rate_limit_buckets | 2 | AI rate limit windows; merge into central rate_limit_buckets. |
| public | ai_usage_logs | table | True | 4 | 15 | 3 | 2 | 0 | migrate_redesigned | ai_usage_logs | 2 | Active AI usage telemetry; keep in V2 platform ops. |
| public | alert_transition_suggestions | table | True | 3 | 15 | 5 | 5 | 0 | retire | drop | 3 | Empty ML/alert suggestion staging table; not needed. |
| public | alumni_directory_public | view | False | 0 | 40 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | alumni_giving_audit_events | table | True | 1 | 12 | 5 | 4 | 0 | merge | audit_events | 2 | Alumni giving audit events; merge into audit_events. |
| public | alumni_giving_contributions | table | True | 4 | 18 | 7 | 5 | 0 | archive_only | archive | 3 | Historical alumni giving contributions; not on active V2 product path. |
| public | alumni_giving_item_links | table | True | 2 | 7 | 4 | 3 | 0 | archive_only | archive | 3 | Historical giving item links; archive. |
| public | alumni_giving_items | table | True | 4 | 28 | 6 | 4 | 0 | archive_only | archive | 3 | Historical giving item catalog; archive. |
| public | alumni_referrals | table | True | 4 | 10 | 7 | 6 | 0 | migrate_redesigned | alumni_referrals | 2 | Alumni referral tracking; keep in V2 alumni directory. |
| public | api_versions | table | True | 1 | 8 | 2 | 3 | 0 | migrate_redesigned | api_versions | 2 | API version registry; global catalog. |
| public | api_versions_id_seq | sequence | False | 0 | 0 | 0 | 0 | 1 | tbd | tbd | 2 |  |
| public | application_insights | table | True | 2 | 7 | 3 | 4 | 0 | retire | drop | 3 | Empty application insights snapshot; unused. |
| public | auth_config | table | True | 1 | 5 | 2 | 2 | 0 | migrate_redesigned | auth_config | 2 | Auth/SMTP configuration reference; global platform catalog. |
| public | auth_deletion_queue | table | True | 1 | 5 | 2 | 3 | 0 | retire | drop | 3 | Empty auth deletion queue; superseded by formal deletion request tables. |
| public | avatar_oauth_backup | table | True | 1 | 110 | 2 | 2 | 0 | retire | drop | 3 | Legacy OAuth avatar backup; not used for live rendering. |
| public | avatar_upload_log | table | True | 1 | 3 | 2 | 2 | 0 | retire | drop | 3 | Empty avatar upload log; not needed in V2. |
| public | basic_event_metrics | view | False | 0 | 5 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | bell_notifications | view | False | 0 | 10 | 0 | 0 | -1 | tbd | bell_notifications | 2 |  |
| public | blocked_user_actions_log | table | True | 1 | 6 | 4 | 4 | 0 | merge | audit_events | 2 | Blocked user action log; merge into audit_events. |
| public | calendar_consent_audit | table | True | 2 | 10 | 2 | 3 | 0 | merge | audit_events | 2 | Calendar consent audit events; merge into audit_events. |
| public | campaign_contributions | table | True | 4 | 16 | 5 | 5 | 0 | archive_only | archive | 3 | Empty campaign contribution records; archive with giving data. |
| public | clarification_requests | table | True | 1 | 4 | 2 | 2 | 0 | archive_only | archive | 3 | Empty clarification requests; historical support artifact. |
| public | companies | table | True | 4 | 17 | 6 | 6 | 0 | migrate_redesigned | companies | 2 | Company directory; Tier 1 root for jobs/placements. |
| public | company_team_members | table | True | 2 | 11 | 5 | 6 | 0 | migrate_redesigned | company_team_members | 2 | Company team membership; jobs/placements domain. |
| public | connections | table | True | 6 | 9 | 8 | 6 | 0 | migrate_redesigned | connections | 2 | Alumni/student connections; directory feature. |
| public | consent_versions | table | True | 2 | 8 | 2 | 3 | 0 | migrate_redesigned | consent_versions | 2 | Published consent policy versions; global catalog. |
| public | contact_submissions | table | True | 4 | 9 | 2 | 1 | 0 | migrate_redesigned | contact_submissions | 2 | Public contact form submissions; admin-only support. |
| public | content_approvals | table | True | 4 | 10 | 5 | 4 | 0 | migrate_redesigned | content_approvals | 2 | User-submitted content approval workflow; community moderation. |
| public | content_approvals_id_seq | sequence | False | 0 | 0 | 0 | 0 | 1 | tbd | content_approvals_id_seq | 2 |  |
| public | conversation_members | table | True | 1 | 3 | 3 | 3 | 0 | merge | conversation_participants | 2 | Duplicate conversation membership concept; merge into conversation_participants. |
| public | conversation_participants | table | True | 8 | 3 | 4 | 3 | 0 | migrate_redesigned | conversation_participants | 2 | Conversation participant membership; V2 messaging. |
| public | conversations | table | True | 4 | 8 | 5 | 4 | 0 | migrate_redesigned | conversations | 2 | Messaging conversations root; V2 messaging Tier 1. |
| public | cookie_consent_logs | table | True | 2 | 11 | 3 | 2 | 0 | merge | audit_events | 2 | Cookie consent log events; merge into audit_events for audit trail. |
| public | cron_execution_log | table | True | 1 | 8 | 1 | 2 | 0 | merge | audit_events | 2 | Cron execution records; operational audit; merge into audit_events. |
| public | csv_import_history | table | True | 2 | 16 | 2 | 3 | 0 | migrate_redesigned | import_batches | 2 | CSV import history; keep as V2 import batch history. |
| public | dashboard_preferences | table | True | 1 | 4 | 2 | 2 | 0 | migrate_redesigned | dashboard_preferences | 2 | Per-user dashboard preferences; Tier 3 user table. |
| public | dashboard_rate_limits | table | True | 1 | 6 | 2 | 2 | 0 | merge | rate_limit_buckets | 2 | Dashboard rate limits; merge into central rate_limit_buckets. |
| public | data_subject_requests | table | True | 3 | 13 | 3 | 5 | 0 | migrate_redesigned | data_subject_requests | 2 | GDPR/data principal requests; identity/admin. |
| public | data_validation_runs | table | True | 1 | 8 | 2 | 3 | 0 | migrate_redesigned | data_validation_runs | 2 | Import data validation runs; V2 imports. |
| public | degree_programs | table | True | 1 | 2 | 2 | 2 | 0 | migrate_redesigned | degree_programs | 2 | Degree program catalog; global catalog. |
| public | degrees | table | True | 1 | 2 | 1 | 1 | 0 | migrate_redesigned | degrees | 2 | Degree catalog; global catalog. |
| public | deletion_queue | table | True | 1 | 7 | 2 | 2 | 0 | retire | drop | 3 | Empty general deletion queue; superseded by deletion request tables. |
| public | departments | table | True | 4 | 7 | 4 | 3 | 0 | migrate_redesigned | departments | 2 | Department catalog; global catalog used by directory/jobs. |
| public | detailed_event_feedback | view | False | 0 | 9 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | directory_audit_logs | table | True | 4 | 10 | 6 | 4 | 0 | merge | audit_events | 2 | Directory audit logs; merge into audit_events. |
| public | directory_profiles_base | view | False | 0 | 60 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | directory_profiles_public | view | False | 0 | 32 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | dm_messages | table | True | 3 | 11 | 7 | 6 | 0 | migrate_redesigned | dm_messages | 2 | Direct message content; V2 messaging. |
| public | dm_participants | table | True | 1 | 4 | 2 | 3 | 0 | migrate_redesigned | dm_participants | 2 | DM thread participants; V2 messaging. |
| public | dm_threads | table | True | 4 | 9 | 6 | 5 | 0 | migrate_redesigned | dm_threads | 2 | Direct message threads; V2 messaging. |
| public | education_history | table | True | 1 | 13 | 3 | 3 | 0 | migrate_redesigned | education_history | 2 | Alumni/student education history; directory profile. |
| public | email_action_tokens | table | True | 1 | 10 | 3 | 4 | 0 | migrate_redesigned | email_action_tokens | 2 | Secure one-time email action tokens; identity/admin. |
| public | email_consent_audit | table | True | 1 | 10 | 2 | 2 | 0 | merge | audit_events | 2 | Email consent audit events; merge into audit_events. |
| public | email_logs | table | True | 4 | 28 | 6 | 5 | 0 | migrate_redesigned | email_logs | 2 | Email delivery logs; V2 notification/platform ops. |
| public | email_preferences | table | True | 2 | 16 | 2 | 3 | 0 | merge | notification_preferences | 2 | Per-user email preferences; fold into notification_preferences. |
| public | email_queue | table | True | 4 | 23 | 7 | 6 | 0 | migrate_redesigned | email_queue | 2 | Outgoing email queue; V2 notification/platform ops. |
| public | email_rate_limits | table | True | 1 | 7 | 2 | 1 | 0 | merge | rate_limit_buckets | 2 | Email rate limit records; merge into rate_limit_buckets. |
| public | email_suppression | table | True | 2 | 9 | 4 | 5 | 0 | migrate_redesigned | email_suppression | 2 | Email suppression list; V2 notifications. |
| public | email_template_versions | table | True | 1 | 11 | 4 | 4 | 0 | migrate_redesigned | email_template_versions | 2 | Email template versioning; global catalog. |
| public | email_templates | table | True | 2 | 19 | 3 | 3 | 0 | migrate_redesigned | email_templates | 2 | Email template definitions; global catalog. |
| public | email_webhook_events | table | True | 1 | 10 | 2 | 2 | 0 | migrate_redesigned | email_webhook_events | 2 | Email provider webhook events; V2 notifications ops. |
| public | employer_pipeline_stages | table | True | 4 | 11 | 3 | 3 | 0 | migrate_redesigned | employer_pipeline_stages | 2 | Custom pipeline stages per company; jobs/placements. |
| public | environment_marker | table | True | 1 | 6 | 1 | 2 | 0 | migrate_redesigned | environment_marker | 2 | Environment marker; global platform catalog. |
| public | event_attendance_counts | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | event_attendees | table | True | 10 | 14 | 9 | 6 | 0 | merge | event_rsvps | 2 | Tracks user RSVPs for events (duplicate of event_rsvps); merge into event_rsvps. |
| public | event_attendees_with_profiles | view | False | 0 | 11 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | event_feedback | table | True | 7 | 21 | 5 | 12 | 0 | migrate_redesigned | event_feedback | 2 | Event feedback; V2 events. |
| public | event_groups | table | True | 2 | 6 | 5 | 5 | 0 | migrate_redesigned | event_groups | 2 | Event-to-group links; V2 events/community. |
| public | event_payment_records | table | True | 4 | 15 | 6 | 5 | 0 | migrate_redesigned | event_payment_records | 2 | Event payment records; V2 events. |
| public | event_payment_settings | table | True | 2 | 12 | 2 | 4 | 0 | migrate_redesigned | event_payment_settings | 2 | Event payment settings; V2 events. |
| public | event_rsvps | table | True | 12 | 6 | 4 | 4 | 0 | migrate_redesigned | event_rsvps | 2 | Event RSVPs; V2 events Tier 2 child. |
| public | event_stats | view | False | 0 | 14 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | events | table | True | 4 | 64 | 16 | 6 | 0 | migrate_redesigned | events | 2 | Events root table; V2 events Tier 1. |
| public | events_count_by_status | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | events_moderation_queue | view | False | 0 | 56 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | export_audit_logs | table | True | 4 | 18 | 5 | 5 | 0 | merge | audit_events | 2 | Export audit logs; merge into audit_events. |
| public | export_requests | table | True | 4 | 19 | 5 | 4 | 0 | migrate_redesigned | export_requests | 2 | Data export requests; V2 audit/support. |
| public | feature_access_audit | table | True | 4 | 9 | 3 | 1 | 0 | merge | audit_events | 2 | Feature access audit; merge into audit_events. |
| public | feature_catalog | table | True | 2 | 13 | 3 | 3 | 0 | merge | module_catalog | 1 | Feature registry; fold into V2 module_catalog. |
| public | feature_dependencies | table | True | 2 | 6 | 4 | 5 | 0 | migrate_redesigned | feature_dependencies | 2 | Feature dependency edges; global catalog. |
| public | feature_flags | table | True | 1 | 2 | 1 | 1 | 0 | migrate_redesigned | feature_flags | 2 | Feature flags; global catalog. |
| public | feature_role_permissions | table | True | 2 | 5 | 3 | 3 | 0 | migrate_redesigned | feature_role_permissions | 2 | Feature role permission mappings; global catalog. |
| public | group_audit_log | table | True | 4 | 8 | 3 | 2 | 0 | merge | audit_events | 2 | Group audit log; merge into audit_events. |
| public | group_campaigns | table | True | 3 | 17 | 4 | 5 | 0 | migrate_redesigned | group_campaigns | 2 | Group campaigns; community feature. |
| public | group_comments | table | True | 9 | 7 | 4 | 4 | 0 | migrate_redesigned | group_comments | 2 | Comments on group posts; V2 groups/community. |
| public | group_document_pins | table | True | 3 | 4 | 5 | 4 | 0 | migrate_redesigned | group_document_pins | 2 | Group document pins; V2 groups. |
| public | group_documents | table | True | 4 | 8 | 4 | 4 | 0 | migrate_redesigned | group_documents | 2 | Group documents; V2 groups. |
| public | group_invitations | table | True | 3 | 10 | 8 | 6 | 0 | migrate_redesigned | group_invitations | 2 | Group invitations; V2 groups. |
| public | group_members | table | True | 14 | 10 | 10 | 5 | 0 | migrate_redesigned | group_members | 2 | Group membership; V2 groups Tier 2. |
| public | group_membership_audit | table | True | 3 | 8 | 2 | 2 | 0 | merge | audit_events | 2 | Group membership audit; merge into audit_events. |
| public | group_memberships | table | True | 4 | 7 | 6 | 4 | 0 | merge | group_members | 2 | Older duplicate group membership table; merge into group_members. |
| public | group_moderation_state | view | False | 0 | 5 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | group_poll_options | table | True | 7 | 6 | 2 | 2 | 0 | migrate_redesigned | group_poll_options | 2 | Group poll options; V2 groups. |
| public | group_poll_votes | table | True | 7 | 7 | 6 | 6 | 0 | migrate_redesigned | group_poll_votes | 2 | Group poll votes; V2 groups. |
| public | group_polls | table | True | 8 | 12 | 4 | 4 | 0 | migrate_redesigned | group_polls | 2 | Group polls; V2 groups. |
| public | group_post_reactions | table | True | 3 | 5 | 4 | 5 | 0 | migrate_redesigned | group_post_reactions | 2 | Reactions on group posts; V2 groups. |
| public | group_post_reports_archived | table | True | 6 | 6 | 3 | 3 | 0 | archive_only | archive | 3 | Archived group post reports; historical. |
| public | group_posts | table | True | 4 | 12 | 6 | 5 | 0 | migrate_redesigned | group_posts | 2 | Group posts; V2 groups Tier 2 child. |
| public | group_rate_limits | table | True | 1 | 5 | 2 | 2 | 0 | merge | rate_limit_buckets | 2 | Group rate limits; merge into central rate_limit_buckets. |
| public | group_resources | table | True | 5 | 16 | 3 | 4 | 0 | migrate_redesigned | group_resources | 2 | Group resource links; V2 groups. |
| public | groups | table | True | 4 | 30 | 13 | 6 | 0 | migrate_redesigned | groups | 2 | Groups root; V2 groups Tier 1. |
| public | import_batch_rows | table | True | 1 | 10 | 2 | 3 | 0 | migrate_redesigned | import_batch_rows | 2 | Import batch row data; V2 imports Tier 2. |
| public | import_batches | table | True | 1 | 8 | 3 | 3 | 0 | migrate_redesigned | import_batches | 2 | Import batch root; V2 imports Tier 1. |
| public | ip_rate_limits | table | True | 1 | 5 | 1 | 1 | 0 | merge | rate_limit_buckets | 2 | IP rate limits; merge into rate_limit_buckets. |
| public | job_alert_matches | table | True | 1 | 9 | 3 | 4 | 0 | migrate_redesigned | job_alert_matches | 2 | Job alert matching results; V2 jobs. |
| public | job_alerts | table | True | 4 | 24 | 4 | 8 | 0 | migrate_redesigned | job_alerts | 2 | User job alerts; V2 jobs. |
| public | job_application_audit | table | True | 1 | 12 | 4 | 3 | 0 | merge | audit_events | 2 | Job application audit log; merge into audit_events. |
| public | job_applications | table | True | 5 | 39 | 9 | 11 | 0 | migrate_redesigned | job_applications | 2 | Job applications; V2 jobs Tier 2. |
| public | job_bookmarks | table | True | 3 | 4 | 5 | 4 | 0 | migrate_redesigned | job_bookmarks | 2 | User job bookmarks; V2 jobs Tier 3. |
| public | job_offer_responses | table | True | 2 | 7 | 2 | 3 | 0 | migrate_redesigned | job_offer_responses | 2 | Candidate responses to offers; V2 jobs. |
| public | job_portal_audit_log | table | True | 4 | 10 | 2 | 2 | 0 | merge | audit_events | 2 | Job portal audit log; merge into audit_events. |
| public | job_portal_config | table | True | 4 | 7 | 3 | 2 | 0 | migrate_redesigned | job_portal_config | 2 | Job portal configuration; V2 jobs. |
| public | job_postings | view | False | 0 | 29 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | jobs | table | True | 4 | 63 | 30 | 29 | 0 | migrate_redesigned | jobs | 2 | Job postings root; V2 jobs Tier 1. |
| public | mentee_profiles | table | True | 5 | 15 | 2 | 3 | 0 | migrate_redesigned | mentee_profiles | 2 | Mentee profile details; V2 mentorship. |
| public | mentees | table | True | 4 | 7 | 2 | 3 | 0 | migrate_redesigned | mentees | 2 | Mentee registry; V2 mentorship. |
| public | mentor_availability | table | True | 6 | 8 | 2 | 4 | 0 | migrate_redesigned | mentor_availability | 2 | Mentor availability slots; V2 mentorship. |
| public | mentor_calendar_auth | table | True | 3 | 12 | 2 | 5 | 0 | migrate_redesigned | mentor_calendar_auth | 2 | Mentor calendar OAuth tokens; V2 mentorship. |
| public | mentor_profiles | table | True | 4 | 12 | 2 | 2 | 0 | migrate_redesigned | mentor_profiles | 2 | Mentor profile details; V2 mentorship. |
| public | mentors | table | True | 1 | 13 | 3 | 3 | 0 | migrate_redesigned | mentors | 2 | Mentor registry; V2 mentorship. |
| public | mentors_directory | view | False | 0 | 8 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | mentorship_appointments | table | True | 7 | 10 | 3 | 4 | 0 | merge | mentorship_sessions | 2 | Booked mentorship appointments; merge into mentorship_sessions. |
| public | mentorship_audit_log | table | True | 4 | 13 | 4 | 2 | 0 | merge | audit_events | 2 | Mentorship audit log; merge into audit_events. |
| public | mentorship_feedback | table | True | 2 | 6 | 3 | 5 | 0 | migrate_redesigned | mentorship_feedback | 2 | Mentorship feedback; V2 mentorship. |
| public | mentorship_goals | table | True | 3 | 12 | 3 | 6 | 0 | migrate_redesigned | mentorship_goals | 2 | Mentorship learning goals; V2 mentorship. |
| public | mentorship_messages | table | True | 1 | 6 | 3 | 3 | 0 | migrate_redesigned | mentorship_messages | 2 | Mentorship session messages; V2 mentorship. |
| public | mentorship_plans | table | True | 4 | 7 | 3 | 4 | 0 | migrate_redesigned | mentorship_plans | 2 | Mentorship plans; V2 mentorship. |
| public | mentorship_programs | table | True | 4 | 9 | 2 | 1 | 0 | migrate_redesigned | mentorship_programs | 2 | Mentorship programs; V2 mentorship. |
| public | mentorship_progress | table | True | 3 | 11 | 3 | 4 | 0 | migrate_redesigned | mentorship_progress | 2 | Mentorship milestone progress; V2 mentorship. |
| public | mentorship_rate_limits | table | True | 1 | 5 | 2 | 2 | 0 | merge | rate_limit_buckets | 2 | Mentorship rate limits; merge into rate_limit_buckets. |
| public | mentorship_relationships | table | True | 4 | 25 | 12 | 12 | 0 | migrate_redesigned | mentorship_relationships | 2 | Mentorship relationships; V2 mentorship. |
| public | mentorship_requests | table | True | 13 | 25 | 8 | 10 | 0 | migrate_redesigned | mentorship_requests | 2 | Mentorship requests; V2 mentorship. |
| public | mentorship_schedule_audit | table | True | 4 | 13 | 4 | 4 | 0 | merge | audit_events | 2 | Mentorship schedule audit; merge into audit_events. |
| public | mentorship_session_feedback | table | True | 2 | 8 | 3 | 4 | 0 | merge | mentorship_feedback | 2 | Session-specific feedback; merge into mentorship_feedback. |
| public | mentorship_sessions | table | True | 4 | 11 | 2 | 3 | 0 | migrate_redesigned | mentorship_sessions | 2 | Mentorship sessions; V2 mentorship. |
| public | mentorship_stats | view | False | 0 | 3 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | mentorships | table | True | 4 | 7 | 5 | 5 | 0 | merge | mentorship_relationships | 2 | Legacy mentorships table; fold into mentorship_relationships/requests. |
| public | messages | table | True | 4 | 11 | 9 | 5 | 0 | migrate_redesigned | messages | 2 | Message content in conversations; V2 messaging. |
| public | module_templates | table | True | 1 | 14 | 5 | 4 | 0 | merge | module_catalog | 2 | Module templates; fold into V2 module_catalog. |
| public | networking_group_members | table | True | 1 | 5 | 4 | 4 | 0 | merge | group_members | 2 | Duplicate networking group members; merge into group_members. |
| public | networking_groups | table | True | 4 | 9 | 2 | 1 | 0 | merge | groups | 2 | Duplicate networking groups concept; merge into groups. |
| public | news | table | True | 4 | 21 | 10 | 7 | 0 | migrate_redesigned | news | 2 | News articles; community content. |
| public | news_audit_log | table | True | 4 | 12 | 4 | 4 | 0 | merge | audit_events | 2 | News audit log; merge into audit_events. |
| public | news_categories | table | True | 2 | 5 | 2 | 2 | 0 | migrate_redesigned | news_categories | 2 | News categories; community content. |
| public | news_comment_audit_log | table | True | 4 | 10 | 3 | 3 | 0 | merge | audit_events | 2 | News comment audit; merge into audit_events. |
| public | news_comments | table | True | 4 | 7 | 4 | 4 | 0 | migrate_redesigned | news_comments | 2 | News article comments; community content. |
| public | news_views | table | True | 2 | 5 | 4 | 4 | 0 | migrate_redesigned | news_views | 2 | News article views; community content. |
| public | notification_audit | table | True | 4 | 8 | 2 | 1 | 0 | merge | audit_events | 2 | Notification audit log (5,053 rows); merge into audit_events. |
| public | notification_audit_log | table | True | 4 | 11 | 3 | 2 | 0 | merge | audit_events | 2 | Duplicate notification audit log; merge into audit_events. |
| public | notification_delivery_log | table | True | 1 | 10 | 4 | 2 | 0 | migrate_redesigned | notification_delivery_log | 2 | Per-notification delivery attempts; V2 notifications. |
| public | notification_digest_queue | table | True | 1 | 10 | 4 | 2 | 0 | migrate_redesigned | notification_digest_queue | 2 | Pending digest generation jobs; V2 notifications. |
| public | notification_digests | table | True | 2 | 9 | 4 | 5 | 0 | migrate_redesigned | notification_digests | 2 | User notification digest settings; V2 notifications. |
| public | notification_events | table | True | 3 | 10 | 3 | 3 | 0 | migrate_redesigned | notification_events | 2 | Notification-worthy events log; V2 notifications. |
| public | notification_preferences | table | True | 4 | 14 | 4 | 4 | 0 | migrate_redesigned | notification_preferences | 2 | User notification preferences; V2 notifications Tier 3. |
| public | notification_provider_configs | table | True | 1 | 5 | 1 | 1 | 0 | migrate_redesigned | notification_provider_configs | 2 | Notification provider configurations; V2 notifications. |
| public | notification_stats | view | False | 0 | 6 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | notifications | table | True | 4 | 25 | 23 | 11 | 0 | migrate_redesigned | notifications | 2 | User notifications root; V2 notifications Tier 1. |
| public | offer_letters | table | True | 5 | 21 | 10 | 7 | 0 | migrate_redesigned | offer_letters | 2 | Offer letters for job applications; V2 jobs. |
| public | package_features | table | True | 2 | 6 | 4 | 4 | 0 | merge | tenant_module_entitlements | 1 | Package-to-feature mappings; fold into tenant_module_entitlements. |
| public | packages | table | True | 2 | 13 | 3 | 2 | 0 | merge | tenant_module_entitlements | 1 | Sellable packages; package concepts map to module entitlements. |
| public | password_reset_tokens | table | True | 1 | 6 | 3 | 3 | 0 | migrate_redesigned | password_reset_tokens | 2 | Password reset tokens; identity/admin. |
| public | payment_rate_limits | table | True | 1 | 5 | 3 | 4 | 0 | merge | rate_limit_buckets | 2 | Payment rate limits; merge into rate_limit_buckets. |
| public | payment_settings | table | True | 2 | 6 | 2 | 3 | 0 | migrate_redesigned | payment_settings | 2 | Payment provider settings; global/platform catalog. |
| public | permissions | table | True | 1 | 5 | 2 | 2 | 0 | archive_only | archive | 3 | Legacy permission key catalog; historical RBAC reference. |
| public | placement_drives | table | True | 4 | 16 | 5 | 6 | 0 | migrate_redesigned | placement_drives | 2 | Placement/recruitment drives; V2 jobs Tier 1. |
| public | placement_eligibility_overrides | table | True | 1 | 6 | 3 | 4 | 0 | migrate_redesigned | placement_eligibility_overrides | 2 | Manual eligibility overrides; V2 jobs. |
| public | placement_eligibility_rules | table | True | 1 | 15 | 6 | 6 | 0 | migrate_redesigned | placement_eligibility_rules | 2 | Deterministic eligibility rules; V2 jobs. |
| public | placement_funnel_mv | materialized view | False | 0 | 0 | 1 | 0 | 0 | tbd | tbd | 2 |  |
| public | privacy_consents | table | True | 3 | 8 | 3 | 4 | 0 | migrate_redesigned | privacy_consents | 2 | Granular privacy consents per user; identity/admin. |
| public | privacy_incidents | table | True | 2 | 11 | 2 | 5 | 0 | migrate_redesigned | privacy_incidents | 2 | Privacy breach/incident records; audit/support. |
| public | profile_about_view | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | profile_achievements | table | True | 1 | 10 | 2 | 2 | 0 | migrate_redesigned | profile_achievements | 2 | Profile achievement records; directory. |
| public | profile_achievements_view | view | False | 0 | 3 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | profile_approval_audit | table | True | 2 | 12 | 3 | 4 | 0 | merge | audit_events | 2 | Profile approval audit; merge into audit_events. |
| public | profile_approval_log | table | True | 1 | 13 | 2 | 2 | 0 | merge | audit_events | 2 | Profile approval log (duplicate of audit); merge into audit_events. |
| public | profile_approval_log_id_seq | sequence | False | 0 | 0 | 0 | 0 | 1 | tbd | tbd | 2 |  |
| public | profile_bookmarks | table | True | 3 | 5 | 5 | 4 | 0 | migrate_redesigned | profile_bookmarks | 2 | Profile bookmarks; directory Tier 3. |
| public | profile_degrees | table | True | 1 | 9 | 3 | 4 | 0 | migrate_redesigned | profile_degrees | 2 | Profile-degree links; directory. |
| public | profile_education_view | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | profile_experience_view | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | profile_field_templates | table | True | 1 | 21 | 5 | 5 | 0 | migrate_redesigned | profile_field_templates | 2 | Profile field templates; global catalog/directory. |
| public | profile_social_links | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | profile_views | table | True | 2 | 5 | 5 | 4 | 0 | migrate_redesigned | profile_views | 2 | Profile view counts; directory. |
| public | profiles | table | True | 10 | 146 | 38 | 34 | 0 | migrate_redesigned | profiles | 1 | User identity root; V2 core. Do not use profiles.role for authority. |
| public | programs | table | True | 4 | 5 | 3 | 2 | 0 | migrate_redesigned | programs | 2 | Academic program catalog; global catalog. |
| public | public_profiles_view | view | False | 0 | 6 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | public_profiles_view_old | view | False | 0 | 14 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | public_profiles_view_v2 | view | False | 0 | 6 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | push_mock_outbox | table | True | 1 | 7 | 2 | 2 | 0 | retire | drop | 3 | Mock push notification outbox; not production data. |
| public | push_tokens | table | True | 1 | 7 | 2 | 2 | 0 | migrate_redesigned | push_tokens | 2 | Push notification device tokens; V2 notifications. |
| public | rate_limit_buckets | table | True | 1 | 6 | 3 | 3 | 0 | migrate_redesigned | rate_limit_buckets | 2 | Generic rate limit bucket; canonical V2 rate-limit table (absorb other *_rate_li |
| public | registration_rate_limits | table | True | 3 | 5 | 1 | 1 | 0 | merge | rate_limit_buckets | 2 | Registration rate limits; merge into rate_limit_buckets. |
| public | reported_messages_archived | table | True | 2 | 12 | 7 | 6 | 0 | archive_only | archive | 3 | Archived reported messages; historical moderation data. |
| public | reports | table | True | 4 | 18 | 13 | 15 | 0 | archive_only | archive | 3 | Generic user reports; historical community moderation data. |
| public | resources | table | True | 4 | 9 | 3 | 2 | 0 | archive_only | archive | 3 | Generic resources table (0 rows); unclear usage, archive. |
| public | resume_profiles | table | True | 3 | 15 | 3 | 4 | 0 | migrate_redesigned | resume_profiles | 2 | Resume profile data; directory Tier 3. |
| public | retention_policies | table | True | 2 | 9 | 2 | 2 | 0 | migrate_redesigned | retention_policies | 2 | Data retention schedule; global catalog. |
| public | revoked_sessions | table | True | 2 | 5 | 4 | 3 | 0 | migrate_redesigned | revoked_sessions | 2 | Revoked session records; identity/admin security. |
| public | role_permissions | table | True | 1 | 3 | 2 | 2 | 0 | archive_only | archive | 1 | Legacy role-permission mappings; historical RBAC reference. |
| public | roles | table | True | 1 | 6 | 2 | 2 | 0 | merge | tenant_memberships / platform_memberships | 2 | Legacy role name catalog; role values seed V2 membership enums; retain reference |
| public | security_question_attempts | table | True | 1 | 6 | 1 | 2 | 0 | migrate_redesigned | security_question_attempts | 2 | Security question attempt logs; identity/admin. |
| public | security_questions | table | True | 1 | 6 | 2 | 3 | 0 | migrate_redesigned | security_questions | 2 | Security question catalog; identity/admin. |
| public | sessions_history | table | True | 2 | 25 | 5 | 8 | 0 | merge | mentorship_sessions | 2 | Historical mentorship sessions; merge into mentorship_sessions. |
| public | smtp_settings | table | True | 1 | 19 | 2 | 3 | 0 | migrate_redesigned | smtp_settings | 2 | SMTP/email provider settings; global platform catalog. |
| public | social_links | table | True | 4 | 4 | 3 | 3 | 0 | migrate_redesigned | social_links | 2 | Social links on profiles; directory. |
| public | social_links_id_seq | sequence | False | 0 | 0 | 0 | 0 | 1 | tbd | tbd | 2 |  |
| public | sso_provider_configs | table | True | 1 | 10 | 1 | 2 | 0 | migrate_redesigned | sso_provider_configs | 2 | SSO provider configurations; identity/admin. |
| public | student_placement_profiles | table | True | 3 | 14 | 3 | 5 | 0 | migrate_redesigned | student_placement_profiles | 2 | Sensitive student placement data isolated from directory; V2 jobs. |
| public | sub_processors | table | True | 2 | 10 | 1 | 1 | 0 | migrate_redesigned | sub_processors | 2 | Sub-processor registry; global catalog/privacy. |
| public | support_article_feedback | table | True | 2 | 6 | 3 | 4 | 0 | migrate_redesigned | support_article_feedback | 2 | Support article feedback; V2 audit/support. |
| public | support_articles | table | True | 4 | 14 | 5 | 4 | 0 | migrate_redesigned | support_articles | 2 | Support articles; V2 audit/support knowledge base. |
| public | support_search_logs | table | True | 2 | 10 | 3 | 3 | 0 | archive_only | archive | 3 | Support search logs; operational/search history, archive. |
| public | support_ticket_messages | table | True | 4 | 8 | 4 | 4 | 0 | migrate_redesigned | support_ticket_messages | 2 | Support ticket messages; V2 audit/support Tier 2. |
| public | support_ticket_number_seq | sequence | False | 0 | 0 | 0 | 0 | 1 | tbd | tbd | 2 |  |
| public | support_ticket_status_history | table | True | 2 | 7 | 4 | 4 | 0 | migrate_redesigned | support_ticket_status_history | 2 | Support ticket status history; V2 audit/support Tier 2. |
| public | support_tickets | table | True | 4 | 21 | 10 | 9 | 0 | migrate_redesigned | support_tickets | 2 | Support tickets root; V2 audit/support Tier 1. |
| public | system_alerts | table | True | 4 | 11 | 3 | 2 | 0 | archive_only | archive | 3 | System alerts; operational, not active V2 path. |
| public | system_analytics | table | True | 4 | 8 | 2 | 1 | 0 | retire | drop | 3 | Empty system analytics snapshot; unused. |
| public | telegram_verification_tokens | table | True | 3 | 4 | 2 | 2 | 0 | migrate_redesigned | telegram_verification_tokens | 2 | Telegram verification tokens; identity/admin. |
| public | template_approvals | table | True | 1 | 8 | 4 | 5 | 0 | migrate_redesigned | template_approvals | 2 | Template approval workflow; global catalog. |
| public | template_pack_items | table | True | 1 | 5 | 4 | 4 | 0 | migrate_redesigned | template_pack_items | 2 | Template pack items; global catalog. |
| public | template_packs | table | True | 1 | 14 | 3 | 4 | 0 | migrate_redesigned | template_packs | 2 | Template pack root; global catalog. |
| public | tenant_customizations | table | True | 2 | 9 | 4 | 4 | 0 | migrate_redesigned | tenant_customizations | 2 | Tenant-level branding/config overrides; V2 tenant overrides. |
| public | tenant_entitlements | table | True | 2 | 12 | 5 | 5 | 0 | merge | tenant_module_entitlements | 1 | Tenant-to-package entitlements; merge into V2 tenant_module_entitlements. |
| public | tenant_feature_flags | table | True | 2 | 6 | 3 | 3 | 0 | migrate_redesigned | tenant_feature_flags | 2 | Per-tenant feature flag overrides; V2 tenant overrides. |
| public | tenant_invitations | table | True | 4 | 12 | 7 | 7 | 0 | migrate_redesigned | tenant_invitations | 2 | Invitations to join a tenant; identity/admin. |
| public | tenant_memberships | table | True | 2 | 7 | 5 | 4 | 0 | migrate_redesigned | tenant_memberships | 1 | User-tenant-role memberships; V2 core. |
| public | tenants | table | True | 2 | 11 | 3 | 4 | 0 | migrate_redesigned | tenants | 2 | College/institute tenants; V2 core Tier 0. |
| public | user_2fa_settings | table | True | 4 | 8 | 3 | 3 | 0 | migrate_redesigned | user_2fa_settings | 2 | User 2FA settings; identity/admin. |
| public | user_activity_logs | table | True | 2 | 12 | 5 | 2 | 0 | merge | audit_events | 2 | User activity logs; merge into audit_events. |
| public | user_data_deletion_requests | table | True | 2 | 9 | 2 | 3 | 0 | merge | data_subject_requests | 2 | Duplicate of data_subject_requests; merge into canonical data_subject_requests. |
| public | user_data_exports | table | True | 2 | 16 | 3 | 5 | 0 | migrate_redesigned | user_data_exports | 2 | User data export requests; GDPR/identity. |
| public | user_feedback_archived | table | True | 4 | 8 | 2 | 2 | 0 | archive_only | archive | 3 | Archived user feedback; historical support data. |
| public | user_invitations | table | True | 4 | 16 | 5 | 4 | 0 | migrate_redesigned | tenant_invitations | 2 | Generic user invitations; migrate to tenant_invitations/platform invitations as  |
| public | user_jobs_with_bookmark | view | False | 0 | 32 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | user_rate_limits | table | True | 3 | 5 | 2 | 2 | 0 | merge | rate_limit_buckets | 2 | User rate limits; merge into rate_limit_buckets. |
| public | user_resumes | table | True | 1 | 8 | 2 | 2 | 0 | merge | resume_profiles | 2 | Duplicate resume concept (1 row); merge into resume_profiles. |
| public | user_roles | table | True | 4 | 6 | 4 | 4 | 0 | replace_with_canonical_projection | tenant_memberships / platform_memberships | 2 | User-role mapping; old app read path as a view over V2 membership tables. |
| public | user_warnings | table | True | 3 | 8 | 6 | 4 | 0 | migrate_redesigned | user_warnings | 2 | User warning records; identity/admin moderation. |
| public | v_activity_log_admin | view | False | 0 | 24 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_audit_export | view | False | 0 | 8 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_degree_department_groups | view | False | 0 | 3 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_degrees | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_departments | view | False | 0 | 5 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_directory_connection_states | view | False | 0 | 4 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_event_feedback_detailed | view | False | 0 | 7 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_event_organizer | view | False | 0 | 9 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_events_with_end_at | view | False | 0 | 58 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_groups_for_list | view | False | 0 | 14 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_job_error_codes | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_jobs_feed | view | False | 0 | 20 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_jobs_feed_all | view | False | 0 | 19 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_jobs_feed_inr | view | False | 0 | 24 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_jobs_public | view | False | 0 | 45 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_jobs_public_left | view | False | 0 | 45 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_jobs_public_with_qualification | view | False | 0 | 21 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_mentors_public | view | False | 0 | 20 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_my_applications | view | False | 0 | 9 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_my_dm_threads | view | False | 0 | 15 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_my_event_rsvp | view | False | 0 | 4 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_my_groups | view | False | 0 | 13 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_my_mentorship_dashboard | view | False | 0 | 12 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_my_mentorship_relationships | view | False | 0 | 17 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_my_mentorship_requests | view | False | 0 | 12 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_notification_prefs | view | False | 0 | 6 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_profile_degrees_education | view | False | 0 | 2 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_profile_degrees_summary | view | False | 0 | 3 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_profiles_directory_card | view | False | 0 | 10 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_programs | view | False | 0 | 3 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | v_recent_activities | view | False | 0 | 5 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | vw_job_alerts | view | False | 0 | 14 | 0 | 0 | -1 | tbd | tbd | 2 |  |
| public | whatsapp_mock_outbox | table | True | 1 | 7 | 2 | 2 | 0 | retire | drop | 3 | Mock WhatsApp outbox; not production data. |


## Function Summary

See [02_OBJECT_DISPOSITION_INVENTORY_functions.md](02_OBJECT_DISPOSITION_INVENTORY_functions.md) for SECURITY DEFINER and schema-qualified functions. Full function list is in `02_OBJECT_DISPOSITION_INVENTORY_functions.json`.
