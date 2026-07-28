-- Canonical public schema baseline (post-data: policies, triggers, comments, final grants)
-- Generated from pg_dump of the local canonical public schema on 2026-07-28

--
-- PostgreSQL database dump
--


-- Dumped from database version 17.6
-- Dumped by pg_dump version 18.1

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

--
-- Name: account_deletion_requests account_deletion_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.account_deletion_requests
    ADD CONSTRAINT account_deletion_requests_pkey PRIMARY KEY (id);


--
-- Name: achievements achievements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.achievements
    ADD CONSTRAINT achievements_pkey PRIMARY KEY (id);


--
-- Name: activity_log activity_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_log
    ADD CONSTRAINT activity_log_pkey PRIMARY KEY (id);


--
-- Name: activity_logs activity_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activity_logs
    ADD CONSTRAINT activity_logs_pkey PRIMARY KEY (id);


--
-- Name: admin_actions admin_actions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_actions
    ADD CONSTRAINT admin_actions_pkey PRIMARY KEY (id);


--
-- Name: admin_analytics_audit_log admin_analytics_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_analytics_audit_log
    ADD CONSTRAINT admin_analytics_audit_log_pkey PRIMARY KEY (id);


--
-- Name: admin_deletion_audit_log admin_deletion_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_deletion_audit_log
    ADD CONSTRAINT admin_deletion_audit_log_pkey PRIMARY KEY (id);


--
-- Name: admin_impersonation_sessions admin_impersonation_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_impersonation_sessions
    ADD CONSTRAINT admin_impersonation_sessions_pkey PRIMARY KEY (id);


--
-- Name: admin_invalid_degree_programs_audit admin_invalid_degree_programs_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_invalid_degree_programs_audit
    ADD CONSTRAINT admin_invalid_degree_programs_audit_pkey PRIMARY KEY (id);


--
-- Name: admin_narratives admin_narratives_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_narratives
    ADD CONSTRAINT admin_narratives_pkey PRIMARY KEY (id);


--
-- Name: admin_notifications admin_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_notifications
    ADD CONSTRAINT admin_notifications_pkey PRIMARY KEY (id);


--
-- Name: ai_usage_logs ai_usage_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_logs
    ADD CONSTRAINT ai_usage_logs_pkey PRIMARY KEY (id);


--
-- Name: alert_transition_suggestions alert_transition_suggestions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_transition_suggestions
    ADD CONSTRAINT alert_transition_suggestions_pkey PRIMARY KEY (id);


--
-- Name: alumni_giving_audit_events alumni_giving_audit_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_giving_audit_events
    ADD CONSTRAINT alumni_giving_audit_events_pkey PRIMARY KEY (id);


--
-- Name: alumni_giving_contributions alumni_giving_contributions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_giving_contributions
    ADD CONSTRAINT alumni_giving_contributions_pkey PRIMARY KEY (id);


--
-- Name: alumni_giving_item_links alumni_giving_item_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_giving_item_links
    ADD CONSTRAINT alumni_giving_item_links_pkey PRIMARY KEY (id);


--
-- Name: alumni_giving_items alumni_giving_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_giving_items
    ADD CONSTRAINT alumni_giving_items_pkey PRIMARY KEY (id);


--
-- Name: alumni_profiles alumni_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_profiles
    ADD CONSTRAINT alumni_profiles_pkey PRIMARY KEY (id);


--
-- Name: alumni_profiles alumni_profiles_tenant_id_profile_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_profiles
    ADD CONSTRAINT alumni_profiles_tenant_id_profile_id_key UNIQUE (tenant_id, profile_id);


--
-- Name: alumni_referrals alumni_referrals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_referrals
    ADD CONSTRAINT alumni_referrals_pkey PRIMARY KEY (id);


--
-- Name: api_versions api_versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_versions
    ADD CONSTRAINT api_versions_pkey PRIMARY KEY (id);


--
-- Name: api_versions api_versions_version_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_versions
    ADD CONSTRAINT api_versions_version_key UNIQUE (version);


--
-- Name: application_insights application_insights_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.application_insights
    ADD CONSTRAINT application_insights_pkey PRIMARY KEY (id);


--
-- Name: audit_events audit_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_pkey PRIMARY KEY (id);


--
-- Name: auth_config auth_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auth_config
    ADD CONSTRAINT auth_config_pkey PRIMARY KEY (id);


--
-- Name: auth_deletion_queue auth_deletion_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.auth_deletion_queue
    ADD CONSTRAINT auth_deletion_queue_pkey PRIMARY KEY (id);


--
-- Name: avatar_oauth_backup avatar_oauth_backup_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.avatar_oauth_backup
    ADD CONSTRAINT avatar_oauth_backup_pkey PRIMARY KEY (id);


--
-- Name: avatar_upload_log avatar_upload_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.avatar_upload_log
    ADD CONSTRAINT avatar_upload_log_pkey PRIMARY KEY (id);


--
-- Name: blocked_user_actions_log blocked_user_actions_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blocked_user_actions_log
    ADD CONSTRAINT blocked_user_actions_log_pkey PRIMARY KEY (id);


--
-- Name: calendar_consent_audit calendar_consent_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calendar_consent_audit
    ADD CONSTRAINT calendar_consent_audit_pkey PRIMARY KEY (id);


--
-- Name: campaign_contributions campaign_contributions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.campaign_contributions
    ADD CONSTRAINT campaign_contributions_pkey PRIMARY KEY (id);


--
-- Name: clarification_requests clarification_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clarification_requests
    ADD CONSTRAINT clarification_requests_pkey PRIMARY KEY (id);


--
-- Name: companies companies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_pkey PRIMARY KEY (id);


--
-- Name: company_team_members company_team_members_company_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_team_members
    ADD CONSTRAINT company_team_members_company_id_user_id_key UNIQUE (company_id, user_id);


--
-- Name: company_team_members company_team_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_team_members
    ADD CONSTRAINT company_team_members_pkey PRIMARY KEY (id);


--
-- Name: connections connections_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.connections
    ADD CONSTRAINT connections_pkey PRIMARY KEY (id);


--
-- Name: consent_versions consent_versions_consent_key_version_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consent_versions
    ADD CONSTRAINT consent_versions_consent_key_version_key UNIQUE (consent_key, version);


--
-- Name: consent_versions consent_versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.consent_versions
    ADD CONSTRAINT consent_versions_pkey PRIMARY KEY (id);


--
-- Name: contact_submissions contact_submissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_submissions
    ADD CONSTRAINT contact_submissions_pkey PRIMARY KEY (id);


--
-- Name: content_approvals content_approvals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_approvals
    ADD CONSTRAINT content_approvals_pkey PRIMARY KEY (id);


--
-- Name: content_moderation content_moderation_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_pkey PRIMARY KEY (id);


--
-- Name: conversation_members conversation_members_conversation_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_members
    ADD CONSTRAINT conversation_members_conversation_id_user_id_key UNIQUE (conversation_id, user_id);


--
-- Name: conversation_members conversation_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_members
    ADD CONSTRAINT conversation_members_pkey PRIMARY KEY (id);


--
-- Name: conversation_participants conversation_participants_conversation_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_conversation_id_user_id_key UNIQUE (conversation_id, user_id);


--
-- Name: conversation_participants conversation_participants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_pkey PRIMARY KEY (id);


--
-- Name: conversations conversations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_pkey PRIMARY KEY (id);


--
-- Name: cookie_consent_logs cookie_consent_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cookie_consent_logs
    ADD CONSTRAINT cookie_consent_logs_pkey PRIMARY KEY (id);


--
-- Name: cron_execution_log cron_execution_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cron_execution_log
    ADD CONSTRAINT cron_execution_log_pkey PRIMARY KEY (id);


--
-- Name: csv_import_history csv_import_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.csv_import_history
    ADD CONSTRAINT csv_import_history_pkey PRIMARY KEY (id);


--
-- Name: dashboard_rate_limits dashboard_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dashboard_rate_limits
    ADD CONSTRAINT dashboard_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: data_subject_requests data_subject_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_subject_requests
    ADD CONSTRAINT data_subject_requests_pkey PRIMARY KEY (id);


--
-- Name: data_validation_runs data_validation_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_validation_runs
    ADD CONSTRAINT data_validation_runs_pkey PRIMARY KEY (id);


--
-- Name: degree_programs degree_programs_degree_id_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.degree_programs
    ADD CONSTRAINT degree_programs_degree_id_code_key UNIQUE (degree_id, code);


--
-- Name: degree_programs degree_programs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.degree_programs
    ADD CONSTRAINT degree_programs_pkey PRIMARY KEY (id);


--
-- Name: degrees degrees_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.degrees
    ADD CONSTRAINT degrees_code_key UNIQUE (code);


--
-- Name: degrees degrees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.degrees
    ADD CONSTRAINT degrees_pkey PRIMARY KEY (id);


--
-- Name: deletion_queue deletion_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deletion_queue
    ADD CONSTRAINT deletion_queue_pkey PRIMARY KEY (id);


--
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (id);


--
-- Name: departments departments_tenant_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_tenant_id_name_key UNIQUE (tenant_id, name);


--
-- Name: directory_audit_logs directory_audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.directory_audit_logs
    ADD CONSTRAINT directory_audit_logs_pkey PRIMARY KEY (id);


--
-- Name: dm_messages dm_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_messages
    ADD CONSTRAINT dm_messages_pkey PRIMARY KEY (id);


--
-- Name: dm_participants dm_participants_dm_thread_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_participants
    ADD CONSTRAINT dm_participants_dm_thread_id_user_id_key UNIQUE (dm_thread_id, user_id);


--
-- Name: dm_participants dm_participants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_participants
    ADD CONSTRAINT dm_participants_pkey PRIMARY KEY (id);


--
-- Name: dm_threads dm_threads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_threads
    ADD CONSTRAINT dm_threads_pkey PRIMARY KEY (id);


--
-- Name: education_history education_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_history
    ADD CONSTRAINT education_history_pkey PRIMARY KEY (id);


--
-- Name: email_action_tokens email_action_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_action_tokens
    ADD CONSTRAINT email_action_tokens_pkey PRIMARY KEY (id);


--
-- Name: email_consent_audit email_consent_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_consent_audit
    ADD CONSTRAINT email_consent_audit_pkey PRIMARY KEY (id);


--
-- Name: email_logs email_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_logs
    ADD CONSTRAINT email_logs_pkey PRIMARY KEY (id);


--
-- Name: email_preferences email_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_preferences
    ADD CONSTRAINT email_preferences_pkey PRIMARY KEY (id);


--
-- Name: email_queue email_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_queue
    ADD CONSTRAINT email_queue_pkey PRIMARY KEY (id);


--
-- Name: email_rate_limits email_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_rate_limits
    ADD CONSTRAINT email_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: email_suppression email_suppression_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_suppression
    ADD CONSTRAINT email_suppression_pkey PRIMARY KEY (id);


--
-- Name: email_template_versions email_template_versions_email_template_id_version_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_template_versions
    ADD CONSTRAINT email_template_versions_email_template_id_version_number_key UNIQUE (email_template_id, version_number);


--
-- Name: email_template_versions email_template_versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_template_versions
    ADD CONSTRAINT email_template_versions_pkey PRIMARY KEY (id);


--
-- Name: email_templates email_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_templates
    ADD CONSTRAINT email_templates_pkey PRIMARY KEY (id);


--
-- Name: email_templates email_templates_template_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_templates
    ADD CONSTRAINT email_templates_template_key_key UNIQUE (template_key);


--
-- Name: email_webhook_events email_webhook_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_webhook_events
    ADD CONSTRAINT email_webhook_events_pkey PRIMARY KEY (id);


--
-- Name: employer_pipeline_stages employer_pipeline_stages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employer_pipeline_stages
    ADD CONSTRAINT employer_pipeline_stages_pkey PRIMARY KEY (id);


--
-- Name: employer_pipeline_stages employer_pipeline_stages_tenant_id_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employer_pipeline_stages
    ADD CONSTRAINT employer_pipeline_stages_tenant_id_name_key UNIQUE (tenant_id, name);


--
-- Name: environment_marker environment_marker_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.environment_marker
    ADD CONSTRAINT environment_marker_pkey PRIMARY KEY (id);


--
-- Name: event_attendees event_attendees_event_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_attendees
    ADD CONSTRAINT event_attendees_event_id_user_id_key UNIQUE (event_id, user_id);


--
-- Name: event_attendees event_attendees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_attendees
    ADD CONSTRAINT event_attendees_pkey PRIMARY KEY (id);


--
-- Name: event_feedback event_feedback_event_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_feedback
    ADD CONSTRAINT event_feedback_event_id_user_id_key UNIQUE (event_id, user_id);


--
-- Name: event_feedback event_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_feedback
    ADD CONSTRAINT event_feedback_pkey PRIMARY KEY (id);


--
-- Name: event_groups event_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_groups
    ADD CONSTRAINT event_groups_pkey PRIMARY KEY (id);


--
-- Name: event_groups event_groups_tenant_id_event_id_group_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_groups
    ADD CONSTRAINT event_groups_tenant_id_event_id_group_id_key UNIQUE (tenant_id, event_id, group_id);


--
-- Name: event_payment_records event_payment_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_payment_records
    ADD CONSTRAINT event_payment_records_pkey PRIMARY KEY (id);


--
-- Name: event_payment_settings event_payment_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_payment_settings
    ADD CONSTRAINT event_payment_settings_pkey PRIMARY KEY (id);


--
-- Name: event_payment_settings event_payment_settings_tenant_id_event_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_payment_settings
    ADD CONSTRAINT event_payment_settings_tenant_id_event_id_key UNIQUE (tenant_id, event_id);


--
-- Name: event_rsvps event_rsvps_event_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_rsvps
    ADD CONSTRAINT event_rsvps_event_id_user_id_key UNIQUE (event_id, user_id);


--
-- Name: event_rsvps event_rsvps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_rsvps
    ADD CONSTRAINT event_rsvps_pkey PRIMARY KEY (id);


--
-- Name: events events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_pkey PRIMARY KEY (id);


--
-- Name: export_audit_logs export_audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_audit_logs
    ADD CONSTRAINT export_audit_logs_pkey PRIMARY KEY (id);


--
-- Name: export_requests export_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_requests
    ADD CONSTRAINT export_requests_pkey PRIMARY KEY (id);


--
-- Name: feature_access_audit feature_access_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_access_audit
    ADD CONSTRAINT feature_access_audit_pkey PRIMARY KEY (id);


--
-- Name: feature_catalog feature_catalog_feature_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_catalog
    ADD CONSTRAINT feature_catalog_feature_key_key UNIQUE (feature_key);


--
-- Name: feature_catalog feature_catalog_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_catalog
    ADD CONSTRAINT feature_catalog_pkey PRIMARY KEY (id);


--
-- Name: feature_dependencies feature_dependencies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_dependencies
    ADD CONSTRAINT feature_dependencies_pkey PRIMARY KEY (id);


--
-- Name: feature_flags feature_flags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_flags
    ADD CONSTRAINT feature_flags_pkey PRIMARY KEY (key);


--
-- Name: feature_permission_requirements feature_permission_requiremen_feature_id_permission_id_acti_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_permission_requirements
    ADD CONSTRAINT feature_permission_requiremen_feature_id_permission_id_acti_key UNIQUE (feature_id, permission_id, action);


--
-- Name: feature_permission_requirements feature_permission_requirements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_permission_requirements
    ADD CONSTRAINT feature_permission_requirements_pkey PRIMARY KEY (id);


--
-- Name: feature_role_permissions feature_role_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_role_permissions
    ADD CONSTRAINT feature_role_permissions_pkey PRIMARY KEY (id);


--
-- Name: group_audit_log group_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_audit_log
    ADD CONSTRAINT group_audit_log_pkey PRIMARY KEY (id);


--
-- Name: group_campaigns group_campaigns_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_campaigns
    ADD CONSTRAINT group_campaigns_pkey PRIMARY KEY (id);


--
-- Name: group_comments group_comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_comments
    ADD CONSTRAINT group_comments_pkey PRIMARY KEY (id);


--
-- Name: group_documents group_documents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_documents
    ADD CONSTRAINT group_documents_pkey PRIMARY KEY (id);


--
-- Name: group_invitations group_invitations_group_id_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_invitations
    ADD CONSTRAINT group_invitations_group_id_email_key UNIQUE (group_id, email);


--
-- Name: group_invitations group_invitations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_invitations
    ADD CONSTRAINT group_invitations_pkey PRIMARY KEY (id);


--
-- Name: group_members group_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_members
    ADD CONSTRAINT group_members_pkey PRIMARY KEY (group_id, user_id);


--
-- Name: group_membership_audit group_membership_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_membership_audit
    ADD CONSTRAINT group_membership_audit_pkey PRIMARY KEY (id);


--
-- Name: group_memberships group_memberships_group_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_memberships
    ADD CONSTRAINT group_memberships_group_id_user_id_key UNIQUE (group_id, user_id);


--
-- Name: group_memberships group_memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_memberships
    ADD CONSTRAINT group_memberships_pkey PRIMARY KEY (id);


--
-- Name: group_poll_options group_poll_options_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_options
    ADD CONSTRAINT group_poll_options_pkey PRIMARY KEY (id);


--
-- Name: group_poll_votes group_poll_votes_option_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_votes
    ADD CONSTRAINT group_poll_votes_option_id_user_id_key UNIQUE (option_id, user_id);


--
-- Name: group_poll_votes group_poll_votes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_votes
    ADD CONSTRAINT group_poll_votes_pkey PRIMARY KEY (id);


--
-- Name: group_polls group_polls_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_polls
    ADD CONSTRAINT group_polls_pkey PRIMARY KEY (id);


--
-- Name: group_post_reactions group_post_reactions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_post_reactions
    ADD CONSTRAINT group_post_reactions_pkey PRIMARY KEY (id);


--
-- Name: group_post_reactions group_post_reactions_post_id_user_id_reaction_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_post_reactions
    ADD CONSTRAINT group_post_reactions_post_id_user_id_reaction_key UNIQUE (post_id, user_id, reaction);


--
-- Name: group_post_reports group_post_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_post_reports
    ADD CONSTRAINT group_post_reports_pkey PRIMARY KEY (id);


--
-- Name: group_posts group_posts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_posts
    ADD CONSTRAINT group_posts_pkey PRIMARY KEY (id);


--
-- Name: group_rate_limits group_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_rate_limits
    ADD CONSTRAINT group_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: group_resources group_resources_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_resources
    ADD CONSTRAINT group_resources_pkey PRIMARY KEY (id);


--
-- Name: groups groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.groups
    ADD CONSTRAINT groups_pkey PRIMARY KEY (id);


--
-- Name: import_batch_rows import_batch_rows_import_batch_id_row_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_batch_rows
    ADD CONSTRAINT import_batch_rows_import_batch_id_row_number_key UNIQUE (import_batch_id, row_number);


--
-- Name: import_batch_rows import_batch_rows_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_batch_rows
    ADD CONSTRAINT import_batch_rows_pkey PRIMARY KEY (id);


--
-- Name: import_batches import_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_batches
    ADD CONSTRAINT import_batches_pkey PRIMARY KEY (id);


--
-- Name: invitations invitations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_pkey PRIMARY KEY (id);


--
-- Name: invitations invitations_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_token_hash_key UNIQUE (token_hash);


--
-- Name: ip_rate_limits ip_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ip_rate_limits
    ADD CONSTRAINT ip_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: job_alert_matches job_alert_matches_job_alert_id_job_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_alert_matches
    ADD CONSTRAINT job_alert_matches_job_alert_id_job_id_key UNIQUE (job_alert_id, job_id);


--
-- Name: job_alert_matches job_alert_matches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_alert_matches
    ADD CONSTRAINT job_alert_matches_pkey PRIMARY KEY (id);


--
-- Name: job_alerts job_alerts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_alerts
    ADD CONSTRAINT job_alerts_pkey PRIMARY KEY (id);


--
-- Name: job_application_audit job_application_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_application_audit
    ADD CONSTRAINT job_application_audit_pkey PRIMARY KEY (id);


--
-- Name: job_applications job_applications_job_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_applications
    ADD CONSTRAINT job_applications_job_id_user_id_key UNIQUE (job_id, user_id);


--
-- Name: job_applications job_applications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_applications
    ADD CONSTRAINT job_applications_pkey PRIMARY KEY (id);


--
-- Name: job_bookmarks job_bookmarks_job_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_bookmarks
    ADD CONSTRAINT job_bookmarks_job_id_user_id_key UNIQUE (job_id, user_id);


--
-- Name: job_bookmarks job_bookmarks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_bookmarks
    ADD CONSTRAINT job_bookmarks_pkey PRIMARY KEY (id);


--
-- Name: job_offer_responses job_offer_responses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_offer_responses
    ADD CONSTRAINT job_offer_responses_pkey PRIMARY KEY (id);


--
-- Name: job_portal_audit_log job_portal_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_portal_audit_log
    ADD CONSTRAINT job_portal_audit_log_pkey PRIMARY KEY (id);


--
-- Name: job_portal_config job_portal_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_portal_config
    ADD CONSTRAINT job_portal_config_pkey PRIMARY KEY (id);


--
-- Name: jobs jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_pkey PRIMARY KEY (id);


--
-- Name: mentee_profiles mentee_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentee_profiles
    ADD CONSTRAINT mentee_profiles_pkey PRIMARY KEY (id);


--
-- Name: mentee_profiles mentee_profiles_tenant_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentee_profiles
    ADD CONSTRAINT mentee_profiles_tenant_id_user_id_key UNIQUE (tenant_id, user_id);


--
-- Name: mentees mentees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentees
    ADD CONSTRAINT mentees_pkey PRIMARY KEY (id);


--
-- Name: mentor_availability mentor_availability_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_availability
    ADD CONSTRAINT mentor_availability_pkey PRIMARY KEY (id);


--
-- Name: mentor_calendar_auth mentor_calendar_auth_mentor_profile_id_provider_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_calendar_auth
    ADD CONSTRAINT mentor_calendar_auth_mentor_profile_id_provider_key UNIQUE (mentor_profile_id, provider);


--
-- Name: mentor_calendar_auth mentor_calendar_auth_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_calendar_auth
    ADD CONSTRAINT mentor_calendar_auth_pkey PRIMARY KEY (id);


--
-- Name: mentor_profiles mentor_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_profiles
    ADD CONSTRAINT mentor_profiles_pkey PRIMARY KEY (id);


--
-- Name: mentor_profiles mentor_profiles_tenant_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_profiles
    ADD CONSTRAINT mentor_profiles_tenant_id_user_id_key UNIQUE (tenant_id, user_id);


--
-- Name: mentors mentors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentors
    ADD CONSTRAINT mentors_pkey PRIMARY KEY (id);


--
-- Name: mentorship_appointments mentorship_appointments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_appointments
    ADD CONSTRAINT mentorship_appointments_pkey PRIMARY KEY (id);


--
-- Name: mentorship_audit_log mentorship_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_audit_log
    ADD CONSTRAINT mentorship_audit_log_pkey PRIMARY KEY (id);


--
-- Name: mentorship_feedback mentorship_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_feedback
    ADD CONSTRAINT mentorship_feedback_pkey PRIMARY KEY (id);


--
-- Name: mentorship_goals mentorship_goals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_goals
    ADD CONSTRAINT mentorship_goals_pkey PRIMARY KEY (id);


--
-- Name: mentorship_messages mentorship_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_messages
    ADD CONSTRAINT mentorship_messages_pkey PRIMARY KEY (id);


--
-- Name: mentorship_plans mentorship_plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_plans
    ADD CONSTRAINT mentorship_plans_pkey PRIMARY KEY (id);


--
-- Name: mentorship_programs mentorship_programs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_programs
    ADD CONSTRAINT mentorship_programs_pkey PRIMARY KEY (id);


--
-- Name: mentorship_progress mentorship_progress_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_progress
    ADD CONSTRAINT mentorship_progress_pkey PRIMARY KEY (id);


--
-- Name: mentorship_rate_limits mentorship_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_rate_limits
    ADD CONSTRAINT mentorship_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: mentorship_relationships mentorship_relationships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_relationships
    ADD CONSTRAINT mentorship_relationships_pkey PRIMARY KEY (id);


--
-- Name: mentorship_requests mentorship_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_pkey PRIMARY KEY (id);


--
-- Name: mentorship_schedule_audit mentorship_schedule_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_schedule_audit
    ADD CONSTRAINT mentorship_schedule_audit_pkey PRIMARY KEY (id);


--
-- Name: mentorship_session_feedback mentorship_session_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_session_feedback
    ADD CONSTRAINT mentorship_session_feedback_pkey PRIMARY KEY (id);


--
-- Name: mentorship_sessions mentorship_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_sessions
    ADD CONSTRAINT mentorship_sessions_pkey PRIMARY KEY (id);


--
-- Name: mentorships mentorships_mentorship_program_id_mentor_id_mentee_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorships
    ADD CONSTRAINT mentorships_mentorship_program_id_mentor_id_mentee_id_key UNIQUE (mentorship_program_id, mentor_id, mentee_id);


--
-- Name: mentorships mentorships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorships
    ADD CONSTRAINT mentorships_pkey PRIMARY KEY (id);


--
-- Name: messages messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_pkey PRIMARY KEY (id);


--
-- Name: module_catalog module_catalog_module_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.module_catalog
    ADD CONSTRAINT module_catalog_module_key_key UNIQUE (module_key);


--
-- Name: module_catalog module_catalog_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.module_catalog
    ADD CONSTRAINT module_catalog_pkey PRIMARY KEY (id);


--
-- Name: module_templates module_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.module_templates
    ADD CONSTRAINT module_templates_pkey PRIMARY KEY (id);


--
-- Name: module_templates module_templates_template_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.module_templates
    ADD CONSTRAINT module_templates_template_key_key UNIQUE (template_key);


--
-- Name: networking_group_members networking_group_members_networking_group_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.networking_group_members
    ADD CONSTRAINT networking_group_members_networking_group_id_user_id_key UNIQUE (networking_group_id, user_id);


--
-- Name: networking_group_members networking_group_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.networking_group_members
    ADD CONSTRAINT networking_group_members_pkey PRIMARY KEY (id);


--
-- Name: networking_groups networking_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.networking_groups
    ADD CONSTRAINT networking_groups_pkey PRIMARY KEY (id);


--
-- Name: news_audit_log news_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_audit_log
    ADD CONSTRAINT news_audit_log_pkey PRIMARY KEY (id);


--
-- Name: news_categories news_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_categories
    ADD CONSTRAINT news_categories_pkey PRIMARY KEY (id);


--
-- Name: news_comment_audit_log news_comment_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_comment_audit_log
    ADD CONSTRAINT news_comment_audit_log_pkey PRIMARY KEY (id);


--
-- Name: news_comments news_comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_comments
    ADD CONSTRAINT news_comments_pkey PRIMARY KEY (id);


--
-- Name: news news_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_pkey PRIMARY KEY (id);


--
-- Name: news_views news_views_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_views
    ADD CONSTRAINT news_views_pkey PRIMARY KEY (id);


--
-- Name: notification_audit_log notification_audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_audit_log
    ADD CONSTRAINT notification_audit_log_pkey PRIMARY KEY (id);


--
-- Name: notification_audit notification_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_audit
    ADD CONSTRAINT notification_audit_pkey PRIMARY KEY (id);


--
-- Name: notification_delivery_log notification_delivery_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_delivery_log
    ADD CONSTRAINT notification_delivery_log_pkey PRIMARY KEY (id);


--
-- Name: notification_digest_queue notification_digest_queue_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_digest_queue
    ADD CONSTRAINT notification_digest_queue_pkey PRIMARY KEY (id);


--
-- Name: notification_digests notification_digests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_digests
    ADD CONSTRAINT notification_digests_pkey PRIMARY KEY (id);


--
-- Name: notification_digests notification_digests_tenant_id_user_id_digest_type_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_digests
    ADD CONSTRAINT notification_digests_tenant_id_user_id_digest_type_key UNIQUE (tenant_id, user_id, digest_type);


--
-- Name: notification_events notification_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_events
    ADD CONSTRAINT notification_events_pkey PRIMARY KEY (id);


--
-- Name: notification_preferences notification_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_pkey PRIMARY KEY (id);


--
-- Name: notification_preferences notification_preferences_user_id_tenant_id_channel_notifica_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_user_id_tenant_id_channel_notifica_key UNIQUE (user_id, tenant_id, channel, notification_type);


--
-- Name: notification_provider_configs notification_provider_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_provider_configs
    ADD CONSTRAINT notification_provider_configs_pkey PRIMARY KEY (id);


--
-- Name: notification_provider_configs notification_provider_configs_tenant_id_channel_provider_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_provider_configs
    ADD CONSTRAINT notification_provider_configs_tenant_id_channel_provider_key UNIQUE (tenant_id, channel, provider);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: oauth_tokens oauth_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_tokens
    ADD CONSTRAINT oauth_tokens_pkey PRIMARY KEY (id);


--
-- Name: oauth_tokens oauth_tokens_user_id_provider_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_tokens
    ADD CONSTRAINT oauth_tokens_user_id_provider_key UNIQUE (user_id, provider);


--
-- Name: offer_letters offer_letters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_letters
    ADD CONSTRAINT offer_letters_pkey PRIMARY KEY (id);


--
-- Name: package_features package_features_package_id_feature_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.package_features
    ADD CONSTRAINT package_features_package_id_feature_id_key UNIQUE (package_id, feature_id);


--
-- Name: package_features package_features_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.package_features
    ADD CONSTRAINT package_features_pkey PRIMARY KEY (id);


--
-- Name: packages packages_package_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.packages
    ADD CONSTRAINT packages_package_key_key UNIQUE (package_key);


--
-- Name: packages packages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.packages
    ADD CONSTRAINT packages_pkey PRIMARY KEY (id);


--
-- Name: password_reset_tokens password_reset_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.password_reset_tokens
    ADD CONSTRAINT password_reset_tokens_pkey PRIMARY KEY (id);


--
-- Name: payment_rate_limits payment_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_rate_limits
    ADD CONSTRAINT payment_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: permission_catalog permission_catalog_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permission_catalog
    ADD CONSTRAINT permission_catalog_name_key UNIQUE (name);


--
-- Name: permission_catalog permission_catalog_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permission_catalog
    ADD CONSTRAINT permission_catalog_pkey PRIMARY KEY (id);


--
-- Name: placement_drives placement_drives_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_drives
    ADD CONSTRAINT placement_drives_pkey PRIMARY KEY (id);


--
-- Name: placement_eligibility_overrides placement_eligibility_overrid_placement_eligibility_rule_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_overrides
    ADD CONSTRAINT placement_eligibility_overrid_placement_eligibility_rule_id_key UNIQUE (placement_eligibility_rule_id, student_placement_profile_id);


--
-- Name: placement_eligibility_overrides placement_eligibility_overrides_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_overrides
    ADD CONSTRAINT placement_eligibility_overrides_pkey PRIMARY KEY (id);


--
-- Name: placement_eligibility_rules placement_eligibility_rules_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_rules
    ADD CONSTRAINT placement_eligibility_rules_pkey PRIMARY KEY (id);


--
-- Name: platform_memberships platform_memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_memberships
    ADD CONSTRAINT platform_memberships_pkey PRIMARY KEY (id);


--
-- Name: platform_memberships platform_memberships_user_id_platform_role_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_memberships
    ADD CONSTRAINT platform_memberships_user_id_platform_role_key UNIQUE (user_id, platform_role);


--
-- Name: privacy_consents privacy_consents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.privacy_consents
    ADD CONSTRAINT privacy_consents_pkey PRIMARY KEY (id);


--
-- Name: privacy_incidents privacy_incidents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.privacy_incidents
    ADD CONSTRAINT privacy_incidents_pkey PRIMARY KEY (id);


--
-- Name: profile_achievements profile_achievements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_achievements
    ADD CONSTRAINT profile_achievements_pkey PRIMARY KEY (id);


--
-- Name: profile_approval_audit profile_approval_audit_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_approval_audit
    ADD CONSTRAINT profile_approval_audit_pkey PRIMARY KEY (id);


--
-- Name: profile_approval_log profile_approval_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_approval_log
    ADD CONSTRAINT profile_approval_log_pkey PRIMARY KEY (id);


--
-- Name: profile_approval_workflow profile_approval_workflow_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_approval_workflow
    ADD CONSTRAINT profile_approval_workflow_pkey PRIMARY KEY (id);


--
-- Name: profile_bookmarks profile_bookmarks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_bookmarks
    ADD CONSTRAINT profile_bookmarks_pkey PRIMARY KEY (id);


