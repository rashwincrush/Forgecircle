# Phase 0.2c — Columns in `forge`

*Generated: 2026-07-26T11:58:09.433356Z*

| Table | Column | Ordinal | Data Type | Nullable | Generated/Identity | Default |
| --- | --- | --- | --- | --- | --- | --- |
| admin_actions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| admin_actions | tenant_id | 2 | uuid | NO | NO |  |
| admin_actions | actor_id | 3 | uuid | NO | NO |  |
| admin_actions | action_code | 4 | text | NO | NO |  |
| admin_actions | target_type | 5 | text | YES | NO |  |
| admin_actions | target_id | 6 | uuid | YES | NO |  |
| admin_actions | before_data | 7 | jsonb | YES | NO |  |
| admin_actions | after_data | 8 | jsonb | YES | NO |  |
| admin_actions | metadata | 9 | jsonb | NO | NO | '{}'::jsonb |
| admin_actions | created_at | 10 | timestamp with time zone | NO | NO | now() |
| alumni_profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| alumni_profiles | tenant_id | 2 | uuid | NO | NO |  |
| alumni_profiles | profile_id | 3 | uuid | NO | NO |  |
| alumni_profiles | graduation_year | 4 | integer | YES | NO |  |
| alumni_profiles | degree | 5 | text | YES | NO |  |
| alumni_profiles | current_company | 6 | text | YES | NO |  |
| alumni_profiles | current_job_title | 7 | text | YES | NO |  |
| alumni_profiles | location | 8 | text | YES | NO |  |
| alumni_profiles | is_public | 9 | boolean | NO | NO | true |
| alumni_profiles | created_at | 10 | timestamp with time zone | NO | NO | now() |
| alumni_profiles | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| api_versions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| api_versions | version | 2 | text | NO | NO |  |
| api_versions | status | 3 | text | NO | NO | 'active'::text |
| api_versions | release_notes | 4 | text | YES | NO |  |
| api_versions | is_active | 5 | boolean | NO | NO | true |
| api_versions | sunset_at | 6 | timestamp with time zone | YES | NO |  |
| api_versions | created_at | 7 | timestamp with time zone | NO | NO | now() |
| api_versions | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| audit_events | id | 1 | uuid | NO | NO | gen_random_uuid() |
| audit_events | scope_type | 2 | USER-DEFINED | NO | NO |  |
| audit_events | tenant_id | 3 | uuid | YES | NO |  |
| audit_events | actor_id | 4 | uuid | YES | NO |  |
| audit_events | actor_platform_role | 5 | USER-DEFINED | YES | NO |  |
| audit_events | actor_tenant_role | 6 | USER-DEFINED | YES | NO |  |
| audit_events | action_code | 7 | text | NO | NO |  |
| audit_events | entity_type | 8 | text | YES | NO |  |
| audit_events | entity_id | 9 | uuid | YES | NO |  |
| audit_events | before_data | 10 | jsonb | YES | NO |  |
| audit_events | after_data | 11 | jsonb | YES | NO |  |
| audit_events | metadata | 12 | jsonb | NO | NO | '{}'::jsonb |
| audit_events | request_id | 13 | text | YES | NO |  |
| audit_events | ip_hash | 14 | text | YES | NO |  |
| audit_events | user_agent_hash | 15 | text | YES | NO |  |
| audit_events | created_at | 16 | timestamp with time zone | NO | NO | now() |
| companies | id | 1 | uuid | NO | NO | gen_random_uuid() |
| companies | tenant_id | 2 | uuid | NO | NO |  |
| companies | name | 3 | text | NO | NO |  |
| companies | website | 4 | text | YES | NO |  |
| companies | description | 5 | text | YES | NO |  |
| companies | logo_url | 6 | text | YES | NO |  |
| companies | status | 7 | text | NO | NO | 'active'::text |
| companies | is_featured | 8 | boolean | NO | NO | false |
| companies | created_by | 9 | uuid | YES | NO |  |
| companies | created_at | 10 | timestamp with time zone | NO | NO | now() |
| companies | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| company_team_members | id | 1 | uuid | NO | NO | gen_random_uuid() |
| company_team_members | company_id | 2 | uuid | NO | NO |  |
| company_team_members | user_id | 3 | uuid | NO | NO |  |
| company_team_members | role | 4 | text | NO | NO | 'member'::text |
| company_team_members | is_active | 5 | boolean | NO | NO | true |
| company_team_members | is_primary_contact | 6 | boolean | NO | NO | false |
| company_team_members | tenant_membership_id | 7 | uuid | YES | NO |  |
| company_team_members | created_at | 8 | timestamp with time zone | NO | NO | now() |
| company_team_members | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| consent_versions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| consent_versions | consent_key | 2 | text | NO | NO |  |
| consent_versions | version | 3 | text | NO | NO |  |
| consent_versions | title | 4 | text | NO | NO |  |
| consent_versions | content | 5 | text | NO | NO |  |
| consent_versions | is_active | 6 | boolean | NO | NO | true |
| consent_versions | effective_from | 7 | timestamp with time zone | NO | NO | now() |
| consent_versions | effective_until | 8 | timestamp with time zone | YES | NO |  |
| consent_versions | created_at | 9 | timestamp with time zone | NO | NO | now() |
| consent_versions | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| content_moderation | id | 1 | uuid | NO | NO | gen_random_uuid() |
| content_moderation | tenant_id | 2 | uuid | NO | NO |  |
| content_moderation | entity_type | 3 | text | NO | NO |  |
| content_moderation | entity_id | 4 | uuid | NO | NO |  |
| content_moderation | reported_by | 5 | uuid | YES | NO |  |
| content_moderation | reason | 6 | text | YES | NO |  |
| content_moderation | status | 7 | text | NO | NO | 'pending'::text |
| content_moderation | reviewed_by | 8 | uuid | YES | NO |  |
| content_moderation | reviewed_at | 9 | timestamp with time zone | YES | NO |  |
| content_moderation | resolution_note | 10 | text | YES | NO |  |
| content_moderation | created_at | 11 | timestamp with time zone | NO | NO | now() |
| content_moderation | updated_at | 12 | timestamp with time zone | NO | NO | now() |
| conversation_members | id | 1 | uuid | NO | NO | gen_random_uuid() |
| conversation_members | conversation_id | 2 | uuid | NO | NO |  |
| conversation_members | user_id | 3 | uuid | NO | NO |  |
| conversation_members | role | 4 | text | NO | NO | 'member'::text |
| conversation_members | joined_at | 5 | timestamp with time zone | NO | NO | now() |
| conversation_members | created_at | 6 | timestamp with time zone | NO | NO | now() |
| conversation_members | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| conversation_participants | id | 1 | uuid | NO | NO | gen_random_uuid() |
| conversation_participants | conversation_id | 2 | uuid | NO | NO |  |
| conversation_participants | user_id | 3 | uuid | NO | NO |  |
| conversation_participants | last_read_at | 4 | timestamp with time zone | YES | NO |  |
| conversation_participants | is_muted | 5 | boolean | NO | NO | false |
| conversation_participants | created_at | 6 | timestamp with time zone | NO | NO | now() |
| conversation_participants | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| conversations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| conversations | tenant_id | 2 | uuid | NO | NO |  |
| conversations | type | 3 | text | NO | NO | 'group'::text |
| conversations | title | 4 | text | NO | NO |  |
| conversations | description | 5 | text | YES | NO |  |
| conversations | is_public | 6 | boolean | NO | NO | false |
| conversations | created_by | 7 | uuid | YES | NO |  |
| conversations | created_at | 8 | timestamp with time zone | NO | NO | now() |
| conversations | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| csv_import_history | id | 1 | uuid | NO | NO | gen_random_uuid() |
| csv_import_history | user_id | 2 | uuid | NO | NO |  |
| csv_import_history | tenant_id | 3 | uuid | NO | NO |  |
| csv_import_history | file_name | 4 | text | YES | NO |  |
| csv_import_history | file_size_bytes | 5 | integer | YES | NO |  |
| csv_import_history | row_count | 6 | integer | YES | NO |  |
| csv_import_history | status | 7 | USER-DEFINED | NO | NO | 'pending'::forge.import_status_enum |
| csv_import_history | import_batch_id | 8 | uuid | YES | NO |  |
| csv_import_history | created_at | 9 | timestamp with time zone | NO | NO | now() |
| csv_import_history | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| degree_programs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| degree_programs | degree_id | 2 | uuid | NO | NO |  |
| degree_programs | code | 3 | text | NO | NO |  |
| degree_programs | name | 4 | text | NO | NO |  |
| degree_programs | duration_months | 5 | integer | YES | NO |  |
| degree_programs | description | 6 | text | YES | NO |  |
| degree_programs | is_active | 7 | boolean | NO | NO | true |
| degree_programs | created_at | 8 | timestamp with time zone | NO | NO | now() |
| degree_programs | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| degrees | id | 1 | uuid | NO | NO | gen_random_uuid() |
| degrees | code | 2 | text | NO | NO |  |
| degrees | name | 3 | text | NO | NO |  |
| degrees | level | 4 | text | YES | NO |  |
| degrees | description | 5 | text | YES | NO |  |
| degrees | is_active | 6 | boolean | NO | NO | true |
| degrees | created_at | 7 | timestamp with time zone | NO | NO | now() |
| degrees | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| departments | id | 1 | uuid | NO | NO | gen_random_uuid() |
| departments | tenant_id | 2 | uuid | NO | NO |  |
| departments | name | 3 | text | NO | NO |  |
| departments | code | 4 | text | YES | NO |  |
| departments | parent_department_id | 5 | uuid | YES | NO |  |
| departments | is_active | 6 | boolean | NO | NO | true |
| departments | created_at | 7 | timestamp with time zone | NO | NO | now() |
| departments | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| dm_messages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| dm_messages | dm_thread_id | 2 | uuid | NO | NO |  |
| dm_messages | sender_id | 3 | uuid | NO | NO |  |
| dm_messages | content | 4 | text | NO | NO |  |
| dm_messages | sent_at | 5 | timestamp with time zone | NO | NO | now() |
| dm_messages | created_at | 6 | timestamp with time zone | NO | NO | now() |
| dm_participants | id | 1 | uuid | NO | NO | gen_random_uuid() |
| dm_participants | dm_thread_id | 2 | uuid | NO | NO |  |
| dm_participants | user_id | 3 | uuid | NO | NO |  |
| dm_participants | created_at | 4 | timestamp with time zone | NO | NO | now() |
| dm_threads | id | 1 | uuid | NO | NO | gen_random_uuid() |
| dm_threads | tenant_id | 2 | uuid | NO | NO |  |
| dm_threads | created_by | 3 | uuid | YES | NO |  |
| dm_threads | created_at | 4 | timestamp with time zone | NO | NO | now() |
| dm_threads | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| education_history | id | 1 | uuid | NO | NO | gen_random_uuid() |
| education_history | profile_id | 2 | uuid | NO | NO |  |
| education_history | institution_name | 3 | text | NO | NO |  |
| education_history | degree_earned | 4 | text | YES | NO |  |
| education_history | field_of_study | 5 | text | YES | NO |  |
| education_history | start_year | 6 | integer | YES | NO |  |
| education_history | end_year | 7 | integer | YES | NO |  |
| education_history | is_current | 8 | boolean | NO | NO | false |
| education_history | grade | 9 | text | YES | NO |  |
| education_history | description | 10 | text | YES | NO |  |
| education_history | visibility | 11 | text | NO | NO | 'tenant'::text |
| education_history | created_at | 12 | timestamp with time zone | NO | NO | now() |
| education_history | updated_at | 13 | timestamp with time zone | NO | NO | now() |
| email_template_versions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_template_versions | email_template_id | 2 | uuid | NO | NO |  |
| email_template_versions | version_number | 3 | integer | NO | NO |  |
| email_template_versions | subject | 4 | text | NO | NO |  |
| email_template_versions | body_html | 5 | text | YES | NO |  |
| email_template_versions | body_text | 6 | text | YES | NO |  |
| email_template_versions | is_active | 7 | boolean | NO | NO | false |
| email_template_versions | effective_from | 8 | timestamp with time zone | YES | NO |  |
| email_template_versions | effective_until | 9 | timestamp with time zone | YES | NO |  |
| email_template_versions | created_at | 10 | timestamp with time zone | NO | NO | now() |
| email_template_versions | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| email_templates | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_templates | template_key | 2 | text | NO | NO |  |
| email_templates | name | 3 | text | NO | NO |  |
| email_templates | category | 4 | text | YES | NO |  |
| email_templates | subject | 5 | text | NO | NO |  |
| email_templates | body_html | 6 | text | YES | NO |  |
| email_templates | body_text | 7 | text | YES | NO |  |
| email_templates | variables | 8 | jsonb | NO | NO | '{}'::jsonb |
| email_templates | is_active | 9 | boolean | NO | NO | true |
| email_templates | created_at | 10 | timestamp with time zone | NO | NO | now() |
| email_templates | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| employer_pipeline_stages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| employer_pipeline_stages | tenant_id | 2 | uuid | NO | NO |  |
| employer_pipeline_stages | name | 3 | text | NO | NO |  |
| employer_pipeline_stages | sort_order | 4 | integer | NO | NO | 0 |
| employer_pipeline_stages | color | 5 | text | YES | NO |  |
| employer_pipeline_stages | is_default | 6 | boolean | NO | NO | false |
| employer_pipeline_stages | created_by | 7 | uuid | YES | NO |  |
| employer_pipeline_stages | created_at | 8 | timestamp with time zone | NO | NO | now() |
| employer_pipeline_stages | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| feature_catalog | id | 1 | uuid | NO | NO | gen_random_uuid() |
| feature_catalog | feature_key | 2 | text | NO | NO |  |
| feature_catalog | display_name | 3 | text | NO | NO |  |
| feature_catalog | description | 4 | text | YES | NO |  |
| feature_catalog | is_active | 5 | boolean | NO | NO | true |
| feature_catalog | created_at | 6 | timestamp with time zone | NO | NO | now() |
| feature_dependencies | id | 1 | uuid | NO | NO | gen_random_uuid() |
| feature_dependencies | parent_feature_id | 2 | uuid | NO | NO |  |
| feature_dependencies | child_feature_id | 3 | uuid | NO | NO |  |
| feature_dependencies | is_required | 4 | boolean | NO | NO | true |
| feature_dependencies | created_at | 5 | timestamp with time zone | NO | NO | now() |
| feature_dependencies | updated_at | 6 | timestamp with time zone | NO | NO | now() |
| feature_permission_requirements | id | 1 | uuid | NO | NO | gen_random_uuid() |
| feature_permission_requirements | feature_id | 2 | uuid | NO | NO |  |
| feature_permission_requirements | permission_id | 3 | uuid | NO | NO |  |
| feature_permission_requirements | action | 4 | text | NO | NO | 'access'::text |
| feature_permission_requirements | created_at | 5 | timestamp with time zone | NO | NO | now() |
| import_batch_rows | id | 1 | uuid | NO | NO | gen_random_uuid() |
| import_batch_rows | import_batch_id | 2 | uuid | NO | NO |  |
| import_batch_rows | row_number | 3 | integer | NO | NO |  |
| import_batch_rows | raw_data | 4 | jsonb | NO | NO | '{}'::jsonb |
| import_batch_rows | normalized_data | 5 | jsonb | YES | NO |  |
| import_batch_rows | status | 6 | USER-DEFINED | NO | NO | 'pending'::forge.import_status_enum |
| import_batch_rows | error_messages | 7 | ARRAY | NO | NO | '{}'::text[] |
| import_batch_rows | created_at | 8 | timestamp with time zone | NO | NO | now() |
| import_batch_rows | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| import_batches | id | 1 | uuid | NO | NO | gen_random_uuid() |
| import_batches | tenant_id | 2 | uuid | NO | NO |  |
| import_batches | module_key | 3 | text | NO | NO |  |
| import_batches | source | 4 | text | NO | NO |  |
| import_batches | original_filename | 5 | text | YES | NO |  |
| import_batches | file_url | 6 | text | YES | NO |  |
| import_batches | status | 7 | USER-DEFINED | NO | NO | 'pending'::forge.import_status_enum |
| import_batches | row_count | 8 | integer | YES | NO |  |
| import_batches | processed_count | 9 | integer | NO | NO | 0 |
| import_batches | success_count | 10 | integer | NO | NO | 0 |
| import_batches | error_count | 11 | integer | NO | NO | 0 |
| import_batches | metadata | 12 | jsonb | NO | NO | '{}'::jsonb |
| import_batches | initiated_by | 13 | uuid | YES | NO |  |
| import_batches | started_at | 14 | timestamp with time zone | YES | NO |  |
| import_batches | completed_at | 15 | timestamp with time zone | YES | NO |  |
| import_batches | created_at | 16 | timestamp with time zone | NO | NO | now() |
| import_batches | updated_at | 17 | timestamp with time zone | NO | NO | now() |
| invitations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| invitations | tenant_id | 2 | uuid | NO | NO |  |
| invitations | email | 3 | text | NO | NO |  |
| invitations | invited_by | 4 | uuid | NO | NO |  |
| invitations | tenant_role | 5 | USER-DEFINED | NO | NO | 'viewer'::forge.tenant_role_enum |
| invitations | status | 6 | text | NO | NO | 'pending'::text |
| invitations | token_hash | 7 | text | NO | NO |  |
| invitations | expires_at | 8 | timestamp with time zone | NO | NO |  |
| invitations | accepted_by | 9 | uuid | YES | NO |  |
| invitations | accepted_at | 10 | timestamp with time zone | YES | NO |  |
| invitations | revoked_by | 11 | uuid | YES | NO |  |
| invitations | revoked_at | 12 | timestamp with time zone | YES | NO |  |
| invitations | created_at | 13 | timestamp with time zone | NO | NO | now() |
| job_alerts | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_alerts | student_placement_profile_id | 2 | uuid | NO | NO |  |
| job_alerts | name | 3 | text | YES | NO |  |
| job_alerts | criteria | 4 | jsonb | NO | NO | '{}'::jsonb |
| job_alerts | frequency | 5 | text | NO | NO | 'daily'::text |
| job_alerts | is_active | 6 | boolean | NO | NO | true |
| job_alerts | created_at | 7 | timestamp with time zone | NO | NO | now() |
| job_alerts | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| legacy_support_ticket_status_history | id | 1 | uuid | YES | NO |  |
| legacy_support_ticket_status_history | tenant_id | 2 | uuid | YES | NO |  |
| legacy_support_ticket_status_history | actor_id | 3 | uuid | YES | NO |  |
| legacy_support_ticket_status_history | actor_platform_role | 4 | USER-DEFINED | YES | NO |  |
| legacy_support_ticket_status_history | actor_tenant_role | 5 | USER-DEFINED | YES | NO |  |
| legacy_support_ticket_status_history | action_code | 6 | text | YES | NO |  |
| legacy_support_ticket_status_history | support_ticket_id | 7 | uuid | YES | NO |  |
| legacy_support_ticket_status_history | old_status | 8 | text | YES | NO |  |
| legacy_support_ticket_status_history | new_status | 9 | text | YES | NO |  |
| legacy_support_ticket_status_history | before_data | 10 | jsonb | YES | NO |  |
| legacy_support_ticket_status_history | after_data | 11 | jsonb | YES | NO |  |
| legacy_support_ticket_status_history | metadata | 12 | jsonb | YES | NO |  |
| legacy_support_ticket_status_history | created_at | 13 | timestamp with time zone | YES | NO |  |
| mentee_profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentee_profiles | tenant_id | 2 | uuid | NO | NO |  |
| mentee_profiles | user_id | 3 | uuid | NO | NO |  |
| mentee_profiles | bio | 4 | text | YES | NO |  |
| mentee_profiles | goals | 5 | jsonb | NO | NO | '{}'::jsonb |
| mentee_profiles | is_active | 6 | boolean | NO | NO | true |
| mentee_profiles | created_at | 7 | timestamp with time zone | NO | NO | now() |
| mentee_profiles | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| mentor_availability | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentor_availability | mentor_profile_id | 2 | uuid | NO | NO |  |
| mentor_availability | day_of_week | 3 | integer | NO | NO |  |
| mentor_availability | start_time | 4 | time without time zone | NO | NO |  |
| mentor_availability | end_time | 5 | time without time zone | NO | NO |  |
| mentor_availability | timezone | 6 | text | NO | NO | 'Asia/Kolkata'::text |
| mentor_availability | is_active | 7 | boolean | NO | NO | true |
| mentor_availability | created_at | 8 | timestamp with time zone | NO | NO | now() |
| mentor_availability | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| mentor_calendar_auth | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentor_calendar_auth | mentor_profile_id | 2 | uuid | NO | NO |  |
| mentor_calendar_auth | provider | 3 | text | NO | NO |  |
| mentor_calendar_auth | provider_account_id | 4 | text | NO | NO |  |
| mentor_calendar_auth | access_token_encrypted | 5 | text | YES | NO |  |
| mentor_calendar_auth | refresh_token_encrypted | 6 | text | YES | NO |  |
| mentor_calendar_auth | token_expires_at | 7 | timestamp with time zone | YES | NO |  |
| mentor_calendar_auth | scopes | 8 | text | YES | NO |  |
| mentor_calendar_auth | is_active | 9 | boolean | NO | NO | true |
| mentor_calendar_auth | created_at | 10 | timestamp with time zone | NO | NO | now() |
| mentor_calendar_auth | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| mentor_profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentor_profiles | tenant_id | 2 | uuid | NO | NO |  |
| mentor_profiles | user_id | 3 | uuid | NO | NO |  |
| mentor_profiles | bio | 4 | text | YES | NO |  |
| mentor_profiles | expertise | 5 | jsonb | NO | NO | '{}'::jsonb |
| mentor_profiles | max_mentees | 6 | integer | YES | NO | 5 |
| mentor_profiles | is_active | 7 | boolean | NO | NO | true |
| mentor_profiles | rating | 8 | numeric | YES | NO |  |
| mentor_profiles | total_sessions | 9 | integer | NO | NO | 0 |
| mentor_profiles | created_at | 10 | timestamp with time zone | NO | NO | now() |
| mentor_profiles | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| mentorship_appointments | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_appointments | relationship_id | 2 | uuid | NO | NO |  |
| mentorship_appointments | scheduled_at | 3 | timestamp with time zone | NO | NO |  |
| mentorship_appointments | duration_minutes | 4 | integer | YES | NO |  |
| mentorship_appointments | status | 5 | text | NO | NO | 'scheduled'::text |
| mentorship_appointments | location | 6 | text | YES | NO |  |
| mentorship_appointments | notes | 7 | text | YES | NO |  |
| mentorship_appointments | created_at | 8 | timestamp with time zone | NO | NO | now() |
| mentorship_appointments | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| mentorship_feedback | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_feedback | relationship_id | 2 | uuid | NO | NO |  |
| mentorship_feedback | from_user_id | 3 | uuid | NO | NO |  |
| mentorship_feedback | to_user_id | 4 | uuid | NO | NO |  |
| mentorship_feedback | rating | 5 | integer | YES | NO |  |
| mentorship_feedback | comment | 6 | text | YES | NO |  |
| mentorship_feedback | created_at | 7 | timestamp with time zone | NO | NO | now() |
| mentorship_goals | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_goals | relationship_id | 2 | uuid | NO | NO |  |
| mentorship_goals | title | 3 | text | NO | NO |  |
| mentorship_goals | description | 4 | text | YES | NO |  |
| mentorship_goals | status | 5 | text | NO | NO | 'active'::text |
| mentorship_goals | target_date | 6 | date | YES | NO |  |
| mentorship_goals | created_by | 7 | uuid | YES | NO |  |
| mentorship_goals | created_at | 8 | timestamp with time zone | NO | NO | now() |
| mentorship_goals | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| mentorship_messages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_messages | relationship_id | 2 | uuid | NO | NO |  |
| mentorship_messages | sender_id | 3 | uuid | NO | NO |  |
| mentorship_messages | content | 4 | text | NO | NO |  |
| mentorship_messages | sent_at | 5 | timestamp with time zone | NO | NO | now() |
| mentorship_messages | created_at | 6 | timestamp with time zone | NO | NO | now() |
| mentorship_plans | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_plans | relationship_id | 2 | uuid | NO | NO |  |
| mentorship_plans | title | 3 | text | NO | NO |  |
| mentorship_plans | description | 4 | text | YES | NO |  |
| mentorship_plans | starts_at | 5 | date | YES | NO |  |
| mentorship_plans | ends_at | 6 | date | YES | NO |  |
| mentorship_plans | status | 7 | text | NO | NO | 'active'::text |
| mentorship_plans | created_by | 8 | uuid | YES | NO |  |
| mentorship_plans | created_at | 9 | timestamp with time zone | NO | NO | now() |
| mentorship_plans | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| mentorship_programs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_programs | tenant_id | 2 | uuid | NO | NO |  |
| mentorship_programs | program_id | 3 | uuid | YES | NO |  |
| mentorship_programs | name | 4 | text | NO | NO |  |
| mentorship_programs | description | 5 | text | YES | NO |  |
| mentorship_programs | settings | 6 | jsonb | NO | NO | '{}'::jsonb |
| mentorship_programs | max_mentees_per_mentor | 7 | integer | YES | NO |  |
| mentorship_programs | status | 8 | text | NO | NO | 'active'::text |
| mentorship_programs | is_active | 9 | boolean | NO | NO | true |
| mentorship_programs | created_by | 10 | uuid | YES | NO |  |
| mentorship_programs | created_at | 11 | timestamp with time zone | NO | NO | now() |
| mentorship_programs | updated_at | 12 | timestamp with time zone | NO | NO | now() |
| mentorship_progress | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_progress | goal_id | 2 | uuid | NO | NO |  |
| mentorship_progress | milestone | 3 | text | NO | NO |  |
| mentorship_progress | status | 4 | text | NO | NO | 'in_progress'::text |
| mentorship_progress | notes | 5 | text | YES | NO |  |
| mentorship_progress | achieved_at | 6 | timestamp with time zone | YES | NO |  |
| mentorship_progress | created_at | 7 | timestamp with time zone | NO | NO | now() |
| mentorship_progress | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| mentorship_relationships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_relationships | mentorship_id | 2 | uuid | NO | NO |  |
| mentorship_relationships | status | 3 | text | NO | NO | 'active'::text |
| mentorship_relationships | relationship_type | 4 | text | YES | NO |  |
| mentorship_relationships | notes | 5 | text | YES | NO |  |
| mentorship_relationships | created_at | 6 | timestamp with time zone | NO | NO | now() |
| mentorship_relationships | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| mentorship_requests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_requests | mentorship_program_id | 2 | uuid | NO | NO |  |
| mentorship_requests | requester_id | 3 | uuid | NO | NO |  |
| mentorship_requests | requested_user_id | 4 | uuid | NO | NO |  |
| mentorship_requests | requester_role | 5 | text | NO | NO |  |
| mentorship_requests | status | 6 | text | NO | NO | 'pending'::text |
| mentorship_requests | message | 7 | text | YES | NO |  |
| mentorship_requests | responded_by | 8 | uuid | YES | NO |  |
| mentorship_requests | responded_at | 9 | timestamp with time zone | YES | NO |  |
| mentorship_requests | created_at | 10 | timestamp with time zone | NO | NO | now() |
| mentorship_requests | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| mentorship_session_feedback | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_session_feedback | session_id | 2 | uuid | NO | NO |  |
| mentorship_session_feedback | from_user_id | 3 | uuid | NO | NO |  |
| mentorship_session_feedback | rating | 4 | integer | YES | NO |  |
| mentorship_session_feedback | comment | 5 | text | YES | NO |  |
| mentorship_session_feedback | created_at | 6 | timestamp with time zone | NO | NO | now() |
| mentorship_sessions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_sessions | relationship_id | 2 | uuid | NO | NO |  |
| mentorship_sessions | scheduled_at | 3 | timestamp with time zone | NO | NO |  |
| mentorship_sessions | duration_minutes | 4 | integer | YES | NO |  |
| mentorship_sessions | status | 5 | text | NO | NO | 'scheduled'::text |
| mentorship_sessions | location | 6 | text | YES | NO |  |
| mentorship_sessions | notes | 7 | text | YES | NO |  |
| mentorship_sessions | created_by | 8 | uuid | YES | NO |  |
| mentorship_sessions | created_at | 9 | timestamp with time zone | NO | NO | now() |
| mentorship_sessions | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| mentorships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorships | mentorship_program_id | 2 | uuid | NO | NO |  |
| mentorships | mentor_id | 3 | uuid | NO | NO |  |
| mentorships | mentee_id | 4 | uuid | NO | NO |  |
| mentorships | status | 5 | text | NO | NO | 'pending'::text |
| mentorships | start_date | 6 | date | YES | NO |  |
| mentorships | end_date | 7 | date | YES | NO |  |
| mentorships | created_at | 8 | timestamp with time zone | NO | NO | now() |
| mentorships | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| messages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| messages | conversation_id | 2 | uuid | NO | NO |  |
| messages | sender_id | 3 | uuid | NO | NO |  |
| messages | content | 4 | text | NO | NO |  |
| messages | sent_at | 5 | timestamp with time zone | NO | NO | now() |
| messages | created_at | 6 | timestamp with time zone | NO | NO | now() |
| module_catalog | id | 1 | uuid | NO | NO | gen_random_uuid() |
| module_catalog | module_key | 2 | text | NO | NO |  |
| module_catalog | display_name | 3 | text | NO | NO |  |
| module_catalog | description | 4 | text | YES | NO |  |
| module_catalog | is_active | 5 | boolean | NO | NO | true |
| module_catalog | created_at | 6 | timestamp with time zone | NO | NO | now() |
| module_templates | id | 1 | uuid | NO | NO | gen_random_uuid() |
| module_templates | module_key | 2 | text | NO | NO |  |
| module_templates | template_key | 3 | text | NO | NO |  |
| module_templates | name | 4 | text | NO | NO |  |
| module_templates | description | 5 | text | YES | NO |  |
| module_templates | config_schema | 6 | jsonb | NO | NO | '{}'::jsonb |
| module_templates | default_config | 7 | jsonb | NO | NO | '{}'::jsonb |
| module_templates | is_active | 8 | boolean | NO | NO | true |
| module_templates | created_at | 9 | timestamp with time zone | NO | NO | now() |
| module_templates | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| networking_group_members | id | 1 | uuid | NO | NO | gen_random_uuid() |
| networking_group_members | networking_group_id | 2 | uuid | NO | NO |  |
| networking_group_members | user_id | 3 | uuid | NO | NO |  |
| networking_group_members | role | 4 | text | NO | NO | 'member'::text |
| networking_group_members | joined_at | 5 | timestamp with time zone | NO | NO | now() |
| networking_group_members | created_at | 6 | timestamp with time zone | NO | NO | now() |
| networking_group_members | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| networking_groups | id | 1 | uuid | NO | NO | gen_random_uuid() |
| networking_groups | tenant_id | 2 | uuid | NO | NO |  |
| networking_groups | name | 3 | text | NO | NO |  |
| networking_groups | description | 4 | text | YES | NO |  |
| networking_groups | created_by | 5 | uuid | NO | NO |  |
| networking_groups | created_at | 6 | timestamp with time zone | NO | NO | now() |
| networking_groups | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| notification_delivery_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_delivery_log | notification_id | 2 | uuid | NO | NO |  |
| notification_delivery_log | channel | 3 | USER-DEFINED | NO | NO |  |
| notification_delivery_log | provider | 4 | text | YES | NO |  |
| notification_delivery_log | status | 5 | USER-DEFINED | NO | NO |  |
| notification_delivery_log | provider_response | 6 | jsonb | YES | NO |  |
| notification_delivery_log | sent_at | 7 | timestamp with time zone | YES | NO |  |
| notification_delivery_log | delivered_at | 8 | timestamp with time zone | YES | NO |  |
| notification_delivery_log | failed_at | 9 | timestamp with time zone | YES | NO |  |
| notification_delivery_log | error_message | 10 | text | YES | NO |  |
| notification_delivery_log | created_at | 11 | timestamp with time zone | NO | NO | now() |
| notification_delivery_log | updated_at | 12 | timestamp with time zone | NO | NO | now() |
| notification_digest_queue | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_digest_queue | tenant_id | 2 | uuid | NO | NO |  |
| notification_digest_queue | user_id | 3 | uuid | NO | NO |  |
| notification_digest_queue | digest_type | 4 | text | NO | NO |  |
| notification_digest_queue | scheduled_for | 5 | timestamp with time zone | NO | NO |  |
| notification_digest_queue | processed_at | 6 | timestamp with time zone | YES | NO |  |
| notification_digest_queue | status | 7 | text | NO | NO | 'queued'::text |
| notification_digest_queue | result | 8 | jsonb | YES | NO |  |
| notification_digest_queue | created_at | 9 | timestamp with time zone | NO | NO | now() |
| notification_digest_queue | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| notification_digests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_digests | tenant_id | 2 | uuid | NO | NO |  |
| notification_digests | user_id | 3 | uuid | NO | NO |  |
| notification_digests | digest_type | 4 | text | NO | NO |  |
| notification_digests | frequency | 5 | USER-DEFINED | NO | NO |  |
| notification_digests | last_digest_at | 6 | timestamp with time zone | YES | NO |  |
| notification_digests | next_digest_at | 7 | timestamp with time zone | YES | NO |  |
| notification_digests | is_enabled | 8 | boolean | NO | NO | true |
| notification_digests | created_at | 9 | timestamp with time zone | NO | NO | now() |
| notification_digests | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| notification_events | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_events | tenant_id | 2 | uuid | NO | NO |  |
| notification_events | event_type | 3 | text | NO | NO |  |
| notification_events | severity | 4 | USER-DEFINED | NO | NO | 'info'::forge.notification_event_severity_enum |
| notification_events | payload | 5 | jsonb | NO | NO | '{}'::jsonb |
| notification_events | triggered_by | 6 | uuid | YES | NO |  |
| notification_events | processed_at | 7 | timestamp with time zone | YES | NO |  |
| notification_events | created_at | 8 | timestamp with time zone | NO | NO | now() |
| notification_events | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| notification_preferences | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_preferences | user_id | 2 | uuid | NO | NO |  |
| notification_preferences | tenant_id | 3 | uuid | YES | NO |  |
| notification_preferences | channel | 4 | USER-DEFINED | NO | NO |  |
| notification_preferences | notification_type | 5 | text | YES | NO |  |
| notification_preferences | is_enabled | 6 | boolean | NO | NO | true |
| notification_preferences | quiet_hours_start | 7 | time without time zone | YES | NO |  |
| notification_preferences | quiet_hours_end | 8 | time without time zone | YES | NO |  |
| notification_preferences | created_at | 9 | timestamp with time zone | NO | NO | now() |
| notification_preferences | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| notification_provider_configs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_provider_configs | tenant_id | 2 | uuid | NO | NO |  |
| notification_provider_configs | channel | 3 | USER-DEFINED | NO | NO |  |
| notification_provider_configs | provider | 4 | text | NO | NO |  |
| notification_provider_configs | config | 5 | jsonb | NO | NO | '{}'::jsonb |
| notification_provider_configs | is_active | 6 | boolean | NO | NO | true |
| notification_provider_configs | created_by | 7 | uuid | YES | NO |  |
| notification_provider_configs | created_at | 8 | timestamp with time zone | NO | NO | now() |
| notification_provider_configs | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| notifications | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notifications | tenant_id | 2 | uuid | NO | NO |  |
| notifications | user_id | 3 | uuid | NO | NO |  |
| notifications | channel | 4 | USER-DEFINED | NO | NO | 'in_app'::forge.notification_channel_enum |
| notifications | notification_type | 5 | text | NO | NO |  |
| notifications | title | 6 | text | NO | NO |  |
| notifications | body | 7 | text | YES | NO |  |
| notifications | payload | 8 | jsonb | NO | NO | '{}'::jsonb |
| notifications | status | 9 | USER-DEFINED | NO | NO | 'pending'::forge.notification_status_enum |
| notifications | is_read | 10 | boolean | NO | NO | false |
| notifications | read_at | 11 | timestamp with time zone | YES | NO |  |
| notifications | scheduled_at | 12 | timestamp with time zone | YES | NO |  |
| notifications | sent_at | 13 | timestamp with time zone | YES | NO |  |
| notifications | created_at | 14 | timestamp with time zone | NO | NO | now() |
| notifications | updated_at | 15 | timestamp with time zone | NO | NO | now() |
| package_features | id | 1 | uuid | NO | NO | gen_random_uuid() |
| package_features | package_id | 2 | uuid | NO | NO |  |
| package_features | feature_id | 3 | uuid | NO | NO |  |
| package_features | created_at | 4 | timestamp with time zone | NO | NO | now() |
| packages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| packages | package_key | 2 | text | NO | NO |  |
| packages | display_name | 3 | text | NO | NO |  |
| packages | description | 4 | text | YES | NO |  |
| packages | is_active | 5 | boolean | NO | NO | true |
| packages | created_at | 6 | timestamp with time zone | NO | NO | now() |
| permission_catalog | id | 1 | uuid | NO | NO | gen_random_uuid() |
| permission_catalog | name | 2 | text | NO | NO |  |
| permission_catalog | display_name | 3 | text | NO | NO |  |
| permission_catalog | description | 4 | text | YES | NO |  |
| permission_catalog | is_platform_level | 5 | boolean | NO | NO | false |
| permission_catalog | created_at | 6 | timestamp with time zone | NO | NO | now() |
| placement_drives | id | 1 | uuid | NO | NO | gen_random_uuid() |
| placement_drives | tenant_id | 2 | uuid | NO | NO |  |
| placement_drives | name | 3 | text | NO | NO |  |
| placement_drives | description | 4 | text | YES | NO |  |
| placement_drives | starts_at | 5 | timestamp with time zone | YES | NO |  |
| placement_drives | ends_at | 6 | timestamp with time zone | YES | NO |  |
| placement_drives | status | 7 | text | NO | NO | 'draft'::text |
| placement_drives | created_by | 8 | uuid | YES | NO |  |
| placement_drives | created_at | 9 | timestamp with time zone | NO | NO | now() |
| placement_drives | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| placement_eligibility_overrides | id | 1 | uuid | NO | NO | gen_random_uuid() |
| placement_eligibility_overrides | placement_eligibility_rule_id | 2 | uuid | NO | NO |  |
| placement_eligibility_overrides | student_placement_profile_id | 3 | uuid | NO | NO |  |
| placement_eligibility_overrides | is_eligible | 4 | boolean | NO | NO |  |
| placement_eligibility_overrides | reason | 5 | text | YES | NO |  |
| placement_eligibility_overrides | created_by | 6 | uuid | YES | NO |  |
| placement_eligibility_overrides | created_at | 7 | timestamp with time zone | NO | NO | now() |
| placement_eligibility_overrides | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| placement_eligibility_rules | id | 1 | uuid | NO | NO | gen_random_uuid() |
| placement_eligibility_rules | tenant_id | 2 | uuid | NO | NO |  |
| placement_eligibility_rules | name | 3 | text | NO | NO |  |
| placement_eligibility_rules | description | 4 | text | YES | NO |  |
| placement_eligibility_rules | criteria | 5 | jsonb | NO | NO | '{}'::jsonb |
| placement_eligibility_rules | is_active | 6 | boolean | NO | NO | true |
| placement_eligibility_rules | created_by | 7 | uuid | YES | NO |  |
| placement_eligibility_rules | created_at | 8 | timestamp with time zone | NO | NO | now() |
| placement_eligibility_rules | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| platform_memberships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| platform_memberships | user_id | 2 | uuid | NO | NO |  |
| platform_memberships | platform_role | 3 | USER-DEFINED | NO | NO |  |
| platform_memberships | is_active | 4 | boolean | NO | NO | true |
| platform_memberships | granted_by | 5 | uuid | YES | NO |  |
| platform_memberships | granted_at | 6 | timestamp with time zone | NO | NO | now() |
| platform_memberships | revoked_by | 7 | uuid | YES | NO |  |
| platform_memberships | revoked_at | 8 | timestamp with time zone | YES | NO |  |
| platform_memberships | reason | 9 | text | YES | NO |  |
| profile_achievements | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_achievements | profile_id | 2 | uuid | NO | NO |  |
| profile_achievements | title | 3 | text | NO | NO |  |
| profile_achievements | description | 4 | text | YES | NO |  |
| profile_achievements | issuer | 5 | text | YES | NO |  |
| profile_achievements | date_achieved | 6 | date | YES | NO |  |
| profile_achievements | url | 7 | text | YES | NO |  |
| profile_achievements | visibility | 8 | text | NO | NO | 'tenant'::text |
| profile_achievements | created_at | 9 | timestamp with time zone | NO | NO | now() |
| profile_achievements | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| profile_approval_workflow | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_approval_workflow | tenant_id | 2 | uuid | NO | NO |  |
| profile_approval_workflow | profile_id | 3 | uuid | NO | NO |  |
| profile_approval_workflow | requested_by | 4 | uuid | NO | NO |  |
| profile_approval_workflow | reviewed_by | 5 | uuid | YES | NO |  |
| profile_approval_workflow | status | 6 | text | NO | NO | 'pending'::text |
| profile_approval_workflow | change_summary | 7 | jsonb | NO | NO | '{}'::jsonb |
| profile_approval_workflow | reviewed_at | 8 | timestamp with time zone | YES | NO |  |
| profile_approval_workflow | created_at | 9 | timestamp with time zone | NO | NO | now() |
| profile_approval_workflow | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| profile_bookmarks | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_bookmarks | profile_id | 2 | uuid | NO | NO |  |
| profile_bookmarks | bookmarked_profile_id | 3 | uuid | NO | NO |  |
| profile_bookmarks | created_at | 4 | timestamp with time zone | NO | NO | now() |
| profile_bookmarks | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| profile_degrees | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_degrees | profile_id | 2 | uuid | NO | NO |  |
| profile_degrees | degree_name | 3 | text | NO | NO |  |
| profile_degrees | field_of_study | 4 | text | YES | NO |  |
| profile_degrees | institution_name | 5 | text | YES | NO |  |
| profile_degrees | start_year | 6 | integer | YES | NO |  |
| profile_degrees | end_year | 7 | integer | YES | NO |  |
| profile_degrees | is_verified | 8 | boolean | NO | NO | false |
| profile_degrees | visibility | 9 | text | NO | NO | 'tenant'::text |
| profile_degrees | created_at | 10 | timestamp with time zone | NO | NO | now() |
| profile_degrees | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| profile_field_templates | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_field_templates | tenant_id | 2 | uuid | NO | NO |  |
| profile_field_templates | field_key | 3 | text | NO | NO |  |
| profile_field_templates | label | 4 | text | NO | NO |  |
| profile_field_templates | field_type | 5 | text | NO | NO | 'text'::text |
| profile_field_templates | is_required | 6 | boolean | NO | NO | false |
| profile_field_templates | options | 7 | jsonb | NO | NO | '[]'::jsonb |
| profile_field_templates | sort_order | 8 | integer | NO | NO | 0 |
| profile_field_templates | is_active | 9 | boolean | NO | NO | true |
| profile_field_templates | created_at | 10 | timestamp with time zone | NO | NO | now() |
| profile_field_templates | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| profile_views | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_views | viewer_profile_id | 2 | uuid | NO | NO |  |
| profile_views | viewed_profile_id | 3 | uuid | NO | NO |  |
| profile_views | created_at | 4 | timestamp with time zone | NO | NO | now() |
| profile_views | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| profiles | id | 1 | uuid | NO | NO |  |
| profiles | tenant_id | 2 | uuid | NO | NO |  |
| profiles | email | 3 | text | NO | NO |  |
| profiles | full_name | 4 | text | YES | NO |  |
| profiles | avatar_url | 5 | text | YES | NO |  |
| profiles | lifecycle_status | 6 | text | NO | NO | 'active'::text |
| profiles | is_deleted | 7 | boolean | NO | NO | false |
| profiles | first_name | 8 | text | YES | NO |  |
| profiles | last_name | 9 | text | YES | NO |  |
| profiles | graduation_year | 10 | integer | YES | NO |  |
| profiles | expected_graduation_year | 11 | integer | YES | NO |  |
| profiles | degree_program | 12 | text | YES | NO |  |
| profiles | degree_code | 13 | text | YES | NO |  |
| profiles | department_id | 14 | uuid | YES | NO |  |
| profiles | company_name | 15 | text | YES | NO |  |
| profiles | current_job_title | 16 | text | YES | NO |  |
| profiles | current_position | 17 | text | YES | NO |  |
| profiles | company_size | 18 | text | YES | NO |  |
| profiles | industry | 19 | text | YES | NO |  |
| profiles | location | 20 | text | YES | NO |  |
| profiles | linkedin_url | 21 | text | YES | NO |  |
| profiles | twitter_url | 22 | text | YES | NO |  |
| profiles | website_url | 23 | text | YES | NO |  |
| profiles | company_website | 24 | text | YES | NO |  |
| profiles | resume_url | 25 | text | YES | NO |  |
| profiles | about | 26 | text | YES | NO |  |
| profiles | bio | 27 | text | YES | NO |  |
| profiles | headline | 28 | text | YES | NO |  |
| profiles | phone | 29 | text | YES | NO |  |
| profiles | phone_number | 30 | text | YES | NO |  |
| profiles | is_profile_complete | 31 | boolean | YES | NO |  |
| profiles | onboarding_completed_at | 32 | timestamp with time zone | YES | NO |  |
| profiles | onboarding_skipped | 33 | boolean | NO | NO | false |
| profiles | onboarding_completed | 34 | boolean | NO | NO | false |
| profiles | show_in_directory | 35 | boolean | NO | NO | true |
| profiles | is_available_for_mentorship | 36 | boolean | NO | NO | false |
| profiles | is_private | 37 | boolean | NO | NO | false |
| profiles | show_email | 38 | boolean | NO | NO | true |
| profiles | show_phone | 39 | boolean | NO | NO | true |
| profiles | show_contact_info | 40 | boolean | NO | NO | true |
| profiles | searchable_in_directory | 41 | boolean | NO | NO | true |
| profiles | profile_visibility | 42 | text | NO | NO | 'all_alumni'::text |
| profiles | wants_job_alerts | 43 | boolean | NO | NO | false |
| profiles | mentorship_topics | 44 | ARRAY | YES | NO |  |
| profiles | default_tenant_id | 45 | uuid | YES | NO |  |
| profiles | created_at | 46 | timestamp with time zone | NO | NO | now() |
| profiles | updated_at | 47 | timestamp with time zone | NO | NO | now() |
| programs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| programs | tenant_id | 2 | uuid | NO | NO |  |
| programs | name | 3 | text | NO | NO |  |
| programs | description | 4 | text | YES | NO |  |
| programs | program_type | 5 | text | NO | NO | 'mentorship'::text |
| programs | status | 6 | text | NO | NO | 'active'::text |
| programs | starts_at | 7 | timestamp with time zone | YES | NO |  |
| programs | ends_at | 8 | timestamp with time zone | YES | NO |  |
| programs | created_by | 9 | uuid | YES | NO |  |
| programs | created_at | 10 | timestamp with time zone | NO | NO | now() |
| programs | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| push_tokens | id | 1 | uuid | NO | NO | gen_random_uuid() |
| push_tokens | user_id | 2 | uuid | NO | NO |  |
| push_tokens | tenant_id | 3 | uuid | NO | NO |  |
| push_tokens | token | 4 | text | NO | NO |  |
| push_tokens | device_type | 5 | text | YES | NO |  |
| push_tokens | device_id | 6 | text | YES | NO |  |
| push_tokens | is_active | 7 | boolean | NO | NO | true |
| push_tokens | last_used_at | 8 | timestamp with time zone | YES | NO |  |
| push_tokens | created_at | 9 | timestamp with time zone | NO | NO | now() |
| push_tokens | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| rate_limits | id | 1 | uuid | NO | NO | gen_random_uuid() |
| rate_limits | tenant_id | 2 | uuid | YES | NO |  |
| rate_limits | user_id | 3 | uuid | NO | NO |  |
| rate_limits | action_code | 4 | text | NO | NO |  |
| rate_limits | window_start | 5 | timestamp with time zone | NO | NO |  |
| rate_limits | window_end | 6 | timestamp with time zone | NO | NO |  |
| rate_limits | hit_count | 7 | integer | NO | NO | 1 |
| rate_limits | max_hits | 8 | integer | NO | NO |  |
| rate_limits | created_at | 9 | timestamp with time zone | NO | NO | now() |
| rate_limits | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| resume_profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| resume_profiles | user_id | 2 | uuid | NO | NO |  |
| resume_profiles | resume_id | 3 | uuid | NO | NO |  |
| resume_profiles | profile_summary | 4 | text | YES | NO |  |
| resume_profiles | skills | 5 | jsonb | NO | NO | '[]'::jsonb |
| resume_profiles | experience | 6 | jsonb | NO | NO | '[]'::jsonb |
| resume_profiles | education | 7 | jsonb | NO | NO | '[]'::jsonb |
| resume_profiles | visibility | 8 | text | NO | NO | 'tenant'::text |
| resume_profiles | created_at | 9 | timestamp with time zone | NO | NO | now() |
| resume_profiles | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| role_catalog | id | 1 | uuid | NO | NO | gen_random_uuid() |
| role_catalog | name | 2 | text | NO | NO |  |
| role_catalog | display_name | 3 | text | NO | NO |  |
| role_catalog | description | 4 | text | YES | NO |  |
| role_catalog | layer | 5 | text | NO | NO |  |
| role_catalog | is_platform_role | 6 | boolean | NO | NO | false |
| role_catalog | is_tenant_role | 7 | boolean | NO | NO | false |
| role_catalog | is_persona | 8 | boolean | NO | NO | false |
| role_catalog | priority | 9 | integer | NO | NO | 0 |
| role_catalog | created_at | 10 | timestamp with time zone | NO | NO | now() |
| role_catalog | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| role_permissions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| role_permissions | role_id | 2 | uuid | NO | NO |  |
| role_permissions | permission_id | 3 | uuid | NO | NO |  |
| role_permissions | created_at | 4 | timestamp with time zone | NO | NO | now() |
| social_links | id | 1 | uuid | NO | NO | gen_random_uuid() |
| social_links | profile_id | 2 | uuid | NO | NO |  |
| social_links | platform | 3 | text | NO | NO |  |
| social_links | url | 4 | text | NO | NO |  |
| social_links | visibility | 5 | text | NO | NO | 'public'::text |
| social_links | created_at | 6 | timestamp with time zone | NO | NO | now() |
| social_links | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| student_placement_profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| student_placement_profiles | tenant_id | 2 | uuid | NO | NO |  |
| student_placement_profiles | user_id | 3 | uuid | NO | NO |  |
| student_placement_profiles | resume_url | 4 | text | YES | NO |  |
| student_placement_profiles | cgpa | 5 | numeric | YES | NO |  |
| student_placement_profiles | graduation_year | 6 | integer | YES | NO |  |
| student_placement_profiles | course | 7 | text | YES | NO |  |
| student_placement_profiles | branch | 8 | text | YES | NO |  |
| student_placement_profiles | is_active | 9 | boolean | NO | NO | true |
| student_placement_profiles | created_at | 10 | timestamp with time zone | NO | NO | now() |
| student_placement_profiles | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| sub_processors | id | 1 | uuid | NO | NO | gen_random_uuid() |
| sub_processors | name | 2 | text | NO | NO |  |
| sub_processors | purpose | 3 | text | NO | NO |  |
| sub_processors | location | 4 | text | YES | NO |  |
| sub_processors | privacy_url | 5 | text | YES | NO |  |
| sub_processors | is_active | 6 | boolean | NO | NO | true |
| sub_processors | created_at | 7 | timestamp with time zone | NO | NO | now() |
| sub_processors | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| support_access_sessions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_access_sessions | tenant_id | 2 | uuid | NO | NO |  |
| support_access_sessions | requested_by | 3 | uuid | NO | NO |  |
| support_access_sessions | approved_by | 4 | uuid | YES | NO |  |
| support_access_sessions | status | 5 | USER-DEFINED | NO | NO | 'requested'::forge.support_session_status_enum |
| support_access_sessions | access_reason | 6 | text | NO | NO |  |
| support_access_sessions | sensitivity_level | 7 | text | NO | NO | 'metadata'::text |
| support_access_sessions | starts_at | 8 | timestamp with time zone | YES | NO |  |
| support_access_sessions | expires_at | 9 | timestamp with time zone | YES | NO |  |
| support_access_sessions | created_at | 10 | timestamp with time zone | NO | NO | now() |
| support_ticket_messages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_ticket_messages | support_ticket_id | 2 | uuid | NO | NO |  |
| support_ticket_messages | author_id | 3 | uuid | NO | NO |  |
| support_ticket_messages | is_internal | 4 | boolean | NO | NO | false |
| support_ticket_messages | body | 5 | text | NO | NO |  |
| support_ticket_messages | created_at | 6 | timestamp with time zone | NO | NO | now() |
| support_ticket_messages | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| support_tickets | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_tickets | tenant_id | 2 | uuid | NO | NO |  |
| support_tickets | requester_id | 3 | uuid | NO | NO |  |
| support_tickets | assignee_id | 4 | uuid | YES | NO |  |
| support_tickets | status | 5 | USER-DEFINED | NO | NO | 'open'::forge.support_ticket_status_enum |
| support_tickets | priority | 6 | USER-DEFINED | NO | NO | 'medium'::forge.support_ticket_priority_enum |
| support_tickets | subject | 7 | text | NO | NO |  |
| support_tickets | description | 8 | text | YES | NO |  |
| support_tickets | category | 9 | text | YES | NO |  |
| support_tickets | source | 10 | text | YES | NO | 'app'::text |
| support_tickets | resolved_at | 11 | timestamp with time zone | YES | NO |  |
| support_tickets | closed_at | 12 | timestamp with time zone | YES | NO |  |
| support_tickets | created_at | 13 | timestamp with time zone | NO | NO | now() |
| support_tickets | updated_at | 14 | timestamp with time zone | NO | NO | now() |
| template_approvals | id | 1 | uuid | NO | NO | gen_random_uuid() |
| template_approvals | template_pack_id | 2 | uuid | NO | NO |  |
| template_approvals | requested_by | 3 | uuid | YES | NO |  |
| template_approvals | approved_by | 4 | uuid | YES | NO |  |
| template_approvals | status | 5 | text | NO | NO | 'pending'::text |
| template_approvals | notes | 6 | text | YES | NO |  |
| template_approvals | created_at | 7 | timestamp with time zone | NO | NO | now() |
| template_approvals | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| template_pack_items | id | 1 | uuid | NO | NO | gen_random_uuid() |
| template_pack_items | template_pack_id | 2 | uuid | NO | NO |  |
| template_pack_items | module_template_id | 3 | uuid | NO | NO |  |
| template_pack_items | sort_order | 4 | integer | NO | NO | 0 |
| template_pack_items | is_active | 5 | boolean | NO | NO | true |
| template_pack_items | created_at | 6 | timestamp with time zone | NO | NO | now() |
| template_pack_items | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| template_packs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| template_packs | code | 2 | text | NO | NO |  |
| template_packs | name | 3 | text | NO | NO |  |
| template_packs | description | 4 | text | YES | NO |  |
| template_packs | is_active | 5 | boolean | NO | NO | true |
| template_packs | is_public | 6 | boolean | NO | NO | false |
| template_packs | created_at | 7 | timestamp with time zone | NO | NO | now() |
| template_packs | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| tenant_customizations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_customizations | tenant_id | 2 | uuid | NO | NO |  |
| tenant_customizations | catalog_table | 3 | text | NO | NO |  |
| tenant_customizations | catalog_record_id | 4 | uuid | NO | NO |  |
| tenant_customizations | override_data | 5 | jsonb | NO | NO | '{}'::jsonb |
| tenant_customizations | is_active | 6 | boolean | NO | NO | true |
| tenant_customizations | created_by | 7 | uuid | YES | NO |  |
| tenant_customizations | created_at | 8 | timestamp with time zone | NO | NO | now() |
| tenant_customizations | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| tenant_entitlements | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_entitlements | tenant_id | 2 | uuid | NO | NO |  |
| tenant_entitlements | package_id | 3 | uuid | YES | NO |  |
| tenant_entitlements | source | 4 | text | NO | NO | 'manual'::text |
| tenant_entitlements | is_active | 5 | boolean | NO | NO | true |
| tenant_entitlements | starts_at | 6 | timestamp with time zone | YES | NO |  |
| tenant_entitlements | expires_at | 7 | timestamp with time zone | YES | NO |  |
| tenant_entitlements | configured_by | 8 | uuid | YES | NO |  |
| tenant_entitlements | configured_at | 9 | timestamp with time zone | NO | NO | now() |
| tenant_memberships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_memberships | tenant_id | 2 | uuid | NO | NO |  |
| tenant_memberships | user_id | 3 | uuid | NO | NO |  |
| tenant_memberships | tenant_role | 4 | USER-DEFINED | NO | NO | 'viewer'::forge.tenant_role_enum |
| tenant_memberships | is_active | 5 | boolean | NO | NO | true |
| tenant_memberships | is_default | 6 | boolean | NO | NO | false |
| tenant_memberships | granted_by | 7 | uuid | YES | NO |  |
| tenant_memberships | granted_at | 8 | timestamp with time zone | NO | NO | now() |
| tenant_memberships | revoked_by | 9 | uuid | YES | NO |  |
| tenant_memberships | revoked_at | 10 | timestamp with time zone | YES | NO |  |
| tenant_module_entitlements | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_module_entitlements | tenant_id | 2 | uuid | NO | NO |  |
| tenant_module_entitlements | module_key | 3 | text | NO | NO |  |
| tenant_module_entitlements | is_enabled | 4 | boolean | NO | NO | false |
| tenant_module_entitlements | source | 5 | text | NO | NO | 'manual'::text |
| tenant_module_entitlements | configured_by | 6 | uuid | YES | NO |  |
| tenant_module_entitlements | configured_at | 7 | timestamp with time zone | NO | NO | now() |
| tenants | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenants | slug | 2 | text | NO | NO |  |
| tenants | legal_name | 3 | text | NO | NO |  |
| tenants | display_name | 4 | text | NO | NO |  |
| tenants | status | 5 | USER-DEFINED | NO | NO | 'discovery'::forge.tenant_status_enum |
| tenants | primary_domain | 6 | text | YES | NO |  |
| tenants | country_code | 7 | text | YES | NO |  |
| tenants | timezone | 8 | text | NO | NO | 'Asia/Kolkata'::text |
| tenants | onboarding_owner_id | 9 | uuid | YES | NO |  |
| tenants | created_by | 10 | uuid | YES | NO |  |
| tenants | approved_by | 11 | uuid | YES | NO |  |
| tenants | retirement_requested_by | 12 | uuid | YES | NO |  |
| tenants | retirement_approved_by | 13 | uuid | YES | NO |  |
| tenants | created_at | 14 | timestamp with time zone | NO | NO | now() |
| tenants | updated_at | 15 | timestamp with time zone | NO | NO | now() |
| tenants | activated_at | 16 | timestamp with time zone | YES | NO |  |
| tenants | retired_at | 17 | timestamp with time zone | YES | NO |  |
| user_consents | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_consents | tenant_id | 2 | uuid | NO | NO |  |
| user_consents | user_id | 3 | uuid | NO | NO |  |
| user_consents | consent_type | 4 | text | NO | NO |  |
| user_consents | consent_given | 5 | boolean | NO | NO |  |
| user_consents | consent_text_hash | 6 | text | YES | NO |  |
| user_consents | ip_hash | 7 | text | YES | NO |  |
| user_consents | user_agent_hash | 8 | text | YES | NO |  |
| user_consents | granted_at | 9 | timestamp with time zone | NO | NO | now() |
| user_consents | revoked_at | 10 | timestamp with time zone | YES | NO |  |
| user_resumes | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_resumes | user_id | 2 | uuid | NO | NO |  |
| user_resumes | file_name | 3 | text | YES | NO |  |
| user_resumes | file_url | 4 | text | YES | NO |  |
| user_resumes | parsed_text | 5 | text | YES | NO |  |
| user_resumes | is_default | 6 | boolean | NO | NO | false |
| user_resumes | visibility | 7 | text | NO | NO | 'tenant'::text |
| user_resumes | created_at | 8 | timestamp with time zone | NO | NO | now() |
| user_resumes | updated_at | 9 | timestamp with time zone | NO | NO | now() |

