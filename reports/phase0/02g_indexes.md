# Phase 0.2g — Indexes

*Generated: 2026-07-26T11:58:25.941262Z*

| Table | Index Name | Definition |
| --- | --- | --- |
| forge.admin_actions | admin_actions_pkey | CREATE UNIQUE INDEX admin_actions_pkey ON forge.admin_actions USING btree (id) |
| forge.admin_actions | idx_admin_actions_actor_created | CREATE INDEX idx_admin_actions_actor_created ON forge.admin_actions USING btree (actor_id, created_at DESC) |
| forge.admin_actions | idx_admin_actions_tenant_created | CREATE INDEX idx_admin_actions_tenant_created ON forge.admin_actions USING btree (tenant_id, created_at DESC) |
| forge.alumni_profiles | alumni_profiles_pkey | CREATE UNIQUE INDEX alumni_profiles_pkey ON forge.alumni_profiles USING btree (id) |
| forge.alumni_profiles | alumni_profiles_tenant_id_profile_id_key | CREATE UNIQUE INDEX alumni_profiles_tenant_id_profile_id_key ON forge.alumni_profiles USING btree (tenant_id, profile_id) |
| forge.alumni_profiles | idx_alumni_profiles_profile_id | CREATE INDEX idx_alumni_profiles_profile_id ON forge.alumni_profiles USING btree (profile_id) |
| forge.alumni_profiles | idx_alumni_profiles_tenant_id | CREATE INDEX idx_alumni_profiles_tenant_id ON forge.alumni_profiles USING btree (tenant_id) |
| forge.api_versions | api_versions_pkey | CREATE UNIQUE INDEX api_versions_pkey ON forge.api_versions USING btree (id) |
| forge.api_versions | api_versions_version_key | CREATE UNIQUE INDEX api_versions_version_key ON forge.api_versions USING btree (version) |
| forge.audit_events | audit_events_pkey | CREATE UNIQUE INDEX audit_events_pkey ON forge.audit_events USING btree (id) |
| forge.audit_events | idx_audit_events_actor_created | CREATE INDEX idx_audit_events_actor_created ON forge.audit_events USING btree (actor_id, created_at DESC) |
| forge.audit_events | idx_audit_events_actor_id | CREATE INDEX idx_audit_events_actor_id ON forge.audit_events USING btree (actor_id) |
| forge.audit_events | idx_audit_events_tenant_created | CREATE INDEX idx_audit_events_tenant_created ON forge.audit_events USING btree (tenant_id, created_at DESC) |
| forge.audit_events | idx_audit_events_tenant_id | CREATE INDEX idx_audit_events_tenant_id ON forge.audit_events USING btree (tenant_id) |
| forge.companies | companies_pkey | CREATE UNIQUE INDEX companies_pkey ON forge.companies USING btree (id) |
| forge.companies | idx_companies_created_by | CREATE INDEX idx_companies_created_by ON forge.companies USING btree (created_by) |
| forge.companies | idx_companies_status | CREATE INDEX idx_companies_status ON forge.companies USING btree (status) |
| forge.companies | idx_companies_tenant_id | CREATE INDEX idx_companies_tenant_id ON forge.companies USING btree (tenant_id) |
| forge.company_team_members | company_team_members_company_id_user_id_key | CREATE UNIQUE INDEX company_team_members_company_id_user_id_key ON forge.company_team_members USING btree (company_id, user_id) |
| forge.company_team_members | company_team_members_pkey | CREATE UNIQUE INDEX company_team_members_pkey ON forge.company_team_members USING btree (id) |
| forge.company_team_members | idx_company_team_members_company_id | CREATE INDEX idx_company_team_members_company_id ON forge.company_team_members USING btree (company_id) |
| forge.company_team_members | idx_company_team_members_tenant_membership_id | CREATE INDEX idx_company_team_members_tenant_membership_id ON forge.company_team_members USING btree (tenant_membership_id) |
| forge.company_team_members | idx_company_team_members_user_id | CREATE INDEX idx_company_team_members_user_id ON forge.company_team_members USING btree (user_id) |
| forge.consent_versions | consent_versions_consent_key_version_key | CREATE UNIQUE INDEX consent_versions_consent_key_version_key ON forge.consent_versions USING btree (consent_key, version) |
| forge.consent_versions | consent_versions_pkey | CREATE UNIQUE INDEX consent_versions_pkey ON forge.consent_versions USING btree (id) |
| forge.consent_versions | idx_consent_versions_consent_key | CREATE INDEX idx_consent_versions_consent_key ON forge.consent_versions USING btree (consent_key) |
| forge.content_moderation | content_moderation_pkey | CREATE UNIQUE INDEX content_moderation_pkey ON forge.content_moderation USING btree (id) |
| forge.content_moderation | idx_content_moderation_entity | CREATE INDEX idx_content_moderation_entity ON forge.content_moderation USING btree (entity_type, entity_id) |
| forge.content_moderation | idx_content_moderation_tenant_status | CREATE INDEX idx_content_moderation_tenant_status ON forge.content_moderation USING btree (tenant_id, status) |
| forge.conversation_members | conversation_members_conversation_id_user_id_key | CREATE UNIQUE INDEX conversation_members_conversation_id_user_id_key ON forge.conversation_members USING btree (conversation_id, user_id) |
| forge.conversation_members | conversation_members_pkey | CREATE UNIQUE INDEX conversation_members_pkey ON forge.conversation_members USING btree (id) |
| forge.conversation_members | idx_conversation_members_conversation_id | CREATE INDEX idx_conversation_members_conversation_id ON forge.conversation_members USING btree (conversation_id) |
| forge.conversation_members | idx_conversation_members_user_id | CREATE INDEX idx_conversation_members_user_id ON forge.conversation_members USING btree (user_id) |
| forge.conversation_participants | conversation_participants_conversation_id_user_id_key | CREATE UNIQUE INDEX conversation_participants_conversation_id_user_id_key ON forge.conversation_participants USING btree (conversation_id, user_id) |
| forge.conversation_participants | conversation_participants_pkey | CREATE UNIQUE INDEX conversation_participants_pkey ON forge.conversation_participants USING btree (id) |
| forge.conversation_participants | idx_conversation_participants_conversation_id | CREATE INDEX idx_conversation_participants_conversation_id ON forge.conversation_participants USING btree (conversation_id) |
| forge.conversation_participants | idx_conversation_participants_user_id | CREATE INDEX idx_conversation_participants_user_id ON forge.conversation_participants USING btree (user_id) |
| forge.conversations | conversations_pkey | CREATE UNIQUE INDEX conversations_pkey ON forge.conversations USING btree (id) |
| forge.conversations | idx_conversations_created_by | CREATE INDEX idx_conversations_created_by ON forge.conversations USING btree (created_by) |
| forge.conversations | idx_conversations_tenant_id | CREATE INDEX idx_conversations_tenant_id ON forge.conversations USING btree (tenant_id) |
| forge.csv_import_history | csv_import_history_pkey | CREATE UNIQUE INDEX csv_import_history_pkey ON forge.csv_import_history USING btree (id) |
| forge.csv_import_history | idx_csv_import_history_import_batch_id | CREATE INDEX idx_csv_import_history_import_batch_id ON forge.csv_import_history USING btree (import_batch_id) |
| forge.csv_import_history | idx_csv_import_history_tenant_id | CREATE INDEX idx_csv_import_history_tenant_id ON forge.csv_import_history USING btree (tenant_id) |
| forge.csv_import_history | idx_csv_import_history_user_id | CREATE INDEX idx_csv_import_history_user_id ON forge.csv_import_history USING btree (user_id, created_at DESC) |
| forge.degree_programs | degree_programs_degree_id_code_key | CREATE UNIQUE INDEX degree_programs_degree_id_code_key ON forge.degree_programs USING btree (degree_id, code) |
| forge.degree_programs | degree_programs_pkey | CREATE UNIQUE INDEX degree_programs_pkey ON forge.degree_programs USING btree (id) |
| forge.degree_programs | idx_degree_programs_degree_id | CREATE INDEX idx_degree_programs_degree_id ON forge.degree_programs USING btree (degree_id) |
| forge.degrees | degrees_code_key | CREATE UNIQUE INDEX degrees_code_key ON forge.degrees USING btree (code) |
| forge.degrees | degrees_pkey | CREATE UNIQUE INDEX degrees_pkey ON forge.degrees USING btree (id) |
| forge.departments | departments_pkey | CREATE UNIQUE INDEX departments_pkey ON forge.departments USING btree (id) |
| forge.departments | departments_tenant_id_name_key | CREATE UNIQUE INDEX departments_tenant_id_name_key ON forge.departments USING btree (tenant_id, name) |
| forge.departments | idx_departments_parent | CREATE INDEX idx_departments_parent ON forge.departments USING btree (parent_department_id) |
| forge.departments | idx_departments_tenant_id | CREATE INDEX idx_departments_tenant_id ON forge.departments USING btree (tenant_id) |
| forge.dm_messages | dm_messages_pkey | CREATE UNIQUE INDEX dm_messages_pkey ON forge.dm_messages USING btree (id) |
| forge.dm_messages | idx_dm_messages_sender_id | CREATE INDEX idx_dm_messages_sender_id ON forge.dm_messages USING btree (sender_id) |
| forge.dm_messages | idx_dm_messages_sent_at | CREATE INDEX idx_dm_messages_sent_at ON forge.dm_messages USING btree (sent_at DESC) |
| forge.dm_messages | idx_dm_messages_thread_id | CREATE INDEX idx_dm_messages_thread_id ON forge.dm_messages USING btree (dm_thread_id) |
| forge.dm_participants | dm_participants_dm_thread_id_user_id_key | CREATE UNIQUE INDEX dm_participants_dm_thread_id_user_id_key ON forge.dm_participants USING btree (dm_thread_id, user_id) |
| forge.dm_participants | dm_participants_pkey | CREATE UNIQUE INDEX dm_participants_pkey ON forge.dm_participants USING btree (id) |
| forge.dm_participants | idx_dm_participants_thread_id | CREATE INDEX idx_dm_participants_thread_id ON forge.dm_participants USING btree (dm_thread_id) |
| forge.dm_participants | idx_dm_participants_user_id | CREATE INDEX idx_dm_participants_user_id ON forge.dm_participants USING btree (user_id) |
| forge.dm_threads | dm_threads_pkey | CREATE UNIQUE INDEX dm_threads_pkey ON forge.dm_threads USING btree (id) |
| forge.dm_threads | idx_dm_threads_created_by | CREATE INDEX idx_dm_threads_created_by ON forge.dm_threads USING btree (created_by) |
| forge.dm_threads | idx_dm_threads_tenant_id | CREATE INDEX idx_dm_threads_tenant_id ON forge.dm_threads USING btree (tenant_id) |
| forge.education_history | education_history_pkey | CREATE UNIQUE INDEX education_history_pkey ON forge.education_history USING btree (id) |
| forge.education_history | idx_education_history_profile_id | CREATE INDEX idx_education_history_profile_id ON forge.education_history USING btree (profile_id) |
| forge.email_template_versions | email_template_versions_email_template_id_version_number_key | CREATE UNIQUE INDEX email_template_versions_email_template_id_version_number_key ON forge.email_template_versions USING btree (email_template_id, version_number) |
| forge.email_template_versions | email_template_versions_pkey | CREATE UNIQUE INDEX email_template_versions_pkey ON forge.email_template_versions USING btree (id) |
| forge.email_template_versions | idx_email_template_versions_template_id | CREATE INDEX idx_email_template_versions_template_id ON forge.email_template_versions USING btree (email_template_id) |
| forge.email_templates | email_templates_pkey | CREATE UNIQUE INDEX email_templates_pkey ON forge.email_templates USING btree (id) |
| forge.email_templates | email_templates_template_key_key | CREATE UNIQUE INDEX email_templates_template_key_key ON forge.email_templates USING btree (template_key) |
| forge.email_templates | idx_email_templates_category | CREATE INDEX idx_email_templates_category ON forge.email_templates USING btree (category) |
| forge.employer_pipeline_stages | employer_pipeline_stages_pkey | CREATE UNIQUE INDEX employer_pipeline_stages_pkey ON forge.employer_pipeline_stages USING btree (id) |
| forge.employer_pipeline_stages | employer_pipeline_stages_tenant_id_name_key | CREATE UNIQUE INDEX employer_pipeline_stages_tenant_id_name_key ON forge.employer_pipeline_stages USING btree (tenant_id, name) |
| forge.employer_pipeline_stages | idx_employer_pipeline_stages_created_by | CREATE INDEX idx_employer_pipeline_stages_created_by ON forge.employer_pipeline_stages USING btree (created_by) |
| forge.employer_pipeline_stages | idx_employer_pipeline_stages_tenant_id | CREATE INDEX idx_employer_pipeline_stages_tenant_id ON forge.employer_pipeline_stages USING btree (tenant_id) |
| forge.feature_catalog | feature_catalog_feature_key_key | CREATE UNIQUE INDEX feature_catalog_feature_key_key ON forge.feature_catalog USING btree (feature_key) |
| forge.feature_catalog | feature_catalog_pkey | CREATE UNIQUE INDEX feature_catalog_pkey ON forge.feature_catalog USING btree (id) |
| forge.feature_dependencies | feature_dependencies_pkey | CREATE UNIQUE INDEX feature_dependencies_pkey ON forge.feature_dependencies USING btree (id) |
| forge.feature_dependencies | idx_feature_dependencies_child | CREATE INDEX idx_feature_dependencies_child ON forge.feature_dependencies USING btree (child_feature_id) |
| forge.feature_dependencies | idx_feature_dependencies_parent | CREATE INDEX idx_feature_dependencies_parent ON forge.feature_dependencies USING btree (parent_feature_id) |
| forge.feature_permission_requirements | feature_permission_requiremen_feature_id_permission_id_acti_key | CREATE UNIQUE INDEX feature_permission_requiremen_feature_id_permission_id_acti_key ON forge.feature_permission_requirements USING btree (feature_id, permission_id, action) |
| forge.feature_permission_requirements | feature_permission_requirements_pkey | CREATE UNIQUE INDEX feature_permission_requirements_pkey ON forge.feature_permission_requirements USING btree (id) |
| forge.import_batch_rows | idx_import_batch_rows_import_batch_id | CREATE INDEX idx_import_batch_rows_import_batch_id ON forge.import_batch_rows USING btree (import_batch_id) |
| forge.import_batch_rows | idx_import_batch_rows_status | CREATE INDEX idx_import_batch_rows_status ON forge.import_batch_rows USING btree (status) |
| forge.import_batch_rows | import_batch_rows_import_batch_id_row_number_key | CREATE UNIQUE INDEX import_batch_rows_import_batch_id_row_number_key ON forge.import_batch_rows USING btree (import_batch_id, row_number) |
| forge.import_batch_rows | import_batch_rows_pkey | CREATE UNIQUE INDEX import_batch_rows_pkey ON forge.import_batch_rows USING btree (id) |
| forge.import_batches | idx_import_batches_initiated_by | CREATE INDEX idx_import_batches_initiated_by ON forge.import_batches USING btree (initiated_by) |
| forge.import_batches | idx_import_batches_tenant_id | CREATE INDEX idx_import_batches_tenant_id ON forge.import_batches USING btree (tenant_id) |
| forge.import_batches | idx_import_batches_tenant_status | CREATE INDEX idx_import_batches_tenant_status ON forge.import_batches USING btree (tenant_id, status) |
| forge.import_batches | import_batches_pkey | CREATE UNIQUE INDEX import_batches_pkey ON forge.import_batches USING btree (id) |
| forge.invitations | idx_invitations_email | CREATE INDEX idx_invitations_email ON forge.invitations USING btree (email) |
| forge.invitations | idx_invitations_tenant_status | CREATE INDEX idx_invitations_tenant_status ON forge.invitations USING btree (tenant_id, status) |
| forge.invitations | invitations_pkey | CREATE UNIQUE INDEX invitations_pkey ON forge.invitations USING btree (id) |
| forge.invitations | invitations_token_hash_key | CREATE UNIQUE INDEX invitations_token_hash_key ON forge.invitations USING btree (token_hash) |
| forge.job_alerts | idx_job_alerts_profile_id | CREATE INDEX idx_job_alerts_profile_id ON forge.job_alerts USING btree (student_placement_profile_id) |
| forge.job_alerts | job_alerts_pkey | CREATE UNIQUE INDEX job_alerts_pkey ON forge.job_alerts USING btree (id) |
| forge.mentee_profiles | idx_mentee_profiles_tenant_id | CREATE INDEX idx_mentee_profiles_tenant_id ON forge.mentee_profiles USING btree (tenant_id) |
| forge.mentee_profiles | idx_mentee_profiles_user_id | CREATE INDEX idx_mentee_profiles_user_id ON forge.mentee_profiles USING btree (user_id) |
| forge.mentee_profiles | mentee_profiles_pkey | CREATE UNIQUE INDEX mentee_profiles_pkey ON forge.mentee_profiles USING btree (id) |
| forge.mentee_profiles | mentee_profiles_tenant_id_user_id_key | CREATE UNIQUE INDEX mentee_profiles_tenant_id_user_id_key ON forge.mentee_profiles USING btree (tenant_id, user_id) |
| forge.mentor_availability | idx_mentor_availability_mentor_profile_id | CREATE INDEX idx_mentor_availability_mentor_profile_id ON forge.mentor_availability USING btree (mentor_profile_id) |
| forge.mentor_availability | mentor_availability_pkey | CREATE UNIQUE INDEX mentor_availability_pkey ON forge.mentor_availability USING btree (id) |
| forge.mentor_calendar_auth | idx_mentor_calendar_auth_mentor_profile_id | CREATE INDEX idx_mentor_calendar_auth_mentor_profile_id ON forge.mentor_calendar_auth USING btree (mentor_profile_id) |
| forge.mentor_calendar_auth | mentor_calendar_auth_mentor_profile_id_provider_key | CREATE UNIQUE INDEX mentor_calendar_auth_mentor_profile_id_provider_key ON forge.mentor_calendar_auth USING btree (mentor_profile_id, provider) |
| forge.mentor_calendar_auth | mentor_calendar_auth_pkey | CREATE UNIQUE INDEX mentor_calendar_auth_pkey ON forge.mentor_calendar_auth USING btree (id) |
| forge.mentor_profiles | idx_mentor_profiles_tenant_id | CREATE INDEX idx_mentor_profiles_tenant_id ON forge.mentor_profiles USING btree (tenant_id) |
| forge.mentor_profiles | idx_mentor_profiles_user_id | CREATE INDEX idx_mentor_profiles_user_id ON forge.mentor_profiles USING btree (user_id) |
| forge.mentor_profiles | mentor_profiles_pkey | CREATE UNIQUE INDEX mentor_profiles_pkey ON forge.mentor_profiles USING btree (id) |
| forge.mentor_profiles | mentor_profiles_tenant_id_user_id_key | CREATE UNIQUE INDEX mentor_profiles_tenant_id_user_id_key ON forge.mentor_profiles USING btree (tenant_id, user_id) |
| forge.mentorship_appointments | idx_mentorship_appointments_relationship_id | CREATE INDEX idx_mentorship_appointments_relationship_id ON forge.mentorship_appointments USING btree (relationship_id) |
| forge.mentorship_appointments | mentorship_appointments_pkey | CREATE UNIQUE INDEX mentorship_appointments_pkey ON forge.mentorship_appointments USING btree (id) |
| forge.mentorship_feedback | idx_mentorship_feedback_from_user | CREATE INDEX idx_mentorship_feedback_from_user ON forge.mentorship_feedback USING btree (from_user_id) |
| forge.mentorship_feedback | idx_mentorship_feedback_relationship_id | CREATE INDEX idx_mentorship_feedback_relationship_id ON forge.mentorship_feedback USING btree (relationship_id) |
| forge.mentorship_feedback | idx_mentorship_feedback_to_user | CREATE INDEX idx_mentorship_feedback_to_user ON forge.mentorship_feedback USING btree (to_user_id) |
| forge.mentorship_feedback | mentorship_feedback_pkey | CREATE UNIQUE INDEX mentorship_feedback_pkey ON forge.mentorship_feedback USING btree (id) |
| forge.mentorship_goals | idx_mentorship_goals_created_by | CREATE INDEX idx_mentorship_goals_created_by ON forge.mentorship_goals USING btree (created_by) |
| forge.mentorship_goals | idx_mentorship_goals_relationship_id | CREATE INDEX idx_mentorship_goals_relationship_id ON forge.mentorship_goals USING btree (relationship_id) |
| forge.mentorship_goals | mentorship_goals_pkey | CREATE UNIQUE INDEX mentorship_goals_pkey ON forge.mentorship_goals USING btree (id) |
| forge.mentorship_messages | idx_mentorship_messages_relationship_id | CREATE INDEX idx_mentorship_messages_relationship_id ON forge.mentorship_messages USING btree (relationship_id) |
| forge.mentorship_messages | idx_mentorship_messages_sender_id | CREATE INDEX idx_mentorship_messages_sender_id ON forge.mentorship_messages USING btree (sender_id) |
| forge.mentorship_messages | mentorship_messages_pkey | CREATE UNIQUE INDEX mentorship_messages_pkey ON forge.mentorship_messages USING btree (id) |
| forge.mentorship_plans | idx_mentorship_plans_created_by | CREATE INDEX idx_mentorship_plans_created_by ON forge.mentorship_plans USING btree (created_by) |
| forge.mentorship_plans | idx_mentorship_plans_relationship_id | CREATE INDEX idx_mentorship_plans_relationship_id ON forge.mentorship_plans USING btree (relationship_id) |
| forge.mentorship_plans | mentorship_plans_pkey | CREATE UNIQUE INDEX mentorship_plans_pkey ON forge.mentorship_plans USING btree (id) |
| forge.mentorship_programs | idx_mentorship_programs_created_by | CREATE INDEX idx_mentorship_programs_created_by ON forge.mentorship_programs USING btree (created_by) |
| forge.mentorship_programs | idx_mentorship_programs_program_id | CREATE INDEX idx_mentorship_programs_program_id ON forge.mentorship_programs USING btree (program_id) |
| forge.mentorship_programs | idx_mentorship_programs_status | CREATE INDEX idx_mentorship_programs_status ON forge.mentorship_programs USING btree (status) |
| forge.mentorship_programs | idx_mentorship_programs_tenant_id | CREATE INDEX idx_mentorship_programs_tenant_id ON forge.mentorship_programs USING btree (tenant_id) |
| forge.mentorship_programs | mentorship_programs_pkey | CREATE UNIQUE INDEX mentorship_programs_pkey ON forge.mentorship_programs USING btree (id) |
| forge.mentorship_progress | idx_mentorship_progress_goal_id | CREATE INDEX idx_mentorship_progress_goal_id ON forge.mentorship_progress USING btree (goal_id) |
| forge.mentorship_progress | mentorship_progress_pkey | CREATE UNIQUE INDEX mentorship_progress_pkey ON forge.mentorship_progress USING btree (id) |
| forge.mentorship_relationships | idx_mentorship_relationships_mentorship_id | CREATE INDEX idx_mentorship_relationships_mentorship_id ON forge.mentorship_relationships USING btree (mentorship_id) |
| forge.mentorship_relationships | mentorship_relationships_pkey | CREATE UNIQUE INDEX mentorship_relationships_pkey ON forge.mentorship_relationships USING btree (id) |
| forge.mentorship_requests | idx_mentorship_requests_program_id | CREATE INDEX idx_mentorship_requests_program_id ON forge.mentorship_requests USING btree (mentorship_program_id) |
| forge.mentorship_requests | idx_mentorship_requests_requested_user | CREATE INDEX idx_mentorship_requests_requested_user ON forge.mentorship_requests USING btree (requested_user_id) |
| forge.mentorship_requests | idx_mentorship_requests_requester | CREATE INDEX idx_mentorship_requests_requester ON forge.mentorship_requests USING btree (requester_id) |
| forge.mentorship_requests | idx_mentorship_requests_responded_by | CREATE INDEX idx_mentorship_requests_responded_by ON forge.mentorship_requests USING btree (responded_by) |
| forge.mentorship_requests | mentorship_requests_pkey | CREATE UNIQUE INDEX mentorship_requests_pkey ON forge.mentorship_requests USING btree (id) |
| forge.mentorship_session_feedback | idx_mentorship_session_feedback_from_user | CREATE INDEX idx_mentorship_session_feedback_from_user ON forge.mentorship_session_feedback USING btree (from_user_id) |
| forge.mentorship_session_feedback | idx_mentorship_session_feedback_session_id | CREATE INDEX idx_mentorship_session_feedback_session_id ON forge.mentorship_session_feedback USING btree (session_id) |
| forge.mentorship_session_feedback | mentorship_session_feedback_pkey | CREATE UNIQUE INDEX mentorship_session_feedback_pkey ON forge.mentorship_session_feedback USING btree (id) |
| forge.mentorship_sessions | idx_mentorship_sessions_created_by | CREATE INDEX idx_mentorship_sessions_created_by ON forge.mentorship_sessions USING btree (created_by) |
| forge.mentorship_sessions | idx_mentorship_sessions_relationship_id | CREATE INDEX idx_mentorship_sessions_relationship_id ON forge.mentorship_sessions USING btree (relationship_id) |
| forge.mentorship_sessions | idx_mentorship_sessions_scheduled_at | CREATE INDEX idx_mentorship_sessions_scheduled_at ON forge.mentorship_sessions USING btree (scheduled_at) |
| forge.mentorship_sessions | mentorship_sessions_pkey | CREATE UNIQUE INDEX mentorship_sessions_pkey ON forge.mentorship_sessions USING btree (id) |
| forge.mentorships | idx_mentorships_mentee | CREATE INDEX idx_mentorships_mentee ON forge.mentorships USING btree (mentee_id) |
| forge.mentorships | idx_mentorships_mentor | CREATE INDEX idx_mentorships_mentor ON forge.mentorships USING btree (mentor_id) |
| forge.mentorships | idx_mentorships_program_id | CREATE INDEX idx_mentorships_program_id ON forge.mentorships USING btree (mentorship_program_id) |
| forge.mentorships | idx_mentorships_status | CREATE INDEX idx_mentorships_status ON forge.mentorships USING btree (status) |
| forge.mentorships | mentorships_mentorship_program_id_mentor_id_mentee_id_key | CREATE UNIQUE INDEX mentorships_mentorship_program_id_mentor_id_mentee_id_key ON forge.mentorships USING btree (mentorship_program_id, mentor_id, mentee_id) |
| forge.mentorships | mentorships_pkey | CREATE UNIQUE INDEX mentorships_pkey ON forge.mentorships USING btree (id) |
| forge.messages | idx_messages_conversation_id | CREATE INDEX idx_messages_conversation_id ON forge.messages USING btree (conversation_id) |
| forge.messages | idx_messages_sender_id | CREATE INDEX idx_messages_sender_id ON forge.messages USING btree (sender_id) |
| forge.messages | idx_messages_sent_at | CREATE INDEX idx_messages_sent_at ON forge.messages USING btree (sent_at DESC) |
| forge.messages | messages_pkey | CREATE UNIQUE INDEX messages_pkey ON forge.messages USING btree (id) |
| forge.module_catalog | module_catalog_module_key_key | CREATE UNIQUE INDEX module_catalog_module_key_key ON forge.module_catalog USING btree (module_key) |
| forge.module_catalog | module_catalog_pkey | CREATE UNIQUE INDEX module_catalog_pkey ON forge.module_catalog USING btree (id) |
| forge.module_templates | idx_module_templates_module_key | CREATE INDEX idx_module_templates_module_key ON forge.module_templates USING btree (module_key) |
| forge.module_templates | module_templates_pkey | CREATE UNIQUE INDEX module_templates_pkey ON forge.module_templates USING btree (id) |
| forge.module_templates | module_templates_template_key_key | CREATE UNIQUE INDEX module_templates_template_key_key ON forge.module_templates USING btree (template_key) |
| forge.networking_group_members | idx_networking_group_members_group_id | CREATE INDEX idx_networking_group_members_group_id ON forge.networking_group_members USING btree (networking_group_id) |
| forge.networking_group_members | idx_networking_group_members_user_id | CREATE INDEX idx_networking_group_members_user_id ON forge.networking_group_members USING btree (user_id) |
| forge.networking_group_members | networking_group_members_networking_group_id_user_id_key | CREATE UNIQUE INDEX networking_group_members_networking_group_id_user_id_key ON forge.networking_group_members USING btree (networking_group_id, user_id) |
| forge.networking_group_members | networking_group_members_pkey | CREATE UNIQUE INDEX networking_group_members_pkey ON forge.networking_group_members USING btree (id) |
| forge.networking_groups | idx_networking_groups_created_by | CREATE INDEX idx_networking_groups_created_by ON forge.networking_groups USING btree (created_by) |
| forge.networking_groups | idx_networking_groups_tenant_id | CREATE INDEX idx_networking_groups_tenant_id ON forge.networking_groups USING btree (tenant_id) |
| forge.networking_groups | networking_groups_pkey | CREATE UNIQUE INDEX networking_groups_pkey ON forge.networking_groups USING btree (id) |
| forge.notification_delivery_log | idx_notification_delivery_log_notification_id | CREATE INDEX idx_notification_delivery_log_notification_id ON forge.notification_delivery_log USING btree (notification_id) |
| forge.notification_delivery_log | idx_notification_delivery_log_status | CREATE INDEX idx_notification_delivery_log_status ON forge.notification_delivery_log USING btree (status) |
| forge.notification_delivery_log | notification_delivery_log_pkey | CREATE UNIQUE INDEX notification_delivery_log_pkey ON forge.notification_delivery_log USING btree (id) |
| forge.notification_digest_queue | idx_notification_digest_queue_tenant_scheduled | CREATE INDEX idx_notification_digest_queue_tenant_scheduled ON forge.notification_digest_queue USING btree (tenant_id, scheduled_for) WHERE (processed_at IS NULL) |
| forge.notification_digest_queue | idx_notification_digest_queue_user_id | CREATE INDEX idx_notification_digest_queue_user_id ON forge.notification_digest_queue USING btree (user_id) |
| forge.notification_digest_queue | notification_digest_queue_pkey | CREATE UNIQUE INDEX notification_digest_queue_pkey ON forge.notification_digest_queue USING btree (id) |
| forge.notification_digests | idx_notification_digests_tenant_id | CREATE INDEX idx_notification_digests_tenant_id ON forge.notification_digests USING btree (tenant_id) |
| forge.notification_digests | idx_notification_digests_user_id | CREATE INDEX idx_notification_digests_user_id ON forge.notification_digests USING btree (user_id) |
| forge.notification_digests | notification_digests_pkey | CREATE UNIQUE INDEX notification_digests_pkey ON forge.notification_digests USING btree (id) |
| forge.notification_digests | notification_digests_tenant_id_user_id_digest_type_key | CREATE UNIQUE INDEX notification_digests_tenant_id_user_id_digest_type_key ON forge.notification_digests USING btree (tenant_id, user_id, digest_type) |
| forge.notification_events | idx_notification_events_created | CREATE INDEX idx_notification_events_created ON forge.notification_events USING btree (created_at DESC) |
| forge.notification_events | idx_notification_events_tenant_id | CREATE INDEX idx_notification_events_tenant_id ON forge.notification_events USING btree (tenant_id) |
| forge.notification_events | notification_events_pkey | CREATE UNIQUE INDEX notification_events_pkey ON forge.notification_events USING btree (id) |
| forge.notification_preferences | idx_notification_preferences_tenant_id | CREATE INDEX idx_notification_preferences_tenant_id ON forge.notification_preferences USING btree (tenant_id) |
| forge.notification_preferences | idx_notification_preferences_user_id | CREATE INDEX idx_notification_preferences_user_id ON forge.notification_preferences USING btree (user_id) |
| forge.notification_preferences | notification_preferences_pkey | CREATE UNIQUE INDEX notification_preferences_pkey ON forge.notification_preferences USING btree (id) |
| forge.notification_preferences | notification_preferences_user_id_tenant_id_channel_notifica_key | CREATE UNIQUE INDEX notification_preferences_user_id_tenant_id_channel_notifica_key ON forge.notification_preferences USING btree (user_id, tenant_id, channel, notification_type) |
| forge.notification_provider_configs | idx_notification_provider_configs_tenant_id | CREATE INDEX idx_notification_provider_configs_tenant_id ON forge.notification_provider_configs USING btree (tenant_id) |
| forge.notification_provider_configs | notification_provider_configs_pkey | CREATE UNIQUE INDEX notification_provider_configs_pkey ON forge.notification_provider_configs USING btree (id) |
| forge.notification_provider_configs | notification_provider_configs_tenant_id_channel_provider_key | CREATE UNIQUE INDEX notification_provider_configs_tenant_id_channel_provider_key ON forge.notification_provider_configs USING btree (tenant_id, channel, provider) |
| forge.notifications | idx_notifications_status | CREATE INDEX idx_notifications_status ON forge.notifications USING btree (status) |
| forge.notifications | idx_notifications_tenant_id | CREATE INDEX idx_notifications_tenant_id ON forge.notifications USING btree (tenant_id) |
| forge.notifications | idx_notifications_user_id_created | CREATE INDEX idx_notifications_user_id_created ON forge.notifications USING btree (user_id, created_at DESC) |
| forge.notifications | notifications_pkey | CREATE UNIQUE INDEX notifications_pkey ON forge.notifications USING btree (id) |
| forge.package_features | idx_package_features_feature_id | CREATE INDEX idx_package_features_feature_id ON forge.package_features USING btree (feature_id) |
| forge.package_features | idx_package_features_package_id | CREATE INDEX idx_package_features_package_id ON forge.package_features USING btree (package_id) |
| forge.package_features | package_features_package_id_feature_id_key | CREATE UNIQUE INDEX package_features_package_id_feature_id_key ON forge.package_features USING btree (package_id, feature_id) |
| forge.package_features | package_features_pkey | CREATE UNIQUE INDEX package_features_pkey ON forge.package_features USING btree (id) |
| forge.packages | packages_package_key_key | CREATE UNIQUE INDEX packages_package_key_key ON forge.packages USING btree (package_key) |
| forge.packages | packages_pkey | CREATE UNIQUE INDEX packages_pkey ON forge.packages USING btree (id) |
| forge.permission_catalog | permission_catalog_name_key | CREATE UNIQUE INDEX permission_catalog_name_key ON forge.permission_catalog USING btree (name) |
| forge.permission_catalog | permission_catalog_pkey | CREATE UNIQUE INDEX permission_catalog_pkey ON forge.permission_catalog USING btree (id) |
| forge.placement_drives | idx_placement_drives_created_by | CREATE INDEX idx_placement_drives_created_by ON forge.placement_drives USING btree (created_by) |
| forge.placement_drives | idx_placement_drives_status | CREATE INDEX idx_placement_drives_status ON forge.placement_drives USING btree (status) |
| forge.placement_drives | idx_placement_drives_tenant_id | CREATE INDEX idx_placement_drives_tenant_id ON forge.placement_drives USING btree (tenant_id) |
| forge.placement_drives | placement_drives_pkey | CREATE UNIQUE INDEX placement_drives_pkey ON forge.placement_drives USING btree (id) |
| forge.placement_eligibility_overrides | idx_placement_eligibility_overrides_created_by | CREATE INDEX idx_placement_eligibility_overrides_created_by ON forge.placement_eligibility_overrides USING btree (created_by) |
| forge.placement_eligibility_overrides | idx_placement_eligibility_overrides_profile_id | CREATE INDEX idx_placement_eligibility_overrides_profile_id ON forge.placement_eligibility_overrides USING btree (student_placement_profile_id) |
| forge.placement_eligibility_overrides | idx_placement_eligibility_overrides_rule_id | CREATE INDEX idx_placement_eligibility_overrides_rule_id ON forge.placement_eligibility_overrides USING btree (placement_eligibility_rule_id) |
| forge.placement_eligibility_overrides | placement_eligibility_overrid_placement_eligibility_rule_id_key | CREATE UNIQUE INDEX placement_eligibility_overrid_placement_eligibility_rule_id_key ON forge.placement_eligibility_overrides USING btree (placement_eligibility_rule_id, student_placement_profile_id) |
| forge.placement_eligibility_overrides | placement_eligibility_overrides_pkey | CREATE UNIQUE INDEX placement_eligibility_overrides_pkey ON forge.placement_eligibility_overrides USING btree (id) |
| forge.placement_eligibility_rules | idx_placement_eligibility_rules_created_by | CREATE INDEX idx_placement_eligibility_rules_created_by ON forge.placement_eligibility_rules USING btree (created_by) |
| forge.placement_eligibility_rules | idx_placement_eligibility_rules_tenant_id | CREATE INDEX idx_placement_eligibility_rules_tenant_id ON forge.placement_eligibility_rules USING btree (tenant_id) |
| forge.placement_eligibility_rules | placement_eligibility_rules_pkey | CREATE UNIQUE INDEX placement_eligibility_rules_pkey ON forge.placement_eligibility_rules USING btree (id) |
| forge.platform_memberships | idx_platform_memberships_granted_by | CREATE INDEX idx_platform_memberships_granted_by ON forge.platform_memberships USING btree (granted_by) |
| forge.platform_memberships | idx_platform_memberships_revoked_by | CREATE INDEX idx_platform_memberships_revoked_by ON forge.platform_memberships USING btree (revoked_by) |
| forge.platform_memberships | idx_platform_memberships_user_active | CREATE INDEX idx_platform_memberships_user_active ON forge.platform_memberships USING btree (user_id, is_active) |
| forge.platform_memberships | idx_platform_memberships_user_id | CREATE INDEX idx_platform_memberships_user_id ON forge.platform_memberships USING btree (user_id) |
| forge.platform_memberships | platform_memberships_pkey | CREATE UNIQUE INDEX platform_memberships_pkey ON forge.platform_memberships USING btree (id) |
| forge.platform_memberships | platform_memberships_user_id_platform_role_key | CREATE UNIQUE INDEX platform_memberships_user_id_platform_role_key ON forge.platform_memberships USING btree (user_id, platform_role) |
| forge.profile_achievements | idx_profile_achievements_profile_id | CREATE INDEX idx_profile_achievements_profile_id ON forge.profile_achievements USING btree (profile_id) |
| forge.profile_achievements | profile_achievements_pkey | CREATE UNIQUE INDEX profile_achievements_pkey ON forge.profile_achievements USING btree (id) |
| forge.profile_approval_workflow | idx_profile_approval_workflow_profile | CREATE INDEX idx_profile_approval_workflow_profile ON forge.profile_approval_workflow USING btree (profile_id) |
| forge.profile_approval_workflow | idx_profile_approval_workflow_requested_by | CREATE INDEX idx_profile_approval_workflow_requested_by ON forge.profile_approval_workflow USING btree (requested_by) |
| forge.profile_approval_workflow | idx_profile_approval_workflow_reviewed_by | CREATE INDEX idx_profile_approval_workflow_reviewed_by ON forge.profile_approval_workflow USING btree (reviewed_by) |
| forge.profile_approval_workflow | idx_profile_approval_workflow_tenant | CREATE INDEX idx_profile_approval_workflow_tenant ON forge.profile_approval_workflow USING btree (tenant_id) |
| forge.profile_approval_workflow | profile_approval_workflow_pkey | CREATE UNIQUE INDEX profile_approval_workflow_pkey ON forge.profile_approval_workflow USING btree (id) |
| forge.profile_bookmarks | idx_profile_bookmarks_bookmarked_profile_id | CREATE INDEX idx_profile_bookmarks_bookmarked_profile_id ON forge.profile_bookmarks USING btree (bookmarked_profile_id) |
| forge.profile_bookmarks | idx_profile_bookmarks_profile_id | CREATE INDEX idx_profile_bookmarks_profile_id ON forge.profile_bookmarks USING btree (profile_id) |
| forge.profile_bookmarks | profile_bookmarks_pkey | CREATE UNIQUE INDEX profile_bookmarks_pkey ON forge.profile_bookmarks USING btree (id) |
| forge.profile_bookmarks | profile_bookmarks_profile_id_bookmarked_profile_id_key | CREATE UNIQUE INDEX profile_bookmarks_profile_id_bookmarked_profile_id_key ON forge.profile_bookmarks USING btree (profile_id, bookmarked_profile_id) |
| forge.profile_degrees | idx_profile_degrees_profile_id | CREATE INDEX idx_profile_degrees_profile_id ON forge.profile_degrees USING btree (profile_id) |
| forge.profile_degrees | profile_degrees_pkey | CREATE UNIQUE INDEX profile_degrees_pkey ON forge.profile_degrees USING btree (id) |
| forge.profile_field_templates | idx_profile_field_templates_tenant | CREATE INDEX idx_profile_field_templates_tenant ON forge.profile_field_templates USING btree (tenant_id) |
| forge.profile_field_templates | idx_profile_field_templates_tenant_key | CREATE INDEX idx_profile_field_templates_tenant_key ON forge.profile_field_templates USING btree (tenant_id, field_key) |
| forge.profile_field_templates | profile_field_templates_pkey | CREATE UNIQUE INDEX profile_field_templates_pkey ON forge.profile_field_templates USING btree (id) |
| forge.profile_field_templates | profile_field_templates_tenant_id_field_key_key | CREATE UNIQUE INDEX profile_field_templates_tenant_id_field_key_key ON forge.profile_field_templates USING btree (tenant_id, field_key) |
| forge.profile_views | idx_profile_views_viewed | CREATE INDEX idx_profile_views_viewed ON forge.profile_views USING btree (viewed_profile_id) |
| forge.profile_views | idx_profile_views_viewer | CREATE INDEX idx_profile_views_viewer ON forge.profile_views USING btree (viewer_profile_id) |
| forge.profile_views | profile_views_pkey | CREATE UNIQUE INDEX profile_views_pkey ON forge.profile_views USING btree (id) |
| forge.profiles | idx_profiles_default_tenant_id | CREATE INDEX idx_profiles_default_tenant_id ON forge.profiles USING btree (default_tenant_id) |
| forge.profiles | idx_profiles_email | CREATE INDEX idx_profiles_email ON forge.profiles USING btree (email) |
| forge.profiles | idx_profiles_tenant_id | CREATE INDEX idx_profiles_tenant_id ON forge.profiles USING btree (tenant_id) |
| forge.profiles | profiles_pkey | CREATE UNIQUE INDEX profiles_pkey ON forge.profiles USING btree (id) |
| forge.programs | idx_programs_created_by | CREATE INDEX idx_programs_created_by ON forge.programs USING btree (created_by) |
| forge.programs | idx_programs_tenant_id | CREATE INDEX idx_programs_tenant_id ON forge.programs USING btree (tenant_id) |
| forge.programs | programs_pkey | CREATE UNIQUE INDEX programs_pkey ON forge.programs USING btree (id) |
| forge.push_tokens | idx_push_tokens_tenant_id | CREATE INDEX idx_push_tokens_tenant_id ON forge.push_tokens USING btree (tenant_id) |
| forge.push_tokens | idx_push_tokens_user_id | CREATE INDEX idx_push_tokens_user_id ON forge.push_tokens USING btree (user_id) |
| forge.push_tokens | push_tokens_pkey | CREATE UNIQUE INDEX push_tokens_pkey ON forge.push_tokens USING btree (id) |
| forge.push_tokens | push_tokens_user_id_token_key | CREATE UNIQUE INDEX push_tokens_user_id_token_key ON forge.push_tokens USING btree (user_id, token) |
| forge.rate_limits | idx_rate_limits_tenant_action | CREATE INDEX idx_rate_limits_tenant_action ON forge.rate_limits USING btree (tenant_id, action_code) |
| forge.rate_limits | idx_rate_limits_user_action_window | CREATE INDEX idx_rate_limits_user_action_window ON forge.rate_limits USING btree (user_id, action_code, window_start) |
| forge.rate_limits | rate_limits_pkey | CREATE UNIQUE INDEX rate_limits_pkey ON forge.rate_limits USING btree (id) |
| forge.rate_limits | rate_limits_user_id_action_code_window_start_key | CREATE UNIQUE INDEX rate_limits_user_id_action_code_window_start_key ON forge.rate_limits USING btree (user_id, action_code, window_start) |
| forge.resume_profiles | idx_resume_profiles_resume_id | CREATE INDEX idx_resume_profiles_resume_id ON forge.resume_profiles USING btree (resume_id) |
| forge.resume_profiles | idx_resume_profiles_user_id | CREATE INDEX idx_resume_profiles_user_id ON forge.resume_profiles USING btree (user_id) |
| forge.resume_profiles | resume_profiles_pkey | CREATE UNIQUE INDEX resume_profiles_pkey ON forge.resume_profiles USING btree (id) |
| forge.role_catalog | role_catalog_name_key | CREATE UNIQUE INDEX role_catalog_name_key ON forge.role_catalog USING btree (name) |
| forge.role_catalog | role_catalog_pkey | CREATE UNIQUE INDEX role_catalog_pkey ON forge.role_catalog USING btree (id) |
| forge.role_permissions | role_permissions_pkey | CREATE UNIQUE INDEX role_permissions_pkey ON forge.role_permissions USING btree (id) |
| forge.role_permissions | role_permissions_role_id_permission_id_key | CREATE UNIQUE INDEX role_permissions_role_id_permission_id_key ON forge.role_permissions USING btree (role_id, permission_id) |
| forge.social_links | idx_social_links_profile_id | CREATE INDEX idx_social_links_profile_id ON forge.social_links USING btree (profile_id) |
| forge.social_links | social_links_pkey | CREATE UNIQUE INDEX social_links_pkey ON forge.social_links USING btree (id) |
| forge.student_placement_profiles | idx_student_placement_profiles_tenant_id | CREATE INDEX idx_student_placement_profiles_tenant_id ON forge.student_placement_profiles USING btree (tenant_id) |
| forge.student_placement_profiles | idx_student_placement_profiles_user_id | CREATE INDEX idx_student_placement_profiles_user_id ON forge.student_placement_profiles USING btree (user_id) |
| forge.student_placement_profiles | student_placement_profiles_pkey | CREATE UNIQUE INDEX student_placement_profiles_pkey ON forge.student_placement_profiles USING btree (id) |
| forge.student_placement_profiles | student_placement_profiles_tenant_id_user_id_key | CREATE UNIQUE INDEX student_placement_profiles_tenant_id_user_id_key ON forge.student_placement_profiles USING btree (tenant_id, user_id) |
| forge.sub_processors | sub_processors_pkey | CREATE UNIQUE INDEX sub_processors_pkey ON forge.sub_processors USING btree (id) |
| forge.support_access_sessions | idx_support_access_sessions_approved_by | CREATE INDEX idx_support_access_sessions_approved_by ON forge.support_access_sessions USING btree (approved_by) |
| forge.support_access_sessions | idx_support_access_sessions_requested_by | CREATE INDEX idx_support_access_sessions_requested_by ON forge.support_access_sessions USING btree (requested_by) |
| forge.support_access_sessions | idx_support_access_sessions_tenant_id | CREATE INDEX idx_support_access_sessions_tenant_id ON forge.support_access_sessions USING btree (tenant_id) |
| forge.support_access_sessions | support_access_sessions_pkey | CREATE UNIQUE INDEX support_access_sessions_pkey ON forge.support_access_sessions USING btree (id) |
| forge.support_ticket_messages | idx_support_ticket_messages_author_id | CREATE INDEX idx_support_ticket_messages_author_id ON forge.support_ticket_messages USING btree (author_id) |
| forge.support_ticket_messages | idx_support_ticket_messages_ticket_id | CREATE INDEX idx_support_ticket_messages_ticket_id ON forge.support_ticket_messages USING btree (support_ticket_id) |
| forge.support_ticket_messages | support_ticket_messages_pkey | CREATE UNIQUE INDEX support_ticket_messages_pkey ON forge.support_ticket_messages USING btree (id) |
| forge.support_tickets | idx_support_tickets_assignee_id | CREATE INDEX idx_support_tickets_assignee_id ON forge.support_tickets USING btree (assignee_id) |
| forge.support_tickets | idx_support_tickets_requester_id | CREATE INDEX idx_support_tickets_requester_id ON forge.support_tickets USING btree (requester_id) |
| forge.support_tickets | idx_support_tickets_status | CREATE INDEX idx_support_tickets_status ON forge.support_tickets USING btree (status) |
| forge.support_tickets | idx_support_tickets_tenant_id | CREATE INDEX idx_support_tickets_tenant_id ON forge.support_tickets USING btree (tenant_id) |
| forge.support_tickets | support_tickets_pkey | CREATE UNIQUE INDEX support_tickets_pkey ON forge.support_tickets USING btree (id) |
| forge.template_approvals | idx_template_approvals_pack_id | CREATE INDEX idx_template_approvals_pack_id ON forge.template_approvals USING btree (template_pack_id) |
| forge.template_approvals | template_approvals_pkey | CREATE UNIQUE INDEX template_approvals_pkey ON forge.template_approvals USING btree (id) |
| forge.template_pack_items | idx_template_pack_items_pack_id | CREATE INDEX idx_template_pack_items_pack_id ON forge.template_pack_items USING btree (template_pack_id) |
| forge.template_pack_items | idx_template_pack_items_template_id | CREATE INDEX idx_template_pack_items_template_id ON forge.template_pack_items USING btree (module_template_id) |
| forge.template_pack_items | template_pack_items_pkey | CREATE UNIQUE INDEX template_pack_items_pkey ON forge.template_pack_items USING btree (id) |
| forge.template_pack_items | template_pack_items_template_pack_id_module_template_id_key | CREATE UNIQUE INDEX template_pack_items_template_pack_id_module_template_id_key ON forge.template_pack_items USING btree (template_pack_id, module_template_id) |
| forge.template_packs | template_packs_code_key | CREATE UNIQUE INDEX template_packs_code_key ON forge.template_packs USING btree (code) |
| forge.template_packs | template_packs_pkey | CREATE UNIQUE INDEX template_packs_pkey ON forge.template_packs USING btree (id) |
| forge.tenant_customizations | idx_tenant_customizations_record | CREATE INDEX idx_tenant_customizations_record ON forge.tenant_customizations USING btree (catalog_table, catalog_record_id) |
| forge.tenant_customizations | idx_tenant_customizations_tenant_id | CREATE INDEX idx_tenant_customizations_tenant_id ON forge.tenant_customizations USING btree (tenant_id) |
| forge.tenant_customizations | tenant_customizations_pkey | CREATE UNIQUE INDEX tenant_customizations_pkey ON forge.tenant_customizations USING btree (id) |
| forge.tenant_customizations | tenant_customizations_tenant_id_catalog_table_catalog_recor_key | CREATE UNIQUE INDEX tenant_customizations_tenant_id_catalog_table_catalog_recor_key ON forge.tenant_customizations USING btree (tenant_id, catalog_table, catalog_record_id) |
| forge.tenant_entitlements | idx_tenant_entitlements_tenant | CREATE INDEX idx_tenant_entitlements_tenant ON forge.tenant_entitlements USING btree (tenant_id) |
| forge.tenant_entitlements | tenant_entitlements_pkey | CREATE UNIQUE INDEX tenant_entitlements_pkey ON forge.tenant_entitlements USING btree (id) |
| forge.tenant_entitlements | tenant_entitlements_tenant_id_package_id_key | CREATE UNIQUE INDEX tenant_entitlements_tenant_id_package_id_key ON forge.tenant_entitlements USING btree (tenant_id, package_id) |
| forge.tenant_memberships | idx_tenant_memberships_granted_by | CREATE INDEX idx_tenant_memberships_granted_by ON forge.tenant_memberships USING btree (granted_by) |
| forge.tenant_memberships | idx_tenant_memberships_revoked_by | CREATE INDEX idx_tenant_memberships_revoked_by ON forge.tenant_memberships USING btree (revoked_by) |
| forge.tenant_memberships | idx_tenant_memberships_tenant_id | CREATE INDEX idx_tenant_memberships_tenant_id ON forge.tenant_memberships USING btree (tenant_id) |
| forge.tenant_memberships | idx_tenant_memberships_tenant_user | CREATE INDEX idx_tenant_memberships_tenant_user ON forge.tenant_memberships USING btree (tenant_id, user_id) |
| forge.tenant_memberships | idx_tenant_memberships_user_id | CREATE INDEX idx_tenant_memberships_user_id ON forge.tenant_memberships USING btree (user_id) |
| forge.tenant_memberships | tenant_memberships_pkey | CREATE UNIQUE INDEX tenant_memberships_pkey ON forge.tenant_memberships USING btree (id) |
| forge.tenant_memberships | tenant_memberships_tenant_id_user_id_tenant_role_key | CREATE UNIQUE INDEX tenant_memberships_tenant_id_user_id_tenant_role_key ON forge.tenant_memberships USING btree (tenant_id, user_id, tenant_role) |
| forge.tenant_memberships | ux_tenant_memberships_one_default | CREATE UNIQUE INDEX ux_tenant_memberships_one_default ON forge.tenant_memberships USING btree (user_id) WHERE ((is_default = true) AND (is_active = true)) |
| forge.tenant_module_entitlements | idx_tenant_module_entitlements_configured_by | CREATE INDEX idx_tenant_module_entitlements_configured_by ON forge.tenant_module_entitlements USING btree (configured_by) |
| forge.tenant_module_entitlements | idx_tenant_module_entitlements_module_key | CREATE INDEX idx_tenant_module_entitlements_module_key ON forge.tenant_module_entitlements USING btree (module_key) |
| forge.tenant_module_entitlements | idx_tenant_module_entitlements_tenant | CREATE INDEX idx_tenant_module_entitlements_tenant ON forge.tenant_module_entitlements USING btree (tenant_id) |
| forge.tenant_module_entitlements | tenant_module_entitlements_pkey | CREATE UNIQUE INDEX tenant_module_entitlements_pkey ON forge.tenant_module_entitlements USING btree (id) |
| forge.tenant_module_entitlements | tenant_module_entitlements_tenant_id_module_key_key | CREATE UNIQUE INDEX tenant_module_entitlements_tenant_id_module_key_key ON forge.tenant_module_entitlements USING btree (tenant_id, module_key) |
| forge.tenants | tenants_pkey | CREATE UNIQUE INDEX tenants_pkey ON forge.tenants USING btree (id) |
| forge.tenants | tenants_slug_key | CREATE UNIQUE INDEX tenants_slug_key ON forge.tenants USING btree (slug) |
| forge.user_consents | idx_user_consents_tenant_user | CREATE INDEX idx_user_consents_tenant_user ON forge.user_consents USING btree (tenant_id, user_id) |
| forge.user_consents | idx_user_consents_user_type | CREATE INDEX idx_user_consents_user_type ON forge.user_consents USING btree (user_id, consent_type) |
| forge.user_consents | user_consents_pkey | CREATE UNIQUE INDEX user_consents_pkey ON forge.user_consents USING btree (id) |
| forge.user_consents | user_consents_tenant_id_user_id_consent_type_key | CREATE UNIQUE INDEX user_consents_tenant_id_user_id_consent_type_key ON forge.user_consents USING btree (tenant_id, user_id, consent_type) |
| forge.user_resumes | idx_user_resumes_user_id | CREATE INDEX idx_user_resumes_user_id ON forge.user_resumes USING btree (user_id) |
| forge.user_resumes | user_resumes_pkey | CREATE UNIQUE INDEX user_resumes_pkey ON forge.user_resumes USING btree (id) |
| public._migration_staging | _migration_staging_pkey | CREATE UNIQUE INDEX _migration_staging_pkey ON public._migration_staging USING btree (part) |
| public.account_deletion_requests | account_deletion_requests_pkey | CREATE UNIQUE INDEX account_deletion_requests_pkey ON public.account_deletion_requests USING btree (id) |
| public.account_deletion_requests | idx_account_deletion_requests_admin_id | CREATE INDEX idx_account_deletion_requests_admin_id ON public.account_deletion_requests USING btree (admin_id) |
| public.account_deletion_requests | idx_deletion_requests_user | CREATE INDEX idx_deletion_requests_user ON public.account_deletion_requests USING btree (user_id) |
| public.achievements | achievements_pkey | CREATE UNIQUE INDEX achievements_pkey ON public.achievements USING btree (id) |
| public.achievements | idx_achievements_profile | CREATE INDEX idx_achievements_profile ON public.achievements USING btree (profile_id) |
| public.activity_events | activity_events_idempotency_key_key | CREATE UNIQUE INDEX activity_events_idempotency_key_key ON public.activity_events USING btree (idempotency_key) |
| public.activity_events | activity_events_pkey | CREATE UNIQUE INDEX activity_events_pkey ON public.activity_events USING btree (id) |
| public.activity_events | idx_activity_events_action_code | CREATE INDEX idx_activity_events_action_code ON public.activity_events USING btree (action_code) |
| public.activity_events | idx_activity_events_actor_id | CREATE INDEX idx_activity_events_actor_id ON public.activity_events USING btree (actor_id) |
| public.activity_events | idx_activity_events_category | CREATE INDEX idx_activity_events_category ON public.activity_events USING btree (category) |
| public.activity_events | idx_activity_events_created_at | CREATE INDEX idx_activity_events_created_at ON public.activity_events USING btree (created_at DESC) |
| public.activity_events | idx_activity_events_entity | CREATE INDEX idx_activity_events_entity ON public.activity_events USING btree (entity_type, entity_id) |
| public.activity_events | idx_activity_events_tenant_id | CREATE INDEX idx_activity_events_tenant_id ON public.activity_events USING btree (tenant_id) |
| public.activity_log | activity_log_pkey | CREATE UNIQUE INDEX activity_log_pkey ON public.activity_log USING btree (id) |
| public.activity_log | idx_activity_log_tenant_id | CREATE INDEX idx_activity_log_tenant_id ON public.activity_log USING btree (tenant_id) |
| public.activity_log | idx_activity_log_user_time | CREATE INDEX idx_activity_log_user_time ON public.activity_log USING btree (user_id, created_at) |
| public.activity_logs | activity_logs_pkey | CREATE UNIQUE INDEX activity_logs_pkey ON public.activity_logs USING btree (id) |
| public.activity_logs | idx_activity_logs_created_at | CREATE INDEX idx_activity_logs_created_at ON public.activity_logs USING btree (created_at DESC) |
| public.activity_logs | idx_activity_logs_entity_action_created | CREATE INDEX idx_activity_logs_entity_action_created ON public.activity_logs USING btree (entity_type, action, created_at DESC) |
| public.activity_logs | idx_activity_logs_profile_created | CREATE INDEX idx_activity_logs_profile_created ON public.activity_logs USING btree (profile_id, created_at DESC) |
| public.activity_logs | idx_activity_logs_tenant_id | CREATE INDEX idx_activity_logs_tenant_id ON public.activity_logs USING btree (tenant_id) |
| public.activity_logs | idx_fk_activity_logs_2 | CREATE INDEX idx_fk_activity_logs_2 ON public.activity_logs USING btree (profile_id) |
| public.admin_actions | admin_actions_pkey | CREATE UNIQUE INDEX admin_actions_pkey ON public.admin_actions USING btree (id) |
| public.admin_actions | idx_admin_actions_admin_id | CREATE INDEX idx_admin_actions_admin_id ON public.admin_actions USING btree (admin_id) |
| public.admin_actions | idx_admin_actions_created_at | CREATE INDEX idx_admin_actions_created_at ON public.admin_actions USING btree (created_at DESC) |
| public.admin_actions | idx_admin_actions_tenant_id | CREATE INDEX idx_admin_actions_tenant_id ON public.admin_actions USING btree (tenant_id) |
| public.admin_analytics_audit_log | admin_analytics_audit_log_pkey | CREATE UNIQUE INDEX admin_analytics_audit_log_pkey ON public.admin_analytics_audit_log USING btree (id) |
| public.admin_analytics_audit_log | idx_admin_analytics_audit_log_admin_created | CREATE INDEX idx_admin_analytics_audit_log_admin_created ON public.admin_analytics_audit_log USING btree (admin_id, created_at DESC) |
| public.admin_analytics_audit_log | idx_admin_analytics_audit_log_tenant_id | CREATE INDEX idx_admin_analytics_audit_log_tenant_id ON public.admin_analytics_audit_log USING btree (tenant_id) |
| public.admin_analytics_audit_log | idx_fk_admin_analytics_audit_log_2 | CREATE INDEX idx_fk_admin_analytics_audit_log_2 ON public.admin_analytics_audit_log USING btree (admin_id) |
| public.admin_deletion_audit_log | admin_deletion_audit_log_pkey | CREATE UNIQUE INDEX admin_deletion_audit_log_pkey ON public.admin_deletion_audit_log USING btree (id) |
| public.admin_deletion_audit_log | idx_admin_deletion_audit_log_tenant_id | CREATE INDEX idx_admin_deletion_audit_log_tenant_id ON public.admin_deletion_audit_log USING btree (tenant_id) |
| public.admin_impersonation_sessions | admin_impersonation_sessions_pkey | CREATE UNIQUE INDEX admin_impersonation_sessions_pkey ON public.admin_impersonation_sessions USING btree (id) |
| public.admin_impersonation_sessions | admin_impersonation_sessions_session_token_key | CREATE UNIQUE INDEX admin_impersonation_sessions_session_token_key ON public.admin_impersonation_sessions USING btree (session_token) |
| public.admin_impersonation_sessions | idx_admin_impersonation_sessions_admin_id | CREATE INDEX idx_admin_impersonation_sessions_admin_id ON public.admin_impersonation_sessions USING btree (admin_id) |
| public.admin_impersonation_sessions | idx_admin_impersonation_sessions_target_user_id | CREATE INDEX idx_admin_impersonation_sessions_target_user_id ON public.admin_impersonation_sessions USING btree (target_user_id) |
| public.admin_impersonation_sessions | idx_admin_impersonation_sessions_tenant_id | CREATE INDEX idx_admin_impersonation_sessions_tenant_id ON public.admin_impersonation_sessions USING btree (tenant_id) |
| public.admin_invalid_degree_programs_audit | admin_invalid_degree_programs_audit_pkey | CREATE UNIQUE INDEX admin_invalid_degree_programs_audit_pkey ON public.admin_invalid_degree_programs_audit USING btree (id) |
| public.admin_narratives | admin_narratives_admin_id_key | CREATE UNIQUE INDEX admin_narratives_admin_id_key ON public.admin_narratives USING btree (admin_id) |
| public.admin_narratives | admin_narratives_pkey | CREATE UNIQUE INDEX admin_narratives_pkey ON public.admin_narratives USING btree (id) |
| public.admin_narratives | idx_admin_narratives_tenant_id | CREATE INDEX idx_admin_narratives_tenant_id ON public.admin_narratives USING btree (tenant_id) |
| public.admin_notifications | admin_notifications_pkey | CREATE UNIQUE INDEX admin_notifications_pkey ON public.admin_notifications USING btree (id) |
| public.admin_notifications | idx_admin_notifications_tenant_id | CREATE INDEX idx_admin_notifications_tenant_id ON public.admin_notifications USING btree (tenant_id) |
| public.ai_rate_limit_windows | ai_rate_limit_windows_pkey | CREATE UNIQUE INDEX ai_rate_limit_windows_pkey ON public.ai_rate_limit_windows USING btree (bucket_key) |
| public.ai_rate_limit_windows | idx_ai_rate_limit_user_feature | CREATE INDEX idx_ai_rate_limit_user_feature ON public.ai_rate_limit_windows USING btree (user_id, feature) |
| public.ai_rate_limit_windows | idx_ai_rate_limit_window_start | CREATE INDEX idx_ai_rate_limit_window_start ON public.ai_rate_limit_windows USING btree (window_start) |
| public.ai_usage_logs | ai_usage_logs_pkey | CREATE UNIQUE INDEX ai_usage_logs_pkey ON public.ai_usage_logs USING btree (id) |
| public.ai_usage_logs | idx_ai_usage_logs_tenant_id | CREATE INDEX idx_ai_usage_logs_tenant_id ON public.ai_usage_logs USING btree (tenant_id) |
| public.ai_usage_logs | idx_ai_usage_logs_user_id | CREATE INDEX idx_ai_usage_logs_user_id ON public.ai_usage_logs USING btree (user_id) |
| public.alert_transition_suggestions | alert_transition_suggestions_pkey | CREATE UNIQUE INDEX alert_transition_suggestions_pkey ON public.alert_transition_suggestions USING btree (id) |
| public.alert_transition_suggestions | idx_fk_alert_transition_suggestions_3 | CREATE INDEX idx_fk_alert_transition_suggestions_3 ON public.alert_transition_suggestions USING btree (alert_id) |
| public.alert_transition_suggestions | idx_transition_suggestions_status | CREATE INDEX idx_transition_suggestions_status ON public.alert_transition_suggestions USING btree (status) |
| public.alert_transition_suggestions | idx_transition_suggestions_user_id | CREATE INDEX idx_transition_suggestions_user_id ON public.alert_transition_suggestions USING btree (user_id) |
| public.alert_transition_suggestions | one_pending_per_alert | CREATE UNIQUE INDEX one_pending_per_alert ON public.alert_transition_suggestions USING btree (alert_id, status) |
| public.alumni_giving_audit_events | alumni_giving_audit_events_pkey | CREATE UNIQUE INDEX alumni_giving_audit_events_pkey ON public.alumni_giving_audit_events USING btree (id) |
| public.alumni_giving_audit_events | idx_alumni_giving_audit_events_actor_id | CREATE INDEX idx_alumni_giving_audit_events_actor_id ON public.alumni_giving_audit_events USING btree (actor_id) |
| public.alumni_giving_audit_events | idx_alumni_giving_audit_events_contribution_id | CREATE INDEX idx_alumni_giving_audit_events_contribution_id ON public.alumni_giving_audit_events USING btree (contribution_id) |
| public.alumni_giving_audit_events | idx_alumni_giving_audit_events_created_at | CREATE INDEX idx_alumni_giving_audit_events_created_at ON public.alumni_giving_audit_events USING btree (created_at) |
| public.alumni_giving_audit_events | idx_alumni_giving_audit_events_item_id | CREATE INDEX idx_alumni_giving_audit_events_item_id ON public.alumni_giving_audit_events USING btree (giving_item_id) |
| public.alumni_giving_contributions | alumni_giving_contributions_pkey | CREATE UNIQUE INDEX alumni_giving_contributions_pkey ON public.alumni_giving_contributions USING btree (id) |
| public.alumni_giving_contributions | idx_alumni_giving_contributions_active_unique | CREATE UNIQUE INDEX idx_alumni_giving_contributions_active_unique ON public.alumni_giving_contributions USING btree (giving_item_id, contributor_id) WHERE (status = ANY (ARRAY['pending'::alumni_giving_contribution_status, 'payment_submitted'::alumni_giving_contribution_status, 'admin_verified'::alumni_giving_contribution_status, 'confirmed'::alumni_giving_contribution_status])) |
| public.alumni_giving_contributions | idx_alumni_giving_contributions_contributor_id | CREATE INDEX idx_alumni_giving_contributions_contributor_id ON public.alumni_giving_contributions USING btree (contributor_id) |
| public.alumni_giving_contributions | idx_alumni_giving_contributions_item_id | CREATE INDEX idx_alumni_giving_contributions_item_id ON public.alumni_giving_contributions USING btree (giving_item_id) |
| public.alumni_giving_contributions | idx_alumni_giving_contributions_legacy | CREATE UNIQUE INDEX idx_alumni_giving_contributions_legacy ON public.alumni_giving_contributions USING btree (legacy_source_type, legacy_source_id) WHERE ((legacy_source_type IS NOT NULL) AND (legacy_source_id IS NOT NULL)) |
| public.alumni_giving_contributions | idx_alumni_giving_contributions_status | CREATE INDEX idx_alumni_giving_contributions_status ON public.alumni_giving_contributions USING btree (status) |
| public.alumni_giving_contributions | idx_fk_alumni_giving_contributions_12 | CREATE INDEX idx_fk_alumni_giving_contributions_12 ON public.alumni_giving_contributions USING btree (verified_by) |
| public.alumni_giving_item_links | alumni_giving_item_links_giving_item_id_link_type_linked_en_key | CREATE UNIQUE INDEX alumni_giving_item_links_giving_item_id_link_type_linked_en_key ON public.alumni_giving_item_links USING btree (giving_item_id, link_type, linked_entity_id) |
| public.alumni_giving_item_links | alumni_giving_item_links_pkey | CREATE UNIQUE INDEX alumni_giving_item_links_pkey ON public.alumni_giving_item_links USING btree (id) |
| public.alumni_giving_item_links | idx_alumni_giving_item_links_entity | CREATE INDEX idx_alumni_giving_item_links_entity ON public.alumni_giving_item_links USING btree (link_type, linked_entity_id) |
| public.alumni_giving_item_links | idx_alumni_giving_item_links_giving_item_id | CREATE INDEX idx_alumni_giving_item_links_giving_item_id ON public.alumni_giving_item_links USING btree (giving_item_id) |
| public.alumni_giving_items | alumni_giving_items_pkey | CREATE UNIQUE INDEX alumni_giving_items_pkey ON public.alumni_giving_items USING btree (id) |
| public.alumni_giving_items | idx_alumni_giving_items_created_by | CREATE INDEX idx_alumni_giving_items_created_by ON public.alumni_giving_items USING btree (created_by) |
| public.alumni_giving_items | idx_alumni_giving_items_legacy | CREATE UNIQUE INDEX idx_alumni_giving_items_legacy ON public.alumni_giving_items USING btree (legacy_source_type, legacy_source_id) WHERE ((legacy_source_type IS NOT NULL) AND (legacy_source_id IS NOT NULL)) |
| public.alumni_giving_items | idx_alumni_giving_items_reviewed_by | CREATE INDEX idx_alumni_giving_items_reviewed_by ON public.alumni_giving_items USING btree (reviewed_by) |
| public.alumni_giving_items | idx_alumni_giving_items_status | CREATE INDEX idx_alumni_giving_items_status ON public.alumni_giving_items USING btree (status) |
| public.alumni_giving_items | idx_alumni_giving_items_tenant_id | CREATE INDEX idx_alumni_giving_items_tenant_id ON public.alumni_giving_items USING btree (tenant_id) |
| public.alumni_referrals | alumni_referrals_pkey | CREATE UNIQUE INDEX alumni_referrals_pkey ON public.alumni_referrals USING btree (id) |
| public.alumni_referrals | idx_alumni_referrals_applicant_id | CREATE INDEX idx_alumni_referrals_applicant_id ON public.alumni_referrals USING btree (applicant_id) WHERE (applicant_id IS NOT NULL) |
| public.alumni_referrals | idx_alumni_referrals_job_id | CREATE INDEX idx_alumni_referrals_job_id ON public.alumni_referrals USING btree (job_id) |
| public.alumni_referrals | idx_alumni_referrals_shared_by_profile_id | CREATE INDEX idx_alumni_referrals_shared_by_profile_id ON public.alumni_referrals USING btree (shared_by_profile_id) |
| public.alumni_referrals | idx_fk_alumni_referrals_4 | CREATE INDEX idx_fk_alumni_referrals_4 ON public.alumni_referrals USING btree (applicant_id) |
| public.alumni_referrals | idx_fk_alumni_referrals_5 | CREATE INDEX idx_fk_alumni_referrals_5 ON public.alumni_referrals USING btree (job_application_id) |
| public.alumni_referrals | uq_alumni_referrals_job_referrer_applicant | CREATE UNIQUE INDEX uq_alumni_referrals_job_referrer_applicant ON public.alumni_referrals USING btree (job_id, shared_by_profile_id, applicant_id) WHERE (applicant_id IS NOT NULL) |
| public.api_versions | api_versions_pkey | CREATE UNIQUE INDEX api_versions_pkey ON public.api_versions USING btree (id) |
| public.api_versions | api_versions_version_key | CREATE UNIQUE INDEX api_versions_version_key ON public.api_versions USING btree (version) |
| public.application_insights | application_insights_pkey | CREATE UNIQUE INDEX application_insights_pkey ON public.application_insights USING btree (id) |
| public.application_insights | idx_application_insights_user_id | CREATE INDEX idx_application_insights_user_id ON public.application_insights USING btree (user_id) |
| public.application_insights | unique_insight_per_application | CREATE UNIQUE INDEX unique_insight_per_application ON public.application_insights USING btree (application_id) |
| public.auth_config | auth_config_key_key | CREATE UNIQUE INDEX auth_config_key_key ON public.auth_config USING btree (key) |
| public.auth_config | auth_config_pkey | CREATE UNIQUE INDEX auth_config_pkey ON public.auth_config USING btree (id) |
| public.auth_deletion_queue | auth_deletion_queue_pkey | CREATE UNIQUE INDEX auth_deletion_queue_pkey ON public.auth_deletion_queue USING btree (user_id) |
| public.auth_deletion_queue | idx_auth_deletion_queue_user_id | CREATE INDEX idx_auth_deletion_queue_user_id ON public.auth_deletion_queue USING btree (user_id) |
| public.avatar_oauth_backup | avatar_oauth_backup_pkey | CREATE UNIQUE INDEX avatar_oauth_backup_pkey ON public.avatar_oauth_backup USING btree (id) |
| public.avatar_oauth_backup | idx_avatar_oauth_backup_verified_by | CREATE INDEX idx_avatar_oauth_backup_verified_by ON public.avatar_oauth_backup USING btree (verified_by) |
| public.avatar_upload_log | avatar_upload_log_pkey | CREATE UNIQUE INDEX avatar_upload_log_pkey ON public.avatar_upload_log USING btree (id) |
| public.avatar_upload_log | idx_fk_avatar_upload_log_2 | CREATE INDEX idx_fk_avatar_upload_log_2 ON public.avatar_upload_log USING btree (user_id) |
| public.blocked_user_actions_log | blocked_user_actions_log_pkey | CREATE UNIQUE INDEX blocked_user_actions_log_pkey ON public.blocked_user_actions_log USING btree (id) |
| public.blocked_user_actions_log | idx_blocked_actions_user | CREATE INDEX idx_blocked_actions_user ON public.blocked_user_actions_log USING btree (user_id, performed_at DESC) |
| public.blocked_user_actions_log | idx_blocked_user_actions_log_performed_by | CREATE INDEX idx_blocked_user_actions_log_performed_by ON public.blocked_user_actions_log USING btree (performed_by) |
| public.blocked_user_actions_log | idx_fk_blocked_user_actions_log_2 | CREATE INDEX idx_fk_blocked_user_actions_log_2 ON public.blocked_user_actions_log USING btree (user_id) |
| public.calendar_consent_audit | calendar_consent_audit_pkey | CREATE UNIQUE INDEX calendar_consent_audit_pkey ON public.calendar_consent_audit USING btree (id) |
| public.calendar_consent_audit | idx_calendar_consent_audit_user_id | CREATE INDEX idx_calendar_consent_audit_user_id ON public.calendar_consent_audit USING btree (user_id) |
| public.campaign_contributions | campaign_contributions_pkey | CREATE UNIQUE INDEX campaign_contributions_pkey ON public.campaign_contributions USING btree (id) |
| public.campaign_contributions | idx_campaign_contributions_campaign_id | CREATE INDEX idx_campaign_contributions_campaign_id ON public.campaign_contributions USING btree (campaign_id) |
| public.campaign_contributions | idx_campaign_contributions_contributor_id | CREATE INDEX idx_campaign_contributions_contributor_id ON public.campaign_contributions USING btree (contributor_id) |
| public.campaign_contributions | idx_campaign_contributions_status | CREATE INDEX idx_campaign_contributions_status ON public.campaign_contributions USING btree (status) |
| public.campaign_contributions | idx_fk_campaign_contributions_12 | CREATE INDEX idx_fk_campaign_contributions_12 ON public.campaign_contributions USING btree (verified_by) |
| public.clarification_requests | clarification_requests_pkey | CREATE UNIQUE INDEX clarification_requests_pkey ON public.clarification_requests USING btree (id) |
| public.clarification_requests | idx_fk_clarification_requests_2 | CREATE INDEX idx_fk_clarification_requests_2 ON public.clarification_requests USING btree (user_id) |
| public.companies | companies_name_key | CREATE UNIQUE INDEX companies_name_key ON public.companies USING btree (name) |
| public.companies | companies_pkey | CREATE UNIQUE INDEX companies_pkey ON public.companies USING btree (id) |
| public.companies | idx_companies_created_by | CREATE INDEX idx_companies_created_by ON public.companies USING btree (created_by) |
| public.companies | idx_companies_tenant_id | CREATE INDEX idx_companies_tenant_id ON public.companies USING btree (tenant_id) |
| public.companies | idx_companies_verification_status | CREATE INDEX idx_companies_verification_status ON public.companies USING btree (verification_status) WHERE (is_deleted = false) |
| public.companies | idx_fk_companies_15 | CREATE INDEX idx_fk_companies_15 ON public.companies USING btree (placement_owner_id) |
| public.company_team_members | company_team_members_company_id_user_id_key | CREATE UNIQUE INDEX company_team_members_company_id_user_id_key ON public.company_team_members USING btree (company_id, user_id) |
| public.company_team_members | company_team_members_pkey | CREATE UNIQUE INDEX company_team_members_pkey ON public.company_team_members USING btree (id) |
| public.company_team_members | idx_company_team_members_company_id | CREATE INDEX idx_company_team_members_company_id ON public.company_team_members USING btree (company_id) |
| public.company_team_members | idx_company_team_members_invited_by | CREATE INDEX idx_company_team_members_invited_by ON public.company_team_members USING btree (invited_by) |
| public.company_team_members | idx_company_team_members_user_id | CREATE INDEX idx_company_team_members_user_id ON public.company_team_members USING btree (user_id) |
| public.connections | connections_pkey | CREATE UNIQUE INDEX connections_pkey ON public.connections USING btree (id) |
| public.connections | connections_unique_pair_directed | CREATE UNIQUE INDEX connections_unique_pair_directed ON public.connections USING btree (requester_id, recipient_id) |
| public.connections | idx_connections_status_pair | CREATE INDEX idx_connections_status_pair ON public.connections USING btree (status, requester_id, recipient_id) |
| public.connections | idx_fk_connections_2 | CREATE INDEX idx_fk_connections_2 ON public.connections USING btree (requester_id) |
| public.connections | idx_fk_connections_3 | CREATE INDEX idx_fk_connections_3 ON public.connections USING btree (recipient_id) |
| public.connections | uniq_connections_pair | CREATE UNIQUE INDEX uniq_connections_pair ON public.connections USING btree (_conn_min(requester_id, recipient_id), _conn_max(requester_id, recipient_id)) |
| public.connections | ux_connections_pair_active | CREATE UNIQUE INDEX ux_connections_pair_active ON public.connections USING btree (LEAST(requester_id, recipient_id), GREATEST(requester_id, recipient_id)) WHERE (status = ANY (ARRAY['pending'::text, 'accepted'::text, 'connected'::text])) |
| public.connections | ux_connections_pending_pair | CREATE UNIQUE INDEX ux_connections_pending_pair ON public.connections USING btree (LEAST(requester_id, recipient_id), GREATEST(requester_id, recipient_id)) WHERE (status = 'pending'::text) |
| public.consent_versions | consent_versions_pkey | CREATE UNIQUE INDEX consent_versions_pkey ON public.consent_versions USING btree (id) |
| public.consent_versions | consent_versions_policy_type_version_key | CREATE UNIQUE INDEX consent_versions_policy_type_version_key ON public.consent_versions USING btree (policy_type, version) |
| public.contact_submissions | contact_submissions_pkey | CREATE UNIQUE INDEX contact_submissions_pkey ON public.contact_submissions USING btree (id) |
| public.contact_submissions | idx_contact_submissions_status_created | CREATE INDEX idx_contact_submissions_status_created ON public.contact_submissions USING btree (status, created_at DESC) |
| public.content_approvals | content_approvals_pkey | CREATE UNIQUE INDEX content_approvals_pkey ON public.content_approvals USING btree (id) |
| public.content_approvals | idx_content_approvals_creator_id | CREATE INDEX idx_content_approvals_creator_id ON public.content_approvals USING btree (creator_id) |
| public.content_approvals | idx_content_approvals_status | CREATE INDEX idx_content_approvals_status ON public.content_approvals USING btree (status) |
| public.content_approvals | idx_content_approvals_tenant_id | CREATE INDEX idx_content_approvals_tenant_id ON public.content_approvals USING btree (tenant_id) |
| public.content_approvals | idx_fk_content_approvals_6 | CREATE INDEX idx_fk_content_approvals_6 ON public.content_approvals USING btree (reviewer_id) |
| public.conversation_members | conversation_members_pkey | CREATE UNIQUE INDEX conversation_members_pkey ON public.conversation_members USING btree (conversation_id, user_id) |
| public.conversation_members | idx_conversation_members_user | CREATE INDEX idx_conversation_members_user ON public.conversation_members USING btree (user_id) |
| public.conversation_members | idx_fk_conversation_members_1 | CREATE INDEX idx_fk_conversation_members_1 ON public.conversation_members USING btree (conversation_id) |
| public.conversation_participants | conversation_participants_pkey | CREATE UNIQUE INDEX conversation_participants_pkey ON public.conversation_participants USING btree (conversation_id, user_id) |
| public.conversation_participants | idx_conv_participants_user | CREATE INDEX idx_conv_participants_user ON public.conversation_participants USING btree (user_id, conversation_id) |
| public.conversation_participants | idx_conversation_participants_conversation_id | CREATE INDEX idx_conversation_participants_conversation_id ON public.conversation_participants USING btree (conversation_id) |
| public.conversation_participants | idx_conversation_participants_user_id | CREATE INDEX idx_conversation_participants_user_id ON public.conversation_participants USING btree (user_id) |
| public.conversations | conversations_pkey | CREATE UNIQUE INDEX conversations_pkey ON public.conversations USING btree (id) |
| public.conversations | idx_conversations_mentorship_relationship_id | CREATE INDEX idx_conversations_mentorship_relationship_id ON public.conversations USING btree (mentorship_relationship_id) |
| public.conversations | idx_conversations_participant_1 | CREATE INDEX idx_conversations_participant_1 ON public.conversations USING btree (participant_1) |
| public.conversations | idx_conversations_participant_2 | CREATE INDEX idx_conversations_participant_2 ON public.conversations USING btree (participant_2) |
| public.conversations | idx_conversations_tenant_id | CREATE INDEX idx_conversations_tenant_id ON public.conversations USING btree (tenant_id) |
| public.cookie_consent_logs | cookie_consent_logs_pkey | CREATE UNIQUE INDEX cookie_consent_logs_pkey ON public.cookie_consent_logs USING btree (id) |
| public.cookie_consent_logs | idx_cookie_consent_logs_user_created | CREATE INDEX idx_cookie_consent_logs_user_created ON public.cookie_consent_logs USING btree (user_id, created_at) |
| public.cookie_consent_logs | idx_cookie_consent_logs_user_id | CREATE INDEX idx_cookie_consent_logs_user_id ON public.cookie_consent_logs USING btree (user_id) |
| public.cron_execution_log | cron_execution_log_pkey | CREATE UNIQUE INDEX cron_execution_log_pkey ON public.cron_execution_log USING btree (id) |
| public.csv_import_history | csv_import_history_pkey | CREATE UNIQUE INDEX csv_import_history_pkey ON public.csv_import_history USING btree (id) |
| public.csv_import_history | idx_csv_import_history_tenant_id | CREATE INDEX idx_csv_import_history_tenant_id ON public.csv_import_history USING btree (tenant_id) |
| public.dashboard_preferences | dashboard_preferences_pkey | CREATE UNIQUE INDEX dashboard_preferences_pkey ON public.dashboard_preferences USING btree (user_id) |
| public.dashboard_preferences | idx_dashboard_preferences_user_id | CREATE INDEX idx_dashboard_preferences_user_id ON public.dashboard_preferences USING btree (user_id) |
| public.dashboard_rate_limits | dashboard_rate_limits_pkey | CREATE UNIQUE INDEX dashboard_rate_limits_pkey ON public.dashboard_rate_limits USING btree (user_id, rpc_name) |
| public.dashboard_rate_limits | idx_dashboard_rate_limits_user_id | CREATE INDEX idx_dashboard_rate_limits_user_id ON public.dashboard_rate_limits USING btree (user_id) |
| public.data_subject_requests | data_subject_requests_pkey | CREATE UNIQUE INDEX data_subject_requests_pkey ON public.data_subject_requests USING btree (id) |
| public.data_subject_requests | idx_data_subject_requests_user_id | CREATE INDEX idx_data_subject_requests_user_id ON public.data_subject_requests USING btree (user_id) |
| public.data_subject_requests | idx_data_subject_requests_user_status | CREATE INDEX idx_data_subject_requests_user_status ON public.data_subject_requests USING btree (user_id, status) |
| public.data_validation_runs | data_validation_runs_pkey | CREATE UNIQUE INDEX data_validation_runs_pkey ON public.data_validation_runs USING btree (id) |
| public.data_validation_runs | idx_fk_data_validation_runs_2 | CREATE INDEX idx_fk_data_validation_runs_2 ON public.data_validation_runs USING btree (run_by) |
| public.degree_programs | degree_programs_label_key | CREATE UNIQUE INDEX degree_programs_label_key ON public.degree_programs USING btree (label) |
| public.degree_programs | degree_programs_pkey | CREATE UNIQUE INDEX degree_programs_pkey ON public.degree_programs USING btree (code) |
| public.degrees | degrees_pkey | CREATE UNIQUE INDEX degrees_pkey ON public.degrees USING btree (code) |
| public.deletion_queue | deletion_queue_pkey | CREATE UNIQUE INDEX deletion_queue_pkey ON public.deletion_queue USING btree (id) |
| public.deletion_queue | idx_deletion_queue_user_id | CREATE INDEX idx_deletion_queue_user_id ON public.deletion_queue USING btree (user_id) |
| public.departments | departments_degree_code_name_key | CREATE UNIQUE INDEX departments_degree_code_name_key ON public.departments USING btree (degree_code, name) |
| public.departments | departments_pkey | CREATE UNIQUE INDEX departments_pkey ON public.departments USING btree (id) |
| public.departments | idx_departments_tenant_id | CREATE INDEX idx_departments_tenant_id ON public.departments USING btree (tenant_id) |
| public.departments | idx_fk_departments_2 | CREATE INDEX idx_fk_departments_2 ON public.departments USING btree (degree_code) |
| public.directory_audit_logs | directory_audit_logs_pkey | CREATE UNIQUE INDEX directory_audit_logs_pkey ON public.directory_audit_logs USING btree (id) |
| public.directory_audit_logs | idx_directory_audit_actor | CREATE INDEX idx_directory_audit_actor ON public.directory_audit_logs USING btree (actor_id, created_at DESC) |
| public.directory_audit_logs | idx_directory_audit_logs_actor_id | CREATE INDEX idx_directory_audit_logs_actor_id ON public.directory_audit_logs USING btree (actor_id) |
| public.directory_audit_logs | idx_directory_audit_logs_target_profile_id | CREATE INDEX idx_directory_audit_logs_target_profile_id ON public.directory_audit_logs USING btree (target_profile_id) |
| public.directory_audit_logs | idx_directory_audit_logs_tenant_id | CREATE INDEX idx_directory_audit_logs_tenant_id ON public.directory_audit_logs USING btree (tenant_id) |
| public.directory_audit_logs | idx_directory_audit_target | CREATE INDEX idx_directory_audit_target ON public.directory_audit_logs USING btree (target_profile_id, created_at DESC) |
| public.dm_messages | dm_messages_pkey | CREATE UNIQUE INDEX dm_messages_pkey ON public.dm_messages USING btree (id) |
| public.dm_messages | idx_dm_messages_e2e_run_id | CREATE INDEX idx_dm_messages_e2e_run_id ON public.dm_messages USING btree (e2e_run_id) WHERE (e2e_run_id IS NOT NULL) |
| public.dm_messages | idx_dm_messages_read_at | CREATE INDEX idx_dm_messages_read_at ON public.dm_messages USING btree (thread_id, read_at) |
| public.dm_messages | idx_dm_messages_sender_time | CREATE INDEX idx_dm_messages_sender_time ON public.dm_messages USING btree (sender_id, created_at DESC) |
| public.dm_messages | idx_fk_dm_messages_2 | CREATE INDEX idx_fk_dm_messages_2 ON public.dm_messages USING btree (thread_id) |
| public.dm_messages | idx_fk_dm_messages_3 | CREATE INDEX idx_fk_dm_messages_3 ON public.dm_messages USING btree (sender_id) |
| public.dm_messages | uq_dm_messages_dedupe | CREATE UNIQUE INDEX uq_dm_messages_dedupe ON public.dm_messages USING btree (thread_id, sender_id, client_id) |
| public.dm_participants | dm_participants_pkey | CREATE UNIQUE INDEX dm_participants_pkey ON public.dm_participants USING btree (thread_id, user_id) |
| public.dm_participants | idx_fk_dm_participants_1 | CREATE INDEX idx_fk_dm_participants_1 ON public.dm_participants USING btree (thread_id) |
| public.dm_threads | dm_threads_pkey | CREATE UNIQUE INDEX dm_threads_pkey ON public.dm_threads USING btree (id) |
| public.dm_threads | idx_dm_threads_tenant_id | CREATE INDEX idx_dm_threads_tenant_id ON public.dm_threads USING btree (tenant_id) |
| public.dm_threads | idx_dm_threads_user_b | CREATE INDEX idx_dm_threads_user_b ON public.dm_threads USING btree (user_b) |
| public.dm_threads | idx_fk_dm_threads_2 | CREATE INDEX idx_fk_dm_threads_2 ON public.dm_threads USING btree (user_a) |
| public.dm_threads | uq_dm_threads_pair_norm | CREATE UNIQUE INDEX uq_dm_threads_pair_norm ON public.dm_threads USING btree (LEAST(user_a, user_b), GREATEST(user_a, user_b)) |
| public.dm_threads | ux_dm_threads_pair | CREATE UNIQUE INDEX ux_dm_threads_pair ON public.dm_threads USING btree (user_a, user_b) |
| public.education_history | education_history_pkey | CREATE UNIQUE INDEX education_history_pkey ON public.education_history USING btree (id) |
| public.education_history | idx_education_history_profile_id | CREATE INDEX idx_education_history_profile_id ON public.education_history USING btree (profile_id) |
| public.education_history | idx_education_history_user | CREATE INDEX idx_education_history_user ON public.education_history USING btree (user_id) |
| public.email_action_tokens | email_action_tokens_pkey | CREATE UNIQUE INDEX email_action_tokens_pkey ON public.email_action_tokens USING btree (id) |
| public.email_action_tokens | email_action_tokens_token_key | CREATE UNIQUE INDEX email_action_tokens_token_key ON public.email_action_tokens USING btree (token) |
| public.email_action_tokens | idx_fk_email_action_tokens_6 | CREATE INDEX idx_fk_email_action_tokens_6 ON public.email_action_tokens USING btree (created_by) |
| public.email_consent_audit | email_consent_audit_pkey | CREATE UNIQUE INDEX email_consent_audit_pkey ON public.email_consent_audit USING btree (id) |
| public.email_consent_audit | idx_email_consent_audit_user_id | CREATE INDEX idx_email_consent_audit_user_id ON public.email_consent_audit USING btree (user_id) |
| public.email_logs | email_logs_pkey | CREATE UNIQUE INDEX email_logs_pkey ON public.email_logs USING btree (id) |
| public.email_logs | idx_email_logs_queue_id | CREATE INDEX idx_email_logs_queue_id ON public.email_logs USING btree (queue_id) |
| public.email_logs | idx_email_logs_recipient_user_id | CREATE INDEX idx_email_logs_recipient_user_id ON public.email_logs USING btree (recipient_user_id) |
| public.email_logs | idx_email_logs_tenant_id | CREATE INDEX idx_email_logs_tenant_id ON public.email_logs USING btree (tenant_id) |
| public.email_logs | idx_logs_recipient | CREATE INDEX idx_logs_recipient ON public.email_logs USING btree (recipient_email) |
| public.email_logs | idx_logs_time | CREATE INDEX idx_logs_time ON public.email_logs USING btree (created_at DESC) |
| public.email_preferences | email_preferences_pkey | CREATE UNIQUE INDEX email_preferences_pkey ON public.email_preferences USING btree (id) |
| public.email_preferences | email_preferences_user_id_key | CREATE UNIQUE INDEX email_preferences_user_id_key ON public.email_preferences USING btree (user_id) |
| public.email_queue | email_queue_idempotency_key_key | CREATE UNIQUE INDEX email_queue_idempotency_key_key ON public.email_queue USING btree (idempotency_key) |
| public.email_queue | email_queue_pkey | CREATE UNIQUE INDEX email_queue_pkey ON public.email_queue USING btree (id) |
| public.email_queue | idx_email_queue_recipient_user_id | CREATE INDEX idx_email_queue_recipient_user_id ON public.email_queue USING btree (recipient_user_id) |
| public.email_queue | idx_email_queue_template_id | CREATE INDEX idx_email_queue_template_id ON public.email_queue USING btree (template_id) |
| public.email_queue | idx_email_queue_tenant_id | CREATE INDEX idx_email_queue_tenant_id ON public.email_queue USING btree (tenant_id) |
| public.email_queue | idx_queue_recipient | CREATE INDEX idx_queue_recipient ON public.email_queue USING btree (to_email) |
| public.email_queue | idx_queue_status_scheduled | CREATE INDEX idx_queue_status_scheduled ON public.email_queue USING btree (status, scheduled_at) |
| public.email_rate_limits | email_rate_limits_pkey | CREATE UNIQUE INDEX email_rate_limits_pkey ON public.email_rate_limits USING btree (id) |
| public.email_rate_limits | idx_email_rate_limits_bucket_key | CREATE UNIQUE INDEX idx_email_rate_limits_bucket_key ON public.email_rate_limits USING btree (bucket_key) |
| public.email_suppression | email_suppression_email_key | CREATE UNIQUE INDEX email_suppression_email_key ON public.email_suppression USING btree (email) |
| public.email_suppression | email_suppression_pkey | CREATE UNIQUE INDEX email_suppression_pkey ON public.email_suppression USING btree (id) |
| public.email_suppression | idx_email_suppression_created_by | CREATE INDEX idx_email_suppression_created_by ON public.email_suppression USING btree (created_by) |
| public.email_suppression | idx_suppression_user | CREATE INDEX idx_suppression_user ON public.email_suppression USING btree (user_id) |
| public.email_template_versions | email_template_versions_pkey | CREATE UNIQUE INDEX email_template_versions_pkey ON public.email_template_versions USING btree (id) |
| public.email_template_versions | email_template_versions_template_key_version_key | CREATE UNIQUE INDEX email_template_versions_template_key_version_key ON public.email_template_versions USING btree (template_key, version) |
| public.email_template_versions | idx_email_template_versions_changed_by | CREATE INDEX idx_email_template_versions_changed_by ON public.email_template_versions USING btree (changed_by) |
| public.email_template_versions | idx_email_template_versions_template_id | CREATE INDEX idx_email_template_versions_template_id ON public.email_template_versions USING btree (template_id) |
| public.email_templates | email_templates_pkey | CREATE UNIQUE INDEX email_templates_pkey ON public.email_templates USING btree (id) |
| public.email_templates | email_templates_template_key_key | CREATE UNIQUE INDEX email_templates_template_key_key ON public.email_templates USING btree (template_key) |
| public.email_templates | idx_email_templates_created_by | CREATE INDEX idx_email_templates_created_by ON public.email_templates USING btree (created_by) |
| public.email_webhook_events | email_webhook_events_event_id_key | CREATE UNIQUE INDEX email_webhook_events_event_id_key ON public.email_webhook_events USING btree (event_id) |
| public.email_webhook_events | email_webhook_events_pkey | CREATE UNIQUE INDEX email_webhook_events_pkey ON public.email_webhook_events USING btree (id) |
| public.employer_pipeline_stages | employer_pipeline_stages_company_id_stage_key_key | CREATE UNIQUE INDEX employer_pipeline_stages_company_id_stage_key_key ON public.employer_pipeline_stages USING btree (company_id, stage_key) |
| public.employer_pipeline_stages | employer_pipeline_stages_pkey | CREATE UNIQUE INDEX employer_pipeline_stages_pkey ON public.employer_pipeline_stages USING btree (id) |
| public.employer_pipeline_stages | idx_employer_pipeline_stages_company_id | CREATE INDEX idx_employer_pipeline_stages_company_id ON public.employer_pipeline_stages USING btree (company_id) |
| public.environment_marker | environment_marker_pkey | CREATE UNIQUE INDEX environment_marker_pkey ON public.environment_marker USING btree (id) |
| public.event_attendees | event_attendees_event_id_attendee_id_key | CREATE UNIQUE INDEX event_attendees_event_id_attendee_id_key ON public.event_attendees USING btree (event_id, attendee_id) |
| public.event_attendees | event_attendees_event_id_user_id_key | CREATE UNIQUE INDEX event_attendees_event_id_user_id_key ON public.event_attendees USING btree (event_id, user_id) |
| public.event_attendees | event_attendees_pkey | CREATE UNIQUE INDEX event_attendees_pkey ON public.event_attendees USING btree (id) |
| public.event_attendees | idx_event_attendees_attendance_status | CREATE INDEX idx_event_attendees_attendance_status ON public.event_attendees USING btree (attendance_status) |
| public.event_attendees | idx_event_attendees_attendee_id | CREATE INDEX idx_event_attendees_attendee_id ON public.event_attendees USING btree (attendee_id) |
| public.event_attendees | idx_event_attendees_e2e_run_id | CREATE INDEX idx_event_attendees_e2e_run_id ON public.event_attendees USING btree (e2e_run_id) WHERE (e2e_run_id IS NOT NULL) |
| public.event_attendees | idx_event_attendees_user_created | CREATE INDEX idx_event_attendees_user_created ON public.event_attendees USING btree (user_id, created_at) |
| public.event_attendees | idx_fk_event_attendees_4 | CREATE INDEX idx_fk_event_attendees_4 ON public.event_attendees USING btree (event_id) |
| public.event_attendees | idx_fk_event_attendees_5 | CREATE INDEX idx_fk_event_attendees_5 ON public.event_attendees USING btree (user_id) |
| public.event_feedback | event_feedback_pkey | CREATE UNIQUE INDEX event_feedback_pkey ON public.event_feedback USING btree (id) |
| public.event_feedback | idx_event_feedback_e2e_run_id | CREATE INDEX idx_event_feedback_e2e_run_id ON public.event_feedback USING btree (e2e_run_id) WHERE (e2e_run_id IS NOT NULL) |
| public.event_feedback | idx_event_feedback_user_id | CREATE INDEX idx_event_feedback_user_id ON public.event_feedback USING btree (user_id) |
| public.event_feedback | idx_fk_event_feedback_2 | CREATE INDEX idx_fk_event_feedback_2 ON public.event_feedback USING btree (event_id) |
| public.event_feedback | uq_event_feedback_user_event | CREATE UNIQUE INDEX uq_event_feedback_user_event ON public.event_feedback USING btree (event_id, user_id) |
| public.event_groups | event_groups_event_id_group_id_key | CREATE UNIQUE INDEX event_groups_event_id_group_id_key ON public.event_groups USING btree (event_id, group_id) |
| public.event_groups | event_groups_pkey | CREATE UNIQUE INDEX event_groups_pkey ON public.event_groups USING btree (id) |
| public.event_groups | idx_event_groups_created_by | CREATE INDEX idx_event_groups_created_by ON public.event_groups USING btree (created_by) |
| public.event_groups | idx_event_groups_group_id | CREATE INDEX idx_event_groups_group_id ON public.event_groups USING btree (group_id) |
| public.event_groups | idx_fk_event_groups_2 | CREATE INDEX idx_fk_event_groups_2 ON public.event_groups USING btree (event_id) |
| public.event_payment_records | event_payment_records_pkey | CREATE UNIQUE INDEX event_payment_records_pkey ON public.event_payment_records USING btree (id) |
| public.event_payment_records | idx_event_payment_active_unique | CREATE UNIQUE INDEX idx_event_payment_active_unique ON public.event_payment_records USING btree (event_id, user_id) WHERE (status = ANY (ARRAY['pending_payment'::event_payment_status, 'payment_submitted'::event_payment_status, 'admin_verified'::event_payment_status, 'confirmed'::event_payment_status])) |
| public.event_payment_records | idx_event_payment_records_event_id | CREATE INDEX idx_event_payment_records_event_id ON public.event_payment_records USING btree (event_id) |
| public.event_payment_records | idx_event_payment_records_status | CREATE INDEX idx_event_payment_records_status ON public.event_payment_records USING btree (status) |
| public.event_payment_records | idx_event_payment_records_user_id | CREATE INDEX idx_event_payment_records_user_id ON public.event_payment_records USING btree (user_id) |
| public.event_payment_records | idx_fk_event_payment_records_11 | CREATE INDEX idx_fk_event_payment_records_11 ON public.event_payment_records USING btree (verified_by) |
| public.event_payment_settings | event_payment_settings_event_id_key | CREATE UNIQUE INDEX event_payment_settings_event_id_key ON public.event_payment_settings USING btree (event_id) |
| public.event_payment_settings | event_payment_settings_pkey | CREATE UNIQUE INDEX event_payment_settings_pkey ON public.event_payment_settings USING btree (id) |
| public.event_rsvps | event_rsvps_event_id_user_id_key | CREATE UNIQUE INDEX event_rsvps_event_id_user_id_key ON public.event_rsvps USING btree (event_id, user_id) |
| public.event_rsvps | event_rsvps_pkey | CREATE UNIQUE INDEX event_rsvps_pkey ON public.event_rsvps USING btree (id) |
| public.event_rsvps | idx_event_rsvps_user_id | CREATE INDEX idx_event_rsvps_user_id ON public.event_rsvps USING btree (user_id) |
| public.event_rsvps | idx_fk_event_rsvps_3 | CREATE INDEX idx_fk_event_rsvps_3 ON public.event_rsvps USING btree (event_id) |
| public.events | events_approval_status_idx | CREATE INDEX events_approval_status_idx ON public.events USING btree (approval_status) |
| public.events | events_is_featured_idx | CREATE INDEX events_is_featured_idx ON public.events USING btree (is_featured) |
| public.events | events_pkey | CREATE UNIQUE INDEX events_pkey ON public.events USING btree (id) |
| public.events | events_slug_unique | CREATE UNIQUE INDEX events_slug_unique ON public.events USING btree (slug) |
| public.events | idx_events_approval_published | CREATE INDEX idx_events_approval_published ON public.events USING btree (approval_status, is_published) |
| public.events | idx_events_approval_status | CREATE INDEX idx_events_approval_status ON public.events USING btree (approval_status, created_at DESC) |
| public.events | idx_events_created_by | CREATE INDEX idx_events_created_by ON public.events USING btree (created_by) |
| public.events | idx_events_group_id | CREATE INDEX idx_events_group_id ON public.events USING btree (group_id) |
| public.events | idx_events_organizer_id | CREATE INDEX idx_events_organizer_id ON public.events USING btree (organizer_id) |
| public.events | idx_events_published_start | CREATE INDEX idx_events_published_start ON public.events USING btree (is_published, start_date) |
| public.events | idx_events_reviewed_by | CREATE INDEX idx_events_reviewed_by ON public.events USING btree (reviewed_by) |
| public.events | idx_events_start_at | CREATE INDEX idx_events_start_at ON public.events USING btree (start_at) |
| public.events | idx_events_start_date | CREATE INDEX idx_events_start_date ON public.events USING btree (start_date) |
| public.events | idx_events_status | CREATE INDEX idx_events_status ON public.events USING btree (status) |
| public.events | idx_events_tenant_id | CREATE INDEX idx_events_tenant_id ON public.events USING btree (tenant_id) |
| public.events | idx_events_user_id | CREATE INDEX idx_events_user_id ON public.events USING btree (user_id) |
| public.export_audit_logs | export_audit_logs_pkey | CREATE UNIQUE INDEX export_audit_logs_pkey ON public.export_audit_logs USING btree (id) |
| public.export_audit_logs | idx_export_audit_logs_actor_created | CREATE INDEX idx_export_audit_logs_actor_created ON public.export_audit_logs USING btree (actor_id, created_at) |
| public.export_audit_logs | idx_export_audit_logs_actor_id | CREATE INDEX idx_export_audit_logs_actor_id ON public.export_audit_logs USING btree (actor_id) |
| public.export_audit_logs | idx_export_audit_logs_approved_by | CREATE INDEX idx_export_audit_logs_approved_by ON public.export_audit_logs USING btree (approved_by) |
| public.export_audit_logs | idx_export_audit_logs_tenant_id | CREATE INDEX idx_export_audit_logs_tenant_id ON public.export_audit_logs USING btree (tenant_id) |
| public.export_requests | export_requests_pkey | CREATE UNIQUE INDEX export_requests_pkey ON public.export_requests USING btree (id) |
| public.export_requests | idx_export_requests_approved_by | CREATE INDEX idx_export_requests_approved_by ON public.export_requests USING btree (approved_by) |
| public.export_requests | idx_export_requests_requester_id | CREATE INDEX idx_export_requests_requester_id ON public.export_requests USING btree (requester_id) |
| public.export_requests | idx_export_requests_requester_status | CREATE INDEX idx_export_requests_requester_status ON public.export_requests USING btree (requester_id, status) |
| public.export_requests | idx_export_requests_tenant_id | CREATE INDEX idx_export_requests_tenant_id ON public.export_requests USING btree (tenant_id) |
| public.feature_access_audit | feature_access_audit_pkey | CREATE UNIQUE INDEX feature_access_audit_pkey ON public.feature_access_audit USING btree (id) |
| public.feature_access_audit | idx_feature_access_audit_feature_key | CREATE INDEX idx_feature_access_audit_feature_key ON public.feature_access_audit USING btree (feature_key) |
| public.feature_access_audit | idx_feature_access_audit_tenant_id | CREATE INDEX idx_feature_access_audit_tenant_id ON public.feature_access_audit USING btree (tenant_id) |
| public.feature_catalog | feature_catalog_feature_key_key | CREATE UNIQUE INDEX feature_catalog_feature_key_key ON public.feature_catalog USING btree (feature_key) |
| public.feature_catalog | feature_catalog_pkey | CREATE UNIQUE INDEX feature_catalog_pkey ON public.feature_catalog USING btree (id) |
| public.feature_catalog | idx_feature_catalog_module | CREATE INDEX idx_feature_catalog_module ON public.feature_catalog USING btree (module) |
| public.feature_dependencies | feature_dependencies_feature_key_depends_on_feature_key_dep_key | CREATE UNIQUE INDEX feature_dependencies_feature_key_depends_on_feature_key_dep_key ON public.feature_dependencies USING btree (feature_key, depends_on_feature_key, dependency_type) |
| public.feature_dependencies | feature_dependencies_pkey | CREATE UNIQUE INDEX feature_dependencies_pkey ON public.feature_dependencies USING btree (id) |
| public.feature_dependencies | idx_feature_dependencies_depends_on_feature_key | CREATE INDEX idx_feature_dependencies_depends_on_feature_key ON public.feature_dependencies USING btree (depends_on_feature_key) |
| public.feature_dependencies | idx_feature_dependencies_feature_key | CREATE INDEX idx_feature_dependencies_feature_key ON public.feature_dependencies USING btree (feature_key) |
| public.feature_flags | feature_flags_pkey | CREATE UNIQUE INDEX feature_flags_pkey ON public.feature_flags USING btree (key) |
| public.feature_role_permissions | feature_role_permissions_feature_key_role_permission_key_key | CREATE UNIQUE INDEX feature_role_permissions_feature_key_role_permission_key_key ON public.feature_role_permissions USING btree (feature_key, role, permission_key) |
| public.feature_role_permissions | feature_role_permissions_pkey | CREATE UNIQUE INDEX feature_role_permissions_pkey ON public.feature_role_permissions USING btree (id) |
| public.feature_role_permissions | idx_feature_role_permissions_feature_key | CREATE INDEX idx_feature_role_permissions_feature_key ON public.feature_role_permissions USING btree (feature_key) |
| public.group_audit_log | group_audit_log_pkey | CREATE UNIQUE INDEX group_audit_log_pkey ON public.group_audit_log USING btree (id) |
| public.group_audit_log | idx_fk_group_audit_log_2 | CREATE INDEX idx_fk_group_audit_log_2 ON public.group_audit_log USING btree (group_id) |
| public.group_audit_log | idx_group_audit_log_tenant_id | CREATE INDEX idx_group_audit_log_tenant_id ON public.group_audit_log USING btree (tenant_id) |
| public.group_campaigns | group_campaigns_pkey | CREATE UNIQUE INDEX group_campaigns_pkey ON public.group_campaigns USING btree (id) |
| public.group_campaigns | idx_fk_group_campaigns_13 | CREATE INDEX idx_fk_group_campaigns_13 ON public.group_campaigns USING btree (reviewed_by) |
| public.group_campaigns | idx_fk_group_campaigns_3 | CREATE INDEX idx_fk_group_campaigns_3 ON public.group_campaigns USING btree (created_by) |
| public.group_campaigns | idx_group_campaigns_group_id | CREATE INDEX idx_group_campaigns_group_id ON public.group_campaigns USING btree (group_id) |
| public.group_comments | group_comments_pkey | CREATE UNIQUE INDEX group_comments_pkey ON public.group_comments USING btree (id) |
| public.group_comments | idx_fk_group_comments_2 | CREATE INDEX idx_fk_group_comments_2 ON public.group_comments USING btree (post_id) |
| public.group_comments | idx_fk_group_comments_3 | CREATE INDEX idx_fk_group_comments_3 ON public.group_comments USING btree (author_id) |
| public.group_comments | idx_group_comments_post_created_at | CREATE INDEX idx_group_comments_post_created_at ON public.group_comments USING btree (post_id, created_at DESC) |
| public.group_document_pins | group_document_pins_pkey | CREATE UNIQUE INDEX group_document_pins_pkey ON public.group_document_pins USING btree (group_id, document_id) |
| public.group_document_pins | idx_fk_group_document_pins_1 | CREATE INDEX idx_fk_group_document_pins_1 ON public.group_document_pins USING btree (group_id) |
| public.group_document_pins | idx_fk_group_document_pins_2 | CREATE INDEX idx_fk_group_document_pins_2 ON public.group_document_pins USING btree (document_id) |
| public.group_document_pins | idx_group_document_pins_group_id_pinned_at | CREATE INDEX idx_group_document_pins_group_id_pinned_at ON public.group_document_pins USING btree (group_id, pinned_at DESC) |
| public.group_document_pins | idx_group_document_pins_pinned_by | CREATE INDEX idx_group_document_pins_pinned_by ON public.group_document_pins USING btree (pinned_by) |
| public.group_documents | group_documents_pkey | CREATE UNIQUE INDEX group_documents_pkey ON public.group_documents USING btree (id) |
| public.group_documents | idx_fk_group_documents_2 | CREATE INDEX idx_fk_group_documents_2 ON public.group_documents USING btree (group_id) |
| public.group_documents | idx_group_documents_created_by | CREATE INDEX idx_group_documents_created_by ON public.group_documents USING btree (created_by) |
| public.group_documents | idx_group_documents_group_id_created_at | CREATE INDEX idx_group_documents_group_id_created_at ON public.group_documents USING btree (group_id, created_at DESC) |
| public.group_invitations | group_invitations_pkey | CREATE UNIQUE INDEX group_invitations_pkey ON public.group_invitations USING btree (id) |
| public.group_invitations | idx_group_invitations_email_unique | CREATE UNIQUE INDEX idx_group_invitations_email_unique ON public.group_invitations USING btree (group_id, invitee_email, status) WHERE ((status = 'pending'::text) AND (invitee_email IS NOT NULL)) |
| public.group_invitations | idx_group_invitations_group_id | CREATE INDEX idx_group_invitations_group_id ON public.group_invitations USING btree (group_id) |
| public.group_invitations | idx_group_invitations_invitee_id | CREATE INDEX idx_group_invitations_invitee_id ON public.group_invitations USING btree (invitee_id) |
| public.group_invitations | idx_group_invitations_inviter_id | CREATE INDEX idx_group_invitations_inviter_id ON public.group_invitations USING btree (inviter_id) |
| public.group_invitations | idx_group_invitations_pending_email_unique | CREATE UNIQUE INDEX idx_group_invitations_pending_email_unique ON public.group_invitations USING btree (group_id, lower(invitee_email)) WHERE ((status = 'pending'::text) AND (invitee_email IS NOT NULL)) |
| public.group_invitations | idx_group_invitations_pending_unique | CREATE UNIQUE INDEX idx_group_invitations_pending_unique ON public.group_invitations USING btree (group_id, invitee_id) WHERE ((status = 'pending'::text) AND (invitee_id IS NOT NULL)) |
| public.group_invitations | idx_group_invitations_unique | CREATE UNIQUE INDEX idx_group_invitations_unique ON public.group_invitations USING btree (group_id, invitee_id, status) WHERE ((status = 'pending'::text) AND (invitee_id IS NOT NULL)) |
| public.group_members | group_members_pkey | CREATE UNIQUE INDEX group_members_pkey ON public.group_members USING btree (group_id, user_id) |
| public.group_members | idx_group_members_admins | CREATE INDEX idx_group_members_admins ON public.group_members USING btree (group_id) WHERE ((role = 'admin'::text) AND (status = 'active'::text)) |
| public.group_members | idx_group_members_group_id | CREATE INDEX idx_group_members_group_id ON public.group_members USING btree (group_id) |
| public.group_members | idx_group_members_group_user | CREATE INDEX idx_group_members_group_user ON public.group_members USING btree (group_id, user_id) |
| public.group_members | idx_group_members_joined_at | CREATE INDEX idx_group_members_joined_at ON public.group_members USING btree (joined_at DESC) |
| public.group_members | idx_group_members_pending | CREATE INDEX idx_group_members_pending ON public.group_members USING btree (group_id, status) WHERE (status = 'pending'::text) |
| public.group_members | idx_group_members_user_created | CREATE INDEX idx_group_members_user_created ON public.group_members USING btree (user_id, created_at) |
| public.group_members | idx_group_members_user_group | CREATE INDEX idx_group_members_user_group ON public.group_members USING btree (user_id, group_id) |
| public.group_members | idx_group_members_user_id | CREATE INDEX idx_group_members_user_id ON public.group_members USING btree (user_id) |
| public.group_members | idx_group_members_user_status | CREATE INDEX idx_group_members_user_status ON public.group_members USING btree (user_id, status) |
| public.group_membership_audit | group_membership_audit_pkey | CREATE UNIQUE INDEX group_membership_audit_pkey ON public.group_membership_audit USING btree (id) |
| public.group_membership_audit | idx_group_membership_audit_group_id | CREATE INDEX idx_group_membership_audit_group_id ON public.group_membership_audit USING btree (group_id) |
| public.group_memberships | group_memberships_group_id_user_id_key | CREATE UNIQUE INDEX group_memberships_group_id_user_id_key ON public.group_memberships USING btree (group_id, user_id) |
| public.group_memberships | group_memberships_pkey | CREATE UNIQUE INDEX group_memberships_pkey ON public.group_memberships USING btree (id) |
| public.group_memberships | idx_fk_group_memberships_2 | CREATE INDEX idx_fk_group_memberships_2 ON public.group_memberships USING btree (group_id) |
| public.group_memberships | idx_fk_group_memberships_3 | CREATE INDEX idx_fk_group_memberships_3 ON public.group_memberships USING btree (user_id) |
| public.group_memberships | idx_group_memberships_e2e_run_id | CREATE INDEX idx_group_memberships_e2e_run_id ON public.group_memberships USING btree (e2e_run_id) WHERE (e2e_run_id IS NOT NULL) |
| public.group_memberships | idx_group_memberships_gid_status | CREATE INDEX idx_group_memberships_gid_status ON public.group_memberships USING btree (group_id, status) |
| public.group_poll_options | group_poll_options_pkey | CREATE UNIQUE INDEX group_poll_options_pkey ON public.group_poll_options USING btree (id) |
| public.group_poll_options | idx_poll_options_poll | CREATE INDEX idx_poll_options_poll ON public.group_poll_options USING btree (poll_id) |
| public.group_poll_votes | group_poll_votes_pkey | CREATE UNIQUE INDEX group_poll_votes_pkey ON public.group_poll_votes USING btree (id) |
| public.group_poll_votes | idx_fk_group_poll_votes_2 | CREATE INDEX idx_fk_group_poll_votes_2 ON public.group_poll_votes USING btree (poll_id) |
| public.group_poll_votes | idx_fk_group_poll_votes_3 | CREATE INDEX idx_fk_group_poll_votes_3 ON public.group_poll_votes USING btree (option_id) |
| public.group_poll_votes | idx_group_poll_votes_user_id | CREATE INDEX idx_group_poll_votes_user_id ON public.group_poll_votes USING btree (user_id) |
| public.group_poll_votes | idx_poll_votes_voter | CREATE INDEX idx_poll_votes_voter ON public.group_poll_votes USING btree (voter_id) |
| public.group_poll_votes | uq_group_poll_votes_one_per_user | CREATE UNIQUE INDEX uq_group_poll_votes_one_per_user ON public.group_poll_votes USING btree (poll_id, user_id) |
| public.group_polls | group_polls_pkey | CREATE UNIQUE INDEX group_polls_pkey ON public.group_polls USING btree (id) |
| public.group_polls | idx_fk_group_polls_2 | CREATE INDEX idx_fk_group_polls_2 ON public.group_polls USING btree (group_id) |
| public.group_polls | idx_group_polls_created_by | CREATE INDEX idx_group_polls_created_by ON public.group_polls USING btree (created_by) |
| public.group_polls | idx_group_polls_group_id_created_at | CREATE INDEX idx_group_polls_group_id_created_at ON public.group_polls USING btree (group_id, created_at DESC) |
| public.group_post_reactions | group_post_reactions_pkey | CREATE UNIQUE INDEX group_post_reactions_pkey ON public.group_post_reactions USING btree (id) |
| public.group_post_reactions | group_post_reactions_post_id_user_id_reaction_key | CREATE UNIQUE INDEX group_post_reactions_post_id_user_id_reaction_key ON public.group_post_reactions USING btree (post_id, user_id, reaction) |
| public.group_post_reactions | idx_group_post_reactions_post | CREATE INDEX idx_group_post_reactions_post ON public.group_post_reactions USING btree (post_id) |
| public.group_post_reactions | idx_group_post_reactions_user_id | CREATE INDEX idx_group_post_reactions_user_id ON public.group_post_reactions USING btree (user_id) |
| public.group_post_reports_archived | group_post_reports_pkey | CREATE UNIQUE INDEX group_post_reports_pkey ON public.group_post_reports_archived USING btree (id) |
| public.group_post_reports_archived | idx_gpr_post | CREATE INDEX idx_gpr_post ON public.group_post_reports_archived USING btree (post_id) |
| public.group_post_reports_archived | idx_group_post_reports_reporter_id | CREATE INDEX idx_group_post_reports_reporter_id ON public.group_post_reports_archived USING btree (reporter_id) |
| public.group_posts | group_posts_pkey | CREATE UNIQUE INDEX group_posts_pkey ON public.group_posts USING btree (id) |
| public.group_posts | idx_group_posts_group_created_at | CREATE INDEX idx_group_posts_group_created_at ON public.group_posts USING btree (group_id, created_at DESC) |
| public.group_posts | idx_group_posts_group_id | CREATE INDEX idx_group_posts_group_id ON public.group_posts USING btree (group_id) |
| public.group_posts | idx_group_posts_id_group | CREATE INDEX idx_group_posts_id_group ON public.group_posts USING btree (id, group_id) |
| public.group_posts | idx_group_posts_parent_post_id | CREATE INDEX idx_group_posts_parent_post_id ON public.group_posts USING btree (parent_post_id) |
| public.group_posts | idx_group_posts_user_id | CREATE INDEX idx_group_posts_user_id ON public.group_posts USING btree (user_id) |
| public.group_rate_limits | group_rate_limits_pkey | CREATE UNIQUE INDEX group_rate_limits_pkey ON public.group_rate_limits USING btree (id) |
| public.group_rate_limits | group_rate_limits_user_id_action_type_window_start_key | CREATE UNIQUE INDEX group_rate_limits_user_id_action_type_window_start_key ON public.group_rate_limits USING btree (user_id, action_type, window_start) |
| public.group_resources | group_resources_pkey | CREATE UNIQUE INDEX group_resources_pkey ON public.group_resources USING btree (id) |
| public.group_resources | idx_fk_group_resources_3 | CREATE INDEX idx_fk_group_resources_3 ON public.group_resources USING btree (uploaded_by) |
| public.group_resources | idx_group_resources_group | CREATE INDEX idx_group_resources_group ON public.group_resources USING btree (group_id) |
| public.groups | groups_pkey | CREATE UNIQUE INDEX groups_pkey ON public.groups USING btree (id) |
| public.groups | idx_groups_approval_status | CREATE INDEX idx_groups_approval_status ON public.groups USING btree (approval_status) |
| public.groups | idx_groups_approved_by | CREATE INDEX idx_groups_approved_by ON public.groups USING btree (approved_by) |
| public.groups | idx_groups_archived_created | CREATE INDEX idx_groups_archived_created ON public.groups USING btree (is_archived, created_at DESC) |
| public.groups | idx_groups_created_at | CREATE INDEX idx_groups_created_at ON public.groups USING btree (created_at DESC) |
| public.groups | idx_groups_created_by | CREATE INDEX idx_groups_created_by ON public.groups USING btree (created_by) |
| public.groups | idx_groups_is_archived | CREATE INDEX idx_groups_is_archived ON public.groups USING btree (is_archived) |
| public.groups | idx_groups_pending | CREATE INDEX idx_groups_pending ON public.groups USING btree (is_approved, created_at DESC) |
| public.groups | idx_groups_review | CREATE INDEX idx_groups_review ON public.groups USING btree (is_approved, is_rejected, created_at DESC) |
| public.groups | idx_groups_reviewed_by | CREATE INDEX idx_groups_reviewed_by ON public.groups USING btree (reviewed_by) |
| public.groups | idx_groups_tenant_id | CREATE INDEX idx_groups_tenant_id ON public.groups USING btree (tenant_id) |
| public.groups | idx_groups_visibility_state | CREATE INDEX idx_groups_visibility_state ON public.groups USING btree (is_archived, visibility, is_approved) |
| public.groups | uq_groups_name_norm_active | CREATE UNIQUE INDEX uq_groups_name_norm_active ON public.groups USING btree (name_norm) WHERE (is_archived = false) |
| public.import_batch_rows | idx_import_batch_rows_batch_id | CREATE INDEX idx_import_batch_rows_batch_id ON public.import_batch_rows USING btree (batch_id) |
| public.import_batch_rows | import_batch_rows_pkey | CREATE UNIQUE INDEX import_batch_rows_pkey ON public.import_batch_rows USING btree (id) |
| public.import_batches | idx_import_batches_csv_import_history_id | CREATE INDEX idx_import_batches_csv_import_history_id ON public.import_batches USING btree (csv_import_history_id) |
| public.import_batches | idx_import_batches_tenant_id | CREATE INDEX idx_import_batches_tenant_id ON public.import_batches USING btree (tenant_id) |
| public.import_batches | import_batches_pkey | CREATE UNIQUE INDEX import_batches_pkey ON public.import_batches USING btree (id) |
| public.ip_rate_limits | ip_rate_limits_pkey | CREATE UNIQUE INDEX ip_rate_limits_pkey ON public.ip_rate_limits USING btree (ip_address, endpoint, window_start) |
| public.job_alert_matches | idx_job_alert_matches_alert_id | CREATE INDEX idx_job_alert_matches_alert_id ON public.job_alert_matches USING btree (alert_id) |
| public.job_alert_matches | idx_job_alert_matches_job_id | CREATE INDEX idx_job_alert_matches_job_id ON public.job_alert_matches USING btree (job_id) |
| public.job_alert_matches | job_alert_matches_pkey | CREATE UNIQUE INDEX job_alert_matches_pkey ON public.job_alert_matches USING btree (id) |
| public.job_alerts | idx_fk_job_alerts_2 | CREATE INDEX idx_fk_job_alerts_2 ON public.job_alerts USING btree (user_id) |
| public.job_alerts | job_alerts_pkey | CREATE UNIQUE INDEX job_alerts_pkey ON public.job_alerts USING btree (id) |
| public.job_alerts | job_alerts_user_active_idx | CREATE INDEX job_alerts_user_active_idx ON public.job_alerts USING btree (user_id, is_active) |
| public.job_alerts | job_alerts_user_alert_name_key | CREATE UNIQUE INDEX job_alerts_user_alert_name_key ON public.job_alerts USING btree (user_id, alert_name) |
| public.job_application_audit | idx_jaa_new_status_created | CREATE INDEX idx_jaa_new_status_created ON public.job_application_audit USING btree (new_status, created_at DESC) |
| public.job_application_audit | idx_job_application_audit_application_id | CREATE INDEX idx_job_application_audit_application_id ON public.job_application_audit USING btree (application_id) |
| public.job_application_audit | idx_job_application_audit_job_id | CREATE INDEX idx_job_application_audit_job_id ON public.job_application_audit USING btree (job_id) |
| public.job_application_audit | job_application_audit_pkey | CREATE UNIQUE INDEX job_application_audit_pkey ON public.job_application_audit USING btree (id) |
| public.job_applications | idx_fk_job_applications_2 | CREATE INDEX idx_fk_job_applications_2 ON public.job_applications USING btree (job_id) |
| public.job_applications | idx_fk_job_applications_22 | CREATE INDEX idx_fk_job_applications_22 ON public.job_applications USING btree (status_changed_by) |
| public.job_applications | idx_fk_job_applications_3 | CREATE INDEX idx_fk_job_applications_3 ON public.job_applications USING btree (applicant_id) |
| public.job_applications | idx_fk_job_applications_32 | CREATE INDEX idx_fk_job_applications_32 ON public.job_applications USING btree (placement_drive_id) |
| public.job_applications | idx_job_applications_placement_unique | CREATE UNIQUE INDEX idx_job_applications_placement_unique ON public.job_applications USING btree (job_id, applicant_id) WHERE ((placement_drive_id IS NOT NULL) AND (placement_status <> 'withdrawn'::text)) |
| public.job_applications | job_applications_job_id_applicant_id_key | CREATE UNIQUE INDEX job_applications_job_id_applicant_id_key ON public.job_applications USING btree (job_id, applicant_id) |
| public.job_applications | job_applications_pkey | CREATE UNIQUE INDEX job_applications_pkey ON public.job_applications USING btree (id) |
| public.job_applications | uq_job_applications_applicant_job | CREATE UNIQUE INDEX uq_job_applications_applicant_job ON public.job_applications USING btree (applicant_id, job_id) |
| public.job_applications | uq_job_applications_drive_applicant_active | CREATE UNIQUE INDEX uq_job_applications_drive_applicant_active ON public.job_applications USING btree (placement_drive_id, applicant_id) WHERE ((placement_drive_id IS NOT NULL) AND (placement_status <> 'withdrawn'::text)) |
| public.job_bookmarks | idx_job_bookmarks_job_id | CREATE INDEX idx_job_bookmarks_job_id ON public.job_bookmarks USING btree (job_id) |
| public.job_bookmarks | idx_job_bookmarks_user | CREATE INDEX idx_job_bookmarks_user ON public.job_bookmarks USING btree (user_id) |
| public.job_bookmarks | idx_job_bookmarks_user_job | CREATE INDEX idx_job_bookmarks_user_job ON public.job_bookmarks USING btree (user_id, job_id) |
| public.job_bookmarks | job_bookmarks_job_id_user_id_key | CREATE UNIQUE INDEX job_bookmarks_job_id_user_id_key ON public.job_bookmarks USING btree (job_id, user_id) |
| public.job_bookmarks | job_bookmarks_pkey | CREATE UNIQUE INDEX job_bookmarks_pkey ON public.job_bookmarks USING btree (id) |
| public.job_offer_responses | idx_job_offer_responses_application_id | CREATE INDEX idx_job_offer_responses_application_id ON public.job_offer_responses USING btree (application_id) |
| public.job_offer_responses | job_offer_responses_pkey | CREATE UNIQUE INDEX job_offer_responses_pkey ON public.job_offer_responses USING btree (id) |
| public.job_portal_audit_log | idx_job_portal_audit_log_tenant_id | CREATE INDEX idx_job_portal_audit_log_tenant_id ON public.job_portal_audit_log USING btree (tenant_id) |
| public.job_portal_audit_log | job_portal_audit_log_pkey | CREATE UNIQUE INDEX job_portal_audit_log_pkey ON public.job_portal_audit_log USING btree (id) |
| public.job_portal_config | idx_job_portal_config_tenant_id | CREATE INDEX idx_job_portal_config_tenant_id ON public.job_portal_config USING btree (tenant_id) |
| public.job_portal_config | job_portal_config_key_key | CREATE UNIQUE INDEX job_portal_config_key_key ON public.job_portal_config USING btree (key) |
| public.job_portal_config | job_portal_config_pkey | CREATE UNIQUE INDEX job_portal_config_pkey ON public.job_portal_config USING btree (id) |
| public.jobs | idx_fk_jobs_58 | CREATE INDEX idx_fk_jobs_58 ON public.jobs USING btree (archived_by) |
| public.jobs | idx_jobs_active_approved_created | CREATE INDEX idx_jobs_active_approved_created ON public.jobs USING btree (is_active, is_approved, created_at DESC) |
| public.jobs | idx_jobs_alert_matching | CREATE INDEX idx_jobs_alert_matching ON public.jobs USING btree (job_type, experience_level, location) WHERE ((is_active = true) AND (is_approved = true)) |
| public.jobs | idx_jobs_approval_status | CREATE INDEX idx_jobs_approval_status ON public.jobs USING btree (approval_status) |
| public.jobs | idx_jobs_approved_active | CREATE INDEX idx_jobs_approved_active ON public.jobs USING btree (is_approved, is_active) |
| public.jobs | idx_jobs_company_id | CREATE INDEX idx_jobs_company_id ON public.jobs USING btree (company_id) |
| public.jobs | idx_jobs_created_at | CREATE INDEX idx_jobs_created_at ON public.jobs USING btree (created_at DESC) |
| public.jobs | idx_jobs_created_by | CREATE INDEX idx_jobs_created_by ON public.jobs USING btree (created_by) |
| public.jobs | idx_jobs_deadline | CREATE INDEX idx_jobs_deadline ON public.jobs USING btree (deadline) |
| public.jobs | idx_jobs_deadline_active | CREATE INDEX idx_jobs_deadline_active ON public.jobs USING btree (deadline, application_deadline) WHERE ((is_active = true) AND (is_approved = true)) |
| public.jobs | idx_jobs_employer_owner_id | CREATE INDEX idx_jobs_employer_owner_id ON public.jobs USING btree (employer_owner_id) |
| public.jobs | idx_jobs_expires_at | CREATE INDEX idx_jobs_expires_at ON public.jobs USING btree (expires_at) |
| public.jobs | idx_jobs_external_url_unique | CREATE UNIQUE INDEX idx_jobs_external_url_unique ON public.jobs USING btree (external_url) WHERE (external_url IS NOT NULL) |
| public.jobs | idx_jobs_is_active | CREATE INDEX idx_jobs_is_active ON public.jobs USING btree (is_active) |
| public.jobs | idx_jobs_owner | CREATE INDEX idx_jobs_owner ON public.jobs USING btree (posted_by, created_at DESC) |
| public.jobs | idx_jobs_placement_drive_id_full | CREATE INDEX idx_jobs_placement_drive_id_full ON public.jobs USING btree (placement_drive_id) |
| public.jobs | idx_jobs_posted_by | CREATE INDEX idx_jobs_posted_by ON public.jobs USING btree (posted_by) |
| public.jobs | idx_jobs_publish | CREATE INDEX idx_jobs_publish ON public.jobs USING btree (is_approved, is_active, created_at DESC) |
| public.jobs | idx_jobs_review | CREATE INDEX idx_jobs_review ON public.jobs USING btree (is_approved, is_rejected, created_at DESC) |
| public.jobs | idx_jobs_reviewed_by | CREATE INDEX idx_jobs_reviewed_by ON public.jobs USING btree (reviewed_by) |
| public.jobs | idx_jobs_shared_by_profile_id | CREATE INDEX idx_jobs_shared_by_profile_id ON public.jobs USING btree (shared_by_profile_id) |
| public.jobs | idx_jobs_skills_gin | CREATE INDEX idx_jobs_skills_gin ON public.jobs USING gin (skills) WHERE (skills IS NOT NULL) |
| public.jobs | idx_jobs_status | CREATE INDEX idx_jobs_status ON public.jobs USING btree (status) |
| public.jobs | idx_jobs_status_active_approved_deadline | CREATE INDEX idx_jobs_status_active_approved_deadline ON public.jobs USING btree (status, is_active, is_approved, application_deadline, deadline, location, job_type, department) |
| public.jobs | idx_jobs_status_approved_active_expires | CREATE INDEX idx_jobs_status_approved_active_expires ON public.jobs USING btree (status, is_approved, is_active, expires_at) |
| public.jobs | idx_jobs_tenant_id | CREATE INDEX idx_jobs_tenant_id ON public.jobs USING btree (tenant_id) |
| public.jobs | idx_jobs_user_id | CREATE INDEX idx_jobs_user_id ON public.jobs USING btree (user_id) |
| public.jobs | idx_jobs_visibility | CREATE INDEX idx_jobs_visibility ON public.jobs USING btree (is_active, is_approved, posted_by) |
| public.jobs | jobs_active_approval_idx | CREATE INDEX jobs_active_approval_idx ON public.jobs USING btree (is_active, is_approved, is_rejected) |
| public.jobs | jobs_pkey | CREATE UNIQUE INDEX jobs_pkey ON public.jobs USING btree (id) |
| public.mentee_profiles | mentee_profiles_pkey | CREATE UNIQUE INDEX mentee_profiles_pkey ON public.mentee_profiles USING btree (id) |
| public.mentee_profiles | user_id_unique_mentee_profile | CREATE UNIQUE INDEX user_id_unique_mentee_profile ON public.mentee_profiles USING btree (user_id) |
| public.mentees | mentees_pkey | CREATE UNIQUE INDEX mentees_pkey ON public.mentees USING btree (id) |
| public.mentees | mentees_user_id_idx | CREATE INDEX mentees_user_id_idx ON public.mentees USING btree (user_id) |
| public.mentor_availability | idx_mentor_availability_mentor_id | CREATE INDEX idx_mentor_availability_mentor_id ON public.mentor_availability USING btree (mentor_id) |
| public.mentor_availability | mentor_availability_pkey | CREATE UNIQUE INDEX mentor_availability_pkey ON public.mentor_availability USING btree (id) |
| public.mentor_calendar_auth | mentor_calendar_auth_mentor_id_key | CREATE UNIQUE INDEX mentor_calendar_auth_mentor_id_key ON public.mentor_calendar_auth USING btree (mentor_id) |
| public.mentor_calendar_auth | mentor_calendar_auth_pkey | CREATE UNIQUE INDEX mentor_calendar_auth_pkey ON public.mentor_calendar_auth USING btree (id) |
| public.mentor_profiles | idx_mentor_profiles_user_id | CREATE INDEX idx_mentor_profiles_user_id ON public.mentor_profiles USING btree (user_id) |
| public.mentor_profiles | mentor_profiles_pkey | CREATE UNIQUE INDEX mentor_profiles_pkey ON public.mentor_profiles USING btree (id) |
| public.mentors | mentors_pkey | CREATE UNIQUE INDEX mentors_pkey ON public.mentors USING btree (id) |
| public.mentors | mentors_status_idx | CREATE INDEX mentors_status_idx ON public.mentors USING btree (status) |
| public.mentors | ux_mentors_user_id | CREATE UNIQUE INDEX ux_mentors_user_id ON public.mentors USING btree (user_id) |
| public.mentorship_appointments | idx_fk_mentorship_appointments_2 | CREATE INDEX idx_fk_mentorship_appointments_2 ON public.mentorship_appointments USING btree (availability_id) |
| public.mentorship_appointments | idx_fk_mentorship_appointments_3 | CREATE INDEX idx_fk_mentorship_appointments_3 ON public.mentorship_appointments USING btree (mentee_id) |
| public.mentorship_appointments | mentorship_appointments_pkey | CREATE UNIQUE INDEX mentorship_appointments_pkey ON public.mentorship_appointments USING btree (id) |
| public.mentorship_audit_log | idx_mentorship_audit_log_actor | CREATE INDEX idx_mentorship_audit_log_actor ON public.mentorship_audit_log USING btree (actor_id, created_at DESC) |
| public.mentorship_audit_log | idx_mentorship_audit_log_actor_id | CREATE INDEX idx_mentorship_audit_log_actor_id ON public.mentorship_audit_log USING btree (actor_id) |
| public.mentorship_audit_log | idx_mentorship_audit_log_tenant_id | CREATE INDEX idx_mentorship_audit_log_tenant_id ON public.mentorship_audit_log USING btree (tenant_id) |
| public.mentorship_audit_log | mentorship_audit_log_pkey | CREATE UNIQUE INDEX mentorship_audit_log_pkey ON public.mentorship_audit_log USING btree (id) |
| public.mentorship_feedback | idx_mentorship_feedback_request_id | CREATE INDEX idx_mentorship_feedback_request_id ON public.mentorship_feedback USING btree (mentorship_request_id) |
| public.mentorship_feedback | idx_mentorship_feedback_submitted_by | CREATE INDEX idx_mentorship_feedback_submitted_by ON public.mentorship_feedback USING btree (submitted_by) |
| public.mentorship_feedback | mentorship_feedback_pkey | CREATE UNIQUE INDEX mentorship_feedback_pkey ON public.mentorship_feedback USING btree (id) |
| public.mentorship_goals | idx_mentorship_goals_created_by | CREATE INDEX idx_mentorship_goals_created_by ON public.mentorship_goals USING btree (created_by) |
| public.mentorship_goals | idx_mentorship_goals_mentorship_id | CREATE INDEX idx_mentorship_goals_mentorship_id ON public.mentorship_goals USING btree (mentorship_id) |
| public.mentorship_goals | mentorship_goals_pkey | CREATE UNIQUE INDEX mentorship_goals_pkey ON public.mentorship_goals USING btree (id) |
| public.mentorship_messages | idx_fk_mentorship_messages_2 | CREATE INDEX idx_fk_mentorship_messages_2 ON public.mentorship_messages USING btree (mentorship_request_id) |
| public.mentorship_messages | idx_fk_mentorship_messages_3 | CREATE INDEX idx_fk_mentorship_messages_3 ON public.mentorship_messages USING btree (sender_id) |
| public.mentorship_messages | mentorship_messages_pkey | CREATE UNIQUE INDEX mentorship_messages_pkey ON public.mentorship_messages USING btree (id) |
| public.mentorship_plans | idx_mentorship_plans_mentee_id | CREATE INDEX idx_mentorship_plans_mentee_id ON public.mentorship_plans USING btree (mentee_id) |
| public.mentorship_plans | idx_mentorship_plans_mentor_id | CREATE INDEX idx_mentorship_plans_mentor_id ON public.mentorship_plans USING btree (mentor_id) |
| public.mentorship_plans | mentorship_plans_pkey | CREATE UNIQUE INDEX mentorship_plans_pkey ON public.mentorship_plans USING btree (id) |
| public.mentorship_programs | idx_mentorship_programs_tenant_id | CREATE INDEX idx_mentorship_programs_tenant_id ON public.mentorship_programs USING btree (tenant_id) |
| public.mentorship_programs | mentorship_programs_pkey | CREATE UNIQUE INDEX mentorship_programs_pkey ON public.mentorship_programs USING btree (id) |
| public.mentorship_progress | idx_mentorship_progress_mentorship_id | CREATE INDEX idx_mentorship_progress_mentorship_id ON public.mentorship_progress USING btree (mentorship_id) |
| public.mentorship_progress | idx_mentorship_progress_updated_by | CREATE INDEX idx_mentorship_progress_updated_by ON public.mentorship_progress USING btree (updated_by) |
| public.mentorship_progress | mentorship_progress_pkey | CREATE UNIQUE INDEX mentorship_progress_pkey ON public.mentorship_progress USING btree (id) |
| public.mentorship_rate_limits | idx_mentorship_rate_limits_user_id | CREATE INDEX idx_mentorship_rate_limits_user_id ON public.mentorship_rate_limits USING btree (user_id) |
| public.mentorship_rate_limits | mentorship_rate_limits_pkey | CREATE UNIQUE INDEX mentorship_rate_limits_pkey ON public.mentorship_rate_limits USING btree (user_id) |
| public.mentorship_relationships | idx_fk_mentorship_relationships_10 | CREATE INDEX idx_fk_mentorship_relationships_10 ON public.mentorship_relationships USING btree (dm_thread_id) |
| public.mentorship_relationships | idx_fk_mentorship_relationships_2 | CREATE INDEX idx_fk_mentorship_relationships_2 ON public.mentorship_relationships USING btree (program_id) |
| public.mentorship_relationships | idx_fk_mentorship_relationships_24 | CREATE INDEX idx_fk_mentorship_relationships_24 ON public.mentorship_relationships USING btree (deleted_by) |
| public.mentorship_relationships | idx_fk_mentorship_relationships_3 | CREATE INDEX idx_fk_mentorship_relationships_3 ON public.mentorship_relationships USING btree (mentor_id) |
| public.mentorship_relationships | idx_fk_mentorship_relationships_4 | CREATE INDEX idx_fk_mentorship_relationships_4 ON public.mentorship_relationships USING btree (mentee_id) |
| public.mentorship_relationships | idx_mentorship_relationships_mentor_active | CREATE INDEX idx_mentorship_relationships_mentor_active ON public.mentorship_relationships USING btree (mentor_id, status) WHERE (status = 'active'::text) |
| public.mentorship_relationships | idx_mentorship_relationships_mentor_status | CREATE INDEX idx_mentorship_relationships_mentor_status ON public.mentorship_relationships USING btree (mentor_id, status) |
| public.mentorship_relationships | idx_mentorship_relationships_tenant_id | CREATE INDEX idx_mentorship_relationships_tenant_id ON public.mentorship_relationships USING btree (tenant_id) |
| public.mentorship_relationships | mentorship_relationships_mentor_id_mentee_id_program_id_key | CREATE UNIQUE INDEX mentorship_relationships_mentor_id_mentee_id_program_id_key ON public.mentorship_relationships USING btree (mentor_id, mentee_id, program_id) |
| public.mentorship_relationships | mentorship_relationships_pkey | CREATE UNIQUE INDEX mentorship_relationships_pkey ON public.mentorship_relationships USING btree (id) |
| public.mentorship_relationships | ux_mentorship_relationships_active | CREATE UNIQUE INDEX ux_mentorship_relationships_active ON public.mentorship_relationships USING btree (mentor_id, mentee_id) WHERE ((status = 'active'::text) AND (end_date IS NULL)) |
| public.mentorship_relationships | ux_mentorship_relationships_active_pair | CREATE UNIQUE INDEX ux_mentorship_relationships_active_pair ON public.mentorship_relationships USING btree (mentee_id, mentor_id) WHERE (status = 'active'::text) |
| public.mentorship_requests | idx_fk_mentorship_requests_2 | CREATE INDEX idx_fk_mentorship_requests_2 ON public.mentorship_requests USING btree (mentee_id) |
| public.mentorship_requests | idx_fk_mentorship_requests_24 | CREATE INDEX idx_fk_mentorship_requests_24 ON public.mentorship_requests USING btree (deleted_by) |
| public.mentorship_requests | idx_fk_mentorship_requests_3 | CREATE INDEX idx_fk_mentorship_requests_3 ON public.mentorship_requests USING btree (mentor_id) |
| public.mentorship_requests | idx_mentorship_requests_parties_status | CREATE INDEX idx_mentorship_requests_parties_status ON public.mentorship_requests USING btree (mentor_id, mentee_id, status) |
| public.mentorship_requests | idx_mentorship_requests_pending_mentor | CREATE INDEX idx_mentorship_requests_pending_mentor ON public.mentorship_requests USING btree (mentor_id, created_at DESC) WHERE (status = 'pending'::mentorship_request_status) |
| public.mentorship_requests | idx_mr_mentee_pending | CREATE INDEX idx_mr_mentee_pending ON public.mentorship_requests USING btree (mentee_id) WHERE (status = 'pending'::mentorship_request_status) |
| public.mentorship_requests | mentorship_requests_pkey | CREATE UNIQUE INDEX mentorship_requests_pkey ON public.mentorship_requests USING btree (id) |
| public.mentorship_requests | ux_mentorship_pending_once | CREATE UNIQUE INDEX ux_mentorship_pending_once ON public.mentorship_requests USING btree (mentor_id, mentee_id) WHERE (status = 'pending'::mentorship_request_status) |
| public.mentorship_schedule_audit | idx_mentorship_schedule_audit_performed_by | CREATE INDEX idx_mentorship_schedule_audit_performed_by ON public.mentorship_schedule_audit USING btree (performed_by) |
| public.mentorship_schedule_audit | idx_mentorship_schedule_audit_request_id | CREATE INDEX idx_mentorship_schedule_audit_request_id ON public.mentorship_schedule_audit USING btree (mentorship_request_id) |
| public.mentorship_schedule_audit | idx_mentorship_schedule_audit_tenant_id | CREATE INDEX idx_mentorship_schedule_audit_tenant_id ON public.mentorship_schedule_audit USING btree (tenant_id) |
| public.mentorship_schedule_audit | mentorship_schedule_audit_pkey | CREATE UNIQUE INDEX mentorship_schedule_audit_pkey ON public.mentorship_schedule_audit USING btree (id) |
| public.mentorship_session_feedback | idx_mentorship_session_feedback_session_id | CREATE INDEX idx_mentorship_session_feedback_session_id ON public.mentorship_session_feedback USING btree (session_id) |
| public.mentorship_session_feedback | idx_mentorship_session_feedback_submitted_by | CREATE INDEX idx_mentorship_session_feedback_submitted_by ON public.mentorship_session_feedback USING btree (submitted_by) |
| public.mentorship_session_feedback | mentorship_session_feedback_pkey | CREATE UNIQUE INDEX mentorship_session_feedback_pkey ON public.mentorship_session_feedback USING btree (id) |
| public.mentorship_sessions | idx_mentorship_sessions_request_id | CREATE INDEX idx_mentorship_sessions_request_id ON public.mentorship_sessions USING btree (mentorship_request_id) |
| public.mentorship_sessions | mentorship_sessions_pkey | CREATE UNIQUE INDEX mentorship_sessions_pkey ON public.mentorship_sessions USING btree (id) |
| public.mentorships | idx_fk_mentorships_3 | CREATE INDEX idx_fk_mentorships_3 ON public.mentorships USING btree (mentor_id) |
| public.mentorships | idx_mentorships_mentee_id | CREATE INDEX idx_mentorships_mentee_id ON public.mentorships USING btree (mentee_id) |
| public.mentorships | idx_mentorships_tenant_id | CREATE INDEX idx_mentorships_tenant_id ON public.mentorships USING btree (tenant_id) |
| public.mentorships | mentorships_mentor_id_mentee_id_key | CREATE UNIQUE INDEX mentorships_mentor_id_mentee_id_key ON public.mentorships USING btree (mentor_id, mentee_id) |
| public.mentorships | mentorships_pkey | CREATE UNIQUE INDEX mentorships_pkey ON public.mentorships USING btree (id) |
| public.messages | idx_fk_messages_3 | CREATE INDEX idx_fk_messages_3 ON public.messages USING btree (sender_id) |
| public.messages | idx_messages_conversation | CREATE INDEX idx_messages_conversation ON public.messages USING btree (sender_id, recipient_id, created_at DESC) |
| public.messages | idx_messages_conversation_id | CREATE INDEX idx_messages_conversation_id ON public.messages USING btree (conversation_id) |
| public.messages | idx_messages_parties | CREATE INDEX idx_messages_parties ON public.messages USING btree (sender_id, recipient_id) |
| public.messages | idx_messages_recipient_id | CREATE INDEX idx_messages_recipient_id ON public.messages USING btree (recipient_id) |
| public.messages | messages_client_uuid_unique | CREATE UNIQUE INDEX messages_client_uuid_unique ON public.messages USING btree (client_uuid) WHERE (client_uuid IS NOT NULL) |
| public.messages | messages_pkey | CREATE UNIQUE INDEX messages_pkey ON public.messages USING btree (id) |
| public.messages | uq_messages_client_uuid | CREATE UNIQUE INDEX uq_messages_client_uuid ON public.messages USING btree (client_uuid) |
| public.messages | ux_messages_client_id | CREATE UNIQUE INDEX ux_messages_client_id ON public.messages USING btree (client_id) |
| public.module_templates | idx_module_templates_discipline | CREATE INDEX idx_module_templates_discipline ON public.module_templates USING btree (discipline) |
| public.module_templates | idx_module_templates_status | CREATE INDEX idx_module_templates_status ON public.module_templates USING btree (status) |
| public.module_templates | module_templates_discipline_module_key | CREATE UNIQUE INDEX module_templates_discipline_module_key ON public.module_templates USING btree (discipline, module) |
| public.module_templates | module_templates_pkey | CREATE UNIQUE INDEX module_templates_pkey ON public.module_templates USING btree (id) |
| public.module_templates | module_templates_template_key_key | CREATE UNIQUE INDEX module_templates_template_key_key ON public.module_templates USING btree (template_key) |
| public.networking_group_members | idx_fk_networking_group_members_2 | CREATE INDEX idx_fk_networking_group_members_2 ON public.networking_group_members USING btree (group_id) |
| public.networking_group_members | idx_networking_group_members_user_id | CREATE INDEX idx_networking_group_members_user_id ON public.networking_group_members USING btree (user_id) |
| public.networking_group_members | networking_group_members_group_id_user_id_key | CREATE UNIQUE INDEX networking_group_members_group_id_user_id_key ON public.networking_group_members USING btree (group_id, user_id) |
| public.networking_group_members | networking_group_members_pkey | CREATE UNIQUE INDEX networking_group_members_pkey ON public.networking_group_members USING btree (id) |
| public.networking_groups | idx_networking_groups_tenant_id | CREATE INDEX idx_networking_groups_tenant_id ON public.networking_groups USING btree (tenant_id) |
| public.networking_groups | networking_groups_pkey | CREATE UNIQUE INDEX networking_groups_pkey ON public.networking_groups USING btree (id) |
| public.news | idx_fk_news_15 | CREATE INDEX idx_fk_news_15 ON public.news USING btree (group_id) |
| public.news | idx_news_author | CREATE INDEX idx_news_author ON public.news USING btree (author_id) |
| public.news | idx_news_category | CREATE INDEX idx_news_category ON public.news USING btree (category_id) |
| public.news | idx_news_group_id | CREATE INDEX idx_news_group_id ON public.news USING btree (group_id) WHERE (group_id IS NOT NULL) |
| public.news | idx_news_group_status | CREATE INDEX idx_news_group_status ON public.news USING btree (group_id, status) WHERE (group_id IS NOT NULL) |
| public.news | idx_news_published | CREATE INDEX idx_news_published ON public.news USING btree (published_at) WHERE (status = 'published'::text) |
| public.news | idx_news_status | CREATE INDEX idx_news_status ON public.news USING btree (status) |
| public.news | idx_news_tenant_id | CREATE INDEX idx_news_tenant_id ON public.news USING btree (tenant_id) |
| public.news | news_pkey | CREATE UNIQUE INDEX news_pkey ON public.news USING btree (id) |
| public.news | news_slug_key | CREATE UNIQUE INDEX news_slug_key ON public.news USING btree (slug) |
| public.news_audit_log | idx_news_audit_log_actor_id | CREATE INDEX idx_news_audit_log_actor_id ON public.news_audit_log USING btree (actor_id) |
| public.news_audit_log | idx_news_audit_log_entity_id | CREATE INDEX idx_news_audit_log_entity_id ON public.news_audit_log USING btree (entity_id) |
| public.news_audit_log | idx_news_audit_log_tenant_id | CREATE INDEX idx_news_audit_log_tenant_id ON public.news_audit_log USING btree (tenant_id) |
| public.news_audit_log | news_audit_log_pkey | CREATE UNIQUE INDEX news_audit_log_pkey ON public.news_audit_log USING btree (id) |
| public.news_categories | news_categories_pkey | CREATE UNIQUE INDEX news_categories_pkey ON public.news_categories USING btree (id) |
| public.news_categories | news_categories_slug_key | CREATE UNIQUE INDEX news_categories_slug_key ON public.news_categories USING btree (slug) |
| public.news_comment_audit_log | idx_news_comment_audit_log_actor_id | CREATE INDEX idx_news_comment_audit_log_actor_id ON public.news_comment_audit_log USING btree (actor_id) |
| public.news_comment_audit_log | idx_news_comment_audit_log_tenant_id | CREATE INDEX idx_news_comment_audit_log_tenant_id ON public.news_comment_audit_log USING btree (tenant_id) |
| public.news_comment_audit_log | news_comment_audit_log_pkey | CREATE UNIQUE INDEX news_comment_audit_log_pkey ON public.news_comment_audit_log USING btree (id) |
| public.news_comments | idx_news_comments_news_id | CREATE INDEX idx_news_comments_news_id ON public.news_comments USING btree (news_id) |
| public.news_comments | idx_news_comments_parent_id | CREATE INDEX idx_news_comments_parent_id ON public.news_comments USING btree (parent_id) |
| public.news_comments | idx_news_comments_user | CREATE INDEX idx_news_comments_user ON public.news_comments USING btree (user_id) |
| public.news_comments | news_comments_pkey | CREATE UNIQUE INDEX news_comments_pkey ON public.news_comments USING btree (id) |
| public.news_views | idx_fk_news_views_3 | CREATE INDEX idx_fk_news_views_3 ON public.news_views USING btree (user_id) |
| public.news_views | idx_news_views_news | CREATE INDEX idx_news_views_news ON public.news_views USING btree (news_id) |
| public.news_views | news_views_news_id_user_id_key | CREATE UNIQUE INDEX news_views_news_id_user_id_key ON public.news_views USING btree (news_id, user_id) |
| public.news_views | news_views_pkey | CREATE UNIQUE INDEX news_views_pkey ON public.news_views USING btree (id) |
| public.notification_audit | idx_notification_audit_tenant_id | CREATE INDEX idx_notification_audit_tenant_id ON public.notification_audit USING btree (tenant_id) |
| public.notification_audit | notification_audit_pkey | CREATE UNIQUE INDEX notification_audit_pkey ON public.notification_audit USING btree (id) |
| public.notification_audit_log | idx_fk_notification_audit_log_2 | CREATE INDEX idx_fk_notification_audit_log_2 ON public.notification_audit_log USING btree (notification_id) |
| public.notification_audit_log | idx_notification_audit_log_tenant_id | CREATE INDEX idx_notification_audit_log_tenant_id ON public.notification_audit_log USING btree (tenant_id) |
| public.notification_audit_log | notification_audit_log_pkey | CREATE UNIQUE INDEX notification_audit_log_pkey ON public.notification_audit_log USING btree (id) |
| public.notification_delivery_log | idx_delivery_log_idempotency | CREATE INDEX idx_delivery_log_idempotency ON public.notification_delivery_log USING btree (idempotency_key, channel) WHERE (idempotency_key IS NOT NULL) |
| public.notification_delivery_log | idx_delivery_log_recipient | CREATE INDEX idx_delivery_log_recipient ON public.notification_delivery_log USING btree (recipient_id, notification_type, channel, created_at) |
| public.notification_delivery_log | idx_notification_delivery_log_notification_id | CREATE INDEX idx_notification_delivery_log_notification_id ON public.notification_delivery_log USING btree (notification_id) |
| public.notification_delivery_log | notification_delivery_log_pkey | CREATE UNIQUE INDEX notification_delivery_log_pkey ON public.notification_delivery_log USING btree (id) |
| public.notification_digest_queue | idx_digest_queue_expires | CREATE INDEX idx_digest_queue_expires ON public.notification_digest_queue USING btree (window_expires_at) WHERE (digest_sent = false) |
| public.notification_digest_queue | idx_digest_queue_recipient | CREATE INDEX idx_digest_queue_recipient ON public.notification_digest_queue USING btree (recipient_id, category) WHERE (digest_sent = false) |
| public.notification_digest_queue | idx_notification_digest_queue_recipient_id | CREATE INDEX idx_notification_digest_queue_recipient_id ON public.notification_digest_queue USING btree (recipient_id) |
| public.notification_digest_queue | notification_digest_queue_pkey | CREATE UNIQUE INDEX notification_digest_queue_pkey ON public.notification_digest_queue USING btree (id) |
| public.notification_digests | idx_notification_digests_pending | CREATE INDEX idx_notification_digests_pending ON public.notification_digests USING btree (status, scheduled_at) WHERE (status = 'pending'::text) |
| public.notification_digests | idx_notification_digests_recipient | CREATE INDEX idx_notification_digests_recipient ON public.notification_digests USING btree (recipient_id) |
| public.notification_digests | notification_digests_pkey | CREATE UNIQUE INDEX notification_digests_pkey ON public.notification_digests USING btree (id) |
| public.notification_digests | notification_digests_recipient_id_digest_type_status_key | CREATE UNIQUE INDEX notification_digests_recipient_id_digest_type_status_key ON public.notification_digests USING btree (recipient_id, digest_type, status) |
| public.notification_events | idx_notification_events_actor_profile_id | CREATE INDEX idx_notification_events_actor_profile_id ON public.notification_events USING btree (actor_profile_id) |
| public.notification_events | notification_events_idempotent | CREATE UNIQUE INDEX notification_events_idempotent ON public.notification_events USING btree (idempotency_key) |
| public.notification_events | notification_events_pkey | CREATE UNIQUE INDEX notification_events_pkey ON public.notification_events USING btree (id) |
| public.notification_preferences | idx_notification_preferences_user_id | CREATE INDEX idx_notification_preferences_user_id ON public.notification_preferences USING btree (user_id) |
| public.notification_preferences | idx_notification_prefs_user_type | CREATE INDEX idx_notification_prefs_user_type ON public.notification_preferences USING btree (user_id, notification_type) |
| public.notification_preferences | notification_preferences_pkey | CREATE UNIQUE INDEX notification_preferences_pkey ON public.notification_preferences USING btree (id) |
| public.notification_preferences | notification_preferences_user_id_notification_type_key | CREATE UNIQUE INDEX notification_preferences_user_id_notification_type_key ON public.notification_preferences USING btree (user_id, notification_type) |
| public.notification_provider_configs | notification_provider_configs_pkey | CREATE UNIQUE INDEX notification_provider_configs_pkey ON public.notification_provider_configs USING btree (key) |
| public.notifications | idx_notifications_e2e_run_id | CREATE INDEX idx_notifications_e2e_run_id ON public.notifications USING btree (e2e_run_id) WHERE (e2e_run_id IS NOT NULL) |
| public.notifications | idx_notifications_event_id | CREATE INDEX idx_notifications_event_id ON public.notifications USING btree (event_id) |
| public.notifications | idx_notifications_idempotency | CREATE UNIQUE INDEX idx_notifications_idempotency ON public.notifications USING btree (idempotency_key) |
| public.notifications | idx_notifications_idempotency_key | CREATE UNIQUE INDEX idx_notifications_idempotency_key ON public.notifications USING btree (idempotency_key) WHERE (idempotency_key IS NOT NULL) |
| public.notifications | idx_notifications_profile_id | CREATE INDEX idx_notifications_profile_id ON public.notifications USING btree (profile_id) |
| public.notifications | idx_notifications_recipient_created_at | CREATE INDEX idx_notifications_recipient_created_at ON public.notifications USING btree (recipient_id, created_at DESC) |
| public.notifications | idx_notifications_recipient_id | CREATE INDEX idx_notifications_recipient_id ON public.notifications USING btree (recipient_id) |
| public.notifications | idx_notifications_recipient_module_created | CREATE INDEX idx_notifications_recipient_module_created ON public.notifications USING btree (recipient_id, module, created_at DESC) |
| public.notifications | idx_notifications_recipient_unread | CREATE INDEX idx_notifications_recipient_unread ON public.notifications USING btree (recipient_id) WHERE (is_read = false) |
| public.notifications | idx_notifications_recipient_unread_bell | CREATE INDEX idx_notifications_recipient_unread_bell ON public.notifications USING btree (recipient_id, is_read, created_at DESC) WHERE (is_read = false) |
| public.notifications | idx_notifications_sender_id | CREATE INDEX idx_notifications_sender_id ON public.notifications USING btree (sender_id) |
| public.notifications | idx_notifications_tenant_id | CREATE INDEX idx_notifications_tenant_id ON public.notifications USING btree (tenant_id) |
| public.notifications | idx_notifications_type | CREATE INDEX idx_notifications_type ON public.notifications USING btree (type) |
| public.notifications | idx_notifications_type_created_at | CREATE INDEX idx_notifications_type_created_at ON public.notifications USING btree (type, created_at DESC) |
| public.notifications | idx_notifications_unread | CREATE INDEX idx_notifications_unread ON public.notifications USING btree (recipient_id, is_read) WHERE (is_read = false) |
| public.notifications | idx_notifications_unread_per_user | CREATE INDEX idx_notifications_unread_per_user ON public.notifications USING btree (recipient_id, type) WHERE (is_read = false) |
| public.notifications | idx_notifications_user_id | CREATE INDEX idx_notifications_user_id ON public.notifications USING btree (user_id) |
| public.notifications | idx_notifications_user_read | CREATE INDEX idx_notifications_user_read ON public.notifications USING btree (user_id, read_at) |
| public.notifications | notifications_created_at_idx | CREATE INDEX notifications_created_at_idx ON public.notifications USING btree (created_at) |
| public.notifications | notifications_is_read_idx | CREATE INDEX notifications_is_read_idx ON public.notifications USING btree (is_read) |
| public.notifications | notifications_pkey | CREATE UNIQUE INDEX notifications_pkey ON public.notifications USING btree (id) |
| public.notifications | notifications_recipient_isread_idx | CREATE INDEX notifications_recipient_isread_idx ON public.notifications USING btree (recipient_id, is_read) |
| public.notifications | notifications_unique_membership_approved | CREATE UNIQUE INDEX notifications_unique_membership_approved ON public.notifications USING btree (profile_id, type, group_id) WHERE (type = 'group_membership_approved'::text) |
| public.offer_letters | idx_offer_letters_active_offers | CREATE INDEX idx_offer_letters_active_offers ON public.offer_letters USING btree (employer_id, status, created_at DESC) WHERE (status = ANY (ARRAY['sent'::text, 'viewed'::text])) |
| public.offer_letters | idx_offer_letters_applicant_id | CREATE INDEX idx_offer_letters_applicant_id ON public.offer_letters USING btree (applicant_id) |
| public.offer_letters | idx_offer_letters_applicant_status | CREATE INDEX idx_offer_letters_applicant_status ON public.offer_letters USING btree (applicant_id, status) |
| public.offer_letters | idx_offer_letters_application_id | CREATE INDEX idx_offer_letters_application_id ON public.offer_letters USING btree (application_id) |
| public.offer_letters | idx_offer_letters_employer_id | CREATE INDEX idx_offer_letters_employer_id ON public.offer_letters USING btree (employer_id) |
| public.offer_letters | idx_offer_letters_employer_status_created | CREATE INDEX idx_offer_letters_employer_status_created ON public.offer_letters USING btree (employer_id, status, created_at DESC) |
| public.offer_letters | idx_offer_letters_job_id | CREATE INDEX idx_offer_letters_job_id ON public.offer_letters USING btree (job_id) |
| public.offer_letters | idx_offer_letters_offer_source | CREATE INDEX idx_offer_letters_offer_source ON public.offer_letters USING btree (offer_source) |
| public.offer_letters | idx_offer_letters_status | CREATE INDEX idx_offer_letters_status ON public.offer_letters USING btree (status) |
| public.offer_letters | offer_letters_pkey | CREATE UNIQUE INDEX offer_letters_pkey ON public.offer_letters USING btree (id) |
| public.package_features | idx_package_features_feature_key | CREATE INDEX idx_package_features_feature_key ON public.package_features USING btree (feature_key) |
| public.package_features | idx_package_features_package_id | CREATE INDEX idx_package_features_package_id ON public.package_features USING btree (package_id) |
| public.package_features | package_features_package_id_feature_key_key | CREATE UNIQUE INDEX package_features_package_id_feature_key_key ON public.package_features USING btree (package_id, feature_key) |
| public.package_features | package_features_pkey | CREATE UNIQUE INDEX package_features_pkey ON public.package_features USING btree (id) |
| public.packages | idx_packages_tier_order | CREATE INDEX idx_packages_tier_order ON public.packages USING btree (tier_order) |
| public.packages | packages_package_key_key | CREATE UNIQUE INDEX packages_package_key_key ON public.packages USING btree (package_key) |
| public.packages | packages_pkey | CREATE UNIQUE INDEX packages_pkey ON public.packages USING btree (id) |
| public.password_reset_tokens | idx_fk_password_reset_tokens_2 | CREATE INDEX idx_fk_password_reset_tokens_2 ON public.password_reset_tokens USING btree (profile_id) |
| public.password_reset_tokens | password_reset_tokens_pkey | CREATE UNIQUE INDEX password_reset_tokens_pkey ON public.password_reset_tokens USING btree (id) |
| public.password_reset_tokens | uq_reset_token_hash | CREATE UNIQUE INDEX uq_reset_token_hash ON public.password_reset_tokens USING btree (token_hash) |
| public.payment_rate_limits | idx_fk_payment_rate_limits_2 | CREATE INDEX idx_fk_payment_rate_limits_2 ON public.payment_rate_limits USING btree (user_id) |
| public.payment_rate_limits | payment_rate_limits_pkey | CREATE UNIQUE INDEX payment_rate_limits_pkey ON public.payment_rate_limits USING btree (id) |
| public.payment_rate_limits | payment_rate_limits_user_id_action_type_window_start_key | CREATE UNIQUE INDEX payment_rate_limits_user_id_action_type_window_start_key ON public.payment_rate_limits USING btree (user_id, action_type, window_start) |
| public.payment_settings | idx_fk_payment_settings_5 | CREATE INDEX idx_fk_payment_settings_5 ON public.payment_settings USING btree (updated_by) |
| public.payment_settings | payment_settings_pkey | CREATE UNIQUE INDEX payment_settings_pkey ON public.payment_settings USING btree (key) |
| public.permissions | permissions_name_key | CREATE UNIQUE INDEX permissions_name_key ON public.permissions USING btree (name) |
| public.permissions | permissions_pkey | CREATE UNIQUE INDEX permissions_pkey ON public.permissions USING btree (id) |
| public.placement_drives | idx_fk_placement_drives_11 | CREATE INDEX idx_fk_placement_drives_11 ON public.placement_drives USING btree (created_by) |
| public.placement_drives | idx_fk_placement_drives_4 | CREATE INDEX idx_fk_placement_drives_4 ON public.placement_drives USING btree (company_id) |
| public.placement_drives | idx_placement_drives_status | CREATE INDEX idx_placement_drives_status ON public.placement_drives USING btree (status) WHERE (is_deleted = false) |
| public.placement_drives | idx_placement_drives_tenant_id | CREATE INDEX idx_placement_drives_tenant_id ON public.placement_drives USING btree (tenant_id) |
| public.placement_drives | placement_drives_pkey | CREATE UNIQUE INDEX placement_drives_pkey ON public.placement_drives USING btree (id) |
| public.placement_eligibility_overrides | idx_fk_placement_eligibility_overrides_5 | CREATE INDEX idx_fk_placement_eligibility_overrides_5 ON public.placement_eligibility_overrides USING btree (created_by) |
| public.placement_eligibility_overrides | idx_placement_eligibility_overrides_application_id | CREATE INDEX idx_placement_eligibility_overrides_application_id ON public.placement_eligibility_overrides USING btree (application_id) |
| public.placement_eligibility_overrides | placement_eligibility_overrides_pkey | CREATE UNIQUE INDEX placement_eligibility_overrides_pkey ON public.placement_eligibility_overrides USING btree (id) |
| public.placement_eligibility_rules | idx_fk_placement_eligibility_rules_12 | CREATE INDEX idx_fk_placement_eligibility_rules_12 ON public.placement_eligibility_rules USING btree (created_by) |
| public.placement_eligibility_rules | idx_fk_placement_eligibility_rules_2 | CREATE INDEX idx_fk_placement_eligibility_rules_2 ON public.placement_eligibility_rules USING btree (placement_drive_id) |
| public.placement_eligibility_rules | idx_fk_placement_eligibility_rules_3 | CREATE INDEX idx_fk_placement_eligibility_rules_3 ON public.placement_eligibility_rules USING btree (job_id) |
| public.placement_eligibility_rules | idx_placement_eligibility_rules_drive_id | CREATE INDEX idx_placement_eligibility_rules_drive_id ON public.placement_eligibility_rules USING btree (placement_drive_id) WHERE (is_active = true) |
| public.placement_eligibility_rules | idx_placement_eligibility_rules_job_id | CREATE INDEX idx_placement_eligibility_rules_job_id ON public.placement_eligibility_rules USING btree (job_id) WHERE (is_active = true) |
| public.placement_eligibility_rules | placement_eligibility_rules_pkey | CREATE UNIQUE INDEX placement_eligibility_rules_pkey ON public.placement_eligibility_rules USING btree (id) |
| public.placement_funnel_mv | idx_placement_funnel_mv_drive_job | CREATE UNIQUE INDEX idx_placement_funnel_mv_drive_job ON public.placement_funnel_mv USING btree (drive_id, job_id) |
| public.privacy_consents | idx_privacy_consents_user_id | CREATE INDEX idx_privacy_consents_user_id ON public.privacy_consents USING btree (user_id) |
| public.privacy_consents | privacy_consents_pkey | CREATE UNIQUE INDEX privacy_consents_pkey ON public.privacy_consents USING btree (id) |
| public.privacy_consents | privacy_consents_user_id_consent_type_key | CREATE UNIQUE INDEX privacy_consents_user_id_consent_type_key ON public.privacy_consents USING btree (user_id, consent_type) |
| public.privacy_incidents | idx_privacy_incidents_reported_by | CREATE INDEX idx_privacy_incidents_reported_by ON public.privacy_incidents USING btree (reported_by) |
| public.privacy_incidents | privacy_incidents_pkey | CREATE UNIQUE INDEX privacy_incidents_pkey ON public.privacy_incidents USING btree (id) |
| public.profile_achievements | idx_fk_profile_achievements_2 | CREATE INDEX idx_fk_profile_achievements_2 ON public.profile_achievements USING btree (profile_id) |
| public.profile_achievements | profile_achievements_pkey | CREATE UNIQUE INDEX profile_achievements_pkey ON public.profile_achievements USING btree (id) |
| public.profile_approval_audit | idx_fk_profile_approval_audit_2 | CREATE INDEX idx_fk_profile_approval_audit_2 ON public.profile_approval_audit USING btree (profile_id) |
| public.profile_approval_audit | idx_fk_profile_approval_audit_3 | CREATE INDEX idx_fk_profile_approval_audit_3 ON public.profile_approval_audit USING btree (admin_id) |
| public.profile_approval_audit | profile_approval_audit_pkey | CREATE UNIQUE INDEX profile_approval_audit_pkey ON public.profile_approval_audit USING btree (id) |
| public.profile_approval_log | idx_profile_approval_log_profile_id | CREATE INDEX idx_profile_approval_log_profile_id ON public.profile_approval_log USING btree (profile_id) |
| public.profile_approval_log | profile_approval_log_pkey | CREATE UNIQUE INDEX profile_approval_log_pkey ON public.profile_approval_log USING btree (id) |
| public.profile_bookmarks | idx_profile_bookmarks_profile_id | CREATE INDEX idx_profile_bookmarks_profile_id ON public.profile_bookmarks USING btree (profile_id) |
| public.profile_bookmarks | idx_profile_bookmarks_user_created | CREATE INDEX idx_profile_bookmarks_user_created ON public.profile_bookmarks USING btree (user_id, created_at DESC) |
| public.profile_bookmarks | idx_profile_bookmarks_user_id | CREATE INDEX idx_profile_bookmarks_user_id ON public.profile_bookmarks USING btree (user_id) |
| public.profile_bookmarks | profile_bookmarks_pkey | CREATE UNIQUE INDEX profile_bookmarks_pkey ON public.profile_bookmarks USING btree (id) |
| public.profile_bookmarks | profile_bookmarks_user_id_profile_id_key | CREATE UNIQUE INDEX profile_bookmarks_user_id_profile_id_key ON public.profile_bookmarks USING btree (user_id, profile_id) |
| public.profile_degrees | idx_profile_degrees_profile_id | CREATE INDEX idx_profile_degrees_profile_id ON public.profile_degrees USING btree (profile_id) |
| public.profile_degrees | profile_degrees_pkey | CREATE UNIQUE INDEX profile_degrees_pkey ON public.profile_degrees USING btree (id) |
| public.profile_degrees | uq_profile_degrees_primary | CREATE UNIQUE INDEX uq_profile_degrees_primary ON public.profile_degrees USING btree (profile_id) WHERE (is_primary = true) |
| public.profile_field_templates | idx_profile_field_templates_discipline | CREATE INDEX idx_profile_field_templates_discipline ON public.profile_field_templates USING btree (discipline) |
| public.profile_field_templates | idx_profile_field_templates_status | CREATE INDEX idx_profile_field_templates_status ON public.profile_field_templates USING btree (status) |
| public.profile_field_templates | profile_field_templates_discipline_field_key_key | CREATE UNIQUE INDEX profile_field_templates_discipline_field_key_key ON public.profile_field_templates USING btree (discipline, field_key) |
| public.profile_field_templates | profile_field_templates_pkey | CREATE UNIQUE INDEX profile_field_templates_pkey ON public.profile_field_templates USING btree (id) |
| public.profile_field_templates | profile_field_templates_template_key_key | CREATE UNIQUE INDEX profile_field_templates_template_key_key ON public.profile_field_templates USING btree (template_key) |
| public.profile_views | idx_profile_views_viewed | CREATE INDEX idx_profile_views_viewed ON public.profile_views USING btree (viewed_id, created_at DESC) |
| public.profile_views | idx_profile_views_viewed_id | CREATE INDEX idx_profile_views_viewed_id ON public.profile_views USING btree (viewed_id) |
| public.profile_views | idx_profile_views_viewer | CREATE INDEX idx_profile_views_viewer ON public.profile_views USING btree (viewer_id, created_at DESC) |
| public.profile_views | idx_profile_views_viewer_id | CREATE INDEX idx_profile_views_viewer_id ON public.profile_views USING btree (viewer_id) |
| public.profile_views | profile_views_pkey | CREATE UNIQUE INDEX profile_views_pkey ON public.profile_views USING btree (id) |
| public.profiles | idx_profiles_approval_status | CREATE INDEX idx_profiles_approval_status ON public.profiles USING btree (approval_status) |
| public.profiles | idx_profiles_approval_visibility | CREATE INDEX idx_profiles_approval_visibility ON public.profiles USING btree (approval_status, visibility) |
| public.profiles | idx_profiles_blocked | CREATE INDEX idx_profiles_blocked ON public.profiles USING btree (blocked_at) WHERE (is_active = false) |
| public.profiles | idx_profiles_company_name_trgm | CREATE INDEX idx_profiles_company_name_trgm ON public.profiles USING gin (company_name gin_trgm_ops) |
| public.profiles | idx_profiles_current_job_title_trgm | CREATE INDEX idx_profiles_current_job_title_trgm ON public.profiles USING gin (current_job_title gin_trgm_ops) |
| public.profiles | idx_profiles_degree_code | CREATE INDEX idx_profiles_degree_code ON public.profiles USING btree (degree_code) |
| public.profiles | idx_profiles_degree_prog | CREATE INDEX idx_profiles_degree_prog ON public.profiles USING btree (degree_program) |
| public.profiles | idx_profiles_degree_program_trgm | CREATE INDEX idx_profiles_degree_program_trgm ON public.profiles USING gin (degree_program gin_trgm_ops) |
| public.profiles | idx_profiles_deleted_by | CREATE INDEX idx_profiles_deleted_by ON public.profiles USING btree (deleted_by) |
| public.profiles | idx_profiles_department_id | CREATE INDEX idx_profiles_department_id ON public.profiles USING btree (department_id) |
| public.profiles | idx_profiles_department_trgm | CREATE INDEX idx_profiles_department_trgm ON public.profiles USING gin (department gin_trgm_ops) |
| public.profiles | idx_profiles_directory_filter | CREATE INDEX idx_profiles_directory_filter ON public.profiles USING btree (role, approval_status, is_employer, is_active, is_deleted, show_in_directory) |
| public.profiles | idx_profiles_e2e_run_id | CREATE INDEX idx_profiles_e2e_run_id ON public.profiles USING btree (e2e_run_id) WHERE (e2e_run_id IS NOT NULL) |
| public.profiles | idx_profiles_email | CREATE INDEX idx_profiles_email ON public.profiles USING btree (email) |
| public.profiles | idx_profiles_email_unique | CREATE UNIQUE INDEX idx_profiles_email_unique ON public.profiles USING btree (email) WHERE (email IS NOT NULL) |
| public.profiles | idx_profiles_first_name_trgm | CREATE INDEX idx_profiles_first_name_trgm ON public.profiles USING gin (first_name gin_trgm_ops) |
| public.profiles | idx_profiles_full_name | CREATE INDEX idx_profiles_full_name ON public.profiles USING btree (full_name) |
| public.profiles | idx_profiles_full_name_trgm | CREATE INDEX idx_profiles_full_name_trgm ON public.profiles USING gin (full_name gin_trgm_ops) |
| public.profiles | idx_profiles_grad_year | CREATE INDEX idx_profiles_grad_year ON public.profiles USING btree (graduation_year) |
| public.profiles | idx_profiles_id_active | CREATE INDEX idx_profiles_id_active ON public.profiles USING btree (id, is_active) |
| public.profiles | idx_profiles_is_active | CREATE INDEX idx_profiles_is_active ON public.profiles USING btree (is_active) |
| public.profiles | idx_profiles_is_deleted | CREATE INDEX idx_profiles_is_deleted ON public.profiles USING btree (is_deleted) |
| public.profiles | idx_profiles_is_employer | CREATE INDEX idx_profiles_is_employer ON public.profiles USING btree (role, is_active, is_deleted) |
| public.profiles | idx_profiles_is_mentor | CREATE INDEX idx_profiles_is_mentor ON public.profiles USING btree (is_mentor) |
| public.profiles | idx_profiles_last_name_trgm | CREATE INDEX idx_profiles_last_name_trgm ON public.profiles USING gin (last_name gin_trgm_ops) |
| public.profiles | idx_profiles_location_city_trgm | CREATE INDEX idx_profiles_location_city_trgm ON public.profiles USING gin (location_city gin_trgm_ops) |
| public.profiles | idx_profiles_location_country_trgm | CREATE INDEX idx_profiles_location_country_trgm ON public.profiles USING gin (location_country gin_trgm_ops) |
| public.profiles | idx_profiles_location_trgm | CREATE INDEX idx_profiles_location_trgm ON public.profiles USING gin (location gin_trgm_ops) |
| public.profiles | idx_profiles_onboarding_skipped | CREATE INDEX idx_profiles_onboarding_skipped ON public.profiles USING btree (onboarding_skipped) |
| public.profiles | idx_profiles_role | CREATE INDEX idx_profiles_role ON public.profiles USING btree (role) |
| public.profiles | idx_profiles_skills_gin | CREATE INDEX idx_profiles_skills_gin ON public.profiles USING gin (skills jsonb_path_ops) WHERE ((skills IS NOT NULL) AND (skills <> '[]'::jsonb)) |
| public.profiles | idx_profiles_soft_delete | CREATE INDEX idx_profiles_soft_delete ON public.profiles USING btree (is_deleted, deleted_at) |
| public.profiles | idx_profiles_tenant_id | CREATE INDEX idx_profiles_tenant_id ON public.profiles USING btree (tenant_id) |
| public.profiles | idx_profiles_verification_reviewed_by | CREATE INDEX idx_profiles_verification_reviewed_by ON public.profiles USING btree (verification_reviewed_by) |
| public.profiles | profiles_phone_unique | CREATE UNIQUE INDEX profiles_phone_unique ON public.profiles USING btree (phone) WHERE (phone IS NOT NULL) |
| public.profiles | profiles_pkey | CREATE UNIQUE INDEX profiles_pkey ON public.profiles USING btree (id) |
| public.profiles | uniq_profiles_email_active | CREATE UNIQUE INDEX uniq_profiles_email_active ON public.profiles USING btree (email) WHERE (deleted_at IS NULL) |
| public.profiles | uq_profiles_email_lower | CREATE UNIQUE INDEX uq_profiles_email_lower ON public.profiles USING btree (lower(email)) |
| public.programs | idx_programs_tenant_id | CREATE INDEX idx_programs_tenant_id ON public.programs USING btree (tenant_id) |
| public.programs | programs_name_key | CREATE UNIQUE INDEX programs_name_key ON public.programs USING btree (name) |
| public.programs | programs_pkey | CREATE UNIQUE INDEX programs_pkey ON public.programs USING btree (id) |
| public.push_mock_outbox | idx_push_mock_outbox_user_id | CREATE INDEX idx_push_mock_outbox_user_id ON public.push_mock_outbox USING btree (user_id) |
| public.push_mock_outbox | push_mock_outbox_pkey | CREATE UNIQUE INDEX push_mock_outbox_pkey ON public.push_mock_outbox USING btree (id) |
| public.push_tokens | idx_push_tokens_user_id | CREATE INDEX idx_push_tokens_user_id ON public.push_tokens USING btree (user_id) |
| public.push_tokens | push_tokens_pkey | CREATE UNIQUE INDEX push_tokens_pkey ON public.push_tokens USING btree (id) |
| public.rate_limit_buckets | idx_rate_limit_buckets_user_id | CREATE INDEX idx_rate_limit_buckets_user_id ON public.rate_limit_buckets USING btree (user_id) |
| public.rate_limit_buckets | rate_limit_buckets_pkey | CREATE UNIQUE INDEX rate_limit_buckets_pkey ON public.rate_limit_buckets USING btree (id) |
| public.rate_limit_buckets | rate_limit_buckets_user_id_action_key | CREATE UNIQUE INDEX rate_limit_buckets_user_id_action_key ON public.rate_limit_buckets USING btree (user_id, action) |
| public.registration_rate_limits | registration_rate_limits_pkey | CREATE UNIQUE INDEX registration_rate_limits_pkey ON public.registration_rate_limits USING btree (ip_address, email_lower) |
| public.reported_messages_archived | idx_reported_messages_created | CREATE INDEX idx_reported_messages_created ON public.reported_messages_archived USING btree (created_at DESC) |
| public.reported_messages_archived | idx_reported_messages_message | CREATE INDEX idx_reported_messages_message ON public.reported_messages_archived USING btree (message_id) |
| public.reported_messages_archived | idx_reported_messages_reporter | CREATE INDEX idx_reported_messages_reporter ON public.reported_messages_archived USING btree (reporter_id) |
| public.reported_messages_archived | idx_reported_messages_resolved_by | CREATE INDEX idx_reported_messages_resolved_by ON public.reported_messages_archived USING btree (resolved_by) |
| public.reported_messages_archived | idx_reported_messages_status | CREATE INDEX idx_reported_messages_status ON public.reported_messages_archived USING btree (status) |
| public.reported_messages_archived | idx_reported_messages_thread_id | CREATE INDEX idx_reported_messages_thread_id ON public.reported_messages_archived USING btree (thread_id) |
| public.reported_messages_archived | reported_messages_pkey | CREATE UNIQUE INDEX reported_messages_pkey ON public.reported_messages_archived USING btree (id) |
| public.reports | idx_reports_dm_message | CREATE INDEX idx_reports_dm_message ON public.reports USING btree (dm_message_id) WHERE (dm_message_id IS NOT NULL) |
| public.reports | idx_reports_dm_message_id | CREATE INDEX idx_reports_dm_message_id ON public.reports USING btree (dm_message_id) |
| public.reports | idx_reports_group | CREATE INDEX idx_reports_group ON public.reports USING btree (group_id) WHERE (group_id IS NOT NULL) |
| public.reports | idx_reports_group_id | CREATE INDEX idx_reports_group_id ON public.reports USING btree (group_id) |
| public.reports | idx_reports_group_post | CREATE INDEX idx_reports_group_post ON public.reports USING btree (group_post_id) WHERE (group_post_id IS NOT NULL) |
| public.reports | idx_reports_group_post_id | CREATE INDEX idx_reports_group_post_id ON public.reports USING btree (group_post_id) |
| public.reports | idx_reports_reporter | CREATE INDEX idx_reports_reporter ON public.reports USING btree (reporter_id) |
| public.reports | idx_reports_resolved_by | CREATE INDEX idx_reports_resolved_by ON public.reports USING btree (resolved_by) |
| public.reports | idx_reports_source | CREATE INDEX idx_reports_source ON public.reports USING btree (source) |
| public.reports | idx_reports_status_created | CREATE INDEX idx_reports_status_created ON public.reports USING btree (status, created_at DESC) |
| public.reports | idx_reports_target_user | CREATE INDEX idx_reports_target_user ON public.reports USING btree (target_user_id) |
| public.reports | idx_reports_tenant_id | CREATE INDEX idx_reports_tenant_id ON public.reports USING btree (tenant_id) |
| public.reports | reports_pkey | CREATE UNIQUE INDEX reports_pkey ON public.reports USING btree (id) |
| public.resources | idx_resources_created_by | CREATE INDEX idx_resources_created_by ON public.resources USING btree (created_by) |
| public.resources | idx_resources_tenant_id | CREATE INDEX idx_resources_tenant_id ON public.resources USING btree (tenant_id) |
| public.resources | resources_pkey | CREATE UNIQUE INDEX resources_pkey ON public.resources USING btree (id) |
| public.resume_profiles | idx_resume_profiles_user_id | CREATE INDEX idx_resume_profiles_user_id ON public.resume_profiles USING btree (user_id) |
| public.resume_profiles | resume_profiles_pkey | CREATE UNIQUE INDEX resume_profiles_pkey ON public.resume_profiles USING btree (id) |
| public.resume_profiles | resume_profiles_user_id_key | CREATE UNIQUE INDEX resume_profiles_user_id_key ON public.resume_profiles USING btree (user_id) |
| public.retention_policies | retention_policies_module_key | CREATE UNIQUE INDEX retention_policies_module_key ON public.retention_policies USING btree (module) |
| public.retention_policies | retention_policies_pkey | CREATE UNIQUE INDEX retention_policies_pkey ON public.retention_policies USING btree (id) |
| public.revoked_sessions | idx_revoked_sessions_expires_at | CREATE INDEX idx_revoked_sessions_expires_at ON public.revoked_sessions USING btree (expires_at) WHERE (expires_at IS NOT NULL) |
| public.revoked_sessions | idx_revoked_sessions_user_id | CREATE INDEX idx_revoked_sessions_user_id ON public.revoked_sessions USING btree (user_id) |
| public.revoked_sessions | revoked_sessions_pkey | CREATE UNIQUE INDEX revoked_sessions_pkey ON public.revoked_sessions USING btree (id) |
| public.revoked_sessions | uq_revoked_sessions_session_id | CREATE UNIQUE INDEX uq_revoked_sessions_session_id ON public.revoked_sessions USING btree (session_id) |
| public.role_permissions | idx_fk_role_permissions_2 | CREATE INDEX idx_fk_role_permissions_2 ON public.role_permissions USING btree (permission_id) |
| public.role_permissions | role_permissions_pkey | CREATE UNIQUE INDEX role_permissions_pkey ON public.role_permissions USING btree (role_id, permission_id) |
| public.roles | roles_name_key | CREATE UNIQUE INDEX roles_name_key ON public.roles USING btree (name) |
| public.roles | roles_pkey | CREATE UNIQUE INDEX roles_pkey ON public.roles USING btree (id) |
| public.security_question_attempts | security_question_attempts_pkey | CREATE UNIQUE INDEX security_question_attempts_pkey ON public.security_question_attempts USING btree (id) |
| public.security_questions | security_questions_pkey | CREATE UNIQUE INDEX security_questions_pkey ON public.security_questions USING btree (id) |
| public.security_questions | uq_security_question_profile | CREATE UNIQUE INDEX uq_security_question_profile ON public.security_questions USING btree (profile_id) |
| public.sessions_history | idx_sessions_history_completed_by | CREATE INDEX idx_sessions_history_completed_by ON public.sessions_history USING btree (completed_by) |
| public.sessions_history | idx_sessions_history_mentee_id | CREATE INDEX idx_sessions_history_mentee_id ON public.sessions_history USING btree (mentee_id) |
| public.sessions_history | idx_sessions_history_mentor_id | CREATE INDEX idx_sessions_history_mentor_id ON public.sessions_history USING btree (mentor_id) |
| public.sessions_history | idx_sessions_history_request_id | CREATE INDEX idx_sessions_history_request_id ON public.sessions_history USING btree (mentorship_request_id) |
| public.sessions_history | sessions_history_pkey | CREATE UNIQUE INDEX sessions_history_pkey ON public.sessions_history USING btree (id) |
| public.smtp_settings | idx_smtp_settings_created_by | CREATE INDEX idx_smtp_settings_created_by ON public.smtp_settings USING btree (created_by) |
| public.smtp_settings | smtp_settings_pkey | CREATE UNIQUE INDEX smtp_settings_pkey ON public.smtp_settings USING btree (id) |
| public.social_links | idx_fk_social_links_2 | CREATE INDEX idx_fk_social_links_2 ON public.social_links USING btree (profile_id) |
| public.social_links | social_links_pkey | CREATE UNIQUE INDEX social_links_pkey ON public.social_links USING btree (id) |
| public.social_links | social_links_profile_id_type_key | CREATE UNIQUE INDEX social_links_profile_id_type_key ON public.social_links USING btree (profile_id, type) |
| public.sso_provider_configs | sso_provider_configs_pkey | CREATE UNIQUE INDEX sso_provider_configs_pkey ON public.sso_provider_configs USING btree (id) |
| public.student_placement_profiles | idx_student_placement_profiles_profile_id | CREATE INDEX idx_student_placement_profiles_profile_id ON public.student_placement_profiles USING btree (profile_id) |
| public.student_placement_profiles | student_placement_profiles_pkey | CREATE UNIQUE INDEX student_placement_profiles_pkey ON public.student_placement_profiles USING btree (id) |
| public.student_placement_profiles | student_placement_profiles_profile_id_key | CREATE UNIQUE INDEX student_placement_profiles_profile_id_key ON public.student_placement_profiles USING btree (profile_id) |
| public.sub_processors | sub_processors_pkey | CREATE UNIQUE INDEX sub_processors_pkey ON public.sub_processors USING btree (id) |
| public.support_article_feedback | idx_support_article_feedback_article_id | CREATE INDEX idx_support_article_feedback_article_id ON public.support_article_feedback USING btree (article_id) |
| public.support_article_feedback | idx_support_article_feedback_user_id | CREATE INDEX idx_support_article_feedback_user_id ON public.support_article_feedback USING btree (user_id) |
| public.support_article_feedback | support_article_feedback_pkey | CREATE UNIQUE INDEX support_article_feedback_pkey ON public.support_article_feedback USING btree (id) |
| public.support_articles | idx_support_articles_created_by | CREATE INDEX idx_support_articles_created_by ON public.support_articles USING btree (created_by) |
| public.support_articles | idx_support_articles_slug | CREATE INDEX idx_support_articles_slug ON public.support_articles USING btree (slug) |
| public.support_articles | idx_support_articles_updated_by | CREATE INDEX idx_support_articles_updated_by ON public.support_articles USING btree (updated_by) |
| public.support_articles | support_articles_pkey | CREATE UNIQUE INDEX support_articles_pkey ON public.support_articles USING btree (id) |
| public.support_articles | support_articles_slug_key | CREATE UNIQUE INDEX support_articles_slug_key ON public.support_articles USING btree (slug) |
| public.support_search_logs | idx_support_search_logs_clicked_article_id | CREATE INDEX idx_support_search_logs_clicked_article_id ON public.support_search_logs USING btree (clicked_article_id) |
| public.support_search_logs | idx_support_search_logs_user_id | CREATE INDEX idx_support_search_logs_user_id ON public.support_search_logs USING btree (user_id) |
| public.support_search_logs | support_search_logs_pkey | CREATE UNIQUE INDEX support_search_logs_pkey ON public.support_search_logs USING btree (id) |
| public.support_ticket_messages | idx_support_ticket_messages_sender_id | CREATE INDEX idx_support_ticket_messages_sender_id ON public.support_ticket_messages USING btree (sender_id) |
| public.support_ticket_messages | idx_support_ticket_messages_ticket_created | CREATE INDEX idx_support_ticket_messages_ticket_created ON public.support_ticket_messages USING btree (ticket_id, created_at) |
| public.support_ticket_messages | idx_support_ticket_messages_ticket_id | CREATE INDEX idx_support_ticket_messages_ticket_id ON public.support_ticket_messages USING btree (ticket_id) |
| public.support_ticket_messages | support_ticket_messages_pkey | CREATE UNIQUE INDEX support_ticket_messages_pkey ON public.support_ticket_messages USING btree (id) |
| public.support_ticket_status_history | idx_support_ticket_status_history_changed_by | CREATE INDEX idx_support_ticket_status_history_changed_by ON public.support_ticket_status_history USING btree (changed_by) |
| public.support_ticket_status_history | idx_support_ticket_status_history_ticket_created | CREATE INDEX idx_support_ticket_status_history_ticket_created ON public.support_ticket_status_history USING btree (ticket_id, created_at) |
| public.support_ticket_status_history | idx_support_ticket_status_history_ticket_id | CREATE INDEX idx_support_ticket_status_history_ticket_id ON public.support_ticket_status_history USING btree (ticket_id) |
| public.support_ticket_status_history | support_ticket_status_history_pkey | CREATE UNIQUE INDEX support_ticket_status_history_pkey ON public.support_ticket_status_history USING btree (id) |
| public.support_tickets | idx_support_tickets_assigned_status_created | CREATE INDEX idx_support_tickets_assigned_status_created ON public.support_tickets USING btree (assigned_to, status, created_at DESC) |
| public.support_tickets | idx_support_tickets_assigned_to | CREATE INDEX idx_support_tickets_assigned_to ON public.support_tickets USING btree (assigned_to) |
| public.support_tickets | idx_support_tickets_legacy_feedback_id | CREATE INDEX idx_support_tickets_legacy_feedback_id ON public.support_tickets USING btree (legacy_feedback_id) |
| public.support_tickets | idx_support_tickets_status_sev_mod_created | CREATE INDEX idx_support_tickets_status_sev_mod_created ON public.support_tickets USING btree (status, severity, module, created_at DESC) |
| public.support_tickets | idx_support_tickets_tenant_id | CREATE INDEX idx_support_tickets_tenant_id ON public.support_tickets USING btree (tenant_id) |
| public.support_tickets | idx_support_tickets_user_id | CREATE INDEX idx_support_tickets_user_id ON public.support_tickets USING btree (user_id) |
| public.support_tickets | idx_support_tickets_user_status_created | CREATE INDEX idx_support_tickets_user_status_created ON public.support_tickets USING btree (user_id, status, created_at DESC) |
| public.support_tickets | support_tickets_legacy_feedback_id_key | CREATE UNIQUE INDEX support_tickets_legacy_feedback_id_key ON public.support_tickets USING btree (legacy_feedback_id) |
| public.support_tickets | support_tickets_pkey | CREATE UNIQUE INDEX support_tickets_pkey ON public.support_tickets USING btree (id) |
| public.support_tickets | support_tickets_ticket_number_key | CREATE UNIQUE INDEX support_tickets_ticket_number_key ON public.support_tickets USING btree (ticket_number) |
| public.system_alerts | idx_system_alerts_resolved_by | CREATE INDEX idx_system_alerts_resolved_by ON public.system_alerts USING btree (resolved_by) |
| public.system_alerts | idx_system_alerts_tenant_id | CREATE INDEX idx_system_alerts_tenant_id ON public.system_alerts USING btree (tenant_id) |
| public.system_alerts | system_alerts_pkey | CREATE UNIQUE INDEX system_alerts_pkey ON public.system_alerts USING btree (id) |
| public.system_analytics | idx_system_analytics_tenant_id | CREATE INDEX idx_system_analytics_tenant_id ON public.system_analytics USING btree (tenant_id) |
| public.system_analytics | system_analytics_pkey | CREATE UNIQUE INDEX system_analytics_pkey ON public.system_analytics USING btree (id) |
| public.telegram_verification_tokens | idx_telegram_verification_tokens_user_id | CREATE INDEX idx_telegram_verification_tokens_user_id ON public.telegram_verification_tokens USING btree (user_id) |
| public.telegram_verification_tokens | telegram_verification_tokens_pkey | CREATE UNIQUE INDEX telegram_verification_tokens_pkey ON public.telegram_verification_tokens USING btree (token) |
| public.template_approvals | idx_template_approvals_approved_by | CREATE INDEX idx_template_approvals_approved_by ON public.template_approvals USING btree (approved_by) |
| public.template_approvals | idx_template_approvals_requested_by | CREATE INDEX idx_template_approvals_requested_by ON public.template_approvals USING btree (requested_by) |
| public.template_approvals | idx_template_approvals_template_id | CREATE INDEX idx_template_approvals_template_id ON public.template_approvals USING btree (template_id) |
| public.template_approvals | template_approvals_pkey | CREATE UNIQUE INDEX template_approvals_pkey ON public.template_approvals USING btree (id) |
| public.template_pack_items | idx_template_pack_items_item | CREATE INDEX idx_template_pack_items_item ON public.template_pack_items USING btree (item_type, item_id) |
| public.template_pack_items | idx_template_pack_items_pack_id | CREATE INDEX idx_template_pack_items_pack_id ON public.template_pack_items USING btree (pack_id) |
| public.template_pack_items | template_pack_items_pack_id_item_type_item_id_key | CREATE UNIQUE INDEX template_pack_items_pack_id_item_type_item_id_key ON public.template_pack_items USING btree (pack_id, item_type, item_id) |
| public.template_pack_items | template_pack_items_pkey | CREATE UNIQUE INDEX template_pack_items_pkey ON public.template_pack_items USING btree (id) |
| public.template_packs | template_packs_discipline_key | CREATE UNIQUE INDEX template_packs_discipline_key ON public.template_packs USING btree (discipline) |
| public.template_packs | template_packs_pack_key_key | CREATE UNIQUE INDEX template_packs_pack_key_key ON public.template_packs USING btree (pack_key) |
| public.template_packs | template_packs_pkey | CREATE UNIQUE INDEX template_packs_pkey ON public.template_packs USING btree (id) |
| public.tenant_customizations | idx_fk_tenant_customizations_2 | CREATE INDEX idx_fk_tenant_customizations_2 ON public.tenant_customizations USING btree (tenant_id) |
| public.tenant_customizations | idx_tenant_customizations_type_key | CREATE INDEX idx_tenant_customizations_type_key ON public.tenant_customizations USING btree (customization_type, key) |
| public.tenant_customizations | tenant_customizations_pkey | CREATE UNIQUE INDEX tenant_customizations_pkey ON public.tenant_customizations USING btree (id) |
| public.tenant_customizations | tenant_customizations_tenant_id_customization_type_key_key | CREATE UNIQUE INDEX tenant_customizations_tenant_id_customization_type_key_key ON public.tenant_customizations USING btree (tenant_id, customization_type, key) |
| public.tenant_entitlements | idx_tenant_entitlements_package_id | CREATE INDEX idx_tenant_entitlements_package_id ON public.tenant_entitlements USING btree (package_id) |
| public.tenant_entitlements | idx_tenant_entitlements_status | CREATE INDEX idx_tenant_entitlements_status ON public.tenant_entitlements USING btree (status) |
| public.tenant_entitlements | idx_tenant_entitlements_tenant_id | CREATE INDEX idx_tenant_entitlements_tenant_id ON public.tenant_entitlements USING btree (tenant_id) |
| public.tenant_entitlements | idx_tenant_entitlements_tenant_package_active | CREATE UNIQUE INDEX idx_tenant_entitlements_tenant_package_active ON public.tenant_entitlements USING btree (tenant_id, package_id) WHERE ((status = 'active'::text) AND (is_addon = false)) |
| public.tenant_entitlements | tenant_entitlements_pkey | CREATE UNIQUE INDEX tenant_entitlements_pkey ON public.tenant_entitlements USING btree (id) |
| public.tenant_feature_flags | idx_tenant_feature_flags_tenant_id | CREATE INDEX idx_tenant_feature_flags_tenant_id ON public.tenant_feature_flags USING btree (tenant_id) |
| public.tenant_feature_flags | tenant_feature_flags_pkey | CREATE UNIQUE INDEX tenant_feature_flags_pkey ON public.tenant_feature_flags USING btree (id) |
| public.tenant_feature_flags | tenant_feature_flags_tenant_id_flag_key_key | CREATE UNIQUE INDEX tenant_feature_flags_tenant_id_flag_key_key ON public.tenant_feature_flags USING btree (tenant_id, flag_key) |
| public.tenant_invitations | idx_tenant_invitations_email | CREATE INDEX idx_tenant_invitations_email ON public.tenant_invitations USING btree (email) |
| public.tenant_invitations | idx_tenant_invitations_invited_by | CREATE INDEX idx_tenant_invitations_invited_by ON public.tenant_invitations USING btree (invited_by) |
| public.tenant_invitations | idx_tenant_invitations_tenant_id | CREATE INDEX idx_tenant_invitations_tenant_id ON public.tenant_invitations USING btree (tenant_id) |
| public.tenant_invitations | idx_tenant_invitations_token | CREATE INDEX idx_tenant_invitations_token ON public.tenant_invitations USING btree (token) |
| public.tenant_invitations | tenant_invitations_pkey | CREATE UNIQUE INDEX tenant_invitations_pkey ON public.tenant_invitations USING btree (id) |
| public.tenant_invitations | tenant_invitations_tenant_id_email_status_key | CREATE UNIQUE INDEX tenant_invitations_tenant_id_email_status_key ON public.tenant_invitations USING btree (tenant_id, email, status) |
| public.tenant_invitations | tenant_invitations_token_key | CREATE UNIQUE INDEX tenant_invitations_token_key ON public.tenant_invitations USING btree (token) |
| public.tenant_memberships | idx_tenant_memberships_default_per_user | CREATE UNIQUE INDEX idx_tenant_memberships_default_per_user ON public.tenant_memberships USING btree (user_id) WHERE (is_default = true) |
| public.tenant_memberships | idx_tenant_memberships_tenant_id | CREATE INDEX idx_tenant_memberships_tenant_id ON public.tenant_memberships USING btree (tenant_id) |
| public.tenant_memberships | idx_tenant_memberships_user_id | CREATE INDEX idx_tenant_memberships_user_id ON public.tenant_memberships USING btree (user_id) |
| public.tenant_memberships | tenant_memberships_pkey | CREATE UNIQUE INDEX tenant_memberships_pkey ON public.tenant_memberships USING btree (id) |
| public.tenant_memberships | tenant_memberships_tenant_id_user_id_key | CREATE UNIQUE INDEX tenant_memberships_tenant_id_user_id_key ON public.tenant_memberships USING btree (tenant_id, user_id) |
| public.tenants | tenants_domain_key | CREATE UNIQUE INDEX tenants_domain_key ON public.tenants USING btree (domain) |
| public.tenants | tenants_pkey | CREATE UNIQUE INDEX tenants_pkey ON public.tenants USING btree (id) |
| public.tenants | tenants_slug_key | CREATE UNIQUE INDEX tenants_slug_key ON public.tenants USING btree (slug) |
| public.user_2fa_settings | idx_user_2fa_settings_user_id | CREATE INDEX idx_user_2fa_settings_user_id ON public.user_2fa_settings USING btree (user_id) |
| public.user_2fa_settings | user_2fa_settings_pkey | CREATE UNIQUE INDEX user_2fa_settings_pkey ON public.user_2fa_settings USING btree (id) |
| public.user_2fa_settings | user_2fa_settings_user_id_key | CREATE UNIQUE INDEX user_2fa_settings_user_id_key ON public.user_2fa_settings USING btree (user_id) |
| public.user_activity_logs | idx_fk_user_activity_logs_2 | CREATE INDEX idx_fk_user_activity_logs_2 ON public.user_activity_logs USING btree (user_id) |
| public.user_activity_logs | idx_ual_created_at | CREATE INDEX idx_ual_created_at ON public.user_activity_logs USING btree (created_at DESC) |
| public.user_activity_logs | idx_ual_route | CREATE INDEX idx_ual_route ON public.user_activity_logs USING btree (route) |
| public.user_activity_logs | idx_ual_user | CREATE INDEX idx_ual_user ON public.user_activity_logs USING btree (user_id, created_at DESC) |
| public.user_activity_logs | user_activity_logs_pkey | CREATE UNIQUE INDEX user_activity_logs_pkey ON public.user_activity_logs USING btree (id) |
| public.user_data_deletion_requests | idx_user_data_deletion_requests_user_id | CREATE INDEX idx_user_data_deletion_requests_user_id ON public.user_data_deletion_requests USING btree (user_id) |
| public.user_data_deletion_requests | user_data_deletion_requests_pkey | CREATE UNIQUE INDEX user_data_deletion_requests_pkey ON public.user_data_deletion_requests USING btree (id) |
| public.user_data_exports | idx_user_data_exports_status | CREATE INDEX idx_user_data_exports_status ON public.user_data_exports USING btree (status) |
| public.user_data_exports | idx_user_data_exports_user_id | CREATE INDEX idx_user_data_exports_user_id ON public.user_data_exports USING btree (user_id) |
| public.user_data_exports | user_data_exports_pkey | CREATE UNIQUE INDEX user_data_exports_pkey ON public.user_data_exports USING btree (id) |
| public.user_feedback_archived | idx_user_feedback_user_id | CREATE INDEX idx_user_feedback_user_id ON public.user_feedback_archived USING btree (user_id) |
| public.user_feedback_archived | user_feedback_pkey | CREATE UNIQUE INDEX user_feedback_pkey ON public.user_feedback_archived USING btree (id) |
| public.user_invitations | idx_user_invitations_inviter_id | CREATE INDEX idx_user_invitations_inviter_id ON public.user_invitations USING btree (inviter_id) |
| public.user_invitations | idx_user_invitations_status | CREATE INDEX idx_user_invitations_status ON public.user_invitations USING btree (status) |
| public.user_invitations | idx_user_invitations_token | CREATE INDEX idx_user_invitations_token ON public.user_invitations USING btree (token) |
| public.user_invitations | user_invitations_pkey | CREATE UNIQUE INDEX user_invitations_pkey ON public.user_invitations USING btree (id) |
| public.user_invitations | user_invitations_token_key | CREATE UNIQUE INDEX user_invitations_token_key ON public.user_invitations USING btree (token) |
| public.user_rate_limits | idx_user_rate_limits_user_id | CREATE INDEX idx_user_rate_limits_user_id ON public.user_rate_limits USING btree (user_id) |
| public.user_rate_limits | user_rate_limits_pkey | CREATE UNIQUE INDEX user_rate_limits_pkey ON public.user_rate_limits USING btree (user_id, action_type) |
| public.user_resumes | user_resumes_pkey | CREATE UNIQUE INDEX user_resumes_pkey ON public.user_resumes USING btree (id) |
| public.user_resumes | user_resumes_user_id_unique | CREATE UNIQUE INDEX user_resumes_user_id_unique ON public.user_resumes USING btree (user_id) |
| public.user_roles | idx_user_roles_profile_id | CREATE INDEX idx_user_roles_profile_id ON public.user_roles USING btree (profile_id) |
| public.user_roles | idx_user_roles_role_id | CREATE INDEX idx_user_roles_role_id ON public.user_roles USING btree (role_id) |
| public.user_roles | user_roles_pkey | CREATE UNIQUE INDEX user_roles_pkey ON public.user_roles USING btree (id) |
| public.user_roles | user_roles_profile_id_role_id_key | CREATE UNIQUE INDEX user_roles_profile_id_role_id_key ON public.user_roles USING btree (profile_id, role_id) |
| public.user_warnings | idx_user_warnings_active | CREATE INDEX idx_user_warnings_active ON public.user_warnings USING btree (user_id) WHERE (expired_at IS NULL) |
| public.user_warnings | idx_user_warnings_report_id | CREATE INDEX idx_user_warnings_report_id ON public.user_warnings USING btree (report_id) |
| public.user_warnings | idx_user_warnings_user_created | CREATE INDEX idx_user_warnings_user_created ON public.user_warnings USING btree (user_id, created_at DESC) |
| public.user_warnings | idx_user_warnings_user_id | CREATE INDEX idx_user_warnings_user_id ON public.user_warnings USING btree (user_id) |
| public.user_warnings | idx_user_warnings_warned_by | CREATE INDEX idx_user_warnings_warned_by ON public.user_warnings USING btree (warned_by) |
| public.user_warnings | user_warnings_pkey | CREATE UNIQUE INDEX user_warnings_pkey ON public.user_warnings USING btree (id) |
| public.whatsapp_mock_outbox | idx_whatsapp_mock_outbox_user_id | CREATE INDEX idx_whatsapp_mock_outbox_user_id ON public.whatsapp_mock_outbox USING btree (user_id) |
| public.whatsapp_mock_outbox | whatsapp_mock_outbox_pkey | CREATE UNIQUE INDEX whatsapp_mock_outbox_pkey ON public.whatsapp_mock_outbox USING btree (id) |