--
-- Name: profile_bookmarks profile_bookmarks_profile_id_bookmarked_profile_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_bookmarks
    ADD CONSTRAINT profile_bookmarks_profile_id_bookmarked_profile_id_key UNIQUE (profile_id, bookmarked_profile_id);


--
-- Name: profile_degrees profile_degrees_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_degrees
    ADD CONSTRAINT profile_degrees_pkey PRIMARY KEY (id);


--
-- Name: profile_field_templates profile_field_templates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_field_templates
    ADD CONSTRAINT profile_field_templates_pkey PRIMARY KEY (id);


--
-- Name: profile_field_templates profile_field_templates_tenant_id_field_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_field_templates
    ADD CONSTRAINT profile_field_templates_tenant_id_field_key_key UNIQUE (tenant_id, field_key);


--
-- Name: profile_views profile_views_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_views
    ADD CONSTRAINT profile_views_pkey PRIMARY KEY (id);


--
-- Name: profiles profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_pkey PRIMARY KEY (id);


--
-- Name: programs programs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programs
    ADD CONSTRAINT programs_pkey PRIMARY KEY (id);


--
-- Name: push_mock_outbox push_mock_outbox_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.push_mock_outbox
    ADD CONSTRAINT push_mock_outbox_pkey PRIMARY KEY (id);


--
-- Name: push_tokens push_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.push_tokens
    ADD CONSTRAINT push_tokens_pkey PRIMARY KEY (id);


--
-- Name: push_tokens push_tokens_user_id_token_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.push_tokens
    ADD CONSTRAINT push_tokens_user_id_token_key UNIQUE (user_id, token);


--
-- Name: rate_limit_buckets rate_limit_buckets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rate_limit_buckets
    ADD CONSTRAINT rate_limit_buckets_pkey PRIMARY KEY (id);


--
-- Name: rate_limit_buckets rate_limit_buckets_user_id_action_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rate_limit_buckets
    ADD CONSTRAINT rate_limit_buckets_user_id_action_key UNIQUE (user_id, action);


--
-- Name: rate_limits rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rate_limits
    ADD CONSTRAINT rate_limits_pkey PRIMARY KEY (id);


--
-- Name: rate_limits rate_limits_user_id_action_code_window_start_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rate_limits
    ADD CONSTRAINT rate_limits_user_id_action_code_window_start_key UNIQUE (user_id, action_code, window_start);


--
-- Name: registration_rate_limits registration_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.registration_rate_limits
    ADD CONSTRAINT registration_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: reported_messages reported_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reported_messages
    ADD CONSTRAINT reported_messages_pkey PRIMARY KEY (id);


--
-- Name: resources resources_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resources
    ADD CONSTRAINT resources_pkey PRIMARY KEY (id);


--
-- Name: resume_profiles resume_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resume_profiles
    ADD CONSTRAINT resume_profiles_pkey PRIMARY KEY (id);


--
-- Name: retention_policies retention_policies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.retention_policies
    ADD CONSTRAINT retention_policies_pkey PRIMARY KEY (id);


--
-- Name: revoked_sessions revoked_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.revoked_sessions
    ADD CONSTRAINT revoked_sessions_pkey PRIMARY KEY (id);


--
-- Name: role_catalog role_catalog_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_catalog
    ADD CONSTRAINT role_catalog_name_key UNIQUE (name);


--
-- Name: role_catalog role_catalog_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_catalog
    ADD CONSTRAINT role_catalog_pkey PRIMARY KEY (id);


--
-- Name: role_permissions role_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_pkey PRIMARY KEY (id);


--
-- Name: role_permissions role_permissions_role_id_permission_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_role_id_permission_id_key UNIQUE (role_id, permission_id);


--
-- Name: security_events security_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.security_events
    ADD CONSTRAINT security_events_pkey PRIMARY KEY (id);


--
-- Name: security_question_attempts security_question_attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.security_question_attempts
    ADD CONSTRAINT security_question_attempts_pkey PRIMARY KEY (id);


--
-- Name: security_questions security_questions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.security_questions
    ADD CONSTRAINT security_questions_pkey PRIMARY KEY (id);


--
-- Name: sessions_history sessions_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions_history
    ADD CONSTRAINT sessions_history_pkey PRIMARY KEY (id);


--
-- Name: smtp_settings smtp_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smtp_settings
    ADD CONSTRAINT smtp_settings_pkey PRIMARY KEY (id);


--
-- Name: smtp_settings smtp_settings_tenant_id_provider_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smtp_settings
    ADD CONSTRAINT smtp_settings_tenant_id_provider_name_key UNIQUE (tenant_id, provider_name);


--
-- Name: social_links social_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_links
    ADD CONSTRAINT social_links_pkey PRIMARY KEY (id);


--
-- Name: sso_provider_configs sso_provider_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sso_provider_configs
    ADD CONSTRAINT sso_provider_configs_pkey PRIMARY KEY (id);


--
-- Name: storage_backup_log storage_backup_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.storage_backup_log
    ADD CONSTRAINT storage_backup_log_pkey PRIMARY KEY (id);


--
-- Name: storage_backup_summaries storage_backup_summaries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.storage_backup_summaries
    ADD CONSTRAINT storage_backup_summaries_pkey PRIMARY KEY (id);


--
-- Name: student_placement_profiles student_placement_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.student_placement_profiles
    ADD CONSTRAINT student_placement_profiles_pkey PRIMARY KEY (id);


--
-- Name: student_placement_profiles student_placement_profiles_tenant_id_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.student_placement_profiles
    ADD CONSTRAINT student_placement_profiles_tenant_id_user_id_key UNIQUE (tenant_id, user_id);


--
-- Name: sub_processors sub_processors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sub_processors
    ADD CONSTRAINT sub_processors_pkey PRIMARY KEY (id);


--
-- Name: support_access_sessions support_access_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_access_sessions
    ADD CONSTRAINT support_access_sessions_pkey PRIMARY KEY (id);


--
-- Name: support_article_feedback support_article_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_article_feedback
    ADD CONSTRAINT support_article_feedback_pkey PRIMARY KEY (id);


--
-- Name: support_articles support_articles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_articles
    ADD CONSTRAINT support_articles_pkey PRIMARY KEY (id);


--
-- Name: support_search_logs support_search_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_search_logs
    ADD CONSTRAINT support_search_logs_pkey PRIMARY KEY (id);


--
-- Name: support_ticket_messages support_ticket_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_ticket_messages
    ADD CONSTRAINT support_ticket_messages_pkey PRIMARY KEY (id);


--
-- Name: support_ticket_status_history support_ticket_status_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_ticket_status_history
    ADD CONSTRAINT support_ticket_status_history_pkey PRIMARY KEY (id);


--
-- Name: support_tickets support_tickets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_pkey PRIMARY KEY (id);


--
-- Name: system_alerts system_alerts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_alerts
    ADD CONSTRAINT system_alerts_pkey PRIMARY KEY (id);


--
-- Name: system_analytics system_analytics_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_analytics
    ADD CONSTRAINT system_analytics_pkey PRIMARY KEY (id);


--
-- Name: telegram_verification_tokens telegram_verification_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telegram_verification_tokens
    ADD CONSTRAINT telegram_verification_tokens_pkey PRIMARY KEY (token);


--
-- Name: template_approvals template_approvals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_approvals
    ADD CONSTRAINT template_approvals_pkey PRIMARY KEY (id);


--
-- Name: template_pack_items template_pack_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_pack_items
    ADD CONSTRAINT template_pack_items_pkey PRIMARY KEY (id);


--
-- Name: template_pack_items template_pack_items_template_pack_id_module_template_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_pack_items
    ADD CONSTRAINT template_pack_items_template_pack_id_module_template_id_key UNIQUE (template_pack_id, module_template_id);


--
-- Name: template_packs template_packs_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_packs
    ADD CONSTRAINT template_packs_code_key UNIQUE (code);


--
-- Name: template_packs template_packs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_packs
    ADD CONSTRAINT template_packs_pkey PRIMARY KEY (id);


--
-- Name: tenant_customizations tenant_customizations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_customizations
    ADD CONSTRAINT tenant_customizations_pkey PRIMARY KEY (id);


--
-- Name: tenant_customizations tenant_customizations_tenant_id_catalog_table_catalog_recor_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_customizations
    ADD CONSTRAINT tenant_customizations_tenant_id_catalog_table_catalog_recor_key UNIQUE (tenant_id, catalog_table, catalog_record_id);


--
-- Name: tenant_entitlements tenant_entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_entitlements
    ADD CONSTRAINT tenant_entitlements_pkey PRIMARY KEY (id);


--
-- Name: tenant_entitlements tenant_entitlements_tenant_id_package_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_entitlements
    ADD CONSTRAINT tenant_entitlements_tenant_id_package_id_key UNIQUE (tenant_id, package_id);


--
-- Name: tenant_feature_flags tenant_feature_flags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_feature_flags
    ADD CONSTRAINT tenant_feature_flags_pkey PRIMARY KEY (id);


--
-- Name: tenant_invitations tenant_invitations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_invitations
    ADD CONSTRAINT tenant_invitations_pkey PRIMARY KEY (id);


--
-- Name: tenant_memberships tenant_memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_pkey PRIMARY KEY (id);


--
-- Name: tenant_memberships tenant_memberships_tenant_id_user_id_tenant_role_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_tenant_id_user_id_tenant_role_key UNIQUE (tenant_id, user_id, tenant_role);


--
-- Name: tenant_module_entitlements tenant_module_entitlements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_module_entitlements
    ADD CONSTRAINT tenant_module_entitlements_pkey PRIMARY KEY (id);


--
-- Name: tenant_module_entitlements tenant_module_entitlements_tenant_id_module_key_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_module_entitlements
    ADD CONSTRAINT tenant_module_entitlements_tenant_id_module_key_key UNIQUE (tenant_id, module_key);


--
-- Name: tenants tenants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_pkey PRIMARY KEY (id);


--
-- Name: tenants tenants_slug_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenants
    ADD CONSTRAINT tenants_slug_key UNIQUE (slug);


--
-- Name: user_2fa_settings user_2fa_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_2fa_settings
    ADD CONSTRAINT user_2fa_settings_pkey PRIMARY KEY (id);


--
-- Name: user_activity_logs user_activity_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_activity_logs
    ADD CONSTRAINT user_activity_logs_pkey PRIMARY KEY (id);


--
-- Name: user_consents user_consents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT user_consents_pkey PRIMARY KEY (id);


--
-- Name: user_consents user_consents_tenant_id_user_id_consent_type_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT user_consents_tenant_id_user_id_consent_type_key UNIQUE (tenant_id, user_id, consent_type);


--
-- Name: user_data_deletion_requests user_data_deletion_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_data_deletion_requests
    ADD CONSTRAINT user_data_deletion_requests_pkey PRIMARY KEY (id);


--
-- Name: user_data_exports user_data_exports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_data_exports
    ADD CONSTRAINT user_data_exports_pkey PRIMARY KEY (id);


--
-- Name: user_feedback user_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_feedback
    ADD CONSTRAINT user_feedback_pkey PRIMARY KEY (id);


--
-- Name: user_rate_limits user_rate_limits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_rate_limits
    ADD CONSTRAINT user_rate_limits_pkey PRIMARY KEY (id);


--
-- Name: user_resumes user_resumes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_resumes
    ADD CONSTRAINT user_resumes_pkey PRIMARY KEY (id);


--
-- Name: user_warnings user_warnings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_warnings
    ADD CONSTRAINT user_warnings_pkey PRIMARY KEY (id);


--
-- Name: whatsapp_mock_outbox whatsapp_mock_outbox_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whatsapp_mock_outbox
    ADD CONSTRAINT whatsapp_mock_outbox_pkey PRIMARY KEY (id);


--
-- Name: whatsapp_webhook_log whatsapp_webhook_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whatsapp_webhook_log
    ADD CONSTRAINT whatsapp_webhook_log_pkey PRIMARY KEY (id);


--
-- Name: whatsapp_webhook_log whatsapp_webhook_log_webhook_event_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whatsapp_webhook_log
    ADD CONSTRAINT whatsapp_webhook_log_webhook_event_id_key UNIQUE (webhook_event_id);


--
-- Name: dashboard_preferences_pkey; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX dashboard_preferences_pkey ON public.dashboard_preferences USING btree (user_id);


--
-- Name: group_document_pins_pkey; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX group_document_pins_pkey ON public.group_document_pins USING btree (group_id, document_id);


--
-- Name: idx_account_deletion_requests_admin_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_account_deletion_requests_admin_id ON public.account_deletion_requests USING btree (admin_id);


--
-- Name: idx_account_deletion_requests_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_account_deletion_requests_user_id ON public.account_deletion_requests USING btree (user_id);


--
-- Name: idx_achievements_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_achievements_profile_id ON public.achievements USING btree (profile_id);


--
-- Name: idx_activity_events_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activity_events_created_at ON public.audit_events USING btree (created_at);


--
-- Name: idx_activity_events_entity_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activity_events_entity_type ON public.audit_events USING btree (entity_type);


--
-- Name: idx_admin_actions_actor_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_actions_actor_created ON public.admin_actions USING btree (actor_id, created_at DESC);


--
-- Name: idx_admin_actions_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_actions_actor_id ON public.admin_actions USING btree (actor_id);


--
-- Name: idx_admin_actions_tenant_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_actions_tenant_created ON public.admin_actions USING btree (tenant_id, created_at DESC);


--
-- Name: idx_admin_actions_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_actions_tenant_id ON public.admin_actions USING btree (tenant_id);


--
-- Name: idx_admin_analytics_audit_log_admin_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_analytics_audit_log_admin_id ON public.admin_analytics_audit_log USING btree (admin_id);


--
-- Name: idx_admin_analytics_audit_log_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_analytics_audit_log_created_at ON public.admin_analytics_audit_log USING btree (created_at);


--
-- Name: idx_admin_analytics_audit_log_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_admin_analytics_audit_log_tenant_id ON public.admin_analytics_audit_log USING btree (tenant_id);


--
-- Name: idx_ai_usage_logs_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_usage_logs_created_at ON public.ai_usage_logs USING btree (created_at);


--
-- Name: idx_ai_usage_logs_feature; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_usage_logs_feature ON public.ai_usage_logs USING btree (feature);


--
-- Name: idx_ai_usage_logs_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_usage_logs_tenant_id ON public.ai_usage_logs USING btree (tenant_id);


--
-- Name: idx_ai_usage_logs_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ai_usage_logs_user_id ON public.ai_usage_logs USING btree (user_id);


--
-- Name: idx_alumni_profiles_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_alumni_profiles_profile_id ON public.alumni_profiles USING btree (profile_id);


--
-- Name: idx_alumni_profiles_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_alumni_profiles_tenant_id ON public.alumni_profiles USING btree (tenant_id);


--
-- Name: idx_audit_events_actor_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_events_actor_created ON public.audit_events USING btree (actor_id, created_at DESC);


--
-- Name: idx_audit_events_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_events_actor_id ON public.audit_events USING btree (actor_id);


--
-- Name: idx_audit_events_tenant_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_events_tenant_created ON public.audit_events USING btree (tenant_id, created_at DESC);


--
-- Name: idx_audit_events_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_events_tenant_id ON public.audit_events USING btree (tenant_id);


--
-- Name: idx_campaign_contributions_campaign_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_campaign_contributions_campaign_id ON public.campaign_contributions USING btree (campaign_id);


--
-- Name: idx_campaign_contributions_contributor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_campaign_contributions_contributor_id ON public.campaign_contributions USING btree (contributor_id);


--
-- Name: idx_campaign_contributions_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_campaign_contributions_status ON public.campaign_contributions USING btree (status);


--
-- Name: idx_campaign_contributions_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_campaign_contributions_tenant_id ON public.campaign_contributions USING btree (tenant_id);


--
-- Name: idx_campaign_contributions_verified_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_campaign_contributions_verified_by ON public.campaign_contributions USING btree (verified_by);


--
-- Name: idx_companies_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_created_by ON public.companies USING btree (created_by);


--
-- Name: idx_companies_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_status ON public.companies USING btree (status);


--
-- Name: idx_companies_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_companies_tenant_id ON public.companies USING btree (tenant_id);


--
-- Name: idx_company_team_members_company_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_team_members_company_id ON public.company_team_members USING btree (company_id);


--
-- Name: idx_company_team_members_tenant_membership_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_team_members_tenant_membership_id ON public.company_team_members USING btree (tenant_membership_id);


--
-- Name: idx_company_team_members_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_company_team_members_user_id ON public.company_team_members USING btree (user_id);


--
-- Name: idx_connections_recipient_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_connections_recipient_id ON public.connections USING btree (recipient_id);


--
-- Name: idx_connections_requester_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_connections_requester_id ON public.connections USING btree (requester_id);


--
-- Name: idx_consent_versions_consent_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_consent_versions_consent_key ON public.consent_versions USING btree (consent_key);


--
-- Name: idx_contact_submissions_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_contact_submissions_tenant_id ON public.contact_submissions USING btree (tenant_id);


--
-- Name: idx_content_approvals_creator_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_approvals_creator_id ON public.content_approvals USING btree (creator_id);


--
-- Name: idx_content_approvals_reviewer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_approvals_reviewer_id ON public.content_approvals USING btree (reviewer_id);


--
-- Name: idx_content_approvals_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_approvals_status ON public.content_approvals USING btree (status);


--
-- Name: idx_content_approvals_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_approvals_tenant_id ON public.content_approvals USING btree (tenant_id);


--
-- Name: idx_content_moderation_entity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_entity ON public.content_moderation USING btree (entity_type, entity_id);


--
-- Name: idx_content_moderation_reported_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_reported_by ON public.content_moderation USING btree (reported_by);


--
-- Name: idx_content_moderation_reviewed_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_reviewed_by ON public.content_moderation USING btree (reviewed_by);


--
-- Name: idx_content_moderation_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_tenant_id ON public.content_moderation USING btree (tenant_id);


--
-- Name: idx_content_moderation_tenant_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_content_moderation_tenant_status ON public.content_moderation USING btree (tenant_id, status);


--
-- Name: idx_conversation_members_conversation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_conversation_members_conversation_id ON public.conversation_members USING btree (conversation_id);


--
-- Name: idx_conversation_members_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_conversation_members_user_id ON public.conversation_members USING btree (user_id);


--
-- Name: idx_conversation_participants_conversation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_conversation_participants_conversation_id ON public.conversation_participants USING btree (conversation_id);


--
-- Name: idx_conversation_participants_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_conversation_participants_user_id ON public.conversation_participants USING btree (user_id);


--
-- Name: idx_conversations_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_conversations_created_by ON public.conversations USING btree (created_by);


--
-- Name: idx_conversations_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_conversations_tenant_id ON public.conversations USING btree (tenant_id);


--
-- Name: idx_csv_import_history_import_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_csv_import_history_import_batch_id ON public.csv_import_history USING btree (import_batch_id);


--
-- Name: idx_csv_import_history_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_csv_import_history_tenant_id ON public.csv_import_history USING btree (tenant_id);


--
-- Name: idx_csv_import_history_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_csv_import_history_user_id ON public.csv_import_history USING btree (user_id, created_at DESC);


--
-- Name: idx_csv_import_history_user_id_fk; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_csv_import_history_user_id_fk ON public.csv_import_history USING btree (user_id);


--
-- Name: idx_data_subject_requests_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_data_subject_requests_user_id ON public.data_subject_requests USING btree (user_id);


--
-- Name: idx_data_validation_runs_run_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_data_validation_runs_run_by ON public.data_validation_runs USING btree (run_by);


--
-- Name: idx_degree_programs_degree_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_degree_programs_degree_id ON public.degree_programs USING btree (degree_id);


--
-- Name: idx_departments_parent; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_departments_parent ON public.departments USING btree (parent_department_id);


--
-- Name: idx_departments_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_departments_tenant_id ON public.departments USING btree (tenant_id);


--
-- Name: idx_dm_messages_sender_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dm_messages_sender_id ON public.dm_messages USING btree (sender_id);


--
-- Name: idx_dm_messages_sent_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dm_messages_sent_at ON public.dm_messages USING btree (sent_at DESC);


--
-- Name: idx_dm_messages_thread_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dm_messages_thread_id ON public.dm_messages USING btree (dm_thread_id);


--
-- Name: idx_dm_participants_thread_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dm_participants_thread_id ON public.dm_participants USING btree (dm_thread_id);


--
-- Name: idx_dm_participants_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dm_participants_user_id ON public.dm_participants USING btree (user_id);


--
-- Name: idx_dm_threads_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dm_threads_created_by ON public.dm_threads USING btree (created_by);


--
-- Name: idx_dm_threads_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_dm_threads_tenant_id ON public.dm_threads USING btree (tenant_id);


--
-- Name: idx_education_history_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_education_history_profile_id ON public.education_history USING btree (profile_id);


--
-- Name: idx_email_preferences_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_preferences_user_id ON public.email_preferences USING btree (user_id);


--
-- Name: idx_email_template_versions_template_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_template_versions_template_id ON public.email_template_versions USING btree (email_template_id);


--
-- Name: idx_email_templates_category; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_templates_category ON public.email_templates USING btree (category);


--
-- Name: idx_employer_pipeline_stages_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_employer_pipeline_stages_created_by ON public.employer_pipeline_stages USING btree (created_by);


--
-- Name: idx_employer_pipeline_stages_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_employer_pipeline_stages_tenant_id ON public.employer_pipeline_stages USING btree (tenant_id);


--
-- Name: idx_event_attendees_checked_in_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_attendees_checked_in_by ON public.event_attendees USING btree (checked_in_by);


--
-- Name: idx_event_attendees_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_attendees_event_id ON public.event_attendees USING btree (event_id);


--
-- Name: idx_event_attendees_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_attendees_user_id ON public.event_attendees USING btree (user_id);


--
-- Name: idx_event_feedback_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_feedback_event_id ON public.event_feedback USING btree (event_id);


--
-- Name: idx_event_feedback_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_feedback_user_id ON public.event_feedback USING btree (user_id);


--
-- Name: idx_event_groups_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_groups_event_id ON public.event_groups USING btree (event_id);


--
-- Name: idx_event_groups_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_groups_group_id ON public.event_groups USING btree (group_id);


--
-- Name: idx_event_groups_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_groups_tenant_id ON public.event_groups USING btree (tenant_id);


--
-- Name: idx_event_payment_records_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_payment_records_event_id ON public.event_payment_records USING btree (event_id);


--
-- Name: idx_event_payment_records_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_payment_records_user_id ON public.event_payment_records USING btree (user_id);


--
-- Name: idx_event_payment_settings_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_payment_settings_event_id ON public.event_payment_settings USING btree (event_id);


--
-- Name: idx_event_payment_settings_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_payment_settings_tenant_id ON public.event_payment_settings USING btree (tenant_id);


--
-- Name: idx_event_rsvps_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_rsvps_event_id ON public.event_rsvps USING btree (event_id);


--
-- Name: idx_event_rsvps_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_event_rsvps_user_id ON public.event_rsvps USING btree (user_id);


--
-- Name: idx_events_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_created_by ON public.events USING btree (created_by);


--
-- Name: idx_events_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_group_id ON public.events USING btree (group_id);


--
-- Name: idx_events_organizer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_organizer_id ON public.events USING btree (organizer_id);


--
-- Name: idx_events_reviewed_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_reviewed_by ON public.events USING btree (reviewed_by);


--
-- Name: idx_events_start_date; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_start_date ON public.events USING btree (start_date);


--
-- Name: idx_events_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_status ON public.events USING btree (status);


--
-- Name: idx_events_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_tenant_id ON public.events USING btree (tenant_id);


--
-- Name: idx_events_updated_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_events_updated_by ON public.events USING btree (updated_by);


--
-- Name: idx_export_requests_approved_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_export_requests_approved_by ON public.export_requests USING btree (approved_by);


--
-- Name: idx_export_requests_requester_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_export_requests_requester_id ON public.export_requests USING btree (requester_id);


--
-- Name: idx_feature_dependencies_child; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_feature_dependencies_child ON public.feature_dependencies USING btree (child_feature_id);


--
-- Name: idx_feature_dependencies_parent; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_feature_dependencies_parent ON public.feature_dependencies USING btree (parent_feature_id);


--
-- Name: idx_feature_flags_enabled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_feature_flags_enabled ON public.feature_flags USING btree (enabled);


--
-- Name: idx_feature_permission_requirements_feature_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_feature_permission_requirements_feature_id ON public.feature_permission_requirements USING btree (feature_id);


--
-- Name: idx_feature_permission_requirements_permission_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_feature_permission_requirements_permission_id ON public.feature_permission_requirements USING btree (permission_id);


--
-- Name: idx_group_audit_log_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_audit_log_actor_id ON public.group_audit_log USING btree (actor_id);


--
-- Name: idx_group_audit_log_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_audit_log_group_id ON public.group_audit_log USING btree (group_id);


--
-- Name: idx_group_audit_log_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_audit_log_tenant_id ON public.group_audit_log USING btree (tenant_id);


--
-- Name: idx_group_campaigns_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_campaigns_created_by ON public.group_campaigns USING btree (created_by);


--
-- Name: idx_group_campaigns_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_campaigns_group_id ON public.group_campaigns USING btree (group_id);


--
-- Name: idx_group_campaigns_reviewed_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_campaigns_reviewed_by ON public.group_campaigns USING btree (reviewed_by);


--
-- Name: idx_group_campaigns_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_campaigns_status ON public.group_campaigns USING btree (status);


--
-- Name: idx_group_campaigns_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_campaigns_tenant_id ON public.group_campaigns USING btree (tenant_id);


--
-- Name: idx_group_comments_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_comments_author_id ON public.group_comments USING btree (author_id);


--
-- Name: idx_group_comments_parent; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_comments_parent ON public.group_comments USING btree (parent_comment_id);


--
-- Name: idx_group_comments_post_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_comments_post_id ON public.group_comments USING btree (post_id);


--
-- Name: idx_group_document_pins_document_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_document_pins_document_id ON public.group_document_pins USING btree (document_id);


--
-- Name: idx_group_document_pins_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_document_pins_group_id ON public.group_document_pins USING btree (group_id);


--
-- Name: idx_group_document_pins_pinned_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_document_pins_pinned_by ON public.group_document_pins USING btree (pinned_by);


--
-- Name: idx_group_documents_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_documents_created_by ON public.group_documents USING btree (created_by);


--
-- Name: idx_group_documents_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_documents_group_id ON public.group_documents USING btree (group_id);


--
-- Name: idx_group_invitations_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_invitations_group_id ON public.group_invitations USING btree (group_id);


--
-- Name: idx_group_invitations_invited_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_invitations_invited_by ON public.group_invitations USING btree (invited_by);


--
-- Name: idx_group_members_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_members_group_id ON public.group_members USING btree (group_id);


--
-- Name: idx_group_members_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_members_user_id ON public.group_members USING btree (user_id);


--
-- Name: idx_group_memberships_approved_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_memberships_approved_by ON public.group_memberships USING btree (approved_by);


--
-- Name: idx_group_memberships_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_memberships_group_id ON public.group_memberships USING btree (group_id);


--
-- Name: idx_group_memberships_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_memberships_user_id ON public.group_memberships USING btree (user_id);


--
-- Name: idx_group_poll_options_poll_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_poll_options_poll_id ON public.group_poll_options USING btree (poll_id);


--
-- Name: idx_group_poll_options_position; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_poll_options_position ON public.group_poll_options USING btree ("position");


--
-- Name: idx_group_poll_votes_option_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_poll_votes_option_id ON public.group_poll_votes USING btree (option_id);


--
-- Name: idx_group_poll_votes_poll_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_poll_votes_poll_id ON public.group_poll_votes USING btree (poll_id);


--
-- Name: idx_group_poll_votes_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_poll_votes_user_id ON public.group_poll_votes USING btree (user_id);


--
-- Name: idx_group_poll_votes_voter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_poll_votes_voter_id ON public.group_poll_votes USING btree (voter_id);


--
-- Name: idx_group_polls_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_polls_author_id ON public.group_polls USING btree (author_id);


--
-- Name: idx_group_polls_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_polls_created_by ON public.group_polls USING btree (created_by);


--
-- Name: idx_group_polls_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_polls_group_id ON public.group_polls USING btree (group_id);


--
-- Name: idx_group_post_reactions_post_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_post_reactions_post_id ON public.group_post_reactions USING btree (post_id);


--
-- Name: idx_group_post_reactions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_post_reactions_user_id ON public.group_post_reactions USING btree (user_id);


--
-- Name: idx_group_post_reports_post_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_post_reports_post_id ON public.group_post_reports USING btree (post_id);


--
-- Name: idx_group_post_reports_reporter_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_post_reports_reporter_id ON public.group_post_reports USING btree (reporter_id);


--
-- Name: idx_group_post_reports_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_post_reports_status ON public.group_post_reports USING btree (status);


--
-- Name: idx_group_posts_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_posts_author_id ON public.group_posts USING btree (author_id);


--
-- Name: idx_group_posts_group_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_posts_group_created ON public.group_posts USING btree (group_id, created_at DESC);


--
-- Name: idx_group_posts_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_posts_group_id ON public.group_posts USING btree (group_id);


--
-- Name: idx_group_posts_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_posts_parent_id ON public.group_posts USING btree (parent_post_id);


--
-- Name: idx_group_posts_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_posts_user_id ON public.group_posts USING btree (user_id);


--
-- Name: idx_group_resources_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_resources_created_by ON public.group_resources USING btree (created_by);


--
-- Name: idx_group_resources_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_resources_group_id ON public.group_resources USING btree (group_id);


--
-- Name: idx_group_resources_uploaded_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_group_resources_uploaded_by ON public.group_resources USING btree (uploaded_by);


--
-- Name: idx_groups_approved_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_groups_approved_by ON public.groups USING btree (approved_by);


--
-- Name: idx_groups_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_groups_created_by ON public.groups USING btree (created_by);


--
-- Name: idx_groups_is_archived; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_groups_is_archived ON public.groups USING btree (is_archived);


--
-- Name: idx_groups_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_groups_tenant_id ON public.groups USING btree (tenant_id);


--
-- Name: idx_groups_visibility; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_groups_visibility ON public.groups USING btree (visibility);


--
-- Name: idx_import_batch_rows_import_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_import_batch_rows_import_batch_id ON public.import_batch_rows USING btree (import_batch_id);


--
-- Name: idx_import_batch_rows_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_import_batch_rows_status ON public.import_batch_rows USING btree (status);


--
-- Name: idx_import_batches_initiated_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_import_batches_initiated_by ON public.import_batches USING btree (initiated_by);


--
-- Name: idx_import_batches_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_import_batches_tenant_id ON public.import_batches USING btree (tenant_id);


--
-- Name: idx_import_batches_tenant_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_import_batches_tenant_status ON public.import_batches USING btree (tenant_id, status);


--
-- Name: idx_invitations_accepted_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invitations_accepted_by ON public.invitations USING btree (accepted_by);


--
-- Name: idx_invitations_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invitations_email ON public.invitations USING btree (email);


--
-- Name: idx_invitations_invited_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invitations_invited_by ON public.invitations USING btree (invited_by);


--
-- Name: idx_invitations_revoked_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invitations_revoked_by ON public.invitations USING btree (revoked_by);


--
-- Name: idx_invitations_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invitations_tenant_id ON public.invitations USING btree (tenant_id);


--
-- Name: idx_invitations_tenant_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invitations_tenant_status ON public.invitations USING btree (tenant_id, status);


--
-- Name: idx_job_alert_matches_alert_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_alert_matches_alert_id ON public.job_alert_matches USING btree (job_alert_id);


--
-- Name: idx_job_alert_matches_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_alert_matches_job_id ON public.job_alert_matches USING btree (job_id);


--
-- Name: idx_job_alerts_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_alerts_profile_id ON public.job_alerts USING btree (student_placement_profile_id);


--
-- Name: idx_job_applications_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_applications_job_id ON public.job_applications USING btree (job_id);


--
-- Name: idx_job_applications_stage_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_applications_stage_id ON public.job_applications USING btree (current_stage_id);


--
-- Name: idx_job_applications_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_applications_status ON public.job_applications USING btree (status);


--
-- Name: idx_job_applications_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_applications_user_id ON public.job_applications USING btree (user_id);


--
-- Name: idx_job_bookmarks_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_bookmarks_job_id ON public.job_bookmarks USING btree (job_id);


--
-- Name: idx_job_bookmarks_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_bookmarks_user_id ON public.job_bookmarks USING btree (user_id);


--
-- Name: idx_job_offer_responses_offer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_offer_responses_offer_id ON public.job_offer_responses USING btree (offer_letter_id);


