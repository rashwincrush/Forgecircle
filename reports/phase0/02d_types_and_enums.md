# Phase 0.2d — Types and Enums

*Generated: 2026-07-26T11:58:09.448184Z*

| Schema | Type Name | Kind | Enum Labels |
| --- | --- | --- | --- |
| public | _migration_staging | c |  |
| public | account_deletion_requests | c |  |
| public | achievement_category | e | award, publication, patent, certification |
| public | achievements | c |  |
| public | activity_category | e | browse, create, update, delete, relationship, permission, auth, system, campaigns, placement |
| public | activity_entity_type | e | event, job, group, profile, mentorship, connection, message, conversation, directory, application, rsvp, notification, system, campaign, placement_drive, job_application |
| public | activity_events | c |  |
| public | activity_log | c |  |
| public | activity_logs | c |  |
| public | admin_actions | c |  |
| public | admin_analytics_audit_log | c |  |
| public | admin_bell_notifications | c |  |
| public | admin_deletion_audit_log | c |  |
| public | admin_impersonation_sessions | c |  |
| public | admin_invalid_degree_programs_audit | c |  |
| public | admin_narratives | c |  |
| public | admin_notifications | c |  |
| public | admin_profiles_view | c |  |
| public | admin_user_logins | c |  |
| public | ai_rate_limit_windows | c |  |
| public | ai_usage_logs | c |  |
| public | alert_transition_suggestions | c |  |
| public | alumni_directory_public | c |  |
| public | alumni_giving_audit_events | c |  |
| public | alumni_giving_contribution_status | e | not_required, pending, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| public | alumni_giving_contributions | c |  |
| public | alumni_giving_item_link_type | e | event, group, chapter, batch, department, institution |
| public | alumni_giving_item_links | c |  |
| public | alumni_giving_item_purpose_type | e | event_fee, group_campaign, chapter_fund, batch_gift, department_project, institution_general |
| public | alumni_giving_item_status | e | draft, admin_review, active, paused, completed, rejected, cancelled |
| public | alumni_giving_items | c |  |
| public | alumni_giving_payment_mode | e | none, manual, mock |
| public | alumni_referrals | c |  |
| public | api_versions | c |  |
| public | app_role_enum | e | alumni, employer, admin, super_admin, student, _deprecated_mentor, placement_officer |
| public | application_insights | c |  |
| public | approval_status | e | pending, approved, rejected |
| public | auth_config | c |  |
| public | auth_deletion_queue | c |  |
| public | avatar_oauth_backup | c |  |
| public | avatar_upload_log | c |  |
| public | basic_event_metrics | c |  |
| public | bell_notifications | c |  |
| public | blocked_user_actions_log | c |  |
| public | calendar_consent_audit | c |  |
| public | campaign_contributions | c |  |
| public | campaign_status | e | draft, admin_review, active, paused, completed, rejected, cancelled |
| public | clarification_requests | c |  |
| public | companies | c |  |
| public | company_team_members | c |  |
| public | connections | c |  |
| public | consent_versions | c |  |
| public | contact_submissions | c |  |
| public | content_approvals | c |  |
| public | contribution_status | e | pending, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| public | conversation_members | c |  |
| public | conversation_participants | c |  |
| public | conversations | c |  |
| public | cookie_consent_logs | c |  |
| public | cron_execution_log | c |  |
| public | csv_import_history | c |  |
| public | dashboard_preferences | c |  |
| public | dashboard_rate_limits | c |  |
| public | data_subject_requests | c |  |
| public | data_validation_runs | c |  |
| public | degree_programs | c |  |
| public | degrees | c |  |
| public | deletion_queue | c |  |
| public | departments | c |  |
| public | detailed_event_feedback | c |  |
| public | directory_audit_logs | c |  |
| public | directory_profiles_base | c |  |
| public | directory_profiles_public | c |  |
| public | dm_messages | c |  |
| public | dm_participants | c |  |
| public | dm_threads | c |  |
| public | education_history | c |  |
| public | email_action_tokens | c |  |
| public | email_consent_audit | c |  |
| public | email_logs | c |  |
| public | email_preferences | c |  |
| public | email_queue | c |  |
| public | email_rate_limits | c |  |
| public | email_suppression | c |  |
| public | email_template_versions | c |  |
| public | email_templates | c |  |
| public | email_webhook_events | c |  |
| public | employer_pipeline_stages | c |  |
| public | employment_type | e | full-time, part-time, contract, internship |
| public | environment_marker | c |  |
| public | event_attendance_counts | c |  |
| public | event_attendees | c |  |
| public | event_attendees_with_profiles | c |  |
| public | event_feedback | c |  |
| public | event_groups | c |  |
| public | event_payment_records | c |  |
| public | event_payment_settings | c |  |
| public | event_payment_status | e | not_required, pending_payment, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| public | event_rsvps | c |  |
| public | event_stats | c |  |
| public | events | c |  |
| public | events_count_by_status | c |  |
| public | events_moderation_queue | c |  |
| public | export_audit_logs | c |  |
| public | export_requests | c |  |
| public | feature_access_audit | c |  |
| public | feature_catalog | c |  |
| public | feature_dependencies | c |  |
| public | feature_flags | c |  |
| public | feature_role_permissions | c |  |
| public | feedback_interest_level | e | very_interested, somewhat_interested, not_interested |
| public | group_audit_log | c |  |
| public | group_campaigns | c |  |
| public | group_comments | c |  |
| public | group_document_pins | c |  |
| public | group_documents | c |  |
| public | group_invitations | c |  |
| public | group_member_role_enum | e | owner, admin, member |
| public | group_members | c |  |
| public | group_membership_audit | c |  |
| public | group_memberships | c |  |
| public | group_moderation_state | c |  |
| public | group_poll_options | c |  |
| public | group_poll_votes | c |  |
| public | group_polls | c |  |
| public | group_post_reactions | c |  |
| public | group_post_reports_archived | c |  |
| public | group_posts | c |  |
| public | group_rate_limits | c |  |
| public | group_resources | c |  |
| public | group_visibility_enum | e | public, private |
| public | groups | c |  |
| public | import_batch_rows | c |  |
| public | import_batches | c |  |
| public | ip_rate_limits | c |  |
| public | job_alert_matches | c |  |
| public | job_alerts | c |  |
| public | job_application_audit | c |  |
| public | job_applications | c |  |
| public | job_bookmarks | c |  |
| public | job_education_level | e | diploma, bachelors, masters, phd, other |
| public | job_offer_responses | c |  |
| public | job_portal_audit_log | c |  |
| public | job_portal_config | c |  |
| public | job_postings | c |  |
| public | job_status_enum | e | draft, pending_approval, active, paused, closed, rejected |
| public | jobs | c |  |
| public | membership_status_enum | e | pending, approved, rejected |
| public | mentee_profiles | c |  |
| public | mentees | c |  |
| public | mentor_availability | c |  |
| public | mentor_calendar_auth | c |  |
| public | mentor_profiles | c |  |
| public | mentors | c |  |
| public | mentors_directory | c |  |
| public | mentorship_appointments | c |  |
| public | mentorship_audit_log | c |  |
| public | mentorship_feedback | c |  |
| public | mentorship_goals | c |  |
| public | mentorship_messages | c |  |
| public | mentorship_plans | c |  |
| public | mentorship_programs | c |  |
| public | mentorship_progress | c |  |
| public | mentorship_rate_limits | c |  |
| public | mentorship_relationship_status | e | active, completed, terminated |
| public | mentorship_relationships | c |  |
| public | mentorship_request_status | e | pending, accepted, rejected, cancelled_by_user, cancelled_by_system |
| public | mentorship_requests | c |  |
| public | mentorship_schedule_audit | c |  |
| public | mentorship_session_feedback | c |  |
| public | mentorship_sessions | c |  |
| public | mentorship_stats | c |  |
| public | mentorships | c |  |
| public | messages | c |  |
| public | module_templates | c |  |
| public | networking_group_members | c |  |
| public | networking_groups | c |  |
| public | news | c |  |
| public | news_audit_log | c |  |
| public | news_categories | c |  |
| public | news_comment_audit_log | c |  |
| public | news_comments | c |  |
| public | news_views | c |  |
| public | notification_audience_enum | e | user, admin |
| public | notification_audit | c |  |
| public | notification_audit_log | c |  |
| public | notification_category | e | account_security, messages, connections, jobs_applications, mentorship, events, groups, admin_system |
| public | notification_delivery_log | c |  |
| public | notification_digest_queue | c |  |
| public | notification_digests | c |  |
| public | notification_events | c |  |
| public | notification_frequency | e | immediate, daily_digest, weekly_digest, off |
| public | notification_module | e | jobs, events, mentorship, groups, dm, system, moderation |
| public | notification_preferences | c |  |
| public | notification_priority_level | e | critical, important, normal, low |
| public | notification_provider_configs | c |  |
| public | notification_severity | e | P0_critical, P1_high, P2_medium, P3_low, P4_bulk |
| public | notification_stats | c |  |
| public | notification_type_enum | e | system, event, message, connection, job, job_delete_request, group, group_join_request, group_membership_approved, group_membership_rejected, group_admin_risk, group_invite_received, group_invite_accepted, group_approved, group_rejected, group_deleted, new_message, job_posted, job_approved, job_rejected, job_approval, job_application_status_change, offer_letter_received, moderation_warning, moderation_blocked, moderation_reported, moderation_escalation, moderation_reinstated |
| public | notifications | c |  |
| public | offer_letters | c |  |
| public | package_features | c |  |
| public | packages | c |  |
| public | password_reset_tokens | c |  |
| public | payment_mode | e | none, manual, mock, provider |
| public | payment_rate_limits | c |  |
| public | payment_settings | c |  |
| public | permissions | c |  |
| public | placement_drives | c |  |
| public | placement_eligibility_overrides | c |  |
| public | placement_eligibility_rules | c |  |
| public | placement_funnel_mv | c |  |
| public | privacy_consents | c |  |
| public | privacy_incidents | c |  |
| public | profile_about_view | c |  |
| public | profile_achievements | c |  |
| public | profile_achievements_view | c |  |
| public | profile_approval_audit | c |  |
| public | profile_approval_log | c |  |
| public | profile_approval_status | e | pending, approved, rejected |
| public | profile_bookmarks | c |  |
| public | profile_degrees | c |  |
| public | profile_education_view | c |  |
| public | profile_experience_view | c |  |
| public | profile_field_templates | c |  |
| public | profile_social_links | c |  |
| public | profile_views | c |  |
| public | profiles | c |  |
| public | programs | c |  |
| public | public_profiles_view | c |  |
| public | public_profiles_view_old | c |  |
| public | public_profiles_view_v2 | c |  |
| public | push_mock_outbox | c |  |
| public | push_tokens | c |  |
| public | rate_limit_buckets | c |  |
| public | registration_rate_limits | c |  |
| public | reported_messages_archived | c |  |
| public | reports | c |  |
| public | resources | c |  |
| public | resume_profiles | c |  |
| public | retention_policies | c |  |
| public | revoked_sessions | c |  |
| public | role_permissions | c |  |
| public | roles | c |  |
| public | rsvp_status | e | going, not_going, interested |
| public | security_question_attempts | c |  |
| public | security_questions | c |  |
| public | sessions_history | c |  |
| public | smtp_settings | c |  |
| public | social_links | c |  |
| public | social_type | e | linkedin, github, website, instagram, facebook, x |
| public | sso_provider_configs | c |  |
| public | student_placement_profiles | c |  |
| public | sub_processors | c |  |
| public | support_article_feedback | c |  |
| public | support_articles | c |  |
| public | support_search_logs | c |  |
| public | support_ticket_messages | c |  |
| public | support_ticket_status_history | c |  |
| public | support_tickets | c |  |
| public | system_alerts | c |  |
| public | system_analytics | c |  |
| public | telegram_verification_tokens | c |  |
| public | template_approvals | c |  |
| public | template_pack_items | c |  |
| public | template_packs | c |  |
| public | tenant_customizations | c |  |
| public | tenant_entitlements | c |  |
| public | tenant_feature_flags | c |  |
| public | tenant_invitations | c |  |
| public | tenant_memberships | c |  |
| public | tenants | c |  |
| public | user_2fa_settings | c |  |
| public | user_activity_logs | c |  |
| public | user_data_deletion_requests | c |  |
| public | user_data_exports | c |  |
| public | user_feedback_archived | c |  |
| public | user_invitations | c |  |
| public | user_jobs_with_bookmark | c |  |
| public | user_rate_limits | c |  |
| public | user_resumes | c |  |
| public | user_roles | c |  |
| public | user_warnings | c |  |
| public | v_activity_log_admin | c |  |
| public | v_audit_export | c |  |
| public | v_degree_department_groups | c |  |
| public | v_degrees | c |  |
| public | v_departments | c |  |
| public | v_directory_connection_states | c |  |
| public | v_event_feedback_detailed | c |  |
| public | v_event_organizer | c |  |
| public | v_events_with_end_at | c |  |
| public | v_groups_for_list | c |  |
| public | v_job_error_codes | c |  |
| public | v_jobs_feed | c |  |
| public | v_jobs_feed_all | c |  |
| public | v_jobs_feed_inr | c |  |
| public | v_jobs_public | c |  |
| public | v_jobs_public_left | c |  |
| public | v_jobs_public_with_qualification | c |  |
| public | v_mentors_public | c |  |
| public | v_my_applications | c |  |
| public | v_my_dm_threads | c |  |
| public | v_my_event_rsvp | c |  |
| public | v_my_groups | c |  |
| public | v_my_mentorship_dashboard | c |  |
| public | v_my_mentorship_relationships | c |  |
| public | v_my_mentorship_requests | c |  |
| public | v_notification_prefs | c |  |
| public | v_profile_degrees_education | c |  |
| public | v_profile_degrees_summary | c |  |
| public | v_profiles_directory_card | c |  |
| public | v_programs | c |  |
| public | v_recent_activities | c |  |
| public | vw_job_alerts | c |  |
| public | whatsapp_mock_outbox | c |  |
| forge | admin_actions | c |  |
| forge | alumni_profiles | c |  |
| forge | api_versions | c |  |
| forge | application_status_enum | e | new, screening, interview, offered, hired, rejected, withdrawn |
| forge | audit_events | c |  |
| forge | audit_scope_type_enum | e | platform, tenant, support_session, system |
| forge | companies | c |  |
| forge | company_team_members | c |  |
| forge | consent_versions | c |  |
| forge | content_moderation | c |  |
| forge | conversation_members | c |  |
| forge | conversation_participants | c |  |
| forge | conversations | c |  |
| forge | csv_import_history | c |  |
| forge | degree_programs | c |  |
| forge | degrees | c |  |
| forge | departments | c |  |
| forge | digest_frequency_enum | e | immediate, hourly, daily, weekly |
| forge | dm_messages | c |  |
| forge | dm_participants | c |  |
| forge | dm_threads | c |  |
| forge | education_history | c |  |
| forge | email_template_versions | c |  |
| forge | email_templates | c |  |
| forge | employer_pipeline_stages | c |  |
| forge | feature_catalog | c |  |
| forge | feature_dependencies | c |  |
| forge | feature_permission_requirements | c |  |
| forge | import_batch_rows | c |  |
| forge | import_batches | c |  |
| forge | import_status_enum | e | pending, validating, processing, completed, failed, cancelled, dry_run, preview, rolled_back, inserted, updated, skipped, duplicate, error |
| forge | invitations | c |  |
| forge | job_alerts | c |  |
| forge | job_status_enum | e | draft, published, closed, archived |
| forge | legacy_support_ticket_status_history | c |  |
| forge | mentee_profiles | c |  |
| forge | mentor_availability | c |  |
| forge | mentor_calendar_auth | c |  |
| forge | mentor_profiles | c |  |
| forge | mentorship_appointments | c |  |
| forge | mentorship_feedback | c |  |
| forge | mentorship_goals | c |  |
| forge | mentorship_messages | c |  |
| forge | mentorship_plans | c |  |
| forge | mentorship_programs | c |  |
| forge | mentorship_progress | c |  |
| forge | mentorship_relationships | c |  |
| forge | mentorship_request_status_enum | e | pending, accepted, rejected, cancelled |
| forge | mentorship_requests | c |  |
| forge | mentorship_session_feedback | c |  |
| forge | mentorship_sessions | c |  |
| forge | mentorship_status_enum | e | pending, active, paused, completed, cancelled |
| forge | mentorships | c |  |
| forge | messages | c |  |
| forge | module_catalog | c |  |
| forge | module_templates | c |  |
| forge | networking_group_members | c |  |
| forge | networking_groups | c |  |
| forge | notification_channel_enum | e | in_app, email, sms, push |
| forge | notification_delivery_log | c |  |
| forge | notification_digest_queue | c |  |
| forge | notification_digests | c |  |
| forge | notification_event_severity_enum | e | info, warning, error, critical |
| forge | notification_events | c |  |
| forge | notification_preferences | c |  |
| forge | notification_provider_configs | c |  |
| forge | notification_status_enum | e | pending, queued, sent, delivered, read, failed, cancelled |
| forge | notifications | c |  |
| forge | offer_status_enum | e | draft, sent, accepted, declined, expired |
| forge | package_features | c |  |
| forge | packages | c |  |
| forge | permission_catalog | c |  |
| forge | placement_drive_status_enum | e | draft, active, closed, archived |
| forge | placement_drives | c |  |
| forge | placement_eligibility_overrides | c |  |
| forge | placement_eligibility_rules | c |  |
| forge | platform_memberships | c |  |
| forge | platform_role_enum | e | platform_owner, platform_admin, implementation_officer |
| forge | profile_achievements | c |  |
| forge | profile_approval_workflow | c |  |
| forge | profile_bookmarks | c |  |
| forge | profile_degrees | c |  |
| forge | profile_field_templates | c |  |
| forge | profile_views | c |  |
| forge | profiles | c |  |
| forge | programs | c |  |
| forge | push_tokens | c |  |
| forge | rate_limits | c |  |
| forge | resume_profiles | c |  |
| forge | role_catalog | c |  |
| forge | role_permissions | c |  |
| forge | social_links | c |  |
| forge | student_placement_profiles | c |  |
| forge | sub_processors | c |  |
| forge | support_access_sessions | c |  |
| forge | support_session_status_enum | e | requested, approved, denied, active, expired, revoked |
| forge | support_ticket_messages | c |  |
| forge | support_ticket_priority_enum | e | low, medium, high, critical |
| forge | support_ticket_status_enum | e | open, pending, resolved, closed |
| forge | support_tickets | c |  |
| forge | template_approvals | c |  |
| forge | template_pack_items | c |  |
| forge | template_packs | c |  |
| forge | tenant_customizations | c |  |
| forge | tenant_entitlements | c |  |
| forge | tenant_memberships | c |  |
| forge | tenant_module_entitlements | c |  |
| forge | tenant_role_enum | e | institute_owner, tenant_admin, admin, moderator, staff, placement_officer, faculty, student, alumni, employer, recruiter, mentor, viewer |
| forge | tenant_status_enum | e | discovery, implementation, active, suspended, retirement_pending, retired |
| forge | tenants | c |  |
| forge | user_consents | c |  |
| forge | user_resumes | c |  |
| auth | aal_level | e | aal1, aal2, aal3 |
| auth | audit_log_entries | c |  |
| auth | code_challenge_method | e | s256, plain |
| auth | custom_oauth_providers | c |  |
| auth | factor_status | e | unverified, verified |
| auth | factor_type | e | totp, webauthn, phone |
| auth | flow_state | c |  |
| auth | identities | c |  |
| auth | instances | c |  |
| auth | mfa_amr_claims | c |  |
| auth | mfa_challenges | c |  |
| auth | mfa_factors | c |  |
| auth | oauth_authorization_status | e | pending, approved, denied, expired |
| auth | oauth_authorizations | c |  |
| auth | oauth_client_states | c |  |
| auth | oauth_client_type | e | public, confidential |
| auth | oauth_clients | c |  |
| auth | oauth_consents | c |  |
| auth | oauth_registration_type | e | dynamic, manual |
| auth | oauth_response_type | e | code |
| auth | one_time_token_type | e | confirmation_token, reauthentication_token, recovery_token, email_change_token_new, email_change_token_current, phone_change_token |
| auth | one_time_tokens | c |  |
| auth | refresh_tokens | c |  |
| auth | saml_providers | c |  |
| auth | saml_relay_states | c |  |
| auth | schema_migrations | c |  |
| auth | sessions | c |  |
| auth | sso_domains | c |  |
| auth | sso_providers | c |  |
| auth | users | c |  |
| auth | webauthn_challenges | c |  |
| auth | webauthn_credentials | c |  |