--
-- Name: idx_job_offer_responses_responded_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_job_offer_responses_responded_by ON public.job_offer_responses USING btree (responded_by);


--
-- Name: idx_jobs_archived_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_archived_by ON public.jobs USING btree (archived_by);


--
-- Name: idx_jobs_co_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_co_owner_id ON public.jobs USING btree (co_owner_id);


--
-- Name: idx_jobs_company_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_company_id ON public.jobs USING btree (company_id);


--
-- Name: idx_jobs_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_created_by ON public.jobs USING btree (created_by);


--
-- Name: idx_jobs_employer_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_employer_owner_id ON public.jobs USING btree (employer_owner_id);


--
-- Name: idx_jobs_job_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_job_type ON public.jobs USING btree (job_type);


--
-- Name: idx_jobs_placement_drive_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_placement_drive_id ON public.jobs USING btree (placement_drive_id);


--
-- Name: idx_jobs_published_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_published_at ON public.jobs USING btree (published_at DESC);


--
-- Name: idx_jobs_reviewed_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_reviewed_by ON public.jobs USING btree (reviewed_by);


--
-- Name: idx_jobs_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_status ON public.jobs USING btree (status);


--
-- Name: idx_jobs_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_tenant_id ON public.jobs USING btree (tenant_id);


--
-- Name: idx_jobs_updated_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_jobs_updated_by ON public.jobs USING btree (updated_by);


--
-- Name: idx_mentee_profiles_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentee_profiles_tenant_id ON public.mentee_profiles USING btree (tenant_id);


--
-- Name: idx_mentee_profiles_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentee_profiles_user_id ON public.mentee_profiles USING btree (user_id);


--
-- Name: idx_mentees_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentees_tenant_id ON public.mentees USING btree (tenant_id);


--
-- Name: idx_mentees_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentees_user_id ON public.mentees USING btree (user_id);


--
-- Name: idx_mentor_availability_mentor_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentor_availability_mentor_profile_id ON public.mentor_availability USING btree (mentor_profile_id);


--
-- Name: idx_mentor_calendar_auth_mentor_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentor_calendar_auth_mentor_profile_id ON public.mentor_calendar_auth USING btree (mentor_profile_id);


--
-- Name: idx_mentor_profiles_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentor_profiles_tenant_id ON public.mentor_profiles USING btree (tenant_id);


--
-- Name: idx_mentor_profiles_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentor_profiles_user_id ON public.mentor_profiles USING btree (user_id);


--
-- Name: idx_mentors_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentors_status ON public.mentors USING btree (status);


--
-- Name: idx_mentors_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentors_tenant_id ON public.mentors USING btree (tenant_id);


--
-- Name: idx_mentors_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentors_user_id ON public.mentors USING btree (user_id);


--
-- Name: idx_mentorship_appointments_relationship_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_appointments_relationship_id ON public.mentorship_appointments USING btree (relationship_id);


--
-- Name: idx_mentorship_feedback_from_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_feedback_from_user ON public.mentorship_feedback USING btree (from_user_id);


--
-- Name: idx_mentorship_feedback_relationship_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_feedback_relationship_id ON public.mentorship_feedback USING btree (relationship_id);


--
-- Name: idx_mentorship_feedback_to_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_feedback_to_user ON public.mentorship_feedback USING btree (to_user_id);


--
-- Name: idx_mentorship_goals_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_goals_created_by ON public.mentorship_goals USING btree (created_by);


--
-- Name: idx_mentorship_goals_relationship_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_goals_relationship_id ON public.mentorship_goals USING btree (relationship_id);


--
-- Name: idx_mentorship_messages_relationship_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_messages_relationship_id ON public.mentorship_messages USING btree (relationship_id);


--
-- Name: idx_mentorship_messages_sender_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_messages_sender_id ON public.mentorship_messages USING btree (sender_id);


--
-- Name: idx_mentorship_plans_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_plans_created_by ON public.mentorship_plans USING btree (created_by);


--
-- Name: idx_mentorship_plans_relationship_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_plans_relationship_id ON public.mentorship_plans USING btree (relationship_id);


--
-- Name: idx_mentorship_programs_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_programs_created_by ON public.mentorship_programs USING btree (created_by);


--
-- Name: idx_mentorship_programs_program_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_programs_program_id ON public.mentorship_programs USING btree (program_id);


--
-- Name: idx_mentorship_programs_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_programs_status ON public.mentorship_programs USING btree (status);


--
-- Name: idx_mentorship_programs_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_programs_tenant_id ON public.mentorship_programs USING btree (tenant_id);


--
-- Name: idx_mentorship_progress_goal_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_progress_goal_id ON public.mentorship_progress USING btree (goal_id);


--
-- Name: idx_mentorship_relationships_mentorship_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_relationships_mentorship_id ON public.mentorship_relationships USING btree (mentorship_id);


--
-- Name: idx_mentorship_requests_mentee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_requests_mentee_id ON public.mentorship_requests USING btree (mentee_id);


--
-- Name: idx_mentorship_requests_mentor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_requests_mentor_id ON public.mentorship_requests USING btree (mentor_id);


--
-- Name: idx_mentorship_requests_program_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_requests_program_id ON public.mentorship_requests USING btree (mentorship_program_id);


--
-- Name: idx_mentorship_requests_requested_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_requests_requested_user ON public.mentorship_requests USING btree (requested_user_id);


--
-- Name: idx_mentorship_requests_requester; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_requests_requester ON public.mentorship_requests USING btree (requester_id);


--
-- Name: idx_mentorship_requests_responded_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_requests_responded_by ON public.mentorship_requests USING btree (responded_by);


--
-- Name: idx_mentorship_requests_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_requests_tenant_id ON public.mentorship_requests USING btree (tenant_id);


--
-- Name: idx_mentorship_session_feedback_from_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_session_feedback_from_user ON public.mentorship_session_feedback USING btree (from_user_id);


--
-- Name: idx_mentorship_session_feedback_session_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_session_feedback_session_id ON public.mentorship_session_feedback USING btree (session_id);


--
-- Name: idx_mentorship_sessions_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_sessions_created_by ON public.mentorship_sessions USING btree (created_by);


--
-- Name: idx_mentorship_sessions_relationship_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_sessions_relationship_id ON public.mentorship_sessions USING btree (relationship_id);


--
-- Name: idx_mentorship_sessions_scheduled_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorship_sessions_scheduled_at ON public.mentorship_sessions USING btree (scheduled_at);


--
-- Name: idx_mentorships_mentee; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorships_mentee ON public.mentorships USING btree (mentee_id);


--
-- Name: idx_mentorships_mentor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorships_mentor ON public.mentorships USING btree (mentor_id);


--
-- Name: idx_mentorships_program_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorships_program_id ON public.mentorships USING btree (mentorship_program_id);


--
-- Name: idx_mentorships_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mentorships_status ON public.mentorships USING btree (status);


--
-- Name: idx_messages_conversation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_conversation_id ON public.messages USING btree (conversation_id);


--
-- Name: idx_messages_sender_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_sender_id ON public.messages USING btree (sender_id);


--
-- Name: idx_messages_sent_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_messages_sent_at ON public.messages USING btree (sent_at DESC);


--
-- Name: idx_module_templates_module_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_module_templates_module_key ON public.module_templates USING btree (module_key);


--
-- Name: idx_networking_group_members_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_networking_group_members_group_id ON public.networking_group_members USING btree (networking_group_id);


--
-- Name: idx_networking_group_members_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_networking_group_members_user_id ON public.networking_group_members USING btree (user_id);


--
-- Name: idx_networking_groups_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_networking_groups_created_by ON public.networking_groups USING btree (created_by);


--
-- Name: idx_networking_groups_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_networking_groups_tenant_id ON public.networking_groups USING btree (tenant_id);


--
-- Name: idx_news_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_author_id ON public.news USING btree (author_id);


--
-- Name: idx_news_categories_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_categories_tenant_id ON public.news_categories USING btree (tenant_id);


--
-- Name: idx_news_category_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_category_id ON public.news USING btree (category_id);


--
-- Name: idx_news_comments_news_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_comments_news_id ON public.news_comments USING btree (news_id);


--
-- Name: idx_news_comments_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_comments_parent_id ON public.news_comments USING btree (parent_id);


--
-- Name: idx_news_comments_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_comments_tenant_id ON public.news_comments USING btree (tenant_id);


--
-- Name: idx_news_comments_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_comments_user_id ON public.news_comments USING btree (user_id);


--
-- Name: idx_news_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_group_id ON public.news USING btree (group_id);


--
-- Name: idx_news_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_status ON public.news USING btree (status);


--
-- Name: idx_news_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_tenant_id ON public.news USING btree (tenant_id);


--
-- Name: idx_news_views_news_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_views_news_id ON public.news_views USING btree (news_id);


--
-- Name: idx_news_views_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_views_tenant_id ON public.news_views USING btree (tenant_id);


--
-- Name: idx_news_views_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_news_views_user_id ON public.news_views USING btree (user_id);


--
-- Name: idx_notification_delivery_log_notification_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_delivery_log_notification_id ON public.notification_delivery_log USING btree (notification_id);


--
-- Name: idx_notification_delivery_log_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_delivery_log_status ON public.notification_delivery_log USING btree (status);


--
-- Name: idx_notification_digest_queue_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_digest_queue_tenant_id ON public.notification_digest_queue USING btree (tenant_id);


--
-- Name: idx_notification_digest_queue_tenant_scheduled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_digest_queue_tenant_scheduled ON public.notification_digest_queue USING btree (tenant_id, scheduled_for) WHERE (processed_at IS NULL);


--
-- Name: idx_notification_digest_queue_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_digest_queue_user_id ON public.notification_digest_queue USING btree (user_id);


--
-- Name: idx_notification_digests_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_digests_tenant_id ON public.notification_digests USING btree (tenant_id);


--
-- Name: idx_notification_digests_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_digests_user_id ON public.notification_digests USING btree (user_id);


--
-- Name: idx_notification_events_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_events_created ON public.notification_events USING btree (created_at DESC);


--
-- Name: idx_notification_events_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_events_tenant_id ON public.notification_events USING btree (tenant_id);


--
-- Name: idx_notification_events_triggered_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_events_triggered_by ON public.notification_events USING btree (triggered_by);


--
-- Name: idx_notification_preferences_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_preferences_tenant_id ON public.notification_preferences USING btree (tenant_id);


--
-- Name: idx_notification_preferences_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_preferences_user_id ON public.notification_preferences USING btree (user_id);


--
-- Name: idx_notification_provider_configs_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_provider_configs_created_by ON public.notification_provider_configs USING btree (created_by);


--
-- Name: idx_notification_provider_configs_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notification_provider_configs_tenant_id ON public.notification_provider_configs USING btree (tenant_id);


--
-- Name: idx_notifications_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_status ON public.notifications USING btree (status);


--
-- Name: idx_notifications_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_tenant_id ON public.notifications USING btree (tenant_id);


--
-- Name: idx_notifications_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_id ON public.notifications USING btree (user_id);


--
-- Name: idx_notifications_user_id_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_id_created ON public.notifications USING btree (user_id, created_at DESC);


--
-- Name: idx_oauth_tokens_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oauth_tokens_user_id ON public.oauth_tokens USING btree (user_id);


--
-- Name: idx_oauth_tokens_user_provider; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_oauth_tokens_user_provider ON public.oauth_tokens USING btree (user_id, provider);


--
-- Name: idx_offer_letters_application_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_offer_letters_application_id ON public.offer_letters USING btree (job_application_id);


--
-- Name: idx_offer_letters_sent_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_offer_letters_sent_by ON public.offer_letters USING btree (sent_by);


--
-- Name: idx_package_features_feature_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_package_features_feature_id ON public.package_features USING btree (feature_id);


--
-- Name: idx_package_features_package_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_package_features_package_id ON public.package_features USING btree (package_id);


--
-- Name: idx_password_reset_tokens_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_password_reset_tokens_profile_id ON public.password_reset_tokens USING btree (profile_id);


--
-- Name: idx_payment_settings_updated_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_payment_settings_updated_by ON public.payment_settings USING btree (updated_by);


--
-- Name: idx_placement_drives_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_drives_created_by ON public.placement_drives USING btree (created_by);


--
-- Name: idx_placement_drives_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_drives_status ON public.placement_drives USING btree (status);


--
-- Name: idx_placement_drives_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_drives_tenant_id ON public.placement_drives USING btree (tenant_id);


--
-- Name: idx_placement_eligibility_overrides_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_eligibility_overrides_created_by ON public.placement_eligibility_overrides USING btree (created_by);


--
-- Name: idx_placement_eligibility_overrides_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_eligibility_overrides_profile_id ON public.placement_eligibility_overrides USING btree (student_placement_profile_id);


--
-- Name: idx_placement_eligibility_overrides_rule_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_eligibility_overrides_rule_id ON public.placement_eligibility_overrides USING btree (placement_eligibility_rule_id);


--
-- Name: idx_placement_eligibility_rules_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_eligibility_rules_created_by ON public.placement_eligibility_rules USING btree (created_by);


--
-- Name: idx_placement_eligibility_rules_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_placement_eligibility_rules_tenant_id ON public.placement_eligibility_rules USING btree (tenant_id);


--
-- Name: idx_platform_memberships_granted_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_platform_memberships_granted_by ON public.platform_memberships USING btree (granted_by);


--
-- Name: idx_platform_memberships_revoked_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_platform_memberships_revoked_by ON public.platform_memberships USING btree (revoked_by);


--
-- Name: idx_platform_memberships_user_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_platform_memberships_user_active ON public.platform_memberships USING btree (user_id, is_active);


--
-- Name: idx_platform_memberships_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_platform_memberships_user_id ON public.platform_memberships USING btree (user_id);


--
-- Name: idx_privacy_consents_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_privacy_consents_user_id ON public.privacy_consents USING btree (user_id);


--
-- Name: idx_privacy_incidents_reported_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_privacy_incidents_reported_by ON public.privacy_incidents USING btree (reported_by);


--
-- Name: idx_profile_achievements_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_achievements_profile_id ON public.profile_achievements USING btree (profile_id);


--
-- Name: idx_profile_approval_workflow_profile; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_approval_workflow_profile ON public.profile_approval_workflow USING btree (profile_id);


--
-- Name: idx_profile_approval_workflow_requested_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_approval_workflow_requested_by ON public.profile_approval_workflow USING btree (requested_by);


--
-- Name: idx_profile_approval_workflow_reviewed_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_approval_workflow_reviewed_by ON public.profile_approval_workflow USING btree (reviewed_by);


--
-- Name: idx_profile_approval_workflow_tenant; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_approval_workflow_tenant ON public.profile_approval_workflow USING btree (tenant_id);


--
-- Name: idx_profile_bookmarks_bookmarked_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_bookmarks_bookmarked_profile_id ON public.profile_bookmarks USING btree (bookmarked_profile_id);


--
-- Name: idx_profile_bookmarks_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_bookmarks_profile_id ON public.profile_bookmarks USING btree (profile_id);


--
-- Name: idx_profile_degrees_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_degrees_profile_id ON public.profile_degrees USING btree (profile_id);


--
-- Name: idx_profile_field_templates_tenant; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_field_templates_tenant ON public.profile_field_templates USING btree (tenant_id);


--
-- Name: idx_profile_field_templates_tenant_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_field_templates_tenant_key ON public.profile_field_templates USING btree (tenant_id, field_key);


--
-- Name: idx_profile_views_viewed; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_views_viewed ON public.profile_views USING btree (viewed_profile_id);


--
-- Name: idx_profile_views_viewer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profile_views_viewer ON public.profile_views USING btree (viewer_profile_id);


--
-- Name: idx_profiles_default_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profiles_default_tenant_id ON public.profiles USING btree (default_tenant_id);


--
-- Name: idx_profiles_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profiles_email ON public.profiles USING btree (email);


--
-- Name: idx_profiles_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_profiles_tenant_id ON public.profiles USING btree (tenant_id);


--
-- Name: idx_programs_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_programs_created_by ON public.programs USING btree (created_by);


--
-- Name: idx_programs_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_programs_tenant_id ON public.programs USING btree (tenant_id);


--
-- Name: idx_push_tokens_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_push_tokens_tenant_id ON public.push_tokens USING btree (tenant_id);


--
-- Name: idx_push_tokens_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_push_tokens_user_id ON public.push_tokens USING btree (user_id);


--
-- Name: idx_rate_limit_buckets_lookup; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rate_limit_buckets_lookup ON public.rate_limit_buckets USING btree (user_id, action);


--
-- Name: idx_rate_limits_tenant_action; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rate_limits_tenant_action ON public.rate_limits USING btree (tenant_id, action_code);


--
-- Name: idx_rate_limits_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rate_limits_tenant_id ON public.rate_limits USING btree (tenant_id);


--
-- Name: idx_rate_limits_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_rate_limits_user_id ON public.rate_limits USING btree (user_id);


--
-- Name: idx_resume_profiles_resume_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_resume_profiles_resume_id ON public.resume_profiles USING btree (resume_id);


--
-- Name: idx_resume_profiles_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_resume_profiles_user_id ON public.resume_profiles USING btree (user_id);


--
-- Name: idx_revoked_sessions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_revoked_sessions_user_id ON public.revoked_sessions USING btree (user_id);


--
-- Name: idx_role_permissions_permission_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_role_permissions_permission_id ON public.role_permissions USING btree (permission_id);


--
-- Name: idx_role_permissions_role_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_role_permissions_role_id ON public.role_permissions USING btree (role_id);


--
-- Name: idx_security_events_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_security_events_created_at ON public.security_events USING btree (created_at DESC);


--
-- Name: idx_security_events_event_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_security_events_event_type ON public.security_events USING btree (event_type);


--
-- Name: idx_security_events_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_security_events_tenant_id ON public.security_events USING btree (tenant_id);


--
-- Name: idx_security_events_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_security_events_user_id ON public.security_events USING btree (user_id);


--
-- Name: idx_smtp_settings_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_smtp_settings_created_by ON public.smtp_settings USING btree (created_by);


--
-- Name: idx_smtp_settings_tenant_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_smtp_settings_tenant_active ON public.smtp_settings USING btree (tenant_id, is_active);


--
-- Name: idx_smtp_settings_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_smtp_settings_tenant_id ON public.smtp_settings USING btree (tenant_id);


--
-- Name: idx_social_links_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_social_links_profile_id ON public.social_links USING btree (profile_id);


--
-- Name: idx_storage_backup_log_backup_timestamp; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_storage_backup_log_backup_timestamp ON public.storage_backup_log USING btree (backup_timestamp DESC);


--
-- Name: idx_storage_backup_log_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_storage_backup_log_tenant_id ON public.storage_backup_log USING btree (tenant_id);


--
-- Name: idx_storage_backup_summaries_backup_timestamp; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_storage_backup_summaries_backup_timestamp ON public.storage_backup_summaries USING btree (backup_timestamp DESC);


--
-- Name: idx_storage_backup_summaries_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_storage_backup_summaries_tenant_id ON public.storage_backup_summaries USING btree (tenant_id);


--
-- Name: idx_student_placement_profiles_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_student_placement_profiles_tenant_id ON public.student_placement_profiles USING btree (tenant_id);


--
-- Name: idx_student_placement_profiles_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_student_placement_profiles_user_id ON public.student_placement_profiles USING btree (user_id);


--
-- Name: idx_support_access_sessions_approved_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_access_sessions_approved_by ON public.support_access_sessions USING btree (approved_by);


--
-- Name: idx_support_access_sessions_requested_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_access_sessions_requested_by ON public.support_access_sessions USING btree (requested_by);


--
-- Name: idx_support_access_sessions_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_access_sessions_tenant_id ON public.support_access_sessions USING btree (tenant_id);


--
-- Name: idx_support_article_feedback_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_article_feedback_user_id ON public.support_article_feedback USING btree (user_id);


--
-- Name: idx_support_articles_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_articles_created_by ON public.support_articles USING btree (created_by);


--
-- Name: idx_support_articles_updated_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_articles_updated_by ON public.support_articles USING btree (updated_by);


--
-- Name: idx_support_ticket_messages_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_ticket_messages_author_id ON public.support_ticket_messages USING btree (author_id);


--
-- Name: idx_support_ticket_messages_ticket_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_ticket_messages_ticket_id ON public.support_ticket_messages USING btree (support_ticket_id);


--
-- Name: idx_support_ticket_status_history_changed_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_ticket_status_history_changed_by ON public.support_ticket_status_history USING btree (changed_by);


--
-- Name: idx_support_ticket_status_history_ticket_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_ticket_status_history_ticket_id ON public.support_ticket_status_history USING btree (ticket_id);


--
-- Name: idx_support_tickets_assignee_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_tickets_assignee_id ON public.support_tickets USING btree (assignee_id);


--
-- Name: idx_support_tickets_requester_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_tickets_requester_id ON public.support_tickets USING btree (requester_id);


--
-- Name: idx_support_tickets_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_tickets_status ON public.support_tickets USING btree (status);


--
-- Name: idx_support_tickets_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_support_tickets_tenant_id ON public.support_tickets USING btree (tenant_id);


--
-- Name: idx_telegram_verification_tokens_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telegram_verification_tokens_user_id ON public.telegram_verification_tokens USING btree (user_id);


--
-- Name: idx_template_approvals_approved_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_template_approvals_approved_by ON public.template_approvals USING btree (approved_by);


--
-- Name: idx_template_approvals_pack_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_template_approvals_pack_id ON public.template_approvals USING btree (template_pack_id);


--
-- Name: idx_template_approvals_requested_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_template_approvals_requested_by ON public.template_approvals USING btree (requested_by);


--
-- Name: idx_template_pack_items_pack_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_template_pack_items_pack_id ON public.template_pack_items USING btree (template_pack_id);


--
-- Name: idx_template_pack_items_template_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_template_pack_items_template_id ON public.template_pack_items USING btree (module_template_id);


--
-- Name: idx_tenant_customizations_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_customizations_created_by ON public.tenant_customizations USING btree (created_by);


--
-- Name: idx_tenant_customizations_record; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_customizations_record ON public.tenant_customizations USING btree (catalog_table, catalog_record_id);


--
-- Name: idx_tenant_customizations_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_customizations_tenant_id ON public.tenant_customizations USING btree (tenant_id);


--
-- Name: idx_tenant_entitlements_configured_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_entitlements_configured_by ON public.tenant_entitlements USING btree (configured_by);


--
-- Name: idx_tenant_entitlements_package_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_entitlements_package_id ON public.tenant_entitlements USING btree (package_id);


--
-- Name: idx_tenant_entitlements_tenant; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_entitlements_tenant ON public.tenant_entitlements USING btree (tenant_id);


--
-- Name: idx_tenant_feature_flags_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_feature_flags_tenant_id ON public.tenant_feature_flags USING btree (tenant_id);


--
-- Name: idx_tenant_invitations_invited_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_invitations_invited_by ON public.tenant_invitations USING btree (invited_by);


--
-- Name: idx_tenant_invitations_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_invitations_tenant_id ON public.tenant_invitations USING btree (tenant_id);


--
-- Name: idx_tenant_memberships_granted_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_memberships_granted_by ON public.tenant_memberships USING btree (granted_by);


--
-- Name: idx_tenant_memberships_revoked_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_memberships_revoked_by ON public.tenant_memberships USING btree (revoked_by);


--
-- Name: idx_tenant_memberships_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_memberships_tenant_id ON public.tenant_memberships USING btree (tenant_id);


--
-- Name: idx_tenant_memberships_tenant_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_memberships_tenant_user ON public.tenant_memberships USING btree (tenant_id, user_id);


--
-- Name: idx_tenant_memberships_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_memberships_user_id ON public.tenant_memberships USING btree (user_id);


--
-- Name: idx_tenant_module_entitlements_configured_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_module_entitlements_configured_by ON public.tenant_module_entitlements USING btree (configured_by);


--
-- Name: idx_tenant_module_entitlements_module_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_module_entitlements_module_key ON public.tenant_module_entitlements USING btree (module_key);


--
-- Name: idx_tenant_module_entitlements_tenant; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_tenant_module_entitlements_tenant ON public.tenant_module_entitlements USING btree (tenant_id);


--
-- Name: idx_user_consents_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_consents_tenant_id ON public.user_consents USING btree (tenant_id);


--
-- Name: idx_user_consents_tenant_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_consents_tenant_user ON public.user_consents USING btree (tenant_id, user_id);


--
-- Name: idx_user_consents_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_consents_user_id ON public.user_consents USING btree (user_id);


--
-- Name: idx_user_consents_user_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_consents_user_type ON public.user_consents USING btree (user_id, consent_type);


--
-- Name: idx_user_data_exports_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_data_exports_user_id ON public.user_data_exports USING btree (user_id);


--
-- Name: idx_user_resumes_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_resumes_user_id ON public.user_resumes USING btree (user_id);


--
-- Name: idx_user_warnings_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_warnings_user_id ON public.user_warnings USING btree (user_id);


--
-- Name: idx_user_warnings_warned_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_user_warnings_warned_by ON public.user_warnings USING btree (warned_by);


--
-- Name: idx_whatsapp_webhook_log_processed; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_whatsapp_webhook_log_processed ON public.whatsapp_webhook_log USING btree (processed);


--
-- Name: idx_whatsapp_webhook_log_tenant_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_whatsapp_webhook_log_tenant_id ON public.whatsapp_webhook_log USING btree (tenant_id);


--
-- Name: idx_whatsapp_webhook_log_webhook_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_whatsapp_webhook_log_webhook_event_id ON public.whatsapp_webhook_log USING btree (webhook_event_id);


--
-- Name: payment_settings_pkey; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX payment_settings_pkey ON public.payment_settings USING btree (key);


--
-- Name: ux_auth_config_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_auth_config_key ON public.auth_config USING btree (key);


--
-- Name: ux_job_portal_config_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_job_portal_config_key ON public.job_portal_config USING btree (key);


--
-- Name: ux_password_reset_tokens_token_hash; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_password_reset_tokens_token_hash ON public.password_reset_tokens USING btree (token_hash);


--
-- Name: ux_privacy_consents_user_id_consent_type; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_privacy_consents_user_id_consent_type ON public.privacy_consents USING btree (user_id, consent_type);


--
-- Name: ux_retention_policies_module; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_retention_policies_module ON public.retention_policies USING btree (module);


--
-- Name: ux_security_questions_profile_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_security_questions_profile_id ON public.security_questions USING btree (profile_id);


--
-- Name: ux_support_articles_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_support_articles_slug ON public.support_articles USING btree (slug);


--
-- Name: ux_tenant_feature_flags_tenant_id_flag_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_tenant_feature_flags_tenant_id_flag_key ON public.tenant_feature_flags USING btree (tenant_id, flag_key);


--
-- Name: ux_tenant_invitations_tenant_id_email_status; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_tenant_invitations_tenant_id_email_status ON public.tenant_invitations USING btree (tenant_id, email, status);


--
-- Name: ux_tenant_invitations_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_tenant_invitations_token ON public.tenant_invitations USING btree (token);


--
-- Name: ux_tenant_memberships_one_default; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_tenant_memberships_one_default ON public.tenant_memberships USING btree (user_id) WHERE ((is_default = true) AND (is_active = true));


--
-- Name: ux_user_2fa_settings_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX ux_user_2fa_settings_user_id ON public.user_2fa_settings USING btree (user_id);


--
-- Name: email_queue email_queue_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER email_queue_trigger AFTER INSERT ON public.email_queue FOR EACH ROW EXECUTE FUNCTION public.trigger_send_email();


--
-- Name: campaign_contributions trg_campaign_contributions_set_tenant_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_campaign_contributions_set_tenant_id BEFORE INSERT OR UPDATE ON public.campaign_contributions FOR EACH ROW EXECUTE FUNCTION public.trg_campaign_contributions_set_tenant_id();


--
-- Name: campaign_contributions trg_campaign_contributions_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_campaign_contributions_updated_at BEFORE UPDATE ON public.campaign_contributions FOR EACH ROW EXECUTE FUNCTION public.trg_campaign_contributions_updated_at();


--
-- Name: email_preferences trg_email_preferences_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_email_preferences_updated_at BEFORE UPDATE ON public.email_preferences FOR EACH ROW EXECUTE FUNCTION public.update_timestamp();


--
-- Name: email_queue trg_email_queue_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_email_queue_updated_at BEFORE UPDATE ON public.email_queue FOR EACH ROW EXECUTE FUNCTION public.update_timestamp();


--
-- Name: group_campaigns trg_group_campaigns_set_tenant_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_campaigns_set_tenant_id BEFORE INSERT OR UPDATE ON public.group_campaigns FOR EACH ROW EXECUTE FUNCTION public.trg_group_campaigns_set_tenant_id();


--
-- Name: group_campaigns trg_group_campaigns_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_campaigns_updated_at BEFORE UPDATE ON public.group_campaigns FOR EACH ROW EXECUTE FUNCTION public.trg_group_campaigns_updated_at();


--
-- Name: group_comments trg_group_comments_edited; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_comments_edited BEFORE UPDATE ON public.group_comments FOR EACH ROW EXECUTE FUNCTION public.trg_group_comments_edited();


--
-- Name: group_poll_options trg_group_poll_options_compat_sync; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_poll_options_compat_sync BEFORE INSERT OR UPDATE ON public.group_poll_options FOR EACH ROW EXECUTE FUNCTION public.trg_group_poll_options_compat_sync();


--
-- Name: group_poll_votes trg_group_poll_votes_compat_sync; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_poll_votes_compat_sync BEFORE INSERT OR UPDATE ON public.group_poll_votes FOR EACH ROW EXECUTE FUNCTION public.trg_group_poll_votes_compat_sync();


--
-- Name: group_polls trg_group_polls_compat_sync; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_polls_compat_sync BEFORE INSERT OR UPDATE ON public.group_polls FOR EACH ROW EXECUTE FUNCTION public.trg_group_polls_compat_sync();


--
-- Name: group_posts trg_group_posts_user_id_sync; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_posts_user_id_sync BEFORE INSERT OR UPDATE ON public.group_posts FOR EACH ROW EXECUTE FUNCTION public.trg_group_posts_user_id_sync();


--
-- Name: group_resources trg_group_resources_compat_sync; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_group_resources_compat_sync BEFORE INSERT OR UPDATE ON public.group_resources FOR EACH ROW EXECUTE FUNCTION public.trg_group_resources_compat_sync();


--
-- Name: email_logs trg_hard_bounce_auto_suppress; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_hard_bounce_auto_suppress AFTER INSERT OR UPDATE ON public.email_logs FOR EACH ROW EXECUTE FUNCTION public.auto_suppress_hard_bounce();


--
-- Name: mentorship_requests trg_mentorship_requests_compat; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_mentorship_requests_compat BEFORE INSERT OR UPDATE ON public.mentorship_requests FOR EACH ROW EXECUTE FUNCTION public.set_mentorship_request_compat_fields();


--
-- Name: news_comments trg_news_comments_set_tenant_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_news_comments_set_tenant_id BEFORE INSERT OR UPDATE ON public.news_comments FOR EACH ROW EXECUTE FUNCTION public.trg_set_news_child_tenant_id();


--
-- Name: news_comments trg_news_comments_tenant_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_news_comments_tenant_id BEFORE INSERT OR UPDATE ON public.news_comments FOR EACH ROW EXECUTE FUNCTION public.set_news_child_tenant_id();


--
-- Name: news_views trg_news_views_set_tenant_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_news_views_set_tenant_id BEFORE INSERT OR UPDATE ON public.news_views FOR EACH ROW EXECUTE FUNCTION public.trg_set_news_child_tenant_id();


--
-- Name: news_views trg_news_views_tenant_id; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_news_views_tenant_id BEFORE INSERT OR UPDATE ON public.news_views FOR EACH ROW EXECUTE FUNCTION public.set_news_child_tenant_id();


--
-- Name: group_post_reports trg_notify_admins_on_gpr; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_notify_admins_on_gpr AFTER INSERT ON public.group_post_reports FOR EACH ROW EXECUTE FUNCTION public.notify_admins_on_group_post_report();


--
-- Name: admin_actions admin_actions_actor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_actions
    ADD CONSTRAINT admin_actions_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.profiles(id);


--
-- Name: admin_actions admin_actions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_actions
    ADD CONSTRAINT admin_actions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: admin_analytics_audit_log admin_analytics_audit_log_admin_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_analytics_audit_log
    ADD CONSTRAINT admin_analytics_audit_log_admin_id_fkey FOREIGN KEY (admin_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: admin_analytics_audit_log admin_analytics_audit_log_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_analytics_audit_log
    ADD CONSTRAINT admin_analytics_audit_log_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE SET NULL;


--
-- Name: ai_usage_logs ai_usage_logs_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_logs
    ADD CONSTRAINT ai_usage_logs_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE SET NULL;


--
-- Name: ai_usage_logs ai_usage_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_logs
    ADD CONSTRAINT ai_usage_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: alumni_profiles alumni_profiles_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_profiles
    ADD CONSTRAINT alumni_profiles_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: alumni_profiles alumni_profiles_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alumni_profiles
    ADD CONSTRAINT alumni_profiles_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: audit_events audit_events_actor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.profiles(id);


--
-- Name: audit_events audit_events_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_events
    ADD CONSTRAINT audit_events_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: companies companies_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: companies companies_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.companies
    ADD CONSTRAINT companies_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: company_team_members company_team_members_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_team_members
    ADD CONSTRAINT company_team_members_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;


--
-- Name: company_team_members company_team_members_tenant_membership_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_team_members
    ADD CONSTRAINT company_team_members_tenant_membership_id_fkey FOREIGN KEY (tenant_membership_id) REFERENCES public.tenant_memberships(id) ON DELETE SET NULL;


--
-- Name: company_team_members company_team_members_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_team_members
    ADD CONSTRAINT company_team_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: contact_submissions contact_submissions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_submissions
    ADD CONSTRAINT contact_submissions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: content_approvals content_approvals_creator_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_approvals
    ADD CONSTRAINT content_approvals_creator_id_fkey FOREIGN KEY (creator_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: content_approvals content_approvals_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_approvals
    ADD CONSTRAINT content_approvals_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: content_approvals content_approvals_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_approvals
    ADD CONSTRAINT content_approvals_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: content_moderation content_moderation_reported_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES public.profiles(id);


--
-- Name: content_moderation content_moderation_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id);


--
-- Name: content_moderation content_moderation_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_moderation
    ADD CONSTRAINT content_moderation_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: conversation_members conversation_members_conversation_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_members
    ADD CONSTRAINT conversation_members_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;


--
-- Name: conversation_members conversation_members_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_members
    ADD CONSTRAINT conversation_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: conversation_participants conversation_participants_conversation_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;


--
-- Name: conversation_participants conversation_participants_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversation_participants
    ADD CONSTRAINT conversation_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: conversations conversations_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: conversations conversations_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conversations
    ADD CONSTRAINT conversations_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: csv_import_history csv_import_history_import_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.csv_import_history
    ADD CONSTRAINT csv_import_history_import_batch_id_fkey FOREIGN KEY (import_batch_id) REFERENCES public.import_batches(id);


--
-- Name: csv_import_history csv_import_history_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.csv_import_history
    ADD CONSTRAINT csv_import_history_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: csv_import_history csv_import_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.csv_import_history
    ADD CONSTRAINT csv_import_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: degree_programs degree_programs_degree_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.degree_programs
    ADD CONSTRAINT degree_programs_degree_id_fkey FOREIGN KEY (degree_id) REFERENCES public.degrees(id) ON DELETE CASCADE;


--
-- Name: departments departments_parent_department_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_parent_department_id_fkey FOREIGN KEY (parent_department_id) REFERENCES public.departments(id);


--
-- Name: departments departments_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: dm_messages dm_messages_dm_thread_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_messages
    ADD CONSTRAINT dm_messages_dm_thread_id_fkey FOREIGN KEY (dm_thread_id) REFERENCES public.dm_threads(id) ON DELETE CASCADE;


--
-- Name: dm_messages dm_messages_sender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_messages
    ADD CONSTRAINT dm_messages_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: dm_participants dm_participants_dm_thread_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_participants
    ADD CONSTRAINT dm_participants_dm_thread_id_fkey FOREIGN KEY (dm_thread_id) REFERENCES public.dm_threads(id) ON DELETE CASCADE;


--
-- Name: dm_participants dm_participants_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_participants
    ADD CONSTRAINT dm_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: dm_threads dm_threads_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_threads
    ADD CONSTRAINT dm_threads_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: dm_threads dm_threads_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dm_threads
    ADD CONSTRAINT dm_threads_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: education_history education_history_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.education_history
    ADD CONSTRAINT education_history_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: email_template_versions email_template_versions_email_template_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_template_versions
    ADD CONSTRAINT email_template_versions_email_template_id_fkey FOREIGN KEY (email_template_id) REFERENCES public.email_templates(id) ON DELETE CASCADE;


--
-- Name: employer_pipeline_stages employer_pipeline_stages_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employer_pipeline_stages
    ADD CONSTRAINT employer_pipeline_stages_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: employer_pipeline_stages employer_pipeline_stages_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.employer_pipeline_stages
    ADD CONSTRAINT employer_pipeline_stages_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: event_attendees event_attendees_checked_in_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_attendees
    ADD CONSTRAINT event_attendees_checked_in_by_fkey FOREIGN KEY (checked_in_by) REFERENCES public.profiles(id);


--
-- Name: event_attendees event_attendees_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_attendees
    ADD CONSTRAINT event_attendees_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.events(id) ON DELETE CASCADE;


--
-- Name: event_attendees event_attendees_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_attendees
    ADD CONSTRAINT event_attendees_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: event_feedback event_feedback_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_feedback
    ADD CONSTRAINT event_feedback_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.events(id) ON DELETE CASCADE;


--
-- Name: event_feedback event_feedback_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_feedback
    ADD CONSTRAINT event_feedback_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: event_groups event_groups_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_groups
    ADD CONSTRAINT event_groups_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.events(id) ON DELETE CASCADE;


--
-- Name: event_groups event_groups_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_groups
    ADD CONSTRAINT event_groups_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: event_groups event_groups_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_groups
    ADD CONSTRAINT event_groups_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: event_payment_records event_payment_records_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_payment_records
    ADD CONSTRAINT event_payment_records_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.events(id) ON DELETE CASCADE;


--
-- Name: event_payment_records event_payment_records_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_payment_records
    ADD CONSTRAINT event_payment_records_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: event_payment_settings event_payment_settings_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_payment_settings
    ADD CONSTRAINT event_payment_settings_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.events(id) ON DELETE CASCADE;


--
-- Name: event_payment_settings event_payment_settings_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_payment_settings
    ADD CONSTRAINT event_payment_settings_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: event_rsvps event_rsvps_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_rsvps
    ADD CONSTRAINT event_rsvps_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.events(id) ON DELETE CASCADE;


--
-- Name: event_rsvps event_rsvps_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_rsvps
    ADD CONSTRAINT event_rsvps_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: events events_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: events events_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE SET NULL;


--
-- Name: events events_organizer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_organizer_id_fkey FOREIGN KEY (organizer_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: events events_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: events events_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: events events_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: feature_dependencies feature_dependencies_child_feature_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_dependencies
    ADD CONSTRAINT feature_dependencies_child_feature_id_fkey FOREIGN KEY (child_feature_id) REFERENCES public.feature_catalog(id) ON DELETE CASCADE;


--
-- Name: feature_dependencies feature_dependencies_parent_feature_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_dependencies
    ADD CONSTRAINT feature_dependencies_parent_feature_id_fkey FOREIGN KEY (parent_feature_id) REFERENCES public.feature_catalog(id) ON DELETE CASCADE;


--
-- Name: feature_permission_requirements feature_permission_requirements_feature_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_permission_requirements
    ADD CONSTRAINT feature_permission_requirements_feature_id_fkey FOREIGN KEY (feature_id) REFERENCES public.feature_catalog(id) ON DELETE CASCADE;


--
-- Name: feature_permission_requirements feature_permission_requirements_permission_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feature_permission_requirements
    ADD CONSTRAINT feature_permission_requirements_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES public.permission_catalog(id) ON DELETE CASCADE;


--
-- Name: jobs fk_jobs_company; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT fk_jobs_company FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;


--
-- Name: jobs fk_jobs_created_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT fk_jobs_created_by FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: jobs fk_jobs_placement_drive; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT fk_jobs_placement_drive FOREIGN KEY (placement_drive_id) REFERENCES public.placement_drives(id) ON DELETE SET NULL;


--
-- Name: group_comments group_comments_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_comments
    ADD CONSTRAINT group_comments_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_comments group_comments_parent_comment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_comments
    ADD CONSTRAINT group_comments_parent_comment_id_fkey FOREIGN KEY (parent_comment_id) REFERENCES public.group_comments(id);


--
-- Name: group_comments group_comments_post_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_comments
    ADD CONSTRAINT group_comments_post_id_fkey FOREIGN KEY (post_id) REFERENCES public.group_posts(id) ON DELETE CASCADE;


--
-- Name: group_documents group_documents_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_documents
    ADD CONSTRAINT group_documents_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: group_documents group_documents_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_documents
    ADD CONSTRAINT group_documents_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: group_invitations group_invitations_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_invitations
    ADD CONSTRAINT group_invitations_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: group_invitations group_invitations_invited_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_invitations
    ADD CONSTRAINT group_invitations_invited_by_fkey FOREIGN KEY (invited_by) REFERENCES public.profiles(id);


--
-- Name: group_members group_members_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_members
    ADD CONSTRAINT group_members_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: group_members group_members_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_members
    ADD CONSTRAINT group_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_memberships group_memberships_approved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_memberships
    ADD CONSTRAINT group_memberships_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id);


--
-- Name: group_memberships group_memberships_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_memberships
    ADD CONSTRAINT group_memberships_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: group_memberships group_memberships_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_memberships
    ADD CONSTRAINT group_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_poll_options group_poll_options_poll_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_options
    ADD CONSTRAINT group_poll_options_poll_id_fkey FOREIGN KEY (poll_id) REFERENCES public.group_polls(id) ON DELETE CASCADE;


--
-- Name: group_poll_votes group_poll_votes_option_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_votes
    ADD CONSTRAINT group_poll_votes_option_id_fkey FOREIGN KEY (option_id) REFERENCES public.group_poll_options(id) ON DELETE CASCADE;


--
-- Name: group_poll_votes group_poll_votes_poll_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_votes
    ADD CONSTRAINT group_poll_votes_poll_id_fkey FOREIGN KEY (poll_id) REFERENCES public.group_polls(id) ON DELETE CASCADE;


--
-- Name: group_poll_votes group_poll_votes_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_votes
    ADD CONSTRAINT group_poll_votes_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_poll_votes group_poll_votes_voter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_poll_votes
    ADD CONSTRAINT group_poll_votes_voter_id_fkey FOREIGN KEY (voter_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: group_polls group_polls_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_polls
    ADD CONSTRAINT group_polls_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_polls group_polls_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_polls
    ADD CONSTRAINT group_polls_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: group_polls group_polls_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_polls
    ADD CONSTRAINT group_polls_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: group_post_reactions group_post_reactions_post_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_post_reactions
    ADD CONSTRAINT group_post_reactions_post_id_fkey FOREIGN KEY (post_id) REFERENCES public.group_posts(id) ON DELETE CASCADE;


--
-- Name: group_post_reactions group_post_reactions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_post_reactions
    ADD CONSTRAINT group_post_reactions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_posts group_posts_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_posts
    ADD CONSTRAINT group_posts_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_posts group_posts_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_posts
    ADD CONSTRAINT group_posts_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: group_posts group_posts_parent_post_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_posts
    ADD CONSTRAINT group_posts_parent_post_id_fkey FOREIGN KEY (parent_post_id) REFERENCES public.group_posts(id) ON DELETE CASCADE;


--
-- Name: group_posts group_posts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_posts
    ADD CONSTRAINT group_posts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: group_resources group_resources_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_resources
    ADD CONSTRAINT group_resources_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: group_resources group_resources_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_resources
    ADD CONSTRAINT group_resources_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- Name: group_resources group_resources_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.group_resources
    ADD CONSTRAINT group_resources_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: groups groups_approved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.groups
    ADD CONSTRAINT groups_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: groups groups_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.groups
    ADD CONSTRAINT groups_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: groups groups_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.groups
    ADD CONSTRAINT groups_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: import_batch_rows import_batch_rows_import_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_batch_rows
    ADD CONSTRAINT import_batch_rows_import_batch_id_fkey FOREIGN KEY (import_batch_id) REFERENCES public.import_batches(id) ON DELETE CASCADE;


--
-- Name: import_batches import_batches_initiated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_batches
    ADD CONSTRAINT import_batches_initiated_by_fkey FOREIGN KEY (initiated_by) REFERENCES public.profiles(id);


--
-- Name: import_batches import_batches_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_batches
    ADD CONSTRAINT import_batches_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: invitations invitations_accepted_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_accepted_by_fkey FOREIGN KEY (accepted_by) REFERENCES public.profiles(id);


--
-- Name: invitations invitations_invited_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_invited_by_fkey FOREIGN KEY (invited_by) REFERENCES public.profiles(id);


--
-- Name: invitations invitations_revoked_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_revoked_by_fkey FOREIGN KEY (revoked_by) REFERENCES public.profiles(id);


--
-- Name: invitations invitations_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: job_alert_matches job_alert_matches_job_alert_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_alert_matches
    ADD CONSTRAINT job_alert_matches_job_alert_id_fkey FOREIGN KEY (job_alert_id) REFERENCES public.job_alerts(id) ON DELETE CASCADE;


--
-- Name: job_alert_matches job_alert_matches_job_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_alert_matches
    ADD CONSTRAINT job_alert_matches_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.jobs(id) ON DELETE CASCADE;


--
-- Name: job_alerts job_alerts_student_placement_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_alerts
    ADD CONSTRAINT job_alerts_student_placement_profile_id_fkey FOREIGN KEY (student_placement_profile_id) REFERENCES public.student_placement_profiles(id) ON DELETE CASCADE;


--
-- Name: job_applications job_applications_current_stage_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_applications
    ADD CONSTRAINT job_applications_current_stage_id_fkey FOREIGN KEY (current_stage_id) REFERENCES public.employer_pipeline_stages(id) ON DELETE SET NULL;


--
-- Name: job_applications job_applications_job_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_applications
    ADD CONSTRAINT job_applications_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.jobs(id) ON DELETE CASCADE;


--
-- Name: job_applications job_applications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_applications
    ADD CONSTRAINT job_applications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: job_bookmarks job_bookmarks_job_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_bookmarks
    ADD CONSTRAINT job_bookmarks_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.jobs(id) ON DELETE CASCADE;


--
-- Name: job_bookmarks job_bookmarks_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_bookmarks
    ADD CONSTRAINT job_bookmarks_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: job_offer_responses job_offer_responses_offer_letter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_offer_responses
    ADD CONSTRAINT job_offer_responses_offer_letter_id_fkey FOREIGN KEY (offer_letter_id) REFERENCES public.offer_letters(id) ON DELETE CASCADE;


--
-- Name: job_offer_responses job_offer_responses_responded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.job_offer_responses
    ADD CONSTRAINT job_offer_responses_responded_by_fkey FOREIGN KEY (responded_by) REFERENCES public.profiles(id);


--
-- Name: jobs jobs_archived_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_archived_by_fkey FOREIGN KEY (archived_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: jobs jobs_co_owner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_co_owner_id_fkey FOREIGN KEY (co_owner_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: jobs jobs_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: jobs jobs_employer_owner_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_employer_owner_id_fkey FOREIGN KEY (employer_owner_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: jobs jobs_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: jobs jobs_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: jobs jobs_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.jobs
    ADD CONSTRAINT jobs_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: mentee_profiles mentee_profiles_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentee_profiles
    ADD CONSTRAINT mentee_profiles_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: mentee_profiles mentee_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentee_profiles
    ADD CONSTRAINT mentee_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentees mentees_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentees
    ADD CONSTRAINT mentees_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: mentees mentees_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentees
    ADD CONSTRAINT mentees_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentor_availability mentor_availability_mentor_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_availability
    ADD CONSTRAINT mentor_availability_mentor_profile_id_fkey FOREIGN KEY (mentor_profile_id) REFERENCES public.mentor_profiles(id) ON DELETE CASCADE;


--
-- Name: mentor_calendar_auth mentor_calendar_auth_mentor_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_calendar_auth
    ADD CONSTRAINT mentor_calendar_auth_mentor_profile_id_fkey FOREIGN KEY (mentor_profile_id) REFERENCES public.mentor_profiles(id) ON DELETE CASCADE;


--
-- Name: mentor_profiles mentor_profiles_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_profiles
    ADD CONSTRAINT mentor_profiles_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: mentor_profiles mentor_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentor_profiles
    ADD CONSTRAINT mentor_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentors mentors_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentors
    ADD CONSTRAINT mentors_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: mentors mentors_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentors
    ADD CONSTRAINT mentors_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentorship_appointments mentorship_appointments_relationship_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_appointments
    ADD CONSTRAINT mentorship_appointments_relationship_id_fkey FOREIGN KEY (relationship_id) REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE;


--
-- Name: mentorship_feedback mentorship_feedback_from_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_feedback
    ADD CONSTRAINT mentorship_feedback_from_user_id_fkey FOREIGN KEY (from_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentorship_feedback mentorship_feedback_relationship_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_feedback
    ADD CONSTRAINT mentorship_feedback_relationship_id_fkey FOREIGN KEY (relationship_id) REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE;


--
-- Name: mentorship_feedback mentorship_feedback_to_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_feedback
    ADD CONSTRAINT mentorship_feedback_to_user_id_fkey FOREIGN KEY (to_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentorship_goals mentorship_goals_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_goals
    ADD CONSTRAINT mentorship_goals_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: mentorship_goals mentorship_goals_relationship_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_goals
    ADD CONSTRAINT mentorship_goals_relationship_id_fkey FOREIGN KEY (relationship_id) REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE;


--
-- Name: mentorship_messages mentorship_messages_relationship_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_messages
    ADD CONSTRAINT mentorship_messages_relationship_id_fkey FOREIGN KEY (relationship_id) REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE;


--
-- Name: mentorship_messages mentorship_messages_sender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_messages
    ADD CONSTRAINT mentorship_messages_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentorship_plans mentorship_plans_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_plans
    ADD CONSTRAINT mentorship_plans_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: mentorship_plans mentorship_plans_relationship_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_plans
    ADD CONSTRAINT mentorship_plans_relationship_id_fkey FOREIGN KEY (relationship_id) REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE;


--
-- Name: mentorship_programs mentorship_programs_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_programs
    ADD CONSTRAINT mentorship_programs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: mentorship_programs mentorship_programs_program_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_programs
    ADD CONSTRAINT mentorship_programs_program_id_fkey FOREIGN KEY (program_id) REFERENCES public.programs(id) ON DELETE SET NULL;


--
-- Name: mentorship_programs mentorship_programs_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_programs
    ADD CONSTRAINT mentorship_programs_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: mentorship_progress mentorship_progress_goal_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_progress
    ADD CONSTRAINT mentorship_progress_goal_id_fkey FOREIGN KEY (goal_id) REFERENCES public.mentorship_goals(id) ON DELETE CASCADE;


--
-- Name: mentorship_relationships mentorship_relationships_mentorship_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_relationships
    ADD CONSTRAINT mentorship_relationships_mentorship_id_fkey FOREIGN KEY (mentorship_id) REFERENCES public.mentorships(id) ON DELETE CASCADE;


--
-- Name: mentorship_requests mentorship_requests_mentee_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_mentee_id_fkey FOREIGN KEY (mentee_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: mentorship_requests mentorship_requests_mentor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_mentor_id_fkey FOREIGN KEY (mentor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: mentorship_requests mentorship_requests_mentorship_program_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_mentorship_program_id_fkey FOREIGN KEY (mentorship_program_id) REFERENCES public.mentorship_programs(id) ON DELETE CASCADE;


--
-- Name: mentorship_requests mentorship_requests_requested_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_requested_user_id_fkey FOREIGN KEY (requested_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentorship_requests mentorship_requests_requester_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_requester_id_fkey FOREIGN KEY (requester_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentorship_requests mentorship_requests_responded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_responded_by_fkey FOREIGN KEY (responded_by) REFERENCES public.profiles(id);


--
-- Name: mentorship_requests mentorship_requests_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_requests
    ADD CONSTRAINT mentorship_requests_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: mentorship_session_feedback mentorship_session_feedback_from_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_session_feedback
    ADD CONSTRAINT mentorship_session_feedback_from_user_id_fkey FOREIGN KEY (from_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: mentorship_session_feedback mentorship_session_feedback_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_session_feedback
    ADD CONSTRAINT mentorship_session_feedback_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.mentorship_sessions(id) ON DELETE CASCADE;


--
-- Name: mentorship_sessions mentorship_sessions_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_sessions
    ADD CONSTRAINT mentorship_sessions_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: mentorship_sessions mentorship_sessions_relationship_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorship_sessions
    ADD CONSTRAINT mentorship_sessions_relationship_id_fkey FOREIGN KEY (relationship_id) REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE;


--
-- Name: mentorships mentorships_mentee_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorships
    ADD CONSTRAINT mentorships_mentee_id_fkey FOREIGN KEY (mentee_id) REFERENCES public.profiles(id);


--
-- Name: mentorships mentorships_mentor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorships
    ADD CONSTRAINT mentorships_mentor_id_fkey FOREIGN KEY (mentor_id) REFERENCES public.profiles(id);


--
-- Name: mentorships mentorships_mentorship_program_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mentorships
    ADD CONSTRAINT mentorships_mentorship_program_id_fkey FOREIGN KEY (mentorship_program_id) REFERENCES public.mentorship_programs(id) ON DELETE CASCADE;


--
-- Name: messages messages_conversation_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES public.conversations(id) ON DELETE CASCADE;


--
-- Name: messages messages_sender_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT messages_sender_id_fkey FOREIGN KEY (sender_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: module_templates module_templates_module_key_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.module_templates
    ADD CONSTRAINT module_templates_module_key_fkey FOREIGN KEY (module_key) REFERENCES public.module_catalog(module_key);


--
-- Name: networking_group_members networking_group_members_networking_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.networking_group_members
    ADD CONSTRAINT networking_group_members_networking_group_id_fkey FOREIGN KEY (networking_group_id) REFERENCES public.networking_groups(id) ON DELETE CASCADE;


--
-- Name: networking_group_members networking_group_members_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.networking_group_members
    ADD CONSTRAINT networking_group_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: networking_groups networking_groups_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.networking_groups
    ADD CONSTRAINT networking_groups_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: networking_groups networking_groups_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.networking_groups
    ADD CONSTRAINT networking_groups_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: news news_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: news_categories news_categories_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_categories
    ADD CONSTRAINT news_categories_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: news news_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.news_categories(id) ON DELETE SET NULL;


--
-- Name: news_comments news_comments_news_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_comments
    ADD CONSTRAINT news_comments_news_id_fkey FOREIGN KEY (news_id) REFERENCES public.news(id) ON DELETE CASCADE;


--
-- Name: news_comments news_comments_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_comments
    ADD CONSTRAINT news_comments_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.news_comments(id) ON DELETE CASCADE;


--
-- Name: news_comments news_comments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_comments
    ADD CONSTRAINT news_comments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: news news_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE SET NULL;


--
-- Name: news news_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: news_views news_views_news_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_views
    ADD CONSTRAINT news_views_news_id_fkey FOREIGN KEY (news_id) REFERENCES public.news(id) ON DELETE CASCADE;


--
-- Name: news_views news_views_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.news_views
    ADD CONSTRAINT news_views_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: notification_delivery_log notification_delivery_log_notification_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_delivery_log
    ADD CONSTRAINT notification_delivery_log_notification_id_fkey FOREIGN KEY (notification_id) REFERENCES public.notifications(id) ON DELETE CASCADE;


--
-- Name: notification_digest_queue notification_digest_queue_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_digest_queue
    ADD CONSTRAINT notification_digest_queue_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: notification_digest_queue notification_digest_queue_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_digest_queue
    ADD CONSTRAINT notification_digest_queue_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: notification_digests notification_digests_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_digests
    ADD CONSTRAINT notification_digests_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: notification_digests notification_digests_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_digests
    ADD CONSTRAINT notification_digests_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: notification_events notification_events_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_events
    ADD CONSTRAINT notification_events_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: notification_events notification_events_triggered_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_events
    ADD CONSTRAINT notification_events_triggered_by_fkey FOREIGN KEY (triggered_by) REFERENCES public.profiles(id);


--
-- Name: notification_preferences notification_preferences_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: notification_preferences notification_preferences_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: notification_provider_configs notification_provider_configs_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_provider_configs
    ADD CONSTRAINT notification_provider_configs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: notification_provider_configs notification_provider_configs_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_provider_configs
    ADD CONSTRAINT notification_provider_configs_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: notifications notifications_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: oauth_tokens oauth_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oauth_tokens
    ADD CONSTRAINT oauth_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: offer_letters offer_letters_job_application_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_letters
    ADD CONSTRAINT offer_letters_job_application_id_fkey FOREIGN KEY (job_application_id) REFERENCES public.job_applications(id) ON DELETE CASCADE;


--
-- Name: offer_letters offer_letters_sent_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_letters
    ADD CONSTRAINT offer_letters_sent_by_fkey FOREIGN KEY (sent_by) REFERENCES public.profiles(id);


--
-- Name: package_features package_features_feature_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.package_features
    ADD CONSTRAINT package_features_feature_id_fkey FOREIGN KEY (feature_id) REFERENCES public.feature_catalog(id) ON DELETE CASCADE;


--
-- Name: package_features package_features_package_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.package_features
    ADD CONSTRAINT package_features_package_id_fkey FOREIGN KEY (package_id) REFERENCES public.packages(id) ON DELETE CASCADE;


--
-- Name: placement_drives placement_drives_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_drives
    ADD CONSTRAINT placement_drives_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: placement_drives placement_drives_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_drives
    ADD CONSTRAINT placement_drives_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: placement_eligibility_overrides placement_eligibility_overrid_placement_eligibility_rule_i_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_overrides
    ADD CONSTRAINT placement_eligibility_overrid_placement_eligibility_rule_i_fkey FOREIGN KEY (placement_eligibility_rule_id) REFERENCES public.placement_eligibility_rules(id) ON DELETE CASCADE;


--
-- Name: placement_eligibility_overrides placement_eligibility_overrid_student_placement_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_overrides
    ADD CONSTRAINT placement_eligibility_overrid_student_placement_profile_id_fkey FOREIGN KEY (student_placement_profile_id) REFERENCES public.student_placement_profiles(id) ON DELETE CASCADE;


--
-- Name: placement_eligibility_overrides placement_eligibility_overrides_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_overrides
    ADD CONSTRAINT placement_eligibility_overrides_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: placement_eligibility_rules placement_eligibility_rules_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_rules
    ADD CONSTRAINT placement_eligibility_rules_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: placement_eligibility_rules placement_eligibility_rules_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.placement_eligibility_rules
    ADD CONSTRAINT placement_eligibility_rules_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: platform_memberships platform_memberships_granted_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_memberships
    ADD CONSTRAINT platform_memberships_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES public.profiles(id);


--
-- Name: platform_memberships platform_memberships_revoked_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_memberships
    ADD CONSTRAINT platform_memberships_revoked_by_fkey FOREIGN KEY (revoked_by) REFERENCES public.profiles(id);


--
-- Name: platform_memberships platform_memberships_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_memberships
    ADD CONSTRAINT platform_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profile_achievements profile_achievements_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_achievements
    ADD CONSTRAINT profile_achievements_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profile_approval_workflow profile_approval_workflow_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_approval_workflow
    ADD CONSTRAINT profile_approval_workflow_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profile_approval_workflow profile_approval_workflow_requested_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_approval_workflow
    ADD CONSTRAINT profile_approval_workflow_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES public.profiles(id);


--
-- Name: profile_approval_workflow profile_approval_workflow_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_approval_workflow
    ADD CONSTRAINT profile_approval_workflow_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id);


--
-- Name: profile_approval_workflow profile_approval_workflow_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_approval_workflow
    ADD CONSTRAINT profile_approval_workflow_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: profile_bookmarks profile_bookmarks_bookmarked_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_bookmarks
    ADD CONSTRAINT profile_bookmarks_bookmarked_profile_id_fkey FOREIGN KEY (bookmarked_profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profile_bookmarks profile_bookmarks_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_bookmarks
    ADD CONSTRAINT profile_bookmarks_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profile_degrees profile_degrees_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_degrees
    ADD CONSTRAINT profile_degrees_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profile_field_templates profile_field_templates_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_field_templates
    ADD CONSTRAINT profile_field_templates_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: profile_views profile_views_viewed_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_views
    ADD CONSTRAINT profile_views_viewed_profile_id_fkey FOREIGN KEY (viewed_profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profile_views profile_views_viewer_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_views
    ADD CONSTRAINT profile_views_viewer_profile_id_fkey FOREIGN KEY (viewer_profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: profiles profiles_default_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_default_tenant_id_fkey FOREIGN KEY (default_tenant_id) REFERENCES public.tenants(id);


--
-- Name: profiles profiles_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;


--
-- Name: profiles profiles_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profiles
    ADD CONSTRAINT profiles_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);


--
-- Name: programs programs_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programs
    ADD CONSTRAINT programs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: programs programs_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.programs
    ADD CONSTRAINT programs_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: push_tokens push_tokens_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.push_tokens
    ADD CONSTRAINT push_tokens_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: push_tokens push_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.push_tokens
    ADD CONSTRAINT push_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: rate_limits rate_limits_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rate_limits
    ADD CONSTRAINT rate_limits_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: rate_limits rate_limits_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rate_limits
    ADD CONSTRAINT rate_limits_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: resume_profiles resume_profiles_resume_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resume_profiles
    ADD CONSTRAINT resume_profiles_resume_id_fkey FOREIGN KEY (resume_id) REFERENCES public.user_resumes(id) ON DELETE CASCADE;


--
-- Name: resume_profiles resume_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resume_profiles
    ADD CONSTRAINT resume_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: role_permissions role_permissions_permission_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES public.permission_catalog(id) ON DELETE CASCADE;


--
-- Name: role_permissions role_permissions_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.role_permissions
    ADD CONSTRAINT role_permissions_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.role_catalog(id) ON DELETE CASCADE;


--
-- Name: security_events security_events_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.security_events
    ADD CONSTRAINT security_events_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: security_events security_events_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.security_events
    ADD CONSTRAINT security_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: security_questions security_questions_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.security_questions
    ADD CONSTRAINT security_questions_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: smtp_settings smtp_settings_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smtp_settings
    ADD CONSTRAINT smtp_settings_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;


--
-- Name: smtp_settings smtp_settings_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smtp_settings
    ADD CONSTRAINT smtp_settings_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: social_links social_links_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_links
    ADD CONSTRAINT social_links_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: storage_backup_log storage_backup_log_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.storage_backup_log
    ADD CONSTRAINT storage_backup_log_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: storage_backup_summaries storage_backup_summaries_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.storage_backup_summaries
    ADD CONSTRAINT storage_backup_summaries_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: student_placement_profiles student_placement_profiles_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.student_placement_profiles
    ADD CONSTRAINT student_placement_profiles_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: student_placement_profiles student_placement_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.student_placement_profiles
    ADD CONSTRAINT student_placement_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: support_access_sessions support_access_sessions_approved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_access_sessions
    ADD CONSTRAINT support_access_sessions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id);


--
-- Name: support_access_sessions support_access_sessions_requested_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_access_sessions
    ADD CONSTRAINT support_access_sessions_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES public.profiles(id);


--
-- Name: support_access_sessions support_access_sessions_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_access_sessions
    ADD CONSTRAINT support_access_sessions_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: support_article_feedback support_article_feedback_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_article_feedback
    ADD CONSTRAINT support_article_feedback_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: support_articles support_articles_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_articles
    ADD CONSTRAINT support_articles_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: support_articles support_articles_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_articles
    ADD CONSTRAINT support_articles_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: support_ticket_messages support_ticket_messages_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_ticket_messages
    ADD CONSTRAINT support_ticket_messages_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.profiles(id);


--
-- Name: support_ticket_messages support_ticket_messages_support_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_ticket_messages
    ADD CONSTRAINT support_ticket_messages_support_ticket_id_fkey FOREIGN KEY (support_ticket_id) REFERENCES public.support_tickets(id) ON DELETE CASCADE;


--
-- Name: support_ticket_status_history support_ticket_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_ticket_status_history
    ADD CONSTRAINT support_ticket_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: support_ticket_status_history support_ticket_status_history_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_ticket_status_history
    ADD CONSTRAINT support_ticket_status_history_ticket_id_fkey FOREIGN KEY (ticket_id) REFERENCES public.support_tickets(id) ON DELETE CASCADE;


--
-- Name: support_tickets support_tickets_assignee_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_assignee_id_fkey FOREIGN KEY (assignee_id) REFERENCES public.profiles(id);


--
-- Name: support_tickets support_tickets_requester_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_requester_id_fkey FOREIGN KEY (requester_id) REFERENCES public.profiles(id);


--
-- Name: support_tickets support_tickets_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.support_tickets
    ADD CONSTRAINT support_tickets_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: telegram_verification_tokens telegram_verification_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telegram_verification_tokens
    ADD CONSTRAINT telegram_verification_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: template_approvals template_approvals_approved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_approvals
    ADD CONSTRAINT template_approvals_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id);


--
-- Name: template_approvals template_approvals_requested_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_approvals
    ADD CONSTRAINT template_approvals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES public.profiles(id);


--
-- Name: template_approvals template_approvals_template_pack_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_approvals
    ADD CONSTRAINT template_approvals_template_pack_id_fkey FOREIGN KEY (template_pack_id) REFERENCES public.template_packs(id) ON DELETE CASCADE;


--
-- Name: template_pack_items template_pack_items_module_template_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_pack_items
    ADD CONSTRAINT template_pack_items_module_template_id_fkey FOREIGN KEY (module_template_id) REFERENCES public.module_templates(id) ON DELETE CASCADE;


--
-- Name: template_pack_items template_pack_items_template_pack_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.template_pack_items
    ADD CONSTRAINT template_pack_items_template_pack_id_fkey FOREIGN KEY (template_pack_id) REFERENCES public.template_packs(id) ON DELETE CASCADE;


--
-- Name: tenant_customizations tenant_customizations_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_customizations
    ADD CONSTRAINT tenant_customizations_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);


--
-- Name: tenant_customizations tenant_customizations_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_customizations
    ADD CONSTRAINT tenant_customizations_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: tenant_entitlements tenant_entitlements_configured_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_entitlements
    ADD CONSTRAINT tenant_entitlements_configured_by_fkey FOREIGN KEY (configured_by) REFERENCES public.profiles(id);


--
-- Name: tenant_entitlements tenant_entitlements_package_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_entitlements
    ADD CONSTRAINT tenant_entitlements_package_id_fkey FOREIGN KEY (package_id) REFERENCES public.packages(id);


--
-- Name: tenant_entitlements tenant_entitlements_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_entitlements
    ADD CONSTRAINT tenant_entitlements_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: tenant_feature_flags tenant_feature_flags_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_feature_flags
    ADD CONSTRAINT tenant_feature_flags_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: tenant_invitations tenant_invitations_invited_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_invitations
    ADD CONSTRAINT tenant_invitations_invited_by_fkey FOREIGN KEY (invited_by) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: tenant_invitations tenant_invitations_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_invitations
    ADD CONSTRAINT tenant_invitations_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: tenant_memberships tenant_memberships_granted_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES public.profiles(id);


--
-- Name: tenant_memberships tenant_memberships_revoked_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_revoked_by_fkey FOREIGN KEY (revoked_by) REFERENCES public.profiles(id);


--
-- Name: tenant_memberships tenant_memberships_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: tenant_memberships tenant_memberships_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_memberships
    ADD CONSTRAINT tenant_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: tenant_module_entitlements tenant_module_entitlements_configured_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_module_entitlements
    ADD CONSTRAINT tenant_module_entitlements_configured_by_fkey FOREIGN KEY (configured_by) REFERENCES public.profiles(id);


--
-- Name: tenant_module_entitlements tenant_module_entitlements_module_key_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_module_entitlements
    ADD CONSTRAINT tenant_module_entitlements_module_key_fkey FOREIGN KEY (module_key) REFERENCES public.module_catalog(module_key);


--
-- Name: tenant_module_entitlements tenant_module_entitlements_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tenant_module_entitlements
    ADD CONSTRAINT tenant_module_entitlements_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: user_2fa_settings user_2fa_settings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_2fa_settings
    ADD CONSTRAINT user_2fa_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_consents user_consents_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT user_consents_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: user_consents user_consents_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_consents
    ADD CONSTRAINT user_consents_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_data_exports user_data_exports_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_data_exports
    ADD CONSTRAINT user_data_exports_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_resumes user_resumes_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_resumes
    ADD CONSTRAINT user_resumes_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_warnings user_warnings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_warnings
    ADD CONSTRAINT user_warnings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: user_warnings user_warnings_warned_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_warnings
    ADD CONSTRAINT user_warnings_warned_by_fkey FOREIGN KEY (warned_by) REFERENCES public.profiles(id) ON DELETE CASCADE;


--
-- Name: whatsapp_webhook_log whatsapp_webhook_log_tenant_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.whatsapp_webhook_log
    ADD CONSTRAINT whatsapp_webhook_log_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;


--
-- Name: account_deletion_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.account_deletion_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: account_deletion_requests account_deletion_requests_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY account_deletion_requests_service_all ON public.account_deletion_requests TO service_role USING (true) WITH CHECK (true);


--
-- Name: account_deletion_requests account_deletion_requests_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY account_deletion_requests_user_all ON public.account_deletion_requests TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: achievements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.achievements ENABLE ROW LEVEL SECURITY;

--
-- Name: achievements achievements_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY achievements_service_all ON public.achievements TO service_role USING (true) WITH CHECK (true);


--
-- Name: achievements achievements_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY achievements_user_all ON public.achievements TO authenticated USING ((profile_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((profile_id = ( SELECT auth.uid() AS uid)));


--
-- Name: activity_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.activity_log ENABLE ROW LEVEL SECURITY;

--
-- Name: activity_log activity_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY activity_log_service_all ON public.activity_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: activity_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: activity_logs activity_logs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY activity_logs_service_all ON public.activity_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: admin_actions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.admin_actions ENABLE ROW LEVEL SECURITY;

--
-- Name: admin_actions admin_actions_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_actions_insert ON public.admin_actions FOR INSERT TO authenticated WITH CHECK (((actor_id = ( SELECT auth.uid() AS uid)) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))));


--
-- Name: admin_actions admin_actions_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_actions_select ON public.admin_actions FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR (actor_id = ( SELECT auth.uid() AS uid))));


--
-- Name: admin_analytics_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.admin_analytics_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: admin_analytics_audit_log admin_analytics_audit_log_insert_service; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_analytics_audit_log_insert_service ON public.admin_analytics_audit_log FOR INSERT TO service_role WITH CHECK (true);


--
-- Name: admin_analytics_audit_log admin_analytics_audit_log_manage_service; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_analytics_audit_log_manage_service ON public.admin_analytics_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: admin_analytics_audit_log admin_analytics_audit_log_read_own_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_analytics_audit_log_read_own_or_admin ON public.admin_analytics_audit_log FOR SELECT TO authenticated USING (((admin_id = ( SELECT auth.uid() AS uid)) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: admin_deletion_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.admin_deletion_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: admin_deletion_audit_log admin_deletion_audit_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_deletion_audit_log_service_all ON public.admin_deletion_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: admin_impersonation_sessions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.admin_impersonation_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: admin_impersonation_sessions admin_impersonation_sessions_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_impersonation_sessions_service_all ON public.admin_impersonation_sessions TO service_role USING (true) WITH CHECK (true);


--
-- Name: admin_invalid_degree_programs_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.admin_invalid_degree_programs_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: admin_invalid_degree_programs_audit admin_invalid_degree_programs_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_invalid_degree_programs_audit_service_all ON public.admin_invalid_degree_programs_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: admin_narratives; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.admin_narratives ENABLE ROW LEVEL SECURITY;

--
-- Name: admin_narratives admin_narratives_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_narratives_service_all ON public.admin_narratives TO service_role USING (true) WITH CHECK (true);


--
-- Name: admin_notifications; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.admin_notifications ENABLE ROW LEVEL SECURITY;

--
-- Name: admin_notifications admin_notifications_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY admin_notifications_service_all ON public.admin_notifications TO service_role USING (true) WITH CHECK (true);


--
-- Name: ai_usage_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ai_usage_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: ai_usage_logs ai_usage_logs_insert_service; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY ai_usage_logs_insert_service ON public.ai_usage_logs FOR INSERT TO service_role WITH CHECK (true);


--
-- Name: ai_usage_logs ai_usage_logs_manage_service; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY ai_usage_logs_manage_service ON public.ai_usage_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: ai_usage_logs ai_usage_logs_read_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY ai_usage_logs_read_own ON public.ai_usage_logs FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: alert_transition_suggestions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.alert_transition_suggestions ENABLE ROW LEVEL SECURITY;

--
-- Name: alert_transition_suggestions alert_transition_suggestions_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alert_transition_suggestions_service_all ON public.alert_transition_suggestions TO service_role USING (true) WITH CHECK (true);


--
-- Name: alumni_giving_audit_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.alumni_giving_audit_events ENABLE ROW LEVEL SECURITY;

--
-- Name: alumni_giving_audit_events alumni_giving_audit_events_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_giving_audit_events_service_all ON public.alumni_giving_audit_events TO service_role USING (true) WITH CHECK (true);


--
-- Name: alumni_giving_contributions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.alumni_giving_contributions ENABLE ROW LEVEL SECURITY;

--
-- Name: alumni_giving_contributions alumni_giving_contributions_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_giving_contributions_service_all ON public.alumni_giving_contributions TO service_role USING (true) WITH CHECK (true);


--
-- Name: alumni_giving_contributions alumni_giving_contributions_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_giving_contributions_user_all ON public.alumni_giving_contributions TO authenticated USING ((contributor_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((contributor_id = ( SELECT auth.uid() AS uid)));


--
-- Name: alumni_giving_item_links; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.alumni_giving_item_links ENABLE ROW LEVEL SECURITY;

--
-- Name: alumni_giving_item_links alumni_giving_item_links_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_giving_item_links_service_all ON public.alumni_giving_item_links TO service_role USING (true) WITH CHECK (true);


--
-- Name: alumni_giving_items; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.alumni_giving_items ENABLE ROW LEVEL SECURITY;

--
-- Name: alumni_giving_items alumni_giving_items_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_giving_items_service_all ON public.alumni_giving_items TO service_role USING (true) WITH CHECK (true);


--
-- Name: alumni_giving_items alumni_giving_items_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_giving_items_user_all ON public.alumni_giving_items TO authenticated USING ((created_by = ( SELECT auth.uid() AS uid))) WITH CHECK ((created_by = ( SELECT auth.uid() AS uid)));


--
-- Name: alumni_profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.alumni_profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: alumni_profiles alumni_profiles_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_profiles_select ON public.alumni_profiles FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'alumni_directory'::text) AND ((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR ((is_public = true) AND public.fc_tenant_visible(public._profile_tenant_id(profile_id))) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: alumni_profiles alumni_profiles_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_profiles_write ON public.alumni_profiles TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'alumni_directory'::text) AND ((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'alumni_directory'::text) AND ((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: alumni_referrals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.alumni_referrals ENABLE ROW LEVEL SECURITY;

--
-- Name: alumni_referrals alumni_referrals_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_referrals_insert_own ON public.alumni_referrals FOR INSERT TO authenticated WITH CHECK ((shared_by_profile_id = ( SELECT auth.uid() AS uid)));


--
-- Name: alumni_referrals alumni_referrals_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_referrals_select_own ON public.alumni_referrals FOR SELECT TO authenticated USING (((shared_by_profile_id = ( SELECT auth.uid() AS uid)) OR (applicant_id = ( SELECT auth.uid() AS uid))));


--
-- Name: alumni_referrals alumni_referrals_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_referrals_service_all ON public.alumni_referrals TO service_role USING (true) WITH CHECK (true);


--
-- Name: alumni_referrals alumni_referrals_update_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY alumni_referrals_update_own ON public.alumni_referrals FOR UPDATE TO authenticated USING (((shared_by_profile_id = ( SELECT auth.uid() AS uid)) OR (applicant_id = ( SELECT auth.uid() AS uid)))) WITH CHECK (((shared_by_profile_id = ( SELECT auth.uid() AS uid)) OR (applicant_id = ( SELECT auth.uid() AS uid))));


--
-- Name: api_versions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.api_versions ENABLE ROW LEVEL SECURITY;

--
-- Name: api_versions api_versions_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY api_versions_select_active ON public.api_versions FOR SELECT TO authenticated USING ((is_active = true));


--
-- Name: api_versions api_versions_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY api_versions_write_platform_admin ON public.api_versions TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: application_insights; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.application_insights ENABLE ROW LEVEL SECURITY;

--
-- Name: application_insights application_insights_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY application_insights_service_all ON public.application_insights TO service_role USING (true) WITH CHECK (true);


--
-- Name: application_insights application_insights_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY application_insights_user_all ON public.application_insights TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: audit_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.audit_events ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_events audit_events_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY audit_events_insert ON public.audit_events FOR INSERT TO authenticated WITH CHECK (((actor_id = ( SELECT auth.uid() AS uid)) AND ((tenant_id = public.current_tenant_id()) OR public.has_platform_permission('platform.tenants.manage'::text))));


--
-- Name: audit_events audit_events_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY audit_events_select ON public.audit_events FOR SELECT TO authenticated USING ((((scope_type = 'tenant'::public.audit_scope_type_enum) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)) OR ((scope_type = 'platform'::public.audit_scope_type_enum) AND public.has_platform_permission('platform.security.alert'::text)) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: audit_events audit_events_select_own_actor; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY audit_events_select_own_actor ON public.audit_events FOR SELECT TO authenticated USING (((actor_id = ( SELECT auth.uid() AS uid)) AND ((tenant_id IS NULL) OR public.fc_tenant_visible(tenant_id))));


--
-- Name: audit_events audit_events_tenant_baseline; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY audit_events_tenant_baseline ON public.audit_events AS RESTRICTIVE TO authenticated USING (((tenant_id IS NULL) OR public.fc_tenant_visible(tenant_id) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK (((tenant_id IS NULL) OR public.fc_tenant_visible(tenant_id) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: auth_config; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.auth_config ENABLE ROW LEVEL SECURITY;

--
-- Name: auth_config auth_config_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY auth_config_service_all ON public.auth_config TO service_role USING (true) WITH CHECK (true);


--
-- Name: auth_deletion_queue; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.auth_deletion_queue ENABLE ROW LEVEL SECURITY;

--
-- Name: auth_deletion_queue auth_deletion_queue_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY auth_deletion_queue_service_all ON public.auth_deletion_queue TO service_role USING (true) WITH CHECK (true);


--
-- Name: auth_deletion_queue auth_deletion_queue_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY auth_deletion_queue_user_all ON public.auth_deletion_queue TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: avatar_oauth_backup; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.avatar_oauth_backup ENABLE ROW LEVEL SECURITY;

--
-- Name: avatar_oauth_backup avatar_oauth_backup_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY avatar_oauth_backup_service_all ON public.avatar_oauth_backup TO service_role USING (true) WITH CHECK (true);


--
-- Name: avatar_upload_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.avatar_upload_log ENABLE ROW LEVEL SECURITY;

--
-- Name: avatar_upload_log avatar_upload_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY avatar_upload_log_service_all ON public.avatar_upload_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: blocked_user_actions_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.blocked_user_actions_log ENABLE ROW LEVEL SECURITY;

--
-- Name: blocked_user_actions_log blocked_user_actions_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY blocked_user_actions_log_service_all ON public.blocked_user_actions_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: calendar_consent_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.calendar_consent_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: calendar_consent_audit calendar_consent_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY calendar_consent_audit_service_all ON public.calendar_consent_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: campaign_contributions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.campaign_contributions ENABLE ROW LEVEL SECURITY;

--
-- Name: campaign_contributions campaign_contributions_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY campaign_contributions_delete ON public.campaign_contributions FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.group_campaigns gc
     JOIN public.groups g ON ((g.id = gc.group_id)))
  WHERE ((gc.id = campaign_contributions.campaign_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: campaign_contributions campaign_contributions_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY campaign_contributions_insert ON public.campaign_contributions FOR INSERT TO authenticated WITH CHECK (((contributor_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM (public.group_campaigns gc
     JOIN public.groups g ON ((g.id = gc.group_id)))
  WHERE ((gc.id = campaign_contributions.campaign_id) AND public.fc_tenant_visible(g.tenant_id) AND (gc.status = 'active'::public.campaign_status))))));


--
-- Name: campaign_contributions campaign_contributions_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY campaign_contributions_select ON public.campaign_contributions FOR SELECT TO authenticated USING (((contributor_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM (public.group_campaigns gc
     JOIN public.groups g ON ((g.id = gc.group_id)))
  WHERE ((gc.id = campaign_contributions.campaign_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'metadata'::text)))))));


--
-- Name: campaign_contributions campaign_contributions_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY campaign_contributions_update ON public.campaign_contributions FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.group_campaigns gc
     JOIN public.groups g ON ((g.id = gc.group_id)))
  WHERE ((gc.id = campaign_contributions.campaign_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.group_campaigns gc
     JOIN public.groups g ON ((g.id = gc.group_id)))
  WHERE ((gc.id = campaign_contributions.campaign_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: clarification_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.clarification_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: clarification_requests clarification_requests_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY clarification_requests_service_all ON public.clarification_requests TO service_role USING (true) WITH CHECK (true);


--
-- Name: clarification_requests clarification_requests_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY clarification_requests_user_all ON public.clarification_requests TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: companies; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;

--
-- Name: companies companies_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY companies_delete ON public.companies FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: companies companies_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY companies_insert ON public.companies FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: companies companies_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY companies_select ON public.companies FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND public.fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR public.fc_is_placement_staff(tenant_id) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR (EXISTS ( SELECT 1
   FROM public.company_team_members ctm
  WHERE ((ctm.company_id = companies.id) AND (ctm.user_id = ( SELECT auth.uid() AS uid)) AND (ctm.is_active = true)))))));


--
-- Name: companies companies_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY companies_update ON public.companies FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: company_team_members; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.company_team_members ENABLE ROW LEVEL SECURITY;

--
-- Name: company_team_members company_team_members_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY company_team_members_delete ON public.company_team_members FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(c.tenant_id)))));


--
-- Name: company_team_members company_team_members_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY company_team_members_insert ON public.company_team_members FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(c.tenant_id)))));


--
-- Name: company_team_members company_team_members_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY company_team_members_select ON public.company_team_members FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_team_members.company_id) AND public.fc_tenant_visible(c.tenant_id)))) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(( SELECT c.tenant_id
   FROM public.companies c
  WHERE (c.id = company_team_members.company_id))) OR public.fc_has_active_support_access(( SELECT c.tenant_id
   FROM public.companies c
  WHERE (c.id = company_team_members.company_id)), 'metadata'::text))));


--
-- Name: company_team_members company_team_members_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY company_team_members_update ON public.company_team_members FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(c.tenant_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(c.tenant_id)))));


--
-- Name: connections; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.connections ENABLE ROW LEVEL SECURITY;

--
-- Name: connections connections_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY connections_service_all ON public.connections TO service_role USING (true) WITH CHECK (true);


--
-- Name: connections connections_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY connections_user_all ON public.connections TO authenticated USING (((requester_id = ( SELECT auth.uid() AS uid)) OR (recipient_id = ( SELECT auth.uid() AS uid)))) WITH CHECK (((requester_id = ( SELECT auth.uid() AS uid)) OR (recipient_id = ( SELECT auth.uid() AS uid))));


--
-- Name: consent_versions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.consent_versions ENABLE ROW LEVEL SECURITY;

--
-- Name: consent_versions consent_versions_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY consent_versions_select_active ON public.consent_versions FOR SELECT TO authenticated USING ((is_active = true));


--
-- Name: consent_versions consent_versions_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY consent_versions_write_platform_admin ON public.consent_versions TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: contact_submissions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.contact_submissions ENABLE ROW LEVEL SECURITY;

--
-- Name: contact_submissions contact_submissions_insert_public; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY contact_submissions_insert_public ON public.contact_submissions FOR INSERT TO authenticated, anon WITH CHECK (true);


--
-- Name: contact_submissions contact_submissions_manage_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY contact_submissions_manage_admin ON public.contact_submissions TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.support.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.support.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: contact_submissions contact_submissions_select_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY contact_submissions_select_admin ON public.contact_submissions FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.support.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: content_approvals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.content_approvals ENABLE ROW LEVEL SECURITY;

--
-- Name: content_approvals content_approvals_manage_moderator; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY content_approvals_manage_moderator ON public.content_approvals TO authenticated USING (((creator_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK (((creator_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: content_approvals content_approvals_select_participants; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY content_approvals_select_participants ON public.content_approvals FOR SELECT TO authenticated USING (((creator_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: content_moderation; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.content_moderation ENABLE ROW LEVEL SECURITY;

--
-- Name: content_moderation content_moderation_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY content_moderation_delete ON public.content_moderation FOR DELETE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: content_moderation content_moderation_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY content_moderation_insert ON public.content_moderation FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_visible(tenant_id) AND ((reported_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text))));


--
-- Name: content_moderation content_moderation_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY content_moderation_select ON public.content_moderation FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR (reported_by = ( SELECT auth.uid() AS uid)) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: content_moderation content_moderation_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY content_moderation_update ON public.content_moderation FOR UPDATE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: conversation_members; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.conversation_members ENABLE ROW LEVEL SECURITY;

--
-- Name: conversation_members conversation_members_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_members_delete ON public.conversation_members FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND ((c.created_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text))))));


--
-- Name: conversation_members conversation_members_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_members_insert ON public.conversation_members FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND ((c.created_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text))))));


--
-- Name: conversation_members conversation_members_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_members_select ON public.conversation_members FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_members.conversation_id) AND public.fc_tenant_visible(c.tenant_id) AND ((c.is_public = true) OR public.fc_is_conversation_participant(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(c.tenant_id, 'metadata'::text))))));


--
-- Name: conversation_members conversation_members_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_members_update ON public.conversation_members FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND (public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND (public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text))))));


--
-- Name: conversation_participants; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;

--
-- Name: conversation_participants conversation_participants_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_participants_delete ON public.conversation_participants FOR DELETE TO authenticated USING ((((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND public.fc_tenant_visible(c.tenant_id))))) OR (EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND (public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text)))))));


--
-- Name: conversation_participants conversation_participants_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_participants_insert ON public.conversation_participants FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND ((c.created_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text))))));


--
-- Name: conversation_participants conversation_participants_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_participants_select ON public.conversation_participants FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND public.fc_tenant_visible(c.tenant_id) AND ((c.is_public = true) OR public.fc_is_conversation_participant(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(c.tenant_id, 'metadata'::text))))));


--
-- Name: conversation_participants conversation_participants_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversation_participants_update ON public.conversation_participants FOR UPDATE TO authenticated USING ((((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND public.fc_tenant_visible(c.tenant_id))))) OR (EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND (public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text))))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND (public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text) OR (conversation_participants.user_id = ( SELECT auth.uid() AS uid)))))));


--
-- Name: conversations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;

--
-- Name: conversations conversations_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversations_delete ON public.conversations FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = public.current_tenant_id()) AND ((created_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_conversation_admin(id) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text))));


--
-- Name: conversations conversations_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversations_insert ON public.conversations FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = public.current_tenant_id()) AND (created_by = ( SELECT auth.uid() AS uid))));


--
-- Name: conversations conversations_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversations_select ON public.conversations FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND public.fc_tenant_visible(tenant_id) AND ((is_public = true) OR public.fc_is_conversation_participant(id) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: conversations conversations_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY conversations_update ON public.conversations FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = public.current_tenant_id()) AND ((created_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_conversation_admin(id) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = public.current_tenant_id()) AND ((created_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_conversation_admin(id) OR public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text))));


--
-- Name: cookie_consent_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.cookie_consent_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: cookie_consent_logs cookie_consent_logs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY cookie_consent_logs_service_all ON public.cookie_consent_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: cron_execution_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.cron_execution_log ENABLE ROW LEVEL SECURITY;

--
-- Name: cron_execution_log cron_execution_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY cron_execution_log_service_all ON public.cron_execution_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: csv_import_history; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.csv_import_history ENABLE ROW LEVEL SECURITY;

--
-- Name: csv_import_history csv_import_history_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY csv_import_history_insert_own ON public.csv_import_history FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (user_id = ( SELECT auth.uid() AS uid)) AND (tenant_id = public.current_tenant_id())));


--
-- Name: csv_import_history csv_import_history_select_own_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY csv_import_history_select_own_or_admin ON public.csv_import_history FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'imports'::text) AND ((user_id = ( SELECT auth.uid() AS uid)) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: dashboard_preferences; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.dashboard_preferences ENABLE ROW LEVEL SECURITY;

--
-- Name: dashboard_preferences dashboard_preferences_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dashboard_preferences_service_all ON public.dashboard_preferences TO service_role USING (true) WITH CHECK (true);


--
-- Name: dashboard_preferences dashboard_preferences_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dashboard_preferences_user_all ON public.dashboard_preferences TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: dashboard_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.dashboard_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: dashboard_rate_limits dashboard_rate_limits_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dashboard_rate_limits_service_all ON public.dashboard_rate_limits TO service_role USING (true) WITH CHECK (true);


--
-- Name: data_subject_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.data_subject_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: data_subject_requests data_subject_requests_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY data_subject_requests_service_all ON public.data_subject_requests TO service_role USING (true) WITH CHECK (true);


--
-- Name: data_subject_requests data_subject_requests_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY data_subject_requests_user_all ON public.data_subject_requests TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: data_validation_runs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.data_validation_runs ENABLE ROW LEVEL SECURITY;

--
-- Name: data_validation_runs data_validation_runs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY data_validation_runs_service_all ON public.data_validation_runs TO service_role USING (true) WITH CHECK (true);


--
-- Name: degree_programs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.degree_programs ENABLE ROW LEVEL SECURITY;

--
-- Name: degree_programs degree_programs_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY degree_programs_select_active ON public.degree_programs FOR SELECT TO authenticated USING (((is_active = true) AND (EXISTS ( SELECT 1
   FROM public.degrees d
  WHERE ((d.id = degree_programs.degree_id) AND (d.is_active = true))))));


--
-- Name: degree_programs degree_programs_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY degree_programs_write_platform_admin ON public.degree_programs TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: degrees; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.degrees ENABLE ROW LEVEL SECURITY;

--
-- Name: degrees degrees_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY degrees_select_active ON public.degrees FOR SELECT TO authenticated USING ((is_active = true));


--
-- Name: degrees degrees_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY degrees_write_platform_admin ON public.degrees TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: deletion_queue; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.deletion_queue ENABLE ROW LEVEL SECURITY;

--
-- Name: deletion_queue deletion_queue_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY deletion_queue_service_all ON public.deletion_queue TO service_role USING (true) WITH CHECK (true);


--
-- Name: deletion_queue deletion_queue_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY deletion_queue_user_all ON public.deletion_queue TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: departments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;

--
-- Name: departments departments_select_tenant; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY departments_select_tenant ON public.departments FOR SELECT TO authenticated USING (public.fc_tenant_visible(tenant_id));


--
-- Name: departments departments_write_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY departments_write_admin ON public.departments TO authenticated USING (public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text)) WITH CHECK (public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text));


--
-- Name: directory_audit_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.directory_audit_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: directory_audit_logs directory_audit_logs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY directory_audit_logs_service_all ON public.directory_audit_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: dm_messages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.dm_messages ENABLE ROW LEVEL SECURITY;

--
-- Name: dm_messages dm_messages_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_messages_delete ON public.dm_messages FOR DELETE TO authenticated USING (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_dm_participant(dm_thread_id)));


--
-- Name: dm_messages dm_messages_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_messages_insert ON public.dm_messages FOR INSERT TO authenticated WITH CHECK (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_dm_participant(dm_thread_id)));


--
-- Name: dm_messages dm_messages_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_messages_select ON public.dm_messages FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.dm_threads dt
  WHERE ((dt.id = dm_messages.dm_thread_id) AND (public.fc_is_dm_participant(dt.id) OR (public.fc_support_can_read_messages(dt.tenant_id) AND (public.has_tenant_permission(dt.tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(dt.tenant_id, 'metadata'::text))))))));


--
-- Name: dm_messages dm_messages_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_messages_update ON public.dm_messages FOR UPDATE TO authenticated USING (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_dm_participant(dm_thread_id))) WITH CHECK (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_dm_participant(dm_thread_id)));


--
-- Name: dm_participants; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.dm_participants ENABLE ROW LEVEL SECURITY;

--
-- Name: dm_participants dm_participants_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_participants_delete ON public.dm_participants FOR DELETE TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM public.dm_threads dt
  WHERE ((dt.id = dm_participants.dm_thread_id) AND (dt.created_by = ( SELECT auth.uid() AS uid)))))));


--
-- Name: dm_participants dm_participants_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_participants_insert ON public.dm_participants FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.dm_threads dt
  WHERE ((dt.id = dm_participants.dm_thread_id) AND (dt.tenant_id = public.current_tenant_id()) AND (dt.created_by = ( SELECT auth.uid() AS uid))))));


--
-- Name: dm_participants dm_participants_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_participants_select ON public.dm_participants FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.dm_threads dt
  WHERE ((dt.id = dm_participants.dm_thread_id) AND (public.fc_is_dm_participant(dt.id) OR (public.fc_support_can_read_messages(dt.tenant_id) AND (public.has_tenant_permission(dt.tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(dt.tenant_id, 'metadata'::text))))))));


--
-- Name: dm_threads; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.dm_threads ENABLE ROW LEVEL SECURITY;

--
-- Name: dm_threads dm_threads_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_threads_delete ON public.dm_threads FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (public.fc_is_dm_participant(id) OR (public.fc_support_can_read_messages(tenant_id) AND (public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))))));


--
-- Name: dm_threads dm_threads_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_threads_insert ON public.dm_threads FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = public.current_tenant_id()) AND (created_by = ( SELECT auth.uid() AS uid))));


--
-- Name: dm_threads dm_threads_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_threads_select ON public.dm_threads FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (public.fc_is_dm_participant(id) OR (public.fc_support_can_read_messages(tenant_id) AND (public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))))));


--
-- Name: dm_threads dm_threads_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY dm_threads_update ON public.dm_threads FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (public.fc_is_dm_participant(id) OR (public.fc_support_can_read_messages(tenant_id) AND (public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)))))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (public.fc_is_dm_participant(id) OR (public.fc_support_can_read_messages(tenant_id) AND (public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))))));


--
-- Name: education_history; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.education_history ENABLE ROW LEVEL SECURITY;

--
-- Name: education_history education_history_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY education_history_select ON public.education_history FOR SELECT TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND public.fc_tenant_visible(public._profile_tenant_id(profile_id)))));


--
-- Name: education_history education_history_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY education_history_write ON public.education_history TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text))) WITH CHECK (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text)));


--
-- Name: email_action_tokens; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_action_tokens ENABLE ROW LEVEL SECURITY;

--
-- Name: email_consent_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_consent_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: email_consent_audit email_consent_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_consent_audit_service_all ON public.email_consent_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: email_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: email_logs email_logs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_logs_service_all ON public.email_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: email_preferences; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_preferences ENABLE ROW LEVEL SECURITY;

--
-- Name: email_preferences email_preferences_delete_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_preferences_delete_own ON public.email_preferences FOR DELETE TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: email_preferences email_preferences_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_preferences_insert_own ON public.email_preferences FOR INSERT TO authenticated WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: email_preferences email_preferences_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_preferences_select_own ON public.email_preferences FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: email_preferences email_preferences_update_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_preferences_update_own ON public.email_preferences FOR UPDATE TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: email_queue; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_queue ENABLE ROW LEVEL SECURITY;

--
-- Name: email_queue email_queue_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_queue_service_all ON public.email_queue TO service_role USING (true) WITH CHECK (true);


--
-- Name: email_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: email_rate_limits email_rate_limits_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_rate_limits_service_all ON public.email_rate_limits TO service_role USING (true) WITH CHECK (true);


--
-- Name: email_suppression; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_suppression ENABLE ROW LEVEL SECURITY;

--
-- Name: email_suppression email_suppression_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_suppression_service_all ON public.email_suppression TO service_role USING (true) WITH CHECK (true);


--
-- Name: email_template_versions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_template_versions ENABLE ROW LEVEL SECURITY;

--
-- Name: email_template_versions email_template_versions_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_template_versions_select_active ON public.email_template_versions FOR SELECT TO authenticated USING (((is_active = true) AND (EXISTS ( SELECT 1
   FROM public.email_templates et
  WHERE ((et.id = email_template_versions.email_template_id) AND (et.is_active = true))))));


--
-- Name: email_template_versions email_template_versions_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_template_versions_write_platform_admin ON public.email_template_versions TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: email_templates; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_templates ENABLE ROW LEVEL SECURITY;

--
-- Name: email_templates email_templates_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_templates_select_active ON public.email_templates FOR SELECT TO authenticated USING ((is_active = true));


--
-- Name: email_templates email_templates_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_templates_write_platform_admin ON public.email_templates TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: email_webhook_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.email_webhook_events ENABLE ROW LEVEL SECURITY;

--
-- Name: email_webhook_events email_webhook_events_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY email_webhook_events_service_all ON public.email_webhook_events TO service_role USING (true) WITH CHECK (true);


--
-- Name: employer_pipeline_stages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.employer_pipeline_stages ENABLE ROW LEVEL SECURITY;

--
-- Name: employer_pipeline_stages employer_pipeline_stages_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY employer_pipeline_stages_delete ON public.employer_pipeline_stages FOR DELETE TO authenticated USING (((tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: employer_pipeline_stages employer_pipeline_stages_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY employer_pipeline_stages_insert ON public.employer_pipeline_stages FOR INSERT TO authenticated WITH CHECK (((tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: employer_pipeline_stages employer_pipeline_stages_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY employer_pipeline_stages_select ON public.employer_pipeline_stages FOR SELECT TO authenticated USING (public.fc_tenant_visible(tenant_id));


--
-- Name: employer_pipeline_stages employer_pipeline_stages_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY employer_pipeline_stages_update ON public.employer_pipeline_stages FOR UPDATE TO authenticated USING (((tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id))) WITH CHECK (((tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: environment_marker; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.environment_marker ENABLE ROW LEVEL SECURITY;

--
-- Name: environment_marker environment_marker_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY environment_marker_service_all ON public.environment_marker TO service_role USING (true) WITH CHECK (true);


--
-- Name: event_attendees; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.event_attendees ENABLE ROW LEVEL SECURITY;

--
-- Name: event_attendees event_attendees_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_attendees_select ON public.event_attendees FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata'::text) OR public.fc_tenant_visible(public._event_tenant_id(event_id))));


--
-- Name: event_attendees event_attendees_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_attendees_write ON public.event_attendees TO authenticated USING ((public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_attendees.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid))))))) WITH CHECK ((public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_attendees.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid)))))));


--
-- Name: event_feedback; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.event_feedback ENABLE ROW LEVEL SECURITY;

--
-- Name: event_feedback event_feedback_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_feedback_delete ON public.event_feedback FOR DELETE TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text)));


--
-- Name: event_feedback event_feedback_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_feedback_insert ON public.event_feedback FOR INSERT TO authenticated WITH CHECK ((((user_id = ( SELECT auth.uid() AS uid)) AND public.fc_tenant_visible(public._event_tenant_id(event_id))) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text)));


--
-- Name: event_feedback event_feedback_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_feedback_select ON public.event_feedback FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata'::text) OR ((is_public = true) AND public.fc_tenant_visible(public._event_tenant_id(event_id)))));


--
-- Name: event_feedback event_feedback_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_feedback_update ON public.event_feedback FOR UPDATE TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text)));


--
-- Name: event_groups; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.event_groups ENABLE ROW LEVEL SECURITY;

--
-- Name: event_groups event_groups_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_groups_delete ON public.event_groups FOR DELETE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid)))))));


--
-- Name: event_groups event_groups_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_groups_insert ON public.event_groups FOR INSERT TO authenticated WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid)))))));


--
-- Name: event_groups event_groups_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_groups_select ON public.event_groups FOR SELECT TO authenticated USING ((public.fc_tenant_visible(tenant_id) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text)));


--
-- Name: event_groups event_groups_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_groups_update ON public.event_groups FOR UPDATE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid))))))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid)))))));


--
-- Name: event_payment_records; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.event_payment_records ENABLE ROW LEVEL SECURITY;

--
-- Name: event_payment_records event_payment_records_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_payment_records_select ON public.event_payment_records FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata'::text)));


--
-- Name: event_payment_records event_payment_records_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_payment_records_write ON public.event_payment_records TO authenticated USING ((public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_payment_records.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid))))))) WITH CHECK ((public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1
   FROM public.events e
  WHERE ((e.id = event_payment_records.event_id) AND (e.created_by = ( SELECT auth.uid() AS uid)))))));


--
-- Name: event_payment_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.event_payment_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: event_payment_settings event_payment_settings_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_payment_settings_select ON public.event_payment_settings FOR SELECT TO authenticated USING ((public.fc_tenant_visible(tenant_id) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text)));


--
-- Name: event_payment_settings event_payment_settings_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_payment_settings_write ON public.event_payment_settings TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)));


--
-- Name: event_rsvps; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.event_rsvps ENABLE ROW LEVEL SECURITY;

--
-- Name: event_rsvps event_rsvps_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_rsvps_delete ON public.event_rsvps FOR DELETE TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text)));


--
-- Name: event_rsvps event_rsvps_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_rsvps_insert ON public.event_rsvps FOR INSERT TO authenticated WITH CHECK ((((user_id = ( SELECT auth.uid() AS uid)) AND public.fc_tenant_visible(public._event_tenant_id(event_id))) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text)));


--
-- Name: event_rsvps event_rsvps_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_rsvps_select ON public.event_rsvps FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'metadata'::text) OR public.fc_tenant_visible(public._event_tenant_id(event_id))));


--
-- Name: event_rsvps event_rsvps_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY event_rsvps_update ON public.event_rsvps FOR UPDATE TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._event_tenant_id(event_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._event_tenant_id(event_id), 'sensitive'::text)));


--
-- Name: events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;

--
-- Name: events events_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY events_delete ON public.events FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'events'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (created_by = ( SELECT auth.uid() AS uid)) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: events events_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY events_insert ON public.events FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'events'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: events events_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY events_select ON public.events FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'events'::text) AND (public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (public.fc_tenant_visible(tenant_id) AND (visibility = ANY (ARRAY['public'::text, 'tenant'::text]))) OR (public.fc_tenant_visible(tenant_id) AND (visibility = 'private'::text) AND (created_by = ( SELECT auth.uid() AS uid))))));


--
-- Name: events events_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY events_update ON public.events FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'events'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (created_by = ( SELECT auth.uid() AS uid)) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'events'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (created_by = ( SELECT auth.uid() AS uid)) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: export_audit_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.export_audit_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: export_audit_logs export_audit_logs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY export_audit_logs_service_all ON public.export_audit_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: export_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.export_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: export_requests export_requests_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY export_requests_service_all ON public.export_requests TO service_role USING (true) WITH CHECK (true);


--
-- Name: export_requests export_requests_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY export_requests_user_all ON public.export_requests TO authenticated USING ((requester_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((requester_id = ( SELECT auth.uid() AS uid)));


--
-- Name: feature_access_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.feature_access_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: feature_access_audit feature_access_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_access_audit_service_all ON public.feature_access_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: feature_catalog; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.feature_catalog ENABLE ROW LEVEL SECURITY;

--
-- Name: feature_catalog feature_catalog_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_catalog_platform_write ON public.feature_catalog TO authenticated USING (public.has_platform_permission('platform.packages.manage'::text)) WITH CHECK (public.has_platform_permission('platform.packages.manage'::text));


--
-- Name: feature_catalog feature_catalog_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_catalog_select ON public.feature_catalog FOR SELECT TO authenticated, anon USING ((is_active = true));


--
-- Name: feature_dependencies; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.feature_dependencies ENABLE ROW LEVEL SECURITY;

--
-- Name: feature_dependencies feature_dependencies_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_dependencies_select_active ON public.feature_dependencies FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.feature_catalog f
  WHERE ((f.id = feature_dependencies.parent_feature_id) AND (f.is_active = true)))) AND (EXISTS ( SELECT 1
   FROM public.feature_catalog f
  WHERE ((f.id = feature_dependencies.child_feature_id) AND (f.is_active = true))))));


--
-- Name: feature_dependencies feature_dependencies_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_dependencies_write_platform_admin ON public.feature_dependencies TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: feature_flags; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.feature_flags ENABLE ROW LEVEL SECURITY;

--
-- Name: feature_flags feature_flags_manage_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_flags_manage_platform_admin ON public.feature_flags TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: feature_flags feature_flags_read_anon; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_flags_read_anon ON public.feature_flags FOR SELECT TO anon USING (true);


--
-- Name: feature_flags feature_flags_read_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_flags_read_authenticated ON public.feature_flags FOR SELECT TO authenticated USING (true);


--
-- Name: feature_flags feature_flags_service_role; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_flags_service_role ON public.feature_flags TO service_role USING (true) WITH CHECK (true);


--
-- Name: feature_permission_requirements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.feature_permission_requirements ENABLE ROW LEVEL SECURITY;

--
-- Name: feature_permission_requirements feature_permission_requirements_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_permission_requirements_platform_write ON public.feature_permission_requirements TO authenticated USING (public.has_platform_permission('platform.packages.manage'::text)) WITH CHECK (public.has_platform_permission('platform.packages.manage'::text));


--
-- Name: feature_permission_requirements feature_permission_requirements_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_permission_requirements_select ON public.feature_permission_requirements FOR SELECT TO authenticated USING (true);


--
-- Name: feature_role_permissions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.feature_role_permissions ENABLE ROW LEVEL SECURITY;

--
-- Name: feature_role_permissions feature_role_permissions_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY feature_role_permissions_service_all ON public.feature_role_permissions TO service_role USING (true) WITH CHECK (true);


--
-- Name: group_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: group_audit_log group_audit_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_audit_log_service_all ON public.group_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: group_campaigns; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_campaigns ENABLE ROW LEVEL SECURITY;

--
-- Name: group_campaigns group_campaigns_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_campaigns_delete ON public.group_campaigns FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_campaigns.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (((group_campaigns.created_by = ( SELECT auth.uid() AS uid)) AND (group_campaigns.status = 'draft'::public.campaign_status)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_campaigns group_campaigns_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_campaigns_insert ON public.group_campaigns FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_campaigns.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_campaigns group_campaigns_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_campaigns_select ON public.group_campaigns FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_campaigns.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_campaigns.status = ANY (ARRAY['active'::public.campaign_status, 'completed'::public.campaign_status, 'rejected'::public.campaign_status, 'cancelled'::public.campaign_status])) OR ((group_campaigns.status = 'draft'::public.campaign_status) AND (group_campaigns.created_by = ( SELECT auth.uid() AS uid))) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'metadata'::text))))));


--
-- Name: group_campaigns group_campaigns_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_campaigns_update ON public.group_campaigns FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_campaigns.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (((group_campaigns.created_by = ( SELECT auth.uid() AS uid)) AND (group_campaigns.status = 'draft'::public.campaign_status)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_campaigns.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (((group_campaigns.created_by = ( SELECT auth.uid() AS uid)) AND (group_campaigns.status = 'draft'::public.campaign_status)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_comments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_comments ENABLE ROW LEVEL SECURITY;

--
-- Name: group_comments group_comments_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_comments_select ON public.group_comments FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.group_posts gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gp.id = group_comments.post_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: group_comments group_comments_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_comments_write ON public.group_comments TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.group_posts gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gp.id = group_comments.post_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((gp.author_id = ( SELECT auth.uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id)))))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.group_posts gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gp.id = group_comments.post_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((gp.author_id = ( SELECT auth.uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id))))))));


--
-- Name: group_document_pins; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_document_pins ENABLE ROW LEVEL SECURITY;

--
-- Name: group_document_pins group_document_pins_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_document_pins_service_all ON public.group_document_pins TO service_role USING (true) WITH CHECK (true);


--
-- Name: group_document_pins group_document_pins_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_document_pins_user_all ON public.group_document_pins TO authenticated USING ((pinned_by = ( SELECT auth.uid() AS uid))) WITH CHECK ((pinned_by = ( SELECT auth.uid() AS uid)));


--
-- Name: group_documents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_documents ENABLE ROW LEVEL SECURITY;

--
-- Name: group_documents group_documents_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_documents_select ON public.group_documents FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_documents.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: group_documents group_documents_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_documents_write ON public.group_documents TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_documents.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.created_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_documents.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.created_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_invitations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_invitations ENABLE ROW LEVEL SECURITY;

--
-- Name: group_invitations group_invitations_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_invitations_select ON public.group_invitations FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_invitations.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_invitations.invited_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'metadata'::text))))));


--
-- Name: group_invitations group_invitations_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_invitations_write ON public.group_invitations TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_invitations.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_invitations.invited_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_invitations.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_invitations.invited_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_members; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_members ENABLE ROW LEVEL SECURITY;

--
-- Name: group_members group_members_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_members_delete ON public.group_members FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_members.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_members.user_id = ( SELECT auth.uid() AS uid)))))));


--
-- Name: group_members group_members_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_members_insert ON public.group_members FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_members.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((group_members.user_id = ( SELECT auth.uid() AS uid)) AND (g.visibility = ANY (ARRAY['public'::text, 'tenant'::text]))))))));


--
-- Name: group_members group_members_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_members_select ON public.group_members FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_members.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: group_members group_members_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_members_update ON public.group_members FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_members.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_members.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_members.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_members.user_id = ( SELECT auth.uid() AS uid)))))));


--
-- Name: group_membership_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_membership_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: group_membership_audit group_membership_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_membership_audit_service_all ON public.group_membership_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: group_memberships; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_memberships ENABLE ROW LEVEL SECURITY;

--
-- Name: group_memberships group_memberships_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_memberships_delete ON public.group_memberships FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_memberships.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_memberships.user_id = ( SELECT auth.uid() AS uid)))))));


--
-- Name: group_memberships group_memberships_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_memberships_insert ON public.group_memberships FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_memberships.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_memberships.user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_memberships group_memberships_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_memberships_select ON public.group_memberships FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_memberships.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_memberships.user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'metadata'::text))))));


--
-- Name: group_memberships group_memberships_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_memberships_update ON public.group_memberships FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_memberships.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_memberships.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_memberships.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_memberships.user_id = ( SELECT auth.uid() AS uid)))))));


--
-- Name: group_poll_options; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_poll_options ENABLE ROW LEVEL SECURITY;

--
-- Name: group_poll_options group_poll_options_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_poll_options_select ON public.group_poll_options FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.group_polls gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gp.id = group_poll_options.poll_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: group_poll_options group_poll_options_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_poll_options_write ON public.group_poll_options TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.group_polls gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gp.id = group_poll_options.poll_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (gp.author_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.group_polls gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gp.id = group_poll_options.poll_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (gp.author_id = ( SELECT auth.uid() AS uid)))))));


--
-- Name: group_poll_votes; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_poll_votes ENABLE ROW LEVEL SECURITY;

--
-- Name: group_poll_votes group_poll_votes_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_poll_votes_select ON public.group_poll_votes FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(( SELECT g.tenant_id
   FROM ((public.group_poll_options gpo
     JOIN public.group_polls gp ON ((gp.id = gpo.poll_id)))
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE (gpo.id = group_poll_votes.option_id)), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(( SELECT g.tenant_id
   FROM ((public.group_poll_options gpo
     JOIN public.group_polls gp ON ((gp.id = gpo.poll_id)))
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE (gpo.id = group_poll_votes.option_id)), 'metadata'::text)));


--
-- Name: group_poll_votes group_poll_votes_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_poll_votes_write ON public.group_poll_votes TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM ((public.group_poll_options gpo
     JOIN public.group_polls gp ON ((gp.id = gpo.poll_id)))
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gpo.id = group_poll_votes.option_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id)))))));


--
-- Name: group_polls; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_polls ENABLE ROW LEVEL SECURITY;

--
-- Name: group_polls group_polls_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_polls_select ON public.group_polls FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_polls.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: group_polls group_polls_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_polls_write ON public.group_polls TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_polls.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((group_polls.author_id = ( SELECT auth.uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id)))))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_polls.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((group_polls.author_id = ( SELECT auth.uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id))))))));


--
-- Name: group_post_reactions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_post_reactions ENABLE ROW LEVEL SECURITY;

--
-- Name: group_post_reactions group_post_reactions_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_post_reactions_select ON public.group_post_reactions FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(( SELECT g.tenant_id
   FROM (public.group_posts gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE (gp.id = group_post_reactions.post_id)), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(( SELECT g.tenant_id
   FROM (public.group_posts gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE (gp.id = group_post_reactions.post_id)), 'metadata'::text)));


--
-- Name: group_post_reactions group_post_reactions_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_post_reactions_write ON public.group_post_reactions TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM (public.group_posts gp
     JOIN public.groups g ON ((g.id = gp.group_id)))
  WHERE ((gp.id = group_post_reactions.post_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id)))))));


--
-- Name: group_post_reports; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_post_reports ENABLE ROW LEVEL SECURITY;

--
-- Name: group_post_reports group_post_reports_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_post_reports_insert ON public.group_post_reports FOR INSERT TO authenticated WITH CHECK (((reporter_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_fully_approved(( SELECT auth.uid() AS uid)) AND (NOT public.is_employer(( SELECT auth.uid() AS uid)))));


--
-- Name: group_post_reports group_post_reports_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_post_reports_select ON public.group_post_reports FOR SELECT TO authenticated USING (((reporter_id = ( SELECT auth.uid() AS uid)) OR public.is_platform_admin(( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM public.group_posts gp
  WHERE ((gp.id = group_post_reports.post_id) AND public.is_group_admin(gp.group_id, ( SELECT auth.uid() AS uid)))))));


--
-- Name: group_post_reports group_post_reports_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_post_reports_update ON public.group_post_reports FOR UPDATE TO authenticated USING ((public.is_platform_admin(( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM public.group_posts gp
  WHERE ((gp.id = group_post_reports.post_id) AND public.is_group_admin(gp.group_id, ( SELECT auth.uid() AS uid))))))) WITH CHECK ((public.is_platform_admin(( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM public.group_posts gp
  WHERE ((gp.id = group_post_reports.post_id) AND public.is_group_admin(gp.group_id, ( SELECT auth.uid() AS uid)))))));


--
-- Name: group_posts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_posts ENABLE ROW LEVEL SECURITY;

--
-- Name: group_posts group_posts_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_posts_delete ON public.group_posts FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_posts.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_posts.author_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_posts group_posts_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_posts_insert ON public.group_posts FOR INSERT TO authenticated WITH CHECK (((author_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_posts.group_id) AND public.fc_tenant_visible(g.tenant_id) AND (public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR (g.visibility = ANY (ARRAY['public'::text, 'tenant'::text]))))))));


--
-- Name: group_posts group_posts_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_posts_select ON public.group_posts FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_posts.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: group_posts group_posts_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_posts_update ON public.group_posts FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_posts.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_posts.author_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_posts.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_posts.author_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: group_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: group_rate_limits group_rate_limits_authenticated_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_rate_limits_authenticated_insert ON public.group_rate_limits FOR INSERT TO authenticated WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: group_rate_limits group_rate_limits_authenticated_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_rate_limits_authenticated_update ON public.group_rate_limits FOR UPDATE TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: group_rate_limits group_rate_limits_service_admin_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_rate_limits_service_admin_select ON public.group_rate_limits FOR SELECT TO service_role USING (true);


--
-- Name: group_resources; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.group_resources ENABLE ROW LEVEL SECURITY;

--
-- Name: group_resources group_resources_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_resources_select ON public.group_resources FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_resources.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR public._is_group_member(g.id) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: group_resources group_resources_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY group_resources_write ON public.group_resources TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_resources.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_resources.created_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.groups g
  WHERE ((g.id = group_resources.group_id) AND public.fc_tenant_visible(g.tenant_id) AND ((group_resources.created_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))));


--
-- Name: groups; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.groups ENABLE ROW LEVEL SECURITY;

--
-- Name: groups groups_delete_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY groups_delete_tenant_admin ON public.groups FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: groups groups_insert_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY groups_insert_tenant_admin ON public.groups FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)));


--
-- Name: groups groups_select_public_tenant; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY groups_select_public_tenant ON public.groups FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (public.fc_tenant_visible(tenant_id) OR (visibility = ANY (ARRAY['public'::text, 'tenant'::text])))));


--
-- Name: groups groups_update_tenant_admin_or_creator; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY groups_update_tenant_admin_or_creator ON public.groups FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (created_by = ( SELECT auth.uid() AS uid)) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (created_by = ( SELECT auth.uid() AS uid)) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: import_batch_rows; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.import_batch_rows ENABLE ROW LEVEL SECURITY;

--
-- Name: import_batch_rows import_batch_rows_delete_parent_join; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batch_rows_delete_parent_join ON public.import_batch_rows FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.import_batches b
  WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(b.tenant_id, 'tenant.content.moderate'::text)))));


--
-- Name: import_batch_rows import_batch_rows_insert_parent_join; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batch_rows_insert_parent_join ON public.import_batch_rows FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.import_batches b
  WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(b.tenant_id, 'tenant.content.moderate'::text)))));


--
-- Name: import_batch_rows import_batch_rows_select_parent_join; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batch_rows_select_parent_join ON public.import_batch_rows FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.import_batches b
  WHERE ((b.id = import_batch_rows.import_batch_id) AND public.fc_tenant_visible(b.tenant_id)))));


--
-- Name: import_batch_rows import_batch_rows_update_parent_join; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batch_rows_update_parent_join ON public.import_batch_rows FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.import_batches b
  WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(b.tenant_id, 'tenant.content.moderate'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.import_batches b
  WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(b.tenant_id, 'tenant.content.moderate'::text)))));


--
-- Name: import_batches; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.import_batches ENABLE ROW LEVEL SECURITY;

--
-- Name: import_batches import_batches_delete_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batches_delete_admin ON public.import_batches FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: import_batches import_batches_insert_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batches_insert_admin ON public.import_batches FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: import_batches import_batches_select_tenant; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batches_select_tenant ON public.import_batches FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'imports'::text) AND public.fc_tenant_visible(tenant_id)));


--
-- Name: import_batches import_batches_update_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY import_batches_update_admin ON public.import_batches FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: invitations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.invitations ENABLE ROW LEVEL SECURITY;

--
-- Name: invitations invitations_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY invitations_delete ON public.invitations FOR DELETE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: invitations invitations_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY invitations_insert ON public.invitations FOR INSERT TO authenticated WITH CHECK (((invited_by = ( SELECT auth.uid() AS uid)) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)));


--
-- Name: invitations invitations_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY invitations_select ON public.invitations FOR SELECT TO authenticated USING (((invited_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: invitations invitations_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY invitations_update ON public.invitations FOR UPDATE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: ip_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.ip_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: ip_rate_limits ip_rate_limits_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY ip_rate_limits_service_all ON public.ip_rate_limits TO service_role USING (true) WITH CHECK (true);


--
-- Name: job_alert_matches; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_alert_matches ENABLE ROW LEVEL SECURITY;

--
-- Name: job_alert_matches job_alert_matches_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_alert_matches_delete ON public.job_alert_matches FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.job_alerts ja
     JOIN public.student_placement_profiles sp ON ((sp.id = ja.student_placement_profile_id)))
  WHERE ((ja.id = job_alert_matches.job_alert_id) AND (sp.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(sp.tenant_id)))));


--
-- Name: job_alert_matches job_alert_matches_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_alert_matches_insert ON public.job_alert_matches FOR INSERT TO authenticated WITH CHECK (((EXISTS ( SELECT 1
   FROM (public.job_alerts ja
     JOIN public.student_placement_profiles sp ON ((sp.id = ja.student_placement_profile_id)))
  WHERE ((ja.id = job_alert_matches.job_alert_id) AND (sp.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(sp.tenant_id)))) AND (EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_alert_matches.job_id) AND (j.tenant_id = public.current_tenant_id()))))));


--
-- Name: job_alert_matches job_alert_matches_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_alert_matches_select ON public.job_alert_matches FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.job_alerts ja
     JOIN public.student_placement_profiles sp ON ((sp.id = ja.student_placement_profile_id)))
  WHERE ((ja.id = job_alert_matches.job_alert_id) AND public.fc_tenant_visible(sp.tenant_id) AND ((sp.user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(sp.tenant_id) OR public.fc_has_active_support_access(sp.tenant_id, 'metadata'::text))))));


--
-- Name: job_alerts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_alerts ENABLE ROW LEVEL SECURITY;

--
-- Name: job_alerts job_alerts_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_alerts_delete ON public.job_alerts FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT sp.tenant_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1
   FROM public.student_placement_profiles sp
  WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = public.current_tenant_id()) AND ((sp.user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(sp.tenant_id)))))));


--
-- Name: job_alerts job_alerts_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_alerts_insert ON public.job_alerts FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(( SELECT sp.tenant_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND ((EXISTS ( SELECT 1
   FROM public.student_placement_profiles sp
  WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = public.current_tenant_id()) AND (sp.user_id = ( SELECT auth.uid() AS uid))))) OR public.fc_is_placement_staff(public.current_tenant_id()))));


--
-- Name: job_alerts job_alerts_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_alerts_select ON public.job_alerts FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT sp.tenant_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1
   FROM public.student_placement_profiles sp
  WHERE ((sp.id = job_alerts.student_placement_profile_id) AND public.fc_tenant_visible(sp.tenant_id)))) AND ((( SELECT auth.uid() AS uid) = ( SELECT sp.user_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id))) OR public.fc_is_placement_staff(( SELECT sp.tenant_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id))) OR public.fc_has_active_support_access(( SELECT sp.tenant_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id)), 'metadata'::text))));


--
-- Name: job_alerts job_alerts_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_alerts_update ON public.job_alerts FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT sp.tenant_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1
   FROM public.student_placement_profiles sp
  WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = public.current_tenant_id()) AND ((sp.user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(sp.tenant_id))))))) WITH CHECK ((public.fc_tenant_module_enabled(( SELECT sp.tenant_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1
   FROM public.student_placement_profiles sp
  WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = public.current_tenant_id()) AND ((sp.user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(sp.tenant_id)))))));


--
-- Name: job_application_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_application_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: job_application_audit job_application_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_application_audit_service_all ON public.job_application_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: job_applications; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY;

--
-- Name: job_applications job_applications_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_applications_delete ON public.job_applications FOR DELETE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = public.current_tenant_id())))) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM public.jobs j
  WHERE (j.id = job_applications.job_id))))));


--
-- Name: job_applications job_applications_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_applications_insert ON public.job_applications FOR INSERT TO authenticated WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = public.current_tenant_id()) AND (j.status = 'published'::text)))) AND ((current_stage_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.employer_pipeline_stages eps
  WHERE ((eps.id = job_applications.current_stage_id) AND (eps.tenant_id = ( SELECT j.tenant_id
           FROM public.jobs j
          WHERE (j.id = job_applications.job_id)))))))));


--
-- Name: job_applications job_applications_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_applications_select ON public.job_applications FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_applications.job_id) AND public.fc_tenant_visible(j.tenant_id)))) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM public.jobs j
  WHERE (j.id = job_applications.job_id))) OR public.fc_has_active_support_access(( SELECT j.tenant_id
   FROM public.jobs j
  WHERE (j.id = job_applications.job_id)), 'metadata'::text))));


--
-- Name: job_applications job_applications_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_applications_update ON public.job_applications FOR UPDATE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = public.current_tenant_id())))) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM public.jobs j
  WHERE (j.id = job_applications.job_id)))))) WITH CHECK (((EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = public.current_tenant_id())))) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM public.jobs j
  WHERE (j.id = job_applications.job_id)))) AND ((current_stage_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.employer_pipeline_stages eps
  WHERE ((eps.id = job_applications.current_stage_id) AND (eps.tenant_id = ( SELECT j.tenant_id
           FROM public.jobs j
          WHERE (j.id = job_applications.job_id)))))))));


--
-- Name: job_bookmarks; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_bookmarks ENABLE ROW LEVEL SECURITY;

--
-- Name: job_bookmarks job_bookmarks_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_bookmarks_delete ON public.job_bookmarks FOR DELETE TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_bookmarks.job_id) AND (j.tenant_id = public.current_tenant_id()))))));


--
-- Name: job_bookmarks job_bookmarks_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_bookmarks_insert ON public.job_bookmarks FOR INSERT TO authenticated WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_bookmarks.job_id) AND (j.tenant_id = public.current_tenant_id()))))));


--
-- Name: job_bookmarks job_bookmarks_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_bookmarks_select ON public.job_bookmarks FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.jobs j
  WHERE ((j.id = job_bookmarks.job_id) AND public.fc_tenant_visible(j.tenant_id))))));


--
-- Name: job_offer_responses; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_offer_responses ENABLE ROW LEVEL SECURITY;

--
-- Name: job_offer_responses job_offer_responses_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_offer_responses_delete ON public.job_offer_responses FOR DELETE TO authenticated USING (((responded_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = public.current_tenant_id()))))));


--
-- Name: job_offer_responses job_offer_responses_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_offer_responses_insert ON public.job_offer_responses FOR INSERT TO authenticated WITH CHECK (((responded_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = public.current_tenant_id()) AND (ol.status = 'sent'::text))))));


--
-- Name: job_offer_responses job_offer_responses_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_offer_responses_select ON public.job_offer_responses FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ol.id = job_offer_responses.offer_letter_id) AND public.fc_tenant_visible(j.tenant_id)))) AND ((( SELECT auth.uid() AS uid) IN ( SELECT ja.user_id
   FROM (public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
  WHERE (ol.id = job_offer_responses.offer_letter_id))) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE (ol.id = job_offer_responses.offer_letter_id))) OR public.fc_has_active_support_access(( SELECT j.tenant_id
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE (ol.id = job_offer_responses.offer_letter_id)), 'metadata'::text))));


--
-- Name: job_offer_responses job_offer_responses_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_offer_responses_update ON public.job_offer_responses FOR UPDATE TO authenticated USING (((EXISTS ( SELECT 1
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = public.current_tenant_id())))) AND ((responded_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE (ol.id = job_offer_responses.offer_letter_id)))))) WITH CHECK (((EXISTS ( SELECT 1
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = public.current_tenant_id())))) AND ((responded_by = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM ((public.offer_letters ol
     JOIN public.job_applications ja ON ((ja.id = ol.job_application_id)))
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE (ol.id = job_offer_responses.offer_letter_id))))));


--
-- Name: job_portal_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_portal_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: job_portal_audit_log job_portal_audit_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_portal_audit_log_service_all ON public.job_portal_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: job_portal_config; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.job_portal_config ENABLE ROW LEVEL SECURITY;

--
-- Name: job_portal_config job_portal_config_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY job_portal_config_service_all ON public.job_portal_config TO service_role USING (true) WITH CHECK (true);


--
-- Name: jobs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;

--
-- Name: jobs jobs_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY jobs_delete ON public.jobs FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: jobs jobs_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY jobs_insert ON public.jobs FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = jobs.company_id) AND (c.tenant_id = jobs.tenant_id))))) AND ((placement_drive_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.placement_drives pd
  WHERE ((pd.id = jobs.placement_drive_id) AND (pd.tenant_id = jobs.tenant_id)))))));


--
-- Name: jobs jobs_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY jobs_select ON public.jobs FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND public.fc_tenant_visible(tenant_id) AND ((status = 'published'::text) OR public.fc_is_placement_staff(tenant_id) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR (EXISTS ( SELECT 1
   FROM public.company_team_members ctm
  WHERE ((ctm.company_id = jobs.company_id) AND (ctm.user_id = ( SELECT auth.uid() AS uid)) AND (ctm.is_active = true)))))));


--
-- Name: jobs jobs_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY jobs_update ON public.jobs FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = jobs.company_id) AND (c.tenant_id = jobs.tenant_id))))) AND ((placement_drive_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.placement_drives pd
  WHERE ((pd.id = jobs.placement_drive_id) AND (pd.tenant_id = jobs.tenant_id)))))));


--
-- Name: mentee_profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentee_profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: mentee_profiles mentee_profiles_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentee_profiles_delete ON public.mentee_profiles FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))));


--
-- Name: mentee_profiles mentee_profiles_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentee_profiles_insert ON public.mentee_profiles FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))));


--
-- Name: mentee_profiles mentee_profiles_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentee_profiles_select ON public.mentee_profiles FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND public.fc_tenant_visible(tenant_id)));


--
-- Name: mentee_profiles mentee_profiles_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentee_profiles_update ON public.mentee_profiles FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))));


--
-- Name: mentees; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentees ENABLE ROW LEVEL SECURITY;

--
-- Name: mentees mentees_manage_owner_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentees_manage_owner_or_admin ON public.mentees TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: mentees mentees_select_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentees_select_authenticated ON public.mentees FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: mentor_availability; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentor_availability ENABLE ROW LEVEL SECURITY;

--
-- Name: mentor_availability mentor_availability_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_availability_delete ON public.mentor_availability FOR DELETE TO authenticated USING ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_availability.mentor_profile_id)), 'mentorship.manage'::text)));


--
-- Name: mentor_availability mentor_availability_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_availability_insert ON public.mentor_availability FOR INSERT TO authenticated WITH CHECK ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_availability.mentor_profile_id)), 'mentorship.manage'::text)));


--
-- Name: mentor_availability mentor_availability_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_availability_select ON public.mentor_availability FOR SELECT TO authenticated USING ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_availability.mentor_profile_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_availability.mentor_profile_id)), 'metadata'::text)));


--
-- Name: mentor_availability mentor_availability_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_availability_update ON public.mentor_availability FOR UPDATE TO authenticated USING ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_availability.mentor_profile_id)), 'mentorship.manage'::text))) WITH CHECK ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_availability.mentor_profile_id)), 'mentorship.manage'::text)));


--
-- Name: mentor_calendar_auth; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentor_calendar_auth ENABLE ROW LEVEL SECURITY;

--
-- Name: mentor_calendar_auth mentor_calendar_auth_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_calendar_auth_delete ON public.mentor_calendar_auth FOR DELETE TO authenticated USING ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)), 'mentorship.manage'::text)));


--
-- Name: mentor_calendar_auth mentor_calendar_auth_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_calendar_auth_insert ON public.mentor_calendar_auth FOR INSERT TO authenticated WITH CHECK ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)), 'mentorship.manage'::text)));


--
-- Name: mentor_calendar_auth mentor_calendar_auth_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_calendar_auth_select ON public.mentor_calendar_auth FOR SELECT TO authenticated USING ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)), 'metadata'::text)));


--
-- Name: mentor_calendar_auth mentor_calendar_auth_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_calendar_auth_update ON public.mentor_calendar_auth FOR UPDATE TO authenticated USING ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)), 'mentorship.manage'::text))) WITH CHECK ((public.fc_is_mentor_profile_owner(mentor_profile_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentor_profiles mp
  WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)), 'mentorship.manage'::text)));


--
-- Name: mentor_profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentor_profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: mentor_profiles mentor_profiles_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_profiles_delete ON public.mentor_profiles FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))));


--
-- Name: mentor_profiles mentor_profiles_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_profiles_insert ON public.mentor_profiles FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))));


--
-- Name: mentor_profiles mentor_profiles_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_profiles_select ON public.mentor_profiles FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND public.fc_tenant_visible(tenant_id)));


--
-- Name: mentor_profiles mentor_profiles_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentor_profiles_update ON public.mentor_profiles FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))));


--
-- Name: mentors; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentors ENABLE ROW LEVEL SECURITY;

--
-- Name: mentors mentors_manage_owner_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentors_manage_owner_or_admin ON public.mentors TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((((user_id = ( SELECT auth.uid() AS uid)) AND public.has_tenant_permission(tenant_id, 'mentorship.request'::text)) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: mentors mentors_select_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentors_select_authenticated ON public.mentors FOR SELECT TO authenticated USING (((visibility_consent = true) AND (public.has_tenant_permission(tenant_id, 'mentorship.access'::text) OR public.has_platform_permission('platform.tenants.manage'::text))));


--
-- Name: mentorship_appointments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_appointments ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_appointments mentorship_appointments_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_appointments_delete ON public.mentorship_appointments FOR DELETE TO authenticated USING ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_appointments.relationship_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_appointments mentorship_appointments_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_appointments_insert ON public.mentorship_appointments FOR INSERT TO authenticated WITH CHECK ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_appointments.relationship_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_appointments mentorship_appointments_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_appointments_select ON public.mentorship_appointments FOR SELECT TO authenticated USING ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_appointments.relationship_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_appointments.relationship_id)), 'metadata'::text)));


--
-- Name: mentorship_appointments mentorship_appointments_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_appointments_update ON public.mentorship_appointments FOR UPDATE TO authenticated USING ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_appointments.relationship_id)), 'mentorship.manage'::text))) WITH CHECK ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_appointments.relationship_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_audit_log mentorship_audit_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_audit_log_service_all ON public.mentorship_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: mentorship_feedback; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_feedback ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_feedback mentorship_feedback_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_feedback_delete ON public.mentorship_feedback FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship'::text) AND ((from_user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_feedback mentorship_feedback_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_feedback_insert ON public.mentorship_feedback FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship'::text) AND (from_user_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_relationship_participant(relationship_id)));


--
-- Name: mentorship_feedback mentorship_feedback_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_feedback_select ON public.mentorship_feedback FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR (from_user_id = ( SELECT auth.uid() AS uid)) OR (to_user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_feedback.relationship_id)), 'metadata'::text))));


--
-- Name: mentorship_goals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_goals ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_goals mentorship_goals_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_goals_delete ON public.mentorship_goals FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_goals mentorship_goals_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_goals_insert ON public.mentorship_goals FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_goals mentorship_goals_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_goals_select ON public.mentorship_goals FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'metadata'::text))));


--
-- Name: mentorship_goals mentorship_goals_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_goals_update ON public.mentorship_goals FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship.manage'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_messages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_messages ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_messages mentorship_messages_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_messages_delete ON public.mentorship_messages FOR DELETE TO authenticated USING (((sender_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_messages.relationship_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_messages mentorship_messages_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_messages_insert ON public.mentorship_messages FOR INSERT TO authenticated WITH CHECK (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_relationship_participant(relationship_id)));


--
-- Name: mentorship_messages mentorship_messages_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_messages_select ON public.mentorship_messages FOR SELECT TO authenticated USING ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_messages.relationship_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_messages.relationship_id)), 'metadata'::text)));


--
-- Name: mentorship_messages mentorship_messages_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_messages_update ON public.mentorship_messages FOR UPDATE TO authenticated USING ((sender_id = ( SELECT auth.uid() AS uid))) WITH CHECK (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_relationship_participant(relationship_id)));


--
-- Name: mentorship_plans; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_plans ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_plans mentorship_plans_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_plans_delete ON public.mentorship_plans FOR DELETE TO authenticated USING ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_plans.relationship_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_plans mentorship_plans_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_plans_insert ON public.mentorship_plans FOR INSERT TO authenticated WITH CHECK ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_plans.relationship_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_plans mentorship_plans_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_plans_select ON public.mentorship_plans FOR SELECT TO authenticated USING ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_plans.relationship_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_plans.relationship_id)), 'metadata'::text)));


--
-- Name: mentorship_plans mentorship_plans_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_plans_update ON public.mentorship_plans FOR UPDATE TO authenticated USING ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_plans.relationship_id)), 'mentorship.manage'::text))) WITH CHECK ((public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_plans.relationship_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_programs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_programs ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_programs mentorship_programs_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_programs_delete ON public.mentorship_programs FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)));


--
-- Name: mentorship_programs mentorship_programs_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_programs_insert ON public.mentorship_programs FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)));


--
-- Name: mentorship_programs mentorship_programs_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_programs_select ON public.mentorship_programs FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND public.fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: mentorship_programs mentorship_programs_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_programs_update ON public.mentorship_programs FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)));


--
-- Name: mentorship_progress; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_progress ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_progress mentorship_progress_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_progress_delete ON public.mentorship_progress FOR DELETE TO authenticated USING ((public.fc_is_relationship_participant(( SELECT g.relationship_id
   FROM public.mentorship_goals g
  WHERE (g.id = mentorship_progress.goal_id))) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_goals g ON ((g.relationship_id = mr.id)))
  WHERE (g.id = mentorship_progress.goal_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_progress mentorship_progress_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_progress_insert ON public.mentorship_progress FOR INSERT TO authenticated WITH CHECK ((public.fc_is_relationship_participant(( SELECT g.relationship_id
   FROM public.mentorship_goals g
  WHERE (g.id = mentorship_progress.goal_id))) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_goals g ON ((g.relationship_id = mr.id)))
  WHERE (g.id = mentorship_progress.goal_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_progress mentorship_progress_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_progress_select ON public.mentorship_progress FOR SELECT TO authenticated USING ((public.fc_is_relationship_participant(( SELECT g.relationship_id
   FROM public.mentorship_goals g
  WHERE (g.id = mentorship_progress.goal_id))) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_goals g ON ((g.relationship_id = mr.id)))
  WHERE (g.id = mentorship_progress.goal_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_goals g ON ((g.relationship_id = mr.id)))
  WHERE (g.id = mentorship_progress.goal_id)), 'metadata'::text)));


--
-- Name: mentorship_progress mentorship_progress_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_progress_update ON public.mentorship_progress FOR UPDATE TO authenticated USING ((public.fc_is_relationship_participant(( SELECT g.relationship_id
   FROM public.mentorship_goals g
  WHERE (g.id = mentorship_progress.goal_id))) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_goals g ON ((g.relationship_id = mr.id)))
  WHERE (g.id = mentorship_progress.goal_id)), 'mentorship.manage'::text))) WITH CHECK ((public.fc_is_relationship_participant(( SELECT g.relationship_id
   FROM public.mentorship_goals g
  WHERE (g.id = mentorship_progress.goal_id))) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_goals g ON ((g.relationship_id = mr.id)))
  WHERE (g.id = mentorship_progress.goal_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_rate_limits mentorship_rate_limits_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_rate_limits_service_all ON public.mentorship_rate_limits TO service_role USING (true) WITH CHECK (true);


--
-- Name: mentorship_relationships; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_relationships ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_relationships mentorship_relationships_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_relationships_delete ON public.mentorship_relationships FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_relationships mentorship_relationships_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_relationships_insert ON public.mentorship_relationships FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (public.fc_is_mentorship_participant(mentorship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_relationships mentorship_relationships_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_relationships_select ON public.mentorship_relationships FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'metadata'::text))));


--
-- Name: mentorship_relationships mentorship_relationships_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_relationships_update ON public.mentorship_relationships FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship.manage'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
  WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_requests mentorship_requests_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_requests_delete ON public.mentorship_requests FOR DELETE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id())))) AND (public.fc_mentorship_request_user(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorship_requests.mentorship_program_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_requests mentorship_requests_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_requests_insert ON public.mentorship_requests FOR INSERT TO authenticated WITH CHECK (((requester_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id()) AND (mp.status = 'active'::text))))));


--
-- Name: mentorship_requests mentorship_requests_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_requests_select ON public.mentorship_requests FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND public.fc_tenant_visible(mp.tenant_id)))) AND (public.fc_mentorship_request_user(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorship_requests.mentorship_program_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorship_requests.mentorship_program_id)), 'metadata'::text))));


--
-- Name: mentorship_requests mentorship_requests_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_requests_update ON public.mentorship_requests FOR UPDATE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id())))) AND (public.fc_mentorship_request_user(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorship_requests.mentorship_program_id)), 'mentorship.manage'::text)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id())))) AND (public.fc_mentorship_request_user(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorship_requests.mentorship_program_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_schedule_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_schedule_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_schedule_audit mentorship_schedule_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_schedule_audit_service_all ON public.mentorship_schedule_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: mentorship_session_feedback; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_session_feedback ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_session_feedback mentorship_session_feedback_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_session_feedback_delete ON public.mentorship_session_feedback FOR DELETE TO authenticated USING (((from_user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_sessions s ON ((s.relationship_id = mr.id)))
  WHERE (s.id = mentorship_session_feedback.session_id)), 'mentorship.manage'::text)));


--
-- Name: mentorship_session_feedback mentorship_session_feedback_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_session_feedback_insert ON public.mentorship_session_feedback FOR INSERT TO authenticated WITH CHECK (((from_user_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_relationship_participant(( SELECT s.relationship_id
   FROM public.mentorship_sessions s
  WHERE (s.id = mentorship_session_feedback.session_id)))));


--
-- Name: mentorship_session_feedback mentorship_session_feedback_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_session_feedback_select ON public.mentorship_session_feedback FOR SELECT TO authenticated USING ((public.fc_is_relationship_participant(( SELECT s.relationship_id
   FROM public.mentorship_sessions s
  WHERE (s.id = mentorship_session_feedback.session_id))) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_sessions s ON ((s.relationship_id = mr.id)))
  WHERE (s.id = mentorship_session_feedback.session_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM (((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
     JOIN public.mentorship_sessions s ON ((s.relationship_id = mr.id)))
  WHERE (s.id = mentorship_session_feedback.session_id)), 'metadata'::text)));


--
-- Name: mentorship_sessions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorship_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorship_sessions mentorship_sessions_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_sessions_delete ON public.mentorship_sessions FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_sessions mentorship_sessions_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_sessions_insert ON public.mentorship_sessions FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorship_sessions mentorship_sessions_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_sessions_select ON public.mentorship_sessions FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'metadata'::text))));


--
-- Name: mentorship_sessions mentorship_sessions_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorship_sessions_update ON public.mentorship_sessions FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship.manage'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (public.fc_is_relationship_participant(relationship_id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM ((public.mentorship_programs mp
     JOIN public.mentorships m ON ((m.mentorship_program_id = mp.id)))
     JOIN public.mentorship_relationships mr ON ((mr.mentorship_id = m.id)))
  WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship.manage'::text))));


--
-- Name: mentorships; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.mentorships ENABLE ROW LEVEL SECURITY;

--
-- Name: mentorships mentorships_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorships_delete ON public.mentorships FOR DELETE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id())))) AND (public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorships.mentorship_program_id)), 'mentorship.manage'::text) OR public.fc_is_mentorship_participant(id))));


--
-- Name: mentorships mentorships_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorships_insert ON public.mentorships FOR INSERT TO authenticated WITH CHECK (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id())))) AND (public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorships.mentorship_program_id)), 'mentorship.manage'::text) OR (mentor_id = ( SELECT auth.uid() AS uid)) OR (mentee_id = ( SELECT auth.uid() AS uid)))));


--
-- Name: mentorships mentorships_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorships_select ON public.mentorships FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorships.mentorship_program_id) AND public.fc_tenant_visible(mp.tenant_id)))) AND (public.fc_is_mentorship_participant(id) OR public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorships.mentorship_program_id)), 'mentorship.manage'::text) OR public.fc_has_active_support_access(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorships.mentorship_program_id)), 'metadata'::text))));


--
-- Name: mentorships mentorships_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY mentorships_update ON public.mentorships FOR UPDATE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id())))) AND (public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorships.mentorship_program_id)), 'mentorship.manage'::text) OR public.fc_is_mentorship_participant(id)))) WITH CHECK (((EXISTS ( SELECT 1
   FROM public.mentorship_programs mp
  WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = public.current_tenant_id())))) AND (public.has_tenant_permission(( SELECT mp.tenant_id
   FROM public.mentorship_programs mp
  WHERE (mp.id = mentorships.mentorship_program_id)), 'mentorship.manage'::text) OR public.fc_is_mentorship_participant(id))));


--
-- Name: messages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

--
-- Name: messages messages_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY messages_delete ON public.messages FOR DELETE TO authenticated USING (((sender_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = messages.conversation_id) AND (c.tenant_id = public.current_tenant_id()) AND (public.fc_is_conversation_admin(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text)))))));


--
-- Name: messages messages_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY messages_insert ON public.messages FOR INSERT TO authenticated WITH CHECK (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_conversation_participant(conversation_id)));


--
-- Name: messages messages_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY messages_select ON public.messages FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.conversations c
  WHERE ((c.id = messages.conversation_id) AND public.fc_tenant_visible(c.tenant_id) AND (public.fc_is_conversation_participant(c.id) OR public.has_tenant_permission(c.tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(c.tenant_id, 'metadata'::text))))));


--
-- Name: messages messages_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY messages_update ON public.messages FOR UPDATE TO authenticated USING (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_conversation_participant(conversation_id))) WITH CHECK (((sender_id = ( SELECT auth.uid() AS uid)) AND public.fc_is_conversation_participant(conversation_id)));


--
-- Name: module_catalog; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.module_catalog ENABLE ROW LEVEL SECURITY;

--
-- Name: module_catalog module_catalog_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY module_catalog_platform_write ON public.module_catalog TO authenticated USING (public.has_platform_permission('platform.packages.manage'::text)) WITH CHECK (public.has_platform_permission('platform.packages.manage'::text));


--
-- Name: module_catalog module_catalog_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY module_catalog_select ON public.module_catalog FOR SELECT TO authenticated, anon USING ((is_active = true));


--
-- Name: module_templates; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.module_templates ENABLE ROW LEVEL SECURITY;

--
-- Name: module_templates module_templates_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY module_templates_select_active ON public.module_templates FOR SELECT TO authenticated USING (((is_active = true) AND (EXISTS ( SELECT 1
   FROM public.module_catalog mc
  WHERE ((mc.module_key = module_templates.module_key) AND (mc.is_active = true))))));


--
-- Name: module_templates module_templates_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY module_templates_write_platform_admin ON public.module_templates TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: networking_group_members; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.networking_group_members ENABLE ROW LEVEL SECURITY;

--
-- Name: networking_group_members networking_group_members_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY networking_group_members_select ON public.networking_group_members FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.networking_groups ng
  WHERE ((ng.id = networking_group_members.networking_group_id) AND public.fc_tenant_visible(ng.tenant_id) AND (public._is_networking_group_member(ng.id) OR public.has_tenant_permission(ng.tenant_id, 'tenant.members.manage'::text))))));


--
-- Name: networking_group_members networking_group_members_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY networking_group_members_write ON public.networking_group_members TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.networking_groups ng
  WHERE ((ng.id = networking_group_members.networking_group_id) AND public.fc_tenant_visible(ng.tenant_id) AND ((networking_group_members.user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(ng.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(ng.tenant_id, 'sensitive'::text)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.networking_groups ng
  WHERE ((ng.id = networking_group_members.networking_group_id) AND public.fc_tenant_visible(ng.tenant_id) AND ((networking_group_members.user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(ng.tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(ng.tenant_id, 'sensitive'::text))))));


--
-- Name: networking_groups; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.networking_groups ENABLE ROW LEVEL SECURITY;

--
-- Name: networking_groups networking_groups_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY networking_groups_delete ON public.networking_groups FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: networking_groups networking_groups_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY networking_groups_insert ON public.networking_groups FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)));


--
-- Name: networking_groups networking_groups_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY networking_groups_select ON public.networking_groups FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND public.fc_tenant_visible(tenant_id)));


--
-- Name: networking_groups networking_groups_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY networking_groups_update ON public.networking_groups FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (created_by = ( SELECT auth.uid() AS uid)) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR (created_by = ( SELECT auth.uid() AS uid)) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: news; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.news ENABLE ROW LEVEL SECURITY;

--
-- Name: news_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.news_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: news_audit_log news_audit_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_audit_log_service_all ON public.news_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: news_categories; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.news_categories ENABLE ROW LEVEL SECURITY;

--
-- Name: news_categories news_categories_manage_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_categories_manage_admin ON public.news_categories TO authenticated USING ((public.has_tenant_permission(tenant_id, 'news.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'news.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: news_categories news_categories_select_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_categories_select_authenticated ON public.news_categories FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'news.access'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: news_comment_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.news_comment_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: news_comment_audit_log news_comment_audit_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_comment_audit_log_service_all ON public.news_comment_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: news_comments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.news_comments ENABLE ROW LEVEL SECURITY;

--
-- Name: news_comments news_comments_manage_owner_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_comments_manage_owner_or_admin ON public.news_comments TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'news.moderate'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND public.has_tenant_permission(tenant_id, 'news.comment'::text)));


--
-- Name: news_comments news_comments_select_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_comments_select_authenticated ON public.news_comments FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'news.access'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: news news_manage_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_manage_admin ON public.news TO authenticated USING ((public.has_tenant_permission(tenant_id, 'news.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'news.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: news news_select_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_select_authenticated ON public.news FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'news.access'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: news_views; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.news_views ENABLE ROW LEVEL SECURITY;

--
-- Name: news_views news_views_insert_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_views_insert_authenticated ON public.news_views FOR INSERT TO authenticated WITH CHECK (public.has_tenant_permission(tenant_id, 'news.access'::text));


--
-- Name: news_views news_views_select_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY news_views_select_admin ON public.news_views FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'news.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: notification_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_audit_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_audit_log ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_audit_log notification_audit_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_audit_log_service_all ON public.notification_audit_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: notification_audit notification_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_audit_service_all ON public.notification_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: notification_delivery_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_delivery_log ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_delivery_log notification_delivery_log_insert_join; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_delivery_log_insert_join ON public.notification_delivery_log FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.notifications n
  WHERE ((n.id = notification_delivery_log.notification_id) AND (n.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(n.tenant_id, 'tenant.content.moderate'::text)))));


--
-- Name: notification_delivery_log notification_delivery_log_select_join; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_delivery_log_select_join ON public.notification_delivery_log FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.notifications n
  WHERE ((n.id = notification_delivery_log.notification_id) AND ((n.user_id = ( SELECT auth.uid() AS uid)) OR ((n.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(n.tenant_id, 'tenant.content.moderate'::text)) OR public.fc_has_active_support_access(n.tenant_id, 'metadata'::text))))));


--
-- Name: notification_digest_queue; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_digest_queue ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_digest_queue notification_digest_queue_insert_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_digest_queue_insert_admin ON public.notification_digest_queue FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: notification_digest_queue notification_digest_queue_select_user_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_digest_queue_select_user_or_admin ON public.notification_digest_queue FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND ((user_id = ( SELECT auth.uid() AS uid)) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: notification_digests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_digests ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_digests notification_digests_insert_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_digests_insert_admin ON public.notification_digests FOR INSERT TO authenticated WITH CHECK (((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: notification_digests notification_digests_select_user_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_digests_select_user_or_admin ON public.notification_digests FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text)));


--
-- Name: notification_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_events ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_events notification_events_insert_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_events_insert_tenant_admin ON public.notification_events FOR INSERT TO authenticated WITH CHECK (((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: notification_events notification_events_select_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_events_select_tenant_admin ON public.notification_events FOR SELECT TO authenticated USING ((public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text))));


--
-- Name: notification_preferences; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_preferences notification_preferences_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_preferences_insert_own ON public.notification_preferences FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT auth.uid() AS uid)) AND ((tenant_id IS NULL) OR (tenant_id = public.current_tenant_id()))));


--
-- Name: notification_preferences notification_preferences_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_preferences_select_own ON public.notification_preferences FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT auth.uid() AS uid))));


--
-- Name: notification_preferences notification_preferences_update_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_preferences_update_own ON public.notification_preferences FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT auth.uid() AS uid)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT auth.uid() AS uid))));


--
-- Name: notification_provider_configs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notification_provider_configs ENABLE ROW LEVEL SECURITY;

--
-- Name: notification_provider_configs notification_provider_configs_select_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_provider_configs_select_admin ON public.notification_provider_configs FOR SELECT TO authenticated USING ((((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text)));


--
-- Name: notification_provider_configs notification_provider_configs_write_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notification_provider_configs_write_admin ON public.notification_provider_configs TO authenticated USING (((tenant_id IS NOT NULL) AND (public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)))) WITH CHECK (((tenant_id IS NOT NULL) AND (public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))));


--
-- Name: notifications; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

--
-- Name: notifications notifications_insert_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notifications_insert_tenant_admin ON public.notifications FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: notifications notifications_select_own_or_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notifications_select_own_or_tenant_admin ON public.notifications FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND ((user_id = ( SELECT auth.uid() AS uid)) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: notifications notifications_update_own_read; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notifications_update_own_read ON public.notifications FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT auth.uid() AS uid)))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT auth.uid() AS uid)) AND (tenant_id = public.current_tenant_id())));


--
-- Name: notifications notifications_update_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY notifications_update_tenant_admin ON public.notifications FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.content.moderate'::text)));


--
-- Name: oauth_tokens; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.oauth_tokens ENABLE ROW LEVEL SECURITY;

--
-- Name: oauth_tokens oauth_tokens_select_owner_or_service; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY oauth_tokens_select_owner_or_service ON public.oauth_tokens FOR SELECT TO authenticated, service_role USING (((user_id = ( SELECT auth.uid() AS uid)) OR (auth.role() = 'service_role'::text)));


--
-- Name: oauth_tokens oauth_tokens_write_owner_or_service; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY oauth_tokens_write_owner_or_service ON public.oauth_tokens TO authenticated, service_role USING (((user_id = ( SELECT auth.uid() AS uid)) OR (auth.role() = 'service_role'::text))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR (auth.role() = 'service_role'::text)));


--
-- Name: offer_letters; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.offer_letters ENABLE ROW LEVEL SECURITY;

--
-- Name: offer_letters offer_letters_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY offer_letters_delete ON public.offer_letters FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.job_applications ja
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(j.tenant_id)))));


--
-- Name: offer_letters offer_letters_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY offer_letters_insert ON public.offer_letters FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.job_applications ja
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(j.tenant_id)))));


--
-- Name: offer_letters offer_letters_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY offer_letters_select ON public.offer_letters FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM (public.job_applications ja
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ja.id = offer_letters.job_application_id) AND public.fc_tenant_visible(j.tenant_id)))) AND ((( SELECT auth.uid() AS uid) = ( SELECT ja.user_id
   FROM public.job_applications ja
  WHERE (ja.id = offer_letters.job_application_id))) OR public.fc_is_placement_staff(( SELECT j.tenant_id
   FROM (public.job_applications ja
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE (ja.id = offer_letters.job_application_id))) OR public.fc_has_active_support_access(( SELECT j.tenant_id
   FROM (public.job_applications ja
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE (ja.id = offer_letters.job_application_id)), 'metadata'::text))));


--
-- Name: offer_letters offer_letters_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY offer_letters_update ON public.offer_letters FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.job_applications ja
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(j.tenant_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.job_applications ja
     JOIN public.jobs j ON ((j.id = ja.job_id)))
  WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(j.tenant_id)))));


--
-- Name: package_features; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.package_features ENABLE ROW LEVEL SECURITY;

--
-- Name: package_features package_features_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY package_features_platform_write ON public.package_features TO authenticated USING (public.has_platform_permission('platform.packages.manage'::text)) WITH CHECK (public.has_platform_permission('platform.packages.manage'::text));


--
-- Name: package_features package_features_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY package_features_select ON public.package_features FOR SELECT TO authenticated USING (true);


--
-- Name: packages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;

--
-- Name: packages packages_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY packages_platform_write ON public.packages TO authenticated USING (public.has_platform_permission('platform.packages.manage'::text)) WITH CHECK (public.has_platform_permission('platform.packages.manage'::text));


--
-- Name: packages packages_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY packages_select ON public.packages FOR SELECT TO authenticated, anon USING ((is_active = true));


--
-- Name: password_reset_tokens; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.password_reset_tokens ENABLE ROW LEVEL SECURITY;

--
-- Name: password_reset_tokens password_reset_tokens_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY password_reset_tokens_service_all ON public.password_reset_tokens TO service_role USING (true) WITH CHECK (true);


--
-- Name: password_reset_tokens password_reset_tokens_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY password_reset_tokens_user_all ON public.password_reset_tokens TO authenticated USING ((profile_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((profile_id = ( SELECT auth.uid() AS uid)));


--
-- Name: payment_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.payment_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: payment_rate_limits payment_rate_limits_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY payment_rate_limits_service_all ON public.payment_rate_limits TO service_role USING (true) WITH CHECK (true);


--
-- Name: payment_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.payment_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: payment_settings payment_settings_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY payment_settings_service_all ON public.payment_settings TO service_role USING (true) WITH CHECK (true);


--
-- Name: permission_catalog; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.permission_catalog ENABLE ROW LEVEL SECURITY;

--
-- Name: permission_catalog permission_catalog_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY permission_catalog_platform_write ON public.permission_catalog TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: permission_catalog permission_catalog_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY permission_catalog_select ON public.permission_catalog FOR SELECT TO authenticated, anon USING (true);


--
-- Name: placement_drives; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.placement_drives ENABLE ROW LEVEL SECURITY;

--
-- Name: placement_drives placement_drives_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_drives_delete ON public.placement_drives FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: placement_drives placement_drives_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_drives_insert ON public.placement_drives FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: placement_drives placement_drives_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_drives_select ON public.placement_drives FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND public.fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR public.fc_is_placement_staff(tenant_id) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: placement_drives placement_drives_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_drives_update ON public.placement_drives FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: placement_eligibility_overrides; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.placement_eligibility_overrides ENABLE ROW LEVEL SECURITY;

--
-- Name: placement_eligibility_overrides placement_eligibility_overrides_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_overrides_delete ON public.placement_eligibility_overrides FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.placement_eligibility_rules er
  WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(er.tenant_id)))));


--
-- Name: placement_eligibility_overrides placement_eligibility_overrides_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_overrides_insert ON public.placement_eligibility_overrides FOR INSERT TO authenticated WITH CHECK (((EXISTS ( SELECT 1
   FROM public.placement_eligibility_rules er
  WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(er.tenant_id)))) AND (EXISTS ( SELECT 1
   FROM public.student_placement_profiles sp
  WHERE ((sp.id = placement_eligibility_overrides.student_placement_profile_id) AND (sp.tenant_id = public.current_tenant_id()))))));


--
-- Name: placement_eligibility_overrides placement_eligibility_overrides_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_overrides_select ON public.placement_eligibility_overrides FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.placement_eligibility_rules er
  WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND public.fc_tenant_visible(er.tenant_id)))) AND ((( SELECT auth.uid() AS uid) = ( SELECT sp.user_id
   FROM public.student_placement_profiles sp
  WHERE (sp.id = placement_eligibility_overrides.student_placement_profile_id))) OR public.fc_is_placement_staff(( SELECT er.tenant_id
   FROM public.placement_eligibility_rules er
  WHERE (er.id = placement_eligibility_overrides.placement_eligibility_rule_id))) OR public.fc_has_active_support_access(( SELECT er.tenant_id
   FROM public.placement_eligibility_rules er
  WHERE (er.id = placement_eligibility_overrides.placement_eligibility_rule_id)), 'metadata'::text))));


--
-- Name: placement_eligibility_overrides placement_eligibility_overrides_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_overrides_update ON public.placement_eligibility_overrides FOR UPDATE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.placement_eligibility_rules er
  WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(er.tenant_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.placement_eligibility_rules er
  WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(er.tenant_id)))));


--
-- Name: placement_eligibility_rules; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.placement_eligibility_rules ENABLE ROW LEVEL SECURITY;

--
-- Name: placement_eligibility_rules placement_eligibility_rules_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_rules_delete ON public.placement_eligibility_rules FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: placement_eligibility_rules placement_eligibility_rules_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_rules_insert ON public.placement_eligibility_rules FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: placement_eligibility_rules placement_eligibility_rules_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_rules_select ON public.placement_eligibility_rules FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND public.fc_tenant_visible(tenant_id)));


--
-- Name: placement_eligibility_rules placement_eligibility_rules_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY placement_eligibility_rules_update ON public.placement_eligibility_rules FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: platform_memberships; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.platform_memberships ENABLE ROW LEVEL SECURITY;

--
-- Name: platform_memberships platform_memberships_delete_owner; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY platform_memberships_delete_owner ON public.platform_memberships FOR DELETE TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: platform_memberships platform_memberships_insert_owner; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY platform_memberships_insert_owner ON public.platform_memberships FOR INSERT TO authenticated WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: platform_memberships platform_memberships_select_own_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY platform_memberships_select_own_or_admin ON public.platform_memberships FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: platform_memberships platform_memberships_update_owner; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY platform_memberships_update_owner ON public.platform_memberships FOR UPDATE TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: privacy_consents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.privacy_consents ENABLE ROW LEVEL SECURITY;

--
-- Name: privacy_consents privacy_consents_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY privacy_consents_service_all ON public.privacy_consents TO service_role USING (true) WITH CHECK (true);


--
-- Name: privacy_consents privacy_consents_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY privacy_consents_user_all ON public.privacy_consents TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: privacy_incidents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.privacy_incidents ENABLE ROW LEVEL SECURITY;

--
-- Name: privacy_incidents privacy_incidents_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY privacy_incidents_service_all ON public.privacy_incidents TO service_role USING (true) WITH CHECK (true);


--
-- Name: profile_achievements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_achievements ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_achievements profile_achievements_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_achievements_select ON public.profile_achievements FOR SELECT TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND public.fc_tenant_visible(public._profile_tenant_id(profile_id)))));


--
-- Name: profile_achievements profile_achievements_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_achievements_write ON public.profile_achievements TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text))) WITH CHECK (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text)));


--
-- Name: profile_approval_audit; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_approval_audit ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_approval_audit profile_approval_audit_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_approval_audit_service_all ON public.profile_approval_audit TO service_role USING (true) WITH CHECK (true);


--
-- Name: profile_approval_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_approval_log ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_approval_log profile_approval_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_approval_log_service_all ON public.profile_approval_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: profile_approval_workflow; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_approval_workflow ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_approval_workflow profile_approval_workflow_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_approval_workflow_delete ON public.profile_approval_workflow FOR DELETE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)));


--
-- Name: profile_approval_workflow profile_approval_workflow_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_approval_workflow_insert ON public.profile_approval_workflow FOR INSERT TO authenticated WITH CHECK ((((requested_by = ( SELECT auth.uid() AS uid)) AND public.fc_tenant_visible(tenant_id)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text)));


--
-- Name: profile_approval_workflow profile_approval_workflow_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_approval_workflow_select ON public.profile_approval_workflow FOR SELECT TO authenticated USING (((requested_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text)));


--
-- Name: profile_approval_workflow profile_approval_workflow_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_approval_workflow_update ON public.profile_approval_workflow FOR UPDATE TO authenticated USING ((((requested_by = ( SELECT auth.uid() AS uid)) AND (status = 'pending'::text)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR ((requested_by = ( SELECT auth.uid() AS uid)) AND (status = ANY (ARRAY['pending'::text, 'cancelled'::text])))));


--
-- Name: profile_bookmarks; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_bookmarks ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_bookmarks profile_bookmarks_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_bookmarks_delete ON public.profile_bookmarks FOR DELETE TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text)));


--
-- Name: profile_bookmarks profile_bookmarks_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_bookmarks_insert ON public.profile_bookmarks FOR INSERT TO authenticated WITH CHECK (((profile_id = ( SELECT auth.uid() AS uid)) AND public.fc_tenant_visible(public._profile_tenant_id(bookmarked_profile_id))));


--
-- Name: profile_bookmarks profile_bookmarks_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_bookmarks_select ON public.profile_bookmarks FOR SELECT TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'metadata'::text)));


--
-- Name: profile_bookmarks profile_bookmarks_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_bookmarks_update ON public.profile_bookmarks FOR UPDATE TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text))) WITH CHECK (((profile_id = ( SELECT auth.uid() AS uid)) AND public.fc_tenant_visible(public._profile_tenant_id(bookmarked_profile_id))));


--
-- Name: profile_degrees; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_degrees ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_degrees profile_degrees_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_degrees_select ON public.profile_degrees FOR SELECT TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND public.fc_tenant_visible(public._profile_tenant_id(profile_id)))));


--
-- Name: profile_degrees profile_degrees_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_degrees_write ON public.profile_degrees TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text))) WITH CHECK (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text)));


--
-- Name: profile_field_templates; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_field_templates ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_field_templates profile_field_templates_select_tenant; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_field_templates_select_tenant ON public.profile_field_templates FOR SELECT TO authenticated USING (public.fc_tenant_visible(tenant_id));


--
-- Name: profile_field_templates profile_field_templates_write_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_field_templates_write_admin ON public.profile_field_templates TO authenticated USING (public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text)) WITH CHECK (public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text));


--
-- Name: profile_views; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profile_views ENABLE ROW LEVEL SECURITY;

--
-- Name: profile_views profile_views_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_views_delete ON public.profile_views FOR DELETE TO authenticated USING (((viewer_profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(viewer_profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(viewer_profile_id), 'sensitive'::text)));


--
-- Name: profile_views profile_views_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_views_insert ON public.profile_views FOR INSERT TO authenticated WITH CHECK (((viewer_profile_id = ( SELECT auth.uid() AS uid)) AND public.fc_tenant_visible(public._profile_tenant_id(viewed_profile_id))));


--
-- Name: profile_views profile_views_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profile_views_select ON public.profile_views FOR SELECT TO authenticated USING (((viewer_profile_id = ( SELECT auth.uid() AS uid)) OR (viewed_profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(viewer_profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(viewer_profile_id), 'metadata'::text)));


--
-- Name: profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: profiles profiles_baseline_restrictive; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profiles_baseline_restrictive ON public.profiles AS RESTRICTIVE TO authenticated USING ((public.fc_tenant_visible(tenant_id) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.fc_tenant_visible(tenant_id) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: profiles profiles_delete_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profiles_delete_tenant_admin ON public.profiles FOR DELETE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: profiles profiles_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profiles_insert_own ON public.profiles FOR INSERT TO authenticated WITH CHECK (((id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: profiles profiles_select_own_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profiles_select_own_or_admin ON public.profiles FOR SELECT TO authenticated USING (((id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: profiles profiles_update_own_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY profiles_update_own_or_admin ON public.profiles FOR UPDATE TO authenticated USING (((id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.fc_tenant_visible(tenant_id) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'sensitive'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: programs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.programs ENABLE ROW LEVEL SECURITY;

--
-- Name: programs programs_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY programs_delete ON public.programs FOR DELETE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)));


--
-- Name: programs programs_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY programs_insert ON public.programs FOR INSERT TO authenticated WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)));


--
-- Name: programs programs_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY programs_select ON public.programs FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND public.fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR public.has_tenant_permission(tenant_id, 'mentorship.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: programs programs_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY programs_update ON public.programs FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text))) WITH CHECK ((public.fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'mentorship.manage'::text)));


--
-- Name: push_mock_outbox; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.push_mock_outbox ENABLE ROW LEVEL SECURITY;

--
-- Name: push_mock_outbox push_mock_outbox_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY push_mock_outbox_service_all ON public.push_mock_outbox TO service_role USING (true) WITH CHECK (true);


--
-- Name: push_tokens; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.push_tokens ENABLE ROW LEVEL SECURITY;

--
-- Name: push_tokens push_tokens_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY push_tokens_insert_own ON public.push_tokens FOR INSERT TO authenticated WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (tenant_id = public.current_tenant_id())));


--
-- Name: push_tokens push_tokens_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY push_tokens_select_own ON public.push_tokens FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: push_tokens push_tokens_update_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY push_tokens_update_own ON public.push_tokens FOR UPDATE TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (tenant_id = public.current_tenant_id())));


--
-- Name: rate_limit_buckets; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.rate_limit_buckets ENABLE ROW LEVEL SECURITY;

--
-- Name: rate_limit_buckets rate_limit_buckets_service_only; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY rate_limit_buckets_service_only ON public.rate_limit_buckets TO service_role USING (true) WITH CHECK (true);


--
-- Name: rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: rate_limits rate_limits_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY rate_limits_select_own ON public.rate_limits FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: registration_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.registration_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: registration_rate_limits registration_rate_limits_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY registration_rate_limits_service_all ON public.registration_rate_limits TO service_role USING (true) WITH CHECK (true);


--
-- Name: reported_messages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.reported_messages ENABLE ROW LEVEL SECURITY;

--
-- Name: reported_messages reported_messages_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY reported_messages_service_all ON public.reported_messages TO service_role USING (true) WITH CHECK (true);


--
-- Name: resources; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.resources ENABLE ROW LEVEL SECURITY;

--
-- Name: resources resources_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY resources_service_all ON public.resources TO service_role USING (true) WITH CHECK (true);


--
-- Name: resources resources_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY resources_user_all ON public.resources TO authenticated USING ((created_by = ( SELECT auth.uid() AS uid))) WITH CHECK ((created_by = ( SELECT auth.uid() AS uid)));


--
-- Name: resume_profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.resume_profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: resume_profiles resume_profiles_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY resume_profiles_select ON public.resume_profiles FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(user_id), 'tenant.members.manage'::text) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND public.fc_tenant_visible(public._profile_tenant_id(user_id)))));


--
-- Name: resume_profiles resume_profiles_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY resume_profiles_write ON public.resume_profiles TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(user_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive'::text))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(user_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive'::text)));


--
-- Name: retention_policies; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.retention_policies ENABLE ROW LEVEL SECURITY;

--
-- Name: retention_policies retention_policies_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY retention_policies_service_all ON public.retention_policies TO service_role USING (true) WITH CHECK (true);


--
-- Name: role_catalog; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.role_catalog ENABLE ROW LEVEL SECURITY;

--
-- Name: role_catalog role_catalog_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY role_catalog_platform_write ON public.role_catalog TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: role_catalog role_catalog_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY role_catalog_select ON public.role_catalog FOR SELECT TO authenticated, anon USING (true);


--
-- Name: role_permissions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.role_permissions ENABLE ROW LEVEL SECURITY;

--
-- Name: role_permissions role_permissions_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY role_permissions_platform_write ON public.role_permissions TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: role_permissions role_permissions_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY role_permissions_select ON public.role_permissions FOR SELECT TO authenticated USING (true);


--
-- Name: security_events; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.security_events ENABLE ROW LEVEL SECURITY;

--
-- Name: security_events security_events_select_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY security_events_select_admin ON public.security_events FOR SELECT TO authenticated USING ((public.has_platform_permission('platform.tenants.manage'::text) OR (tenant_id = public.current_tenant_id())));


--
-- Name: security_events security_events_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY security_events_service_all ON public.security_events TO service_role USING (true) WITH CHECK (true);


--
-- Name: security_question_attempts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.security_question_attempts ENABLE ROW LEVEL SECURITY;

--
-- Name: security_question_attempts security_question_attempts_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY security_question_attempts_select ON public.security_question_attempts FOR SELECT TO authenticated USING ((((tenant_id IS NOT NULL) AND public.fc_tenant_visible(tenant_id)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: security_question_attempts security_question_attempts_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY security_question_attempts_write ON public.security_question_attempts TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: security_questions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.security_questions ENABLE ROW LEVEL SECURITY;

--
-- Name: security_questions security_questions_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY security_questions_select ON public.security_questions FOR SELECT TO authenticated USING ((profile_id = ( SELECT auth.uid() AS uid)));


--
-- Name: security_questions security_questions_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY security_questions_write ON public.security_questions TO authenticated USING ((profile_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((profile_id = ( SELECT auth.uid() AS uid)));


--
-- Name: email_action_tokens service_role_can_manage_tokens; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY service_role_can_manage_tokens ON public.email_action_tokens TO service_role USING (true) WITH CHECK (true);


--
-- Name: sessions_history; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.sessions_history ENABLE ROW LEVEL SECURITY;

--
-- Name: sessions_history sessions_history_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY sessions_history_service_all ON public.sessions_history TO service_role USING (true) WITH CHECK (true);


--
-- Name: sessions_history sessions_history_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY sessions_history_user_all ON public.sessions_history TO authenticated USING (((mentor_id = ( SELECT auth.uid() AS uid)) OR (mentee_id = ( SELECT auth.uid() AS uid)))) WITH CHECK (((mentor_id = ( SELECT auth.uid() AS uid)) OR (mentee_id = ( SELECT auth.uid() AS uid))));


--
-- Name: smtp_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.smtp_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: smtp_settings smtp_settings_manage_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY smtp_settings_manage_admin ON public.smtp_settings TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: smtp_settings smtp_settings_select_authenticated; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY smtp_settings_select_authenticated ON public.smtp_settings FOR SELECT TO authenticated USING (((tenant_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: social_links; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.social_links ENABLE ROW LEVEL SECURITY;

--
-- Name: social_links social_links_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY social_links_select ON public.social_links FOR SELECT TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND public.fc_tenant_visible(public._profile_tenant_id(profile_id)))));


--
-- Name: social_links social_links_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY social_links_write ON public.social_links TO authenticated USING (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text))) WITH CHECK (((profile_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(profile_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(profile_id), 'sensitive'::text)));


--
-- Name: sso_provider_configs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.sso_provider_configs ENABLE ROW LEVEL SECURITY;

--
-- Name: sso_provider_configs sso_provider_configs_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY sso_provider_configs_select ON public.sso_provider_configs FOR SELECT TO authenticated USING ((((tenant_id IS NOT NULL) AND public.fc_tenant_visible(tenant_id)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: sso_provider_configs sso_provider_configs_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY sso_provider_configs_write ON public.sso_provider_configs TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: storage_backup_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.storage_backup_log ENABLE ROW LEVEL SECURITY;

--
-- Name: storage_backup_log storage_backup_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY storage_backup_log_service_all ON public.storage_backup_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: storage_backup_summaries; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.storage_backup_summaries ENABLE ROW LEVEL SECURITY;

--
-- Name: storage_backup_summaries storage_backup_summaries_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY storage_backup_summaries_service_all ON public.storage_backup_summaries TO service_role USING (true) WITH CHECK (true);


--
-- Name: student_placement_profiles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.student_placement_profiles ENABLE ROW LEVEL SECURITY;

--
-- Name: student_placement_profiles student_placement_profiles_delete; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY student_placement_profiles_delete ON public.student_placement_profiles FOR DELETE TO authenticated USING (((tenant_id = public.current_tenant_id()) AND public.fc_is_placement_staff(tenant_id)));


--
-- Name: student_placement_profiles student_placement_profiles_insert; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY student_placement_profiles_insert ON public.student_placement_profiles FOR INSERT TO authenticated WITH CHECK (((tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(tenant_id))));


--
-- Name: student_placement_profiles student_placement_profiles_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY student_placement_profiles_select ON public.student_placement_profiles FOR SELECT TO authenticated USING ((public.fc_tenant_visible(tenant_id) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(tenant_id) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: student_placement_profiles student_placement_profiles_update; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY student_placement_profiles_update ON public.student_placement_profiles FOR UPDATE TO authenticated USING (((tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(tenant_id)))) WITH CHECK (((tenant_id = public.current_tenant_id()) AND ((user_id = ( SELECT auth.uid() AS uid)) OR public.fc_is_placement_staff(tenant_id))));


--
-- Name: sub_processors; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.sub_processors ENABLE ROW LEVEL SECURITY;

--
-- Name: sub_processors sub_processors_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY sub_processors_select_active ON public.sub_processors FOR SELECT TO authenticated USING ((is_active = true));


--
-- Name: sub_processors sub_processors_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY sub_processors_write_platform_admin ON public.sub_processors TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: support_access_sessions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.support_access_sessions ENABLE ROW LEVEL SECURITY;

--
-- Name: support_access_sessions support_access_sessions_delete_platform; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_access_sessions_delete_platform ON public.support_access_sessions FOR DELETE TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: support_access_sessions support_access_sessions_insert_platform; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_access_sessions_insert_platform ON public.support_access_sessions FOR INSERT TO authenticated WITH CHECK (((tenant_id IS NOT NULL) AND (requested_by = ( SELECT auth.uid() AS uid)) AND public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: support_access_sessions support_access_sessions_insert_requester; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_access_sessions_insert_requester ON public.support_access_sessions FOR INSERT TO authenticated WITH CHECK ((((requested_by = ( SELECT auth.uid() AS uid)) AND public.fc_tenant_visible(tenant_id)) OR public.has_platform_permission('platform.support.access'::text)));


--
-- Name: support_access_sessions support_access_sessions_select_requester_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_access_sessions_select_requester_or_admin ON public.support_access_sessions FOR SELECT TO authenticated USING (((requested_by = ( SELECT auth.uid() AS uid)) OR (approved_by = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text) OR public.has_platform_permission('platform.support.access'::text)));


--
-- Name: support_access_sessions support_access_sessions_select_visible; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_access_sessions_select_visible ON public.support_access_sessions FOR SELECT TO authenticated USING (((requested_by = ( SELECT auth.uid() AS uid)) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)) OR ((tenant_id IS NOT NULL) AND public.has_platform_permission('platform.tenants.manage'::text))));


--
-- Name: support_access_sessions support_access_sessions_update_approval; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_access_sessions_update_approval ON public.support_access_sessions FOR UPDATE TO authenticated USING ((((requested_by = ( SELECT auth.uid() AS uid)) AND (status = 'requested'::public.support_session_status_enum)) OR public.has_platform_permission('platform.support.access'::text) OR ((sensitivity_level = 'metadata'::text) AND (status = ANY (ARRAY['requested'::public.support_session_status_enum, 'approved'::public.support_session_status_enum])) AND public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text)))) WITH CHECK ((((requested_by = ( SELECT auth.uid() AS uid)) AND (status = ANY (ARRAY['requested'::public.support_session_status_enum, 'revoked'::public.support_session_status_enum]))) OR public.has_platform_permission('platform.support.access'::text) OR ((sensitivity_level = 'metadata'::text) AND (status = ANY (ARRAY['requested'::public.support_session_status_enum, 'approved'::public.support_session_status_enum, 'denied'::public.support_session_status_enum])) AND public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text))));


--
-- Name: support_access_sessions support_access_sessions_update_platform; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_access_sessions_update_platform ON public.support_access_sessions FOR UPDATE TO authenticated USING (((tenant_id IS NOT NULL) AND public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK (((tenant_id IS NOT NULL) AND public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: support_article_feedback; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.support_article_feedback ENABLE ROW LEVEL SECURITY;

--
-- Name: support_article_feedback support_article_feedback_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_article_feedback_select ON public.support_article_feedback FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: support_article_feedback support_article_feedback_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_article_feedback_write ON public.support_article_feedback TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: support_articles; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.support_articles ENABLE ROW LEVEL SECURITY;

--
-- Name: support_articles support_articles_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_articles_select ON public.support_articles FOR SELECT TO authenticated USING ((((tenant_id IS NOT NULL) AND public.fc_tenant_visible(tenant_id)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: support_articles support_articles_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_articles_write ON public.support_articles TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: support_search_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.support_search_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: support_search_logs support_search_logs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_search_logs_service_all ON public.support_search_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: support_ticket_messages; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.support_ticket_messages ENABLE ROW LEVEL SECURITY;

--
-- Name: support_ticket_messages support_ticket_messages_insert_internal_note; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_ticket_messages_insert_internal_note ON public.support_ticket_messages FOR INSERT TO authenticated WITH CHECK (((is_internal = true) AND (author_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.support_tickets t
  WHERE ((t.id = support_ticket_messages.support_ticket_id) AND public.fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND (((t.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(t.tenant_id, 'tenant.members.manage'::text)) OR ((t.tenant_id IS NOT NULL) AND public.fc_has_active_support_access(t.tenant_id, 'metadata'::text)) OR (t.assignee_id = ( SELECT auth.uid() AS uid))))))));


--
-- Name: support_ticket_messages support_ticket_messages_insert_public_reply; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_ticket_messages_insert_public_reply ON public.support_ticket_messages FOR INSERT TO authenticated WITH CHECK (((is_internal = false) AND (author_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM public.support_tickets t
  WHERE ((t.id = support_ticket_messages.support_ticket_id) AND public.fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND ((t.requester_id = ( SELECT auth.uid() AS uid)) OR (t.assignee_id = ( SELECT auth.uid() AS uid)) OR ((t.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(t.tenant_id, 'tenant.members.manage'::text)) OR ((t.tenant_id IS NOT NULL) AND public.fc_has_active_support_access(t.tenant_id, 'metadata'::text))))))));


--
-- Name: support_ticket_messages support_ticket_messages_select_join; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_ticket_messages_select_join ON public.support_ticket_messages FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.support_tickets t
  WHERE ((t.id = support_ticket_messages.support_ticket_id) AND public.fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND ((t.requester_id = ( SELECT auth.uid() AS uid)) OR (t.assignee_id = ( SELECT auth.uid() AS uid)) OR ((t.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(t.tenant_id, 'tenant.members.manage'::text)) OR ((t.tenant_id IS NOT NULL) AND public.fc_has_active_support_access(t.tenant_id, 'metadata'::text)))))) AND ((is_internal = false) OR (EXISTS ( SELECT 1
   FROM public.support_tickets t
  WHERE ((t.id = support_ticket_messages.support_ticket_id) AND public.fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND ((t.assignee_id = ( SELECT auth.uid() AS uid)) OR ((t.tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(t.tenant_id, 'tenant.members.manage'::text)) OR ((t.tenant_id IS NOT NULL) AND public.fc_has_active_support_access(t.tenant_id, 'metadata'::text)))))))));


--
-- Name: support_ticket_status_history; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.support_ticket_status_history ENABLE ROW LEVEL SECURITY;

--
-- Name: support_ticket_status_history support_ticket_status_history_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_ticket_status_history_select ON public.support_ticket_status_history FOR SELECT TO authenticated USING ((((tenant_id IS NOT NULL) AND public.fc_tenant_visible(tenant_id)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: support_ticket_status_history support_ticket_status_history_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_ticket_status_history_write ON public.support_ticket_status_history TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: support_tickets; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.support_tickets ENABLE ROW LEVEL SECURITY;

--
-- Name: support_tickets support_tickets_insert_own_or_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_tickets_insert_own_or_admin ON public.support_tickets FOR INSERT TO authenticated WITH CHECK (((tenant_id IS NOT NULL) AND public.fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND (((requester_id = ( SELECT auth.uid() AS uid)) AND (tenant_id = public.current_tenant_id())) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text))));


--
-- Name: support_tickets support_tickets_select_visible; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_tickets_select_visible ON public.support_tickets FOR SELECT TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND ((requester_id = ( SELECT auth.uid() AS uid)) OR (assignee_id = ( SELECT auth.uid() AS uid)) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)) OR ((tenant_id IS NOT NULL) AND public.fc_has_active_support_access(tenant_id, 'metadata'::text)))));


--
-- Name: support_tickets support_tickets_update_tenant_admin_or_platform; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY support_tickets_update_tenant_admin_or_platform ON public.support_tickets FOR UPDATE TO authenticated USING ((public.fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND (((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)) OR ((tenant_id IS NOT NULL) AND public.fc_has_active_support_access(tenant_id, 'metadata'::text)) OR ((requester_id = ( SELECT auth.uid() AS uid)) AND (status = 'open'::public.support_ticket_status_enum))))) WITH CHECK (((tenant_id IS NOT NULL) AND public.fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND (((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text)) OR public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR ((requester_id = ( SELECT auth.uid() AS uid)) AND (status = 'open'::public.support_ticket_status_enum)))));


--
-- Name: system_alerts; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.system_alerts ENABLE ROW LEVEL SECURITY;

--
-- Name: system_alerts system_alerts_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY system_alerts_service_all ON public.system_alerts TO service_role USING (true) WITH CHECK (true);


--
-- Name: system_analytics; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.system_analytics ENABLE ROW LEVEL SECURITY;

--
-- Name: system_analytics system_analytics_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY system_analytics_service_all ON public.system_analytics TO service_role USING (true) WITH CHECK (true);


--
-- Name: telegram_verification_tokens; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.telegram_verification_tokens ENABLE ROW LEVEL SECURITY;

--
-- Name: telegram_verification_tokens telegram_verification_tokens_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY telegram_verification_tokens_select ON public.telegram_verification_tokens FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: telegram_verification_tokens telegram_verification_tokens_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY telegram_verification_tokens_write ON public.telegram_verification_tokens TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: template_approvals; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.template_approvals ENABLE ROW LEVEL SECURITY;

--
-- Name: template_approvals template_approvals_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY template_approvals_select_active ON public.template_approvals FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.template_packs tp
  WHERE (tp.id = template_approvals.template_pack_id))));


--
-- Name: template_approvals template_approvals_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY template_approvals_write_platform_admin ON public.template_approvals TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: template_pack_items; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.template_pack_items ENABLE ROW LEVEL SECURITY;

--
-- Name: template_pack_items template_pack_items_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY template_pack_items_select_active ON public.template_pack_items FOR SELECT TO authenticated USING (((is_active = true) AND (EXISTS ( SELECT 1
   FROM public.template_packs tp
  WHERE ((tp.id = template_pack_items.template_pack_id) AND (tp.is_active = true)))) AND (EXISTS ( SELECT 1
   FROM public.module_templates mt
  WHERE ((mt.id = template_pack_items.module_template_id) AND (mt.is_active = true))))));


--
-- Name: template_pack_items template_pack_items_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY template_pack_items_write_platform_admin ON public.template_pack_items TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: template_packs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.template_packs ENABLE ROW LEVEL SECURITY;

--
-- Name: template_packs template_packs_select_active; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY template_packs_select_active ON public.template_packs FOR SELECT TO authenticated USING ((is_active = true));


--
-- Name: template_packs template_packs_write_platform_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY template_packs_write_platform_admin ON public.template_packs TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: tenant_customizations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenant_customizations ENABLE ROW LEVEL SECURITY;

--
-- Name: tenant_customizations tenant_customizations_select_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_customizations_select_tenant_admin ON public.tenant_customizations FOR SELECT TO authenticated USING ((((tenant_id IS NOT NULL) AND public.fc_has_active_support_access(tenant_id, 'metadata'::text)) OR ((tenant_id = public.current_tenant_id()) AND public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text))));


--
-- Name: tenant_customizations tenant_customizations_write_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_customizations_write_tenant_admin ON public.tenant_customizations TO authenticated USING (((tenant_id IS NOT NULL) AND (public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text)))) WITH CHECK (((tenant_id IS NOT NULL) AND (public.fc_has_active_support_access(tenant_id, 'metadata'::text) OR public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text))));


--
-- Name: tenant_entitlements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenant_entitlements ENABLE ROW LEVEL SECURITY;

--
-- Name: tenant_entitlements tenant_entitlements_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_entitlements_platform_write ON public.tenant_entitlements TO authenticated USING (public.has_platform_permission('platform.entitlements.manage'::text)) WITH CHECK (public.has_platform_permission('platform.entitlements.manage'::text));


--
-- Name: tenant_entitlements tenant_entitlements_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_entitlements_select ON public.tenant_entitlements FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text) OR public.has_platform_permission('platform.entitlements.manage'::text)));


--
-- Name: tenant_feature_flags; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenant_feature_flags ENABLE ROW LEVEL SECURITY;

--
-- Name: tenant_feature_flags tenant_feature_flags_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_feature_flags_select ON public.tenant_feature_flags FOR SELECT TO authenticated USING ((((tenant_id IS NOT NULL) AND public.fc_tenant_visible(tenant_id)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_feature_flags tenant_feature_flags_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_feature_flags_write ON public.tenant_feature_flags TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_invitations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenant_invitations ENABLE ROW LEVEL SECURITY;

--
-- Name: tenant_invitations tenant_invitations_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_invitations_select ON public.tenant_invitations FOR SELECT TO authenticated USING ((((tenant_id IS NOT NULL) AND public.fc_tenant_visible(tenant_id)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_invitations tenant_invitations_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_invitations_write ON public.tenant_invitations TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_memberships; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenant_memberships ENABLE ROW LEVEL SECURITY;

--
-- Name: tenant_memberships tenant_memberships_delete_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_memberships_delete_tenant_admin ON public.tenant_memberships FOR DELETE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_memberships tenant_memberships_insert_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_memberships_insert_tenant_admin ON public.tenant_memberships FOR INSERT TO authenticated WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_memberships tenant_memberships_select_self_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_memberships_select_self_tenant_admin ON public.tenant_memberships FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_memberships tenant_memberships_update_tenant_admin; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_memberships_update_tenant_admin ON public.tenant_memberships FOR UPDATE TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text))) WITH CHECK ((public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenant_module_entitlements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenant_module_entitlements ENABLE ROW LEVEL SECURITY;

--
-- Name: tenant_module_entitlements tenant_module_entitlements_platform_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_module_entitlements_platform_write ON public.tenant_module_entitlements TO authenticated USING (public.has_platform_permission('platform.entitlements.manage'::text)) WITH CHECK (public.has_platform_permission('platform.entitlements.manage'::text));


--
-- Name: tenant_module_entitlements tenant_module_entitlements_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_module_entitlements_select ON public.tenant_module_entitlements FOR SELECT TO authenticated USING ((public.has_tenant_permission(tenant_id, 'tenant.settings.manage'::text) OR public.has_platform_permission('platform.entitlements.manage'::text)));


--
-- Name: tenants; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.tenants ENABLE ROW LEVEL SECURITY;

--
-- Name: tenants tenants_delete_owner; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenants_delete_owner ON public.tenants FOR DELETE TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: tenants tenants_insert_owner; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenants_insert_owner ON public.tenants FOR INSERT TO authenticated WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: tenants tenants_select_anon; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenants_select_anon ON public.tenants FOR SELECT TO anon USING ((id = '00000000-0000-0000-0000-000000000001'::uuid));


--
-- Name: tenants tenants_select_visible; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenants_select_visible ON public.tenants FOR SELECT TO authenticated USING ((public.fc_tenant_visible(id) OR public.has_tenant_permission(id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: tenants tenants_update_owner; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenants_update_owner ON public.tenants FOR UPDATE TO authenticated USING (public.has_platform_permission('platform.tenants.manage'::text)) WITH CHECK (public.has_platform_permission('platform.tenants.manage'::text));


--
-- Name: user_2fa_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_2fa_settings ENABLE ROW LEVEL SECURITY;

--
-- Name: user_2fa_settings user_2fa_settings_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_2fa_settings_select ON public.user_2fa_settings FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_2fa_settings user_2fa_settings_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_2fa_settings_write ON public.user_2fa_settings TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_activity_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_activity_logs ENABLE ROW LEVEL SECURITY;

--
-- Name: user_activity_logs user_activity_logs_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_activity_logs_service_all ON public.user_activity_logs TO service_role USING (true) WITH CHECK (true);


--
-- Name: user_consents; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_consents ENABLE ROW LEVEL SECURITY;

--
-- Name: user_consents user_consents_insert_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_consents_insert_own ON public.user_consents FOR INSERT TO authenticated WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_consents user_consents_select_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_consents_select_own ON public.user_consents FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(tenant_id, 'tenant.members.manage'::text) OR public.has_platform_permission('platform.tenants.manage'::text)));


--
-- Name: user_consents user_consents_update_own; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_consents_update_own ON public.user_consents FOR UPDATE TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_data_deletion_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_data_deletion_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: user_data_deletion_requests user_data_deletion_requests_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_data_deletion_requests_service_all ON public.user_data_deletion_requests TO service_role USING (true) WITH CHECK (true);


--
-- Name: user_data_deletion_requests user_data_deletion_requests_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_data_deletion_requests_user_all ON public.user_data_deletion_requests TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_data_exports; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_data_exports ENABLE ROW LEVEL SECURITY;

--
-- Name: user_data_exports user_data_exports_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_data_exports_select ON public.user_data_exports FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_data_exports user_data_exports_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_data_exports_write ON public.user_data_exports TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_feedback; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_feedback ENABLE ROW LEVEL SECURITY;

--
-- Name: user_feedback user_feedback_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_feedback_service_all ON public.user_feedback TO service_role USING (true) WITH CHECK (true);


--
-- Name: user_feedback user_feedback_user_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_feedback_user_all ON public.user_feedback TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_rate_limits; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_rate_limits ENABLE ROW LEVEL SECURITY;

--
-- Name: user_rate_limits user_rate_limits_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_rate_limits_service_all ON public.user_rate_limits TO service_role USING (true) WITH CHECK (true);


--
-- Name: user_resumes; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_resumes ENABLE ROW LEVEL SECURITY;

--
-- Name: user_resumes user_resumes_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_resumes_select ON public.user_resumes FOR SELECT TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(user_id), 'tenant.members.manage'::text) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND public.fc_tenant_visible(public._profile_tenant_id(user_id)))));


--
-- Name: user_resumes user_resumes_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_resumes_write ON public.user_resumes TO authenticated USING (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(user_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive'::text))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR public.has_tenant_permission(public._profile_tenant_id(user_id), 'tenant.members.manage'::text) OR public.fc_has_active_support_access(public._profile_tenant_id(user_id), 'sensitive'::text)));


--
-- Name: user_warnings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.user_warnings ENABLE ROW LEVEL SECURITY;

--
-- Name: user_warnings user_warnings_select; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_warnings_select ON public.user_warnings FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: user_warnings user_warnings_write; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY user_warnings_write ON public.user_warnings TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


--
-- Name: whatsapp_mock_outbox; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.whatsapp_mock_outbox ENABLE ROW LEVEL SECURITY;

--
-- Name: whatsapp_mock_outbox whatsapp_mock_outbox_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY whatsapp_mock_outbox_service_all ON public.whatsapp_mock_outbox TO service_role USING (true) WITH CHECK (true);


--
-- Name: whatsapp_webhook_log; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.whatsapp_webhook_log ENABLE ROW LEVEL SECURITY;

--
-- Name: whatsapp_webhook_log whatsapp_webhook_log_service_all; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY whatsapp_webhook_log_service_all ON public.whatsapp_webhook_log TO service_role USING (true) WITH CHECK (true);


--
-- Name: DEFAULT PRIVILEGES FOR SEQUENCES; Type: DEFAULT ACL; Schema: public; Owner: -
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT SELECT,UPDATE ON SEQUENCES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT SELECT,UPDATE ON SEQUENCES TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR FUNCTIONS; Type: DEFAULT ACL; Schema: public; Owner: -
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;


--
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: public; Owner: -
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT SELECT,INSERT,DELETE,UPDATE ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;


--
-- PostgreSQL database dump complete
--


