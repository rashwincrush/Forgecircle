# Phase 0.2c — Columns in `public`

*Generated: 2026-07-26T11:58:09.364521Z*

| Table | Column | Ordinal | Data Type | Nullable | Generated/Identity | Default |
| --- | --- | --- | --- | --- | --- | --- |
| _migration_staging | part | 1 | integer | NO | NO |  |
| _migration_staging | name | 2 | text | YES | NO |  |
| _migration_staging | content | 3 | text | YES | NO |  |
| account_deletion_requests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| account_deletion_requests | user_id | 2 | uuid | NO | NO | auth.uid() |
| account_deletion_requests | status | 3 | text | NO | NO | 'pending'::text |
| account_deletion_requests | reason | 4 | text | YES | NO |  |
| account_deletion_requests | requested_at | 5 | timestamp with time zone | YES | NO | now() |
| account_deletion_requests | completed_at | 6 | timestamp with time zone | YES | NO |  |
| account_deletion_requests | initiated_by | 7 | text | NO | NO | 'user_self'::text |
| account_deletion_requests | admin_id | 8 | uuid | YES | NO |  |
| account_deletion_requests | created_at | 9 | timestamp with time zone | YES | NO | now() |
| account_deletion_requests | updated_at | 10 | timestamp with time zone | YES | NO | now() |
| achievements | id | 1 | uuid | NO | NO | gen_random_uuid() |
| achievements | profile_id | 2 | uuid | YES | NO |  |
| achievements | title | 3 | text | NO | NO |  |
| achievements | description | 4 | text | YES | NO |  |
| achievements | year | 5 | integer | YES | NO |  |
| achievements | url | 6 | text | YES | NO |  |
| achievements | achievement_type | 7 | text | YES | NO |  |
| achievements | created_at | 8 | timestamp with time zone | YES | NO | now() |
| achievements | updated_at | 9 | timestamp with time zone | YES | NO | now() |
| activity_events | id | 1 | uuid | NO | NO | gen_random_uuid() |
| activity_events | actor_id | 2 | uuid | YES | NO |  |
| activity_events | actor_role | 3 | text | YES | NO |  |
| activity_events | category | 4 | USER-DEFINED | NO | NO |  |
| activity_events | action_code | 5 | text | NO | NO |  |
| activity_events | action_label | 6 | text | YES | NO |  |
| activity_events | entity_type | 7 | USER-DEFINED | NO | NO |  |
| activity_events | entity_id | 8 | uuid | YES | NO |  |
| activity_events | entity_name | 9 | text | YES | NO |  |
| activity_events | metadata | 10 | jsonb | YES | NO | '{}'::jsonb |
| activity_events | old_values | 11 | jsonb | YES | NO |  |
| activity_events | new_values | 12 | jsonb | YES | NO |  |
| activity_events | route | 13 | text | YES | NO |  |
| activity_events | source | 14 | text | YES | NO | 'backend'::text |
| activity_events | impact | 15 | jsonb | YES | NO |  |
| activity_events | ip_address | 16 | inet | YES | NO |  |
| activity_events | user_agent | 17 | text | YES | NO |  |
| activity_events | created_at | 18 | timestamp with time zone | NO | NO | now() |
| activity_events | idempotency_key | 19 | text | YES | NO |  |
| activity_events | tenant_id | 20 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| activity_events | scope_type | 21 | text | NO | NO | 'tenant'::text |
| activity_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| activity_log | description | 2 | text | NO | NO |  |
| activity_log | activity_type | 3 | text | NO | NO |  |
| activity_log | user_id | 4 | uuid | YES | NO |  |
| activity_log | created_at | 5 | timestamp with time zone | NO | NO | now() |
| activity_log | metadata | 6 | jsonb | YES | NO | '{}'::jsonb |
| activity_log | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| activity_logs | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| activity_logs | profile_id | 2 | uuid | YES | NO |  |
| activity_logs | action | 3 | text | NO | NO |  |
| activity_logs | entity_type | 4 | text | NO | NO |  |
| activity_logs | entity_id | 5 | text | NO | NO |  |
| activity_logs | details | 6 | jsonb | YES | NO |  |
| activity_logs | created_at | 7 | timestamp with time zone | YES | NO | now() |
| activity_logs | tenant_id | 8 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| admin_actions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| admin_actions | admin_id | 2 | uuid | YES | NO |  |
| admin_actions | action_type | 3 | text | NO | NO |  |
| admin_actions | target_type | 4 | text | NO | NO |  |
| admin_actions | target_id | 5 | uuid | YES | NO |  |
| admin_actions | description | 6 | text | YES | NO |  |
| admin_actions | metadata | 7 | jsonb | YES | NO | '{}'::jsonb |
| admin_actions | created_at | 8 | timestamp with time zone | YES | NO | now() |
| admin_actions | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| admin_actions | scope_type | 10 | text | NO | NO | 'tenant'::text |
| admin_analytics_audit_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| admin_analytics_audit_log | admin_id | 2 | uuid | NO | NO |  |
| admin_analytics_audit_log | function_name | 3 | text | NO | NO |  |
| admin_analytics_audit_log | parameters | 4 | jsonb | NO | NO |  |
| admin_analytics_audit_log | created_at | 5 | timestamp with time zone | NO | NO | now() |
| admin_analytics_audit_log | tenant_id | 6 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| admin_analytics_audit_log | scope_type | 7 | text | NO | NO | 'tenant'::text |
| admin_bell_notifications | id | 1 | uuid | YES | NO |  |
| admin_bell_notifications | recipient_id | 2 | uuid | YES | NO |  |
| admin_bell_notifications | type | 3 | text | YES | NO |  |
| admin_bell_notifications | title | 4 | text | YES | NO |  |
| admin_bell_notifications | message | 5 | text | YES | NO |  |
| admin_bell_notifications | link | 6 | text | YES | NO |  |
| admin_bell_notifications | metadata | 7 | jsonb | YES | NO |  |
| admin_bell_notifications | is_read | 8 | boolean | YES | NO |  |
| admin_bell_notifications | read_at | 9 | timestamp with time zone | YES | NO |  |
| admin_bell_notifications | created_at | 10 | timestamp with time zone | YES | NO |  |
| admin_bell_notifications | severity | 11 | text | YES | NO |  |
| admin_bell_notifications | entity_type | 12 | text | YES | NO |  |
| admin_bell_notifications | entity_id | 13 | text | YES | NO |  |
| admin_bell_notifications | action_required | 14 | boolean | YES | NO |  |
| admin_deletion_audit_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| admin_deletion_audit_log | actor_id | 2 | uuid | NO | NO |  |
| admin_deletion_audit_log | target_user_id | 3 | uuid | NO | NO |  |
| admin_deletion_audit_log | deletion_type | 4 | text | NO | NO |  |
| admin_deletion_audit_log | reason | 5 | text | YES | NO |  |
| admin_deletion_audit_log | context | 6 | jsonb | YES | NO |  |
| admin_deletion_audit_log | created_at | 7 | timestamp with time zone | NO | NO | now() |
| admin_deletion_audit_log | tenant_id | 8 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| admin_deletion_audit_log | scope_type | 9 | text | NO | NO | 'tenant'::text |
| admin_impersonation_sessions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| admin_impersonation_sessions | admin_id | 2 | uuid | NO | NO |  |
| admin_impersonation_sessions | target_user_id | 3 | uuid | NO | NO |  |
| admin_impersonation_sessions | session_token | 4 | text | YES | NO | encode(gen_random_bytes(32), 'hex'::text) |
| admin_impersonation_sessions | started_at | 5 | timestamp with time zone | YES | NO | now() |
| admin_impersonation_sessions | expires_at | 6 | timestamp with time zone | YES | NO | (now() + '02:00:00'::interval) |
| admin_impersonation_sessions | ended_at | 7 | timestamp with time zone | YES | NO |  |
| admin_impersonation_sessions | ip_address | 8 | text | YES | NO |  |
| admin_impersonation_sessions | user_agent | 9 | text | YES | NO |  |
| admin_impersonation_sessions | metadata | 10 | jsonb | YES | NO | '{}'::jsonb |
| admin_impersonation_sessions | tenant_id | 11 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| admin_impersonation_sessions | scope_type | 12 | text | NO | NO | 'tenant'::text |
| admin_invalid_degree_programs_audit | id | 1 | uuid | NO | NO |  |
| admin_invalid_degree_programs_audit | old_degree_program | 2 | text | YES | NO |  |
| admin_invalid_degree_programs_audit | snapshot_at | 3 | timestamp with time zone | YES | NO | now() |
| admin_narratives | id | 1 | uuid | NO | NO | gen_random_uuid() |
| admin_narratives | admin_id | 2 | uuid | YES | NO |  |
| admin_narratives | narrative_json | 3 | jsonb | YES | NO |  |
| admin_narratives | generated_at | 4 | timestamp with time zone | YES | NO | now() |
| admin_narratives | expires_at | 5 | timestamp with time zone | YES | NO |  |
| admin_narratives | college_id | 6 | uuid | YES | NO |  |
| admin_narratives | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| admin_notifications | id | 1 | uuid | NO | NO | gen_random_uuid() |
| admin_notifications | created_at | 2 | timestamp with time zone | NO | NO | now() |
| admin_notifications | notification_type | 3 | text | NO | NO | 'event_created'::text |
| admin_notifications | entity_type | 4 | text | NO | NO |  |
| admin_notifications | entity_id | 5 | uuid | YES | NO |  |
| admin_notifications | message | 6 | text | YES | NO |  |
| admin_notifications | created_by | 7 | uuid | YES | NO |  |
| admin_notifications | is_read | 8 | boolean | NO | NO | false |
| admin_notifications | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| admin_profiles_view | id | 1 | uuid | YES | NO |  |
| admin_profiles_view | full_name | 2 | text | YES | NO |  |
| admin_profiles_view | email | 3 | text | YES | NO |  |
| admin_profiles_view | phone | 4 | text | YES | NO |  |
| admin_profiles_view | phone_number | 5 | text | YES | NO |  |
| admin_profiles_view | current_job_title | 6 | text | YES | NO |  |
| admin_profiles_view | company_name | 7 | text | YES | NO |  |
| admin_profiles_view | location | 8 | text | YES | NO |  |
| admin_user_logins | id | 1 | uuid | YES | NO |  |
| admin_user_logins | first_name | 2 | text | YES | NO |  |
| admin_user_logins | last_name | 3 | text | YES | NO |  |
| admin_user_logins | last_sign_in_at | 4 | timestamp with time zone | YES | NO |  |
| ai_rate_limit_windows | bucket_key | 1 | text | NO | NO |  |
| ai_rate_limit_windows | feature | 2 | text | NO | NO |  |
| ai_rate_limit_windows | user_id | 3 | text | NO | NO |  |
| ai_rate_limit_windows | window_start | 4 | timestamp with time zone | NO | NO |  |
| ai_rate_limit_windows | count | 5 | integer | NO | NO | 1 |
| ai_rate_limit_windows | created_at | 6 | timestamp with time zone | NO | NO | now() |
| ai_usage_logs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| ai_usage_logs | user_id | 2 | uuid | YES | NO |  |
| ai_usage_logs | feature | 3 | text | NO | NO |  |
| ai_usage_logs | action | 4 | text | YES | NO |  |
| ai_usage_logs | model_used | 5 | text | YES | NO |  |
| ai_usage_logs | status | 6 | text | YES | NO | 'success'::text |
| ai_usage_logs | input_length | 7 | integer | YES | NO |  |
| ai_usage_logs | output_summary | 8 | text | YES | NO |  |
| ai_usage_logs | metadata | 9 | jsonb | YES | NO | '{}'::jsonb |
| ai_usage_logs | error_message | 10 | text | YES | NO |  |
| ai_usage_logs | created_at | 11 | timestamp with time zone | YES | NO | now() |
| ai_usage_logs | college_id | 12 | uuid | YES | NO |  |
| ai_usage_logs | input_tokens | 13 | integer | YES | NO |  |
| ai_usage_logs | output_tokens | 14 | integer | YES | NO |  |
| ai_usage_logs | tenant_id | 15 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| alert_transition_suggestions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| alert_transition_suggestions | user_id | 2 | uuid | NO | NO |  |
| alert_transition_suggestions | alert_id | 3 | uuid | NO | NO |  |
| alert_transition_suggestions | current_keywords | 4 | ARRAY | YES | NO | '{}'::text[] |
| alert_transition_suggestions | current_experience_level | 5 | text | YES | NO |  |
| alert_transition_suggestions | current_min_salary | 6 | numeric | YES | NO |  |
| alert_transition_suggestions | current_max_salary | 7 | numeric | YES | NO |  |
| alert_transition_suggestions | suggested_keywords | 8 | ARRAY | YES | NO | '{}'::text[] |
| alert_transition_suggestions | suggested_experience_level | 9 | text | NO | NO |  |
| alert_transition_suggestions | suggested_min_salary | 10 | numeric | NO | NO |  |
| alert_transition_suggestions | suggested_max_salary | 11 | numeric | NO | NO |  |
| alert_transition_suggestions | reasoning | 12 | text | YES | NO |  |
| alert_transition_suggestions | status | 13 | text | NO | NO | 'pending'::text |
| alert_transition_suggestions | created_at | 14 | timestamp with time zone | YES | NO | now() |
| alert_transition_suggestions | responded_at | 15 | timestamp with time zone | YES | NO |  |
| alumni_directory_public | id | 1 | uuid | YES | NO |  |
| alumni_directory_public | first_name | 2 | text | YES | NO |  |
| alumni_directory_public | last_name | 3 | text | YES | NO |  |
| alumni_directory_public | full_name | 4 | text | YES | NO |  |
| alumni_directory_public | avatar_url | 5 | text | YES | NO |  |
| alumni_directory_public | graduation_year | 6 | integer | YES | NO |  |
| alumni_directory_public | degree_program | 7 | text | YES | NO |  |
| alumni_directory_public | department | 8 | text | YES | NO |  |
| alumni_directory_public | current_job_title | 9 | text | YES | NO |  |
| alumni_directory_public | company_name | 10 | text | YES | NO |  |
| alumni_directory_public | location | 11 | text | YES | NO |  |
| alumni_directory_public | location_city | 12 | text | YES | NO |  |
| alumni_directory_public | location_country | 13 | text | YES | NO |  |
| alumni_directory_public | role | 14 | USER-DEFINED | YES | NO |  |
| alumni_directory_public | bio | 15 | text | YES | NO |  |
| alumni_directory_public | about | 16 | text | YES | NO |  |
| alumni_directory_public | headline | 17 | text | YES | NO |  |
| alumni_directory_public | linkedin_url | 18 | text | YES | NO |  |
| alumni_directory_public | twitter_url | 19 | text | YES | NO |  |
| alumni_directory_public | website_url | 20 | text | YES | NO |  |
| alumni_directory_public | achievements | 21 | jsonb | YES | NO |  |
| alumni_directory_public | interests | 22 | jsonb | YES | NO |  |
| alumni_directory_public | skills | 23 | jsonb | YES | NO |  |
| alumni_directory_public | social_links | 24 | jsonb | YES | NO |  |
| alumni_directory_public | languages | 25 | ARRAY | YES | NO |  |
| alumni_directory_public | batch_year | 26 | integer | YES | NO |  |
| alumni_directory_public | batch | 27 | text | YES | NO |  |
| alumni_directory_public | is_mentor | 28 | boolean | YES | NO |  |
| alumni_directory_public | is_available_for_mentorship | 29 | boolean | YES | NO |  |
| alumni_directory_public | mentor_topics | 30 | ARRAY | YES | NO |  |
| alumni_directory_public | mentorship_topics | 31 | ARRAY | YES | NO |  |
| alumni_directory_public | is_verified | 32 | boolean | YES | NO |  |
| alumni_directory_public | verified | 33 | boolean | YES | NO |  |
| alumni_directory_public | verified_at | 34 | timestamp with time zone | YES | NO |  |
| alumni_directory_public | created_at | 35 | timestamp with time zone | YES | NO |  |
| alumni_directory_public | updated_at | 36 | timestamp with time zone | YES | NO |  |
| alumni_directory_public | last_seen | 37 | timestamp with time zone | YES | NO |  |
| alumni_directory_public | is_online | 38 | boolean | YES | NO |  |
| alumni_directory_public | privacy_level | 39 | text | YES | NO |  |
| alumni_directory_public | plan | 40 | text | YES | NO |  |
| alumni_giving_audit_events | id | 1 | uuid | NO | NO | gen_random_uuid() |
| alumni_giving_audit_events | giving_item_id | 2 | uuid | YES | NO |  |
| alumni_giving_audit_events | contribution_id | 3 | uuid | YES | NO |  |
| alumni_giving_audit_events | actor_id | 4 | uuid | NO | NO |  |
| alumni_giving_audit_events | actor_role | 5 | text | YES | NO |  |
| alumni_giving_audit_events | action_code | 6 | text | NO | NO |  |
| alumni_giving_audit_events | action_label | 7 | text | NO | NO |  |
| alumni_giving_audit_events | old_values | 8 | jsonb | YES | NO |  |
| alumni_giving_audit_events | new_values | 9 | jsonb | YES | NO |  |
| alumni_giving_audit_events | metadata | 10 | jsonb | YES | NO |  |
| alumni_giving_audit_events | source | 11 | text | NO | NO | 'rpc'::text |
| alumni_giving_audit_events | created_at | 12 | timestamp with time zone | NO | NO | now() |
| alumni_giving_contributions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| alumni_giving_contributions | giving_item_id | 2 | uuid | NO | NO |  |
| alumni_giving_contributions | contributor_id | 3 | uuid | NO | NO |  |
| alumni_giving_contributions | amount | 4 | numeric | NO | NO |  |
| alumni_giving_contributions | currency | 5 | text | NO | NO | 'INR'::text |
| alumni_giving_contributions | status | 6 | USER-DEFINED | NO | NO | 'pending'::alumni_giving_contribution_status |
| alumni_giving_contributions | is_anonymous | 7 | boolean | NO | NO | false |
| alumni_giving_contributions | contributor_note | 8 | text | YES | NO |  |
| alumni_giving_contributions | proof_reference | 9 | text | YES | NO |  |
| alumni_giving_contributions | proof_upload_url | 10 | text | YES | NO |  |
| alumni_giving_contributions | submitted_at | 11 | timestamp with time zone | YES | NO |  |
| alumni_giving_contributions | verified_by | 12 | uuid | YES | NO |  |
| alumni_giving_contributions | verified_at | 13 | timestamp with time zone | YES | NO |  |
| alumni_giving_contributions | verification_notes | 14 | text | YES | NO |  |
| alumni_giving_contributions | created_at | 15 | timestamp with time zone | NO | NO | now() |
| alumni_giving_contributions | updated_at | 16 | timestamp with time zone | NO | NO | now() |
| alumni_giving_contributions | legacy_source_type | 17 | text | YES | NO |  |
| alumni_giving_contributions | legacy_source_id | 18 | uuid | YES | NO |  |
| alumni_giving_item_links | id | 1 | uuid | NO | NO | gen_random_uuid() |
| alumni_giving_item_links | giving_item_id | 2 | uuid | NO | NO |  |
| alumni_giving_item_links | link_type | 3 | USER-DEFINED | NO | NO |  |
| alumni_giving_item_links | linked_entity_id | 4 | uuid | NO | NO |  |
| alumni_giving_item_links | is_primary | 5 | boolean | NO | NO | false |
| alumni_giving_item_links | display_context | 6 | text | NO | NO | 'full'::text |
| alumni_giving_item_links | created_at | 7 | timestamp with time zone | NO | NO | now() |
| alumni_giving_items | id | 1 | uuid | NO | NO | gen_random_uuid() |
| alumni_giving_items | title | 2 | text | NO | NO |  |
| alumni_giving_items | description | 3 | text | YES | NO |  |
| alumni_giving_items | purpose_type | 4 | USER-DEFINED | NO | NO | 'institution_general'::alumni_giving_item_purpose_type |
| alumni_giving_items | goal_amount | 5 | numeric | YES | NO |  |
| alumni_giving_items | currency | 6 | text | NO | NO | 'INR'::text |
| alumni_giving_items | payment_mode | 7 | USER-DEFINED | NO | NO | 'none'::alumni_giving_payment_mode |
| alumni_giving_items | manual_instructions | 8 | text | YES | NO |  |
| alumni_giving_items | reference_label | 9 | text | YES | NO | 'Transaction Reference / UTR'::text |
| alumni_giving_items | requires_proof | 10 | boolean | NO | NO | true |
| alumni_giving_items | is_refundable | 11 | boolean | NO | NO | false |
| alumni_giving_items | refund_policy | 12 | text | YES | NO |  |
| alumni_giving_items | allow_anonymous | 13 | boolean | NO | NO | false |
| alumni_giving_items | allow_students | 14 | boolean | NO | NO | false |
| alumni_giving_items | allow_employers | 15 | boolean | NO | NO | false |
| alumni_giving_items | compliance_disclaimer | 16 | text | YES | NO |  |
| alumni_giving_items | status | 17 | USER-DEFINED | NO | NO | 'draft'::alumni_giving_item_status |
| alumni_giving_items | starts_at | 18 | timestamp with time zone | YES | NO |  |
| alumni_giving_items | ends_at | 19 | timestamp with time zone | YES | NO |  |
| alumni_giving_items | created_by | 20 | uuid | NO | NO |  |
| alumni_giving_items | reviewed_by | 21 | uuid | YES | NO |  |
| alumni_giving_items | reviewed_at | 22 | timestamp with time zone | YES | NO |  |
| alumni_giving_items | review_notes | 23 | text | YES | NO |  |
| alumni_giving_items | created_at | 24 | timestamp with time zone | NO | NO | now() |
| alumni_giving_items | updated_at | 25 | timestamp with time zone | NO | NO | now() |
| alumni_giving_items | legacy_source_type | 26 | text | YES | NO |  |
| alumni_giving_items | legacy_source_id | 27 | uuid | YES | NO |  |
| alumni_giving_items | tenant_id | 28 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| alumni_referrals | id | 1 | uuid | NO | NO | gen_random_uuid() |
| alumni_referrals | job_id | 2 | uuid | NO | NO |  |
| alumni_referrals | shared_by_profile_id | 3 | uuid | NO | NO |  |
| alumni_referrals | applicant_id | 4 | uuid | YES | NO |  |
| alumni_referrals | job_application_id | 5 | uuid | YES | NO |  |
| alumni_referrals | converted_to_application_at | 6 | timestamp with time zone | YES | NO |  |
| alumni_referrals | converted_to_offer_at | 7 | timestamp with time zone | YES | NO |  |
| alumni_referrals | outcome_status | 8 | text | YES | NO | 'pending'::text |
| alumni_referrals | created_at | 9 | timestamp with time zone | NO | NO | now() |
| alumni_referrals | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| api_versions | id | 1 | integer | NO | NO | nextval('api_versions_id_seq'::regclass) |
| api_versions | version | 2 | text | NO | NO |  |
| api_versions | status | 3 | text | NO | NO | 'active'::text |
| api_versions | released_at | 4 | timestamp with time zone | NO | NO | now() |
| api_versions | deprecated_at | 5 | timestamp with time zone | YES | NO |  |
| api_versions | retired_at | 6 | timestamp with time zone | YES | NO |  |
| api_versions | notes | 7 | text | YES | NO |  |
| api_versions | created_at | 8 | timestamp with time zone | NO | NO | now() |
| application_insights | id | 1 | uuid | NO | NO | gen_random_uuid() |
| application_insights | application_id | 2 | uuid | NO | NO |  |
| application_insights | user_id | 3 | uuid | NO | NO |  |
| application_insights | gap_analysis | 4 | text | NO | NO |  |
| application_insights | next_steps | 5 | ARRAY | NO | NO | '{}'::text[] |
| application_insights | similar_roles | 6 | ARRAY | NO | NO | '{}'::text[] |
| application_insights | created_at | 7 | timestamp with time zone | YES | NO | now() |
| auth_config | id | 1 | uuid | NO | NO | gen_random_uuid() |
| auth_config | key | 2 | text | NO | NO |  |
| auth_config | value | 3 | text | YES | NO |  |
| auth_config | description | 4 | text | YES | NO |  |
| auth_config | updated_at | 5 | timestamp with time zone | YES | NO | now() |
| auth_deletion_queue | user_id | 1 | uuid | NO | NO |  |
| auth_deletion_queue | requested_by | 2 | uuid | NO | NO |  |
| auth_deletion_queue | requested_at | 3 | timestamp with time zone | NO | NO | now() |
| auth_deletion_queue | processed_at | 4 | timestamp with time zone | YES | NO |  |
| auth_deletion_queue | error_message | 5 | text | YES | NO |  |
| avatar_oauth_backup | id | 1 | uuid | NO | NO |  |
| avatar_oauth_backup | email | 2 | text | YES | NO |  |
| avatar_oauth_backup | first_name | 3 | text | YES | NO |  |
| avatar_oauth_backup | last_name | 4 | text | YES | NO |  |
| avatar_oauth_backup | full_name | 5 | text | YES | NO |  |
| avatar_oauth_backup | avatar_url | 6 | text | YES | NO |  |
| avatar_oauth_backup | graduation_year | 7 | integer | YES | NO |  |
| avatar_oauth_backup | degree | 8 | text | YES | NO |  |
| avatar_oauth_backup | major | 9 | text | YES | NO |  |
| avatar_oauth_backup | current_company | 10 | text | YES | NO |  |
| avatar_oauth_backup | current_position | 11 | text | YES | NO |  |
| avatar_oauth_backup | location | 12 | text | YES | NO |  |
| avatar_oauth_backup | bio | 13 | text | YES | NO |  |
| avatar_oauth_backup | linkedin_url | 14 | text | YES | NO |  |
| avatar_oauth_backup | twitter_url | 15 | text | YES | NO |  |
| avatar_oauth_backup | website_url | 16 | text | YES | NO |  |
| avatar_oauth_backup | is_verified | 17 | boolean | YES | NO |  |
| avatar_oauth_backup | is_mentor | 18 | boolean | YES | NO |  |
| avatar_oauth_backup | created_at | 19 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | updated_at | 20 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | mentor_availability | 21 | text | YES | NO |  |
| avatar_oauth_backup | mentor_topics | 22 | ARRAY | YES | NO |  |
| avatar_oauth_backup | mentor_status | 23 | text | YES | NO |  |
| avatar_oauth_backup | mentee_status | 24 | text | YES | NO |  |
| avatar_oauth_backup | alumni_verification_status | 25 | text | YES | NO |  |
| avatar_oauth_backup | verification_document_url | 26 | text | YES | NO |  |
| avatar_oauth_backup | verification_notes | 27 | text | YES | NO |  |
| avatar_oauth_backup | verification_reviewed_by | 28 | uuid | YES | NO |  |
| avatar_oauth_backup | verification_reviewed_at | 29 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | department | 30 | text | YES | NO |  |
| avatar_oauth_backup | phone | 31 | text | YES | NO |  |
| avatar_oauth_backup | github_url | 32 | text | YES | NO |  |
| avatar_oauth_backup | skills | 33 | jsonb | YES | NO |  |
| avatar_oauth_backup | account_type | 34 | text | YES | NO |  |
| avatar_oauth_backup | student_id | 35 | text | YES | NO |  |
| avatar_oauth_backup | is_employer | 36 | boolean | YES | NO |  |
| avatar_oauth_backup | company_name | 37 | text | YES | NO |  |
| avatar_oauth_backup | company_website | 38 | text | YES | NO |  |
| avatar_oauth_backup | industry | 39 | text | YES | NO |  |
| avatar_oauth_backup | phone_number | 40 | text | YES | NO |  |
| avatar_oauth_backup | is_admin | 41 | boolean | YES | NO |  |
| avatar_oauth_backup | role | 42 | USER-DEFINED | YES | NO |  |
| avatar_oauth_backup | job_title | 43 | text | YES | NO |  |
| avatar_oauth_backup | years_experience | 44 | integer | YES | NO |  |
| avatar_oauth_backup | current_location | 45 | text | YES | NO |  |
| avatar_oauth_backup | degree_program | 46 | text | YES | NO |  |
| avatar_oauth_backup | current_job_title | 47 | text | YES | NO |  |
| avatar_oauth_backup | major_specialization | 48 | text | YES | NO |  |
| avatar_oauth_backup | biography | 49 | text | YES | NO |  |
| avatar_oauth_backup | privacy_level | 50 | text | YES | NO |  |
| avatar_oauth_backup | is_online | 51 | boolean | YES | NO |  |
| avatar_oauth_backup | last_seen | 52 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | username | 53 | text | YES | NO |  |
| avatar_oauth_backup | about | 54 | text | YES | NO |  |
| avatar_oauth_backup | headline | 55 | text | YES | NO |  |
| avatar_oauth_backup | company | 56 | text | YES | NO |  |
| avatar_oauth_backup | experience | 57 | text | YES | NO |  |
| avatar_oauth_backup | specialization | 58 | text | YES | NO |  |
| avatar_oauth_backup | achievements | 59 | jsonb | YES | NO |  |
| avatar_oauth_backup | interests | 60 | jsonb | YES | NO |  |
| avatar_oauth_backup | languages | 61 | ARRAY | YES | NO |  |
| avatar_oauth_backup | social_links | 62 | jsonb | YES | NO |  |
| avatar_oauth_backup | verified | 63 | boolean | YES | NO |  |
| avatar_oauth_backup | batch_year | 64 | integer | YES | NO |  |
| avatar_oauth_backup | resume_url | 65 | text | YES | NO |  |
| avatar_oauth_backup | wants_job_alerts | 66 | boolean | YES | NO |  |
| avatar_oauth_backup | website | 67 | text | YES | NO |  |
| avatar_oauth_backup | is_available_for_mentorship | 68 | boolean | YES | NO |  |
| avatar_oauth_backup | mentorship_topics | 69 | ARRAY | YES | NO |  |
| avatar_oauth_backup | date_of_birth | 70 | date | YES | NO |  |
| avatar_oauth_backup | company_location | 71 | text | YES | NO |  |
| avatar_oauth_backup | primary_role | 72 | text | YES | NO |  |
| avatar_oauth_backup | batch | 73 | text | YES | NO |  |
| avatar_oauth_backup | is_profile_complete | 74 | boolean | YES | NO |  |
| avatar_oauth_backup | show_in_directory | 75 | boolean | YES | NO |  |
| avatar_oauth_backup | privacy_settings | 76 | jsonb | YES | NO |  |
| avatar_oauth_backup | rejection_comment | 77 | text | YES | NO |  |
| avatar_oauth_backup | rejected_by | 78 | uuid | YES | NO |  |
| avatar_oauth_backup | rejection_date | 79 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | admin_notes | 80 | text | YES | NO |  |
| avatar_oauth_backup | clarification_comment | 81 | text | YES | NO |  |
| avatar_oauth_backup | rejection_reason | 82 | text | YES | NO |  |
| avatar_oauth_backup | is_deleted | 83 | boolean | YES | NO |  |
| avatar_oauth_backup | deleted_at | 84 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | deleted_by | 85 | uuid | YES | NO |  |
| avatar_oauth_backup | is_approved | 86 | boolean | YES | NO |  |
| avatar_oauth_backup | verified_at | 87 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | degree_code | 88 | text | YES | NO |  |
| avatar_oauth_backup | education | 89 | jsonb | YES | NO |  |
| avatar_oauth_backup | work_experience | 90 | jsonb | YES | NO |  |
| avatar_oauth_backup | positions | 91 | jsonb | YES | NO |  |
| avatar_oauth_backup | profession | 92 | text | YES | NO |  |
| avatar_oauth_backup | location_city | 93 | text | YES | NO |  |
| avatar_oauth_backup | location_country | 94 | text | YES | NO |  |
| avatar_oauth_backup | company_size | 95 | text | YES | NO |  |
| avatar_oauth_backup | approval_status | 96 | USER-DEFINED | YES | NO |  |
| avatar_oauth_backup | is_hidden | 97 | boolean | YES | NO |  |
| avatar_oauth_backup | visibility | 98 | text | YES | NO |  |
| avatar_oauth_backup | extra | 99 | jsonb | YES | NO |  |
| avatar_oauth_backup | is_active | 100 | boolean | YES | NO |  |
| avatar_oauth_backup | verified_by | 101 | uuid | YES | NO |  |
| avatar_oauth_backup | approved_at | 102 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | approval_reason | 103 | text | YES | NO |  |
| avatar_oauth_backup | department_id | 104 | uuid | YES | NO |  |
| avatar_oauth_backup | avatar_path | 105 | text | YES | NO |  |
| avatar_oauth_backup | expected_graduation_year | 106 | integer | YES | NO |  |
| avatar_oauth_backup | approval_reviewed_by | 107 | uuid | YES | NO |  |
| avatar_oauth_backup | approval_reviewed_at | 108 | timestamp with time zone | YES | NO |  |
| avatar_oauth_backup | avatar_source | 109 | text | YES | NO |  |
| avatar_oauth_backup | avatar_storage_bucket | 110 | text | YES | NO |  |
| avatar_upload_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| avatar_upload_log | user_id | 2 | uuid | NO | NO |  |
| avatar_upload_log | uploaded_at | 3 | timestamp with time zone | NO | NO | now() |
| basic_event_metrics | id | 1 | uuid | YES | NO |  |
| basic_event_metrics | title | 2 | text | YES | NO |  |
| basic_event_metrics | start_date | 3 | timestamp with time zone | YES | NO |  |
| basic_event_metrics | end_date | 4 | timestamp with time zone | YES | NO |  |
| basic_event_metrics | total_attendees | 5 | bigint | YES | NO |  |
| bell_notifications | id | 1 | uuid | YES | NO |  |
| bell_notifications | recipient_id | 2 | uuid | YES | NO |  |
| bell_notifications | type | 3 | text | YES | NO |  |
| bell_notifications | title | 4 | text | YES | NO |  |
| bell_notifications | message | 5 | text | YES | NO |  |
| bell_notifications | link | 6 | text | YES | NO |  |
| bell_notifications | metadata | 7 | jsonb | YES | NO |  |
| bell_notifications | is_read | 8 | boolean | YES | NO |  |
| bell_notifications | read_at | 9 | timestamp with time zone | YES | NO |  |
| bell_notifications | created_at | 10 | timestamp with time zone | YES | NO |  |
| blocked_user_actions_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| blocked_user_actions_log | user_id | 2 | uuid | NO | NO |  |
| blocked_user_actions_log | action_type | 3 | text | NO | NO |  |
| blocked_user_actions_log | performed_by | 4 | uuid | NO | NO |  |
| blocked_user_actions_log | actions_taken | 5 | jsonb | NO | NO |  |
| blocked_user_actions_log | performed_at | 6 | timestamp with time zone | YES | NO | now() |
| calendar_consent_audit | id | 1 | uuid | NO | NO | gen_random_uuid() |
| calendar_consent_audit | user_id | 2 | uuid | NO | NO |  |
| calendar_consent_audit | action | 3 | text | NO | NO |  |
| calendar_consent_audit | old_calendar_sync_enabled | 4 | boolean | YES | NO |  |
| calendar_consent_audit | new_calendar_sync_enabled | 5 | boolean | YES | NO |  |
| calendar_consent_audit | old_calendar_sync_provider | 6 | text | YES | NO |  |
| calendar_consent_audit | new_calendar_sync_provider | 7 | text | YES | NO |  |
| calendar_consent_audit | ip_address | 8 | text | YES | NO |  |
| calendar_consent_audit | user_agent | 9 | text | YES | NO |  |
| calendar_consent_audit | created_at | 10 | timestamp with time zone | YES | NO | now() |
| campaign_contributions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| campaign_contributions | campaign_id | 2 | uuid | NO | NO |  |
| campaign_contributions | contributor_id | 3 | uuid | NO | NO |  |
| campaign_contributions | amount | 4 | numeric | NO | NO |  |
| campaign_contributions | currency | 5 | text | NO | NO | 'INR'::text |
| campaign_contributions | status | 6 | USER-DEFINED | YES | NO | 'pending'::contribution_status |
| campaign_contributions | is_anonymous | 7 | boolean | YES | NO | false |
| campaign_contributions | donor_note | 8 | text | YES | NO |  |
| campaign_contributions | proof_reference | 9 | text | YES | NO |  |
| campaign_contributions | proof_upload_url | 10 | text | YES | NO |  |
| campaign_contributions | submitted_at | 11 | timestamp with time zone | YES | NO |  |
| campaign_contributions | verified_by | 12 | uuid | YES | NO |  |
| campaign_contributions | verified_at | 13 | timestamp with time zone | YES | NO |  |
| campaign_contributions | verification_notes | 14 | text | YES | NO |  |
| campaign_contributions | created_at | 15 | timestamp with time zone | YES | NO | now() |
| campaign_contributions | updated_at | 16 | timestamp with time zone | YES | NO | now() |
| clarification_requests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| clarification_requests | user_id | 2 | uuid | YES | NO |  |
| clarification_requests | comment | 3 | text | YES | NO |  |
| clarification_requests | created_at | 4 | timestamp with time zone | YES | NO | now() |
| companies | id | 1 | uuid | NO | NO | gen_random_uuid() |
| companies | name | 2 | text | NO | NO |  |
| companies | logo_url | 3 | text | YES | NO |  |
| companies | created_at | 4 | timestamp with time zone | NO | NO | now() |
| companies | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| companies | created_by | 6 | uuid | YES | NO |  |
| companies | is_deleted | 7 | boolean | NO | NO | false |
| companies | is_public | 8 | boolean | NO | NO | true |
| companies | industry | 9 | text | YES | NO |  |
| companies | website | 10 | text | YES | NO |  |
| companies | linkedin_url | 11 | text | YES | NO |  |
| companies | location | 12 | text | YES | NO |  |
| companies | verification_status | 13 | text | YES | NO | 'pending'::text |
| companies | relationship_status | 14 | text | YES | NO | 'prospect'::text |
| companies | placement_owner_id | 15 | uuid | YES | NO |  |
| companies | notes | 16 | text | YES | NO |  |
| companies | tenant_id | 17 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| company_team_members | id | 1 | uuid | NO | NO | gen_random_uuid() |
| company_team_members | company_id | 2 | uuid | NO | NO |  |
| company_team_members | user_id | 3 | uuid | NO | NO |  |
| company_team_members | role | 4 | text | NO | NO | 'member'::text |
| company_team_members | permissions | 5 | jsonb | YES | NO | '{"edit_jobs": false, "view_jobs": true, "view_applications": true, "manage_applications": false}'::jsonb |
| company_team_members | invited_by | 6 | uuid | YES | NO |  |
| company_team_members | invited_at | 7 | timestamp with time zone | YES | NO | now() |
| company_team_members | joined_at | 8 | timestamp with time zone | YES | NO |  |
| company_team_members | is_active | 9 | boolean | YES | NO | true |
| company_team_members | created_at | 10 | timestamp with time zone | YES | NO | now() |
| company_team_members | updated_at | 11 | timestamp with time zone | YES | NO | now() |
| connections | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| connections | requester_id | 2 | uuid | YES | NO |  |
| connections | recipient_id | 3 | uuid | YES | NO |  |
| connections | status | 4 | text | YES | NO | 'pending'::text |
| connections | created_at | 5 | timestamp with time zone | YES | NO | now() |
| connections | updated_at | 6 | timestamp with time zone | YES | NO | now() |
| connections | addressee_id | 7 | uuid | YES | NO |  |
| connections | version | 8 | integer | YES | NO | 1 |
| connections | e2e_run_id | 9 | text | YES | NO |  |
| consent_versions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| consent_versions | policy_type | 2 | text | NO | NO |  |
| consent_versions | version | 3 | text | NO | NO |  |
| consent_versions | published_at | 4 | timestamp with time zone | NO | NO | now() |
| consent_versions | is_active | 5 | boolean | NO | NO | true |
| consent_versions | summary | 6 | text | YES | NO |  |
| consent_versions | created_at | 7 | timestamp with time zone | NO | NO | now() |
| consent_versions | retention_until | 8 | timestamp with time zone | YES | NO |  |
| contact_submissions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| contact_submissions | name | 2 | text | NO | NO |  |
| contact_submissions | email | 3 | text | NO | NO |  |
| contact_submissions | role | 4 | text | YES | NO |  |
| contact_submissions | subject | 5 | text | NO | NO |  |
| contact_submissions | message | 6 | text | NO | NO |  |
| contact_submissions | status | 7 | text | NO | NO | 'new'::text |
| contact_submissions | created_at | 8 | timestamp with time zone | NO | NO | now() |
| contact_submissions | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| content_approvals | id | 1 | bigint | NO | YES |  |
| content_approvals | created_at | 2 | timestamp with time zone | YES | NO | now() |
| content_approvals | content_type | 3 | text | NO | NO |  |
| content_approvals | content_data | 4 | jsonb | YES | NO |  |
| content_approvals | creator_id | 5 | uuid | NO | NO |  |
| content_approvals | reviewer_id | 6 | uuid | YES | NO |  |
| content_approvals | status | 7 | text | NO | NO | 'pending'::text |
| content_approvals | reviewed_at | 8 | timestamp with time zone | YES | NO |  |
| content_approvals | rejection_reason | 9 | text | YES | NO |  |
| content_approvals | tenant_id | 10 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| conversation_members | conversation_id | 1 | uuid | NO | NO |  |
| conversation_members | user_id | 2 | uuid | NO | NO |  |
| conversation_members | joined_at | 3 | timestamp with time zone | YES | NO | now() |
| conversation_participants | conversation_id | 1 | uuid | NO | NO |  |
| conversation_participants | user_id | 2 | uuid | NO | NO |  |
| conversation_participants | joined_at | 3 | timestamp with time zone | NO | NO | now() |
| conversations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| conversations | created_at | 2 | timestamp with time zone | NO | NO | now() |
| conversations | updated_at | 3 | timestamp with time zone | NO | NO | now() |
| conversations | last_message_at | 4 | timestamp with time zone | YES | NO | now() |
| conversations | participant_1 | 5 | uuid | YES | NO |  |
| conversations | participant_2 | 6 | uuid | YES | NO |  |
| conversations | mentorship_relationship_id | 7 | uuid | YES | NO |  |
| conversations | tenant_id | 8 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| cookie_consent_logs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| cookie_consent_logs | user_id | 2 | uuid | YES | NO |  |
| cookie_consent_logs | anonymous_session_id | 3 | text | YES | NO |  |
| cookie_consent_logs | consent_version | 4 | text | NO | NO |  |
| cookie_consent_logs | policy_version | 5 | text | NO | NO |  |
| cookie_consent_logs | categories_accepted | 6 | ARRAY | NO | NO | '{}'::text[] |
| cookie_consent_logs | categories_rejected | 7 | ARRAY | NO | NO | '{}'::text[] |
| cookie_consent_logs | source_page | 8 | text | YES | NO |  |
| cookie_consent_logs | ip_address_hash | 9 | text | YES | NO |  |
| cookie_consent_logs | user_agent_hash | 10 | text | YES | NO |  |
| cookie_consent_logs | created_at | 11 | timestamp with time zone | NO | NO | now() |
| cron_execution_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| cron_execution_log | job_name | 2 | text | NO | NO |  |
| cron_execution_log | started_at | 3 | timestamp with time zone | NO | NO | now() |
| cron_execution_log | finished_at | 4 | timestamp with time zone | YES | NO |  |
| cron_execution_log | status | 5 | text | NO | NO |  |
| cron_execution_log | error_message | 6 | text | YES | NO |  |
| cron_execution_log | rows_affected | 7 | jsonb | YES | NO | '{}'::jsonb |
| cron_execution_log | created_at | 8 | timestamp with time zone | NO | NO | now() |
| csv_import_history | id | 1 | uuid | NO | NO | gen_random_uuid() |
| csv_import_history | created_at | 2 | timestamp with time zone | NO | NO | now() |
| csv_import_history | updated_at | 3 | timestamp with time zone | NO | NO | now() |
| csv_import_history | user_id | 4 | uuid | NO | NO |  |
| csv_import_history | filename | 5 | text | NO | NO |  |
| csv_import_history | record_count | 6 | integer | YES | NO |  |
| csv_import_history | status | 7 | text | NO | NO | 'pending'::text |
| csv_import_history | target_table | 8 | text | NO | NO |  |
| csv_import_history | error_details | 9 | text | YES | NO |  |
| csv_import_history | mapping_config | 10 | jsonb | YES | NO |  |
| csv_import_history | action_type | 11 | text | YES | NO |  |
| csv_import_history | validation_mode | 12 | text | YES | NO | 'strict'::text |
| csv_import_history | duplicate_strategy | 13 | text | YES | NO | 'skip'::text |
| csv_import_history | validation_summary | 14 | jsonb | YES | NO | '{}'::jsonb |
| csv_import_history | tenant_id | 15 | uuid | NO | NO |  |
| csv_import_history | batch_id | 16 | uuid | YES | NO |  |
| dashboard_preferences | user_id | 1 | uuid | NO | NO |  |
| dashboard_preferences | layout_json | 2 | jsonb | NO | NO | '{}'::jsonb |
| dashboard_preferences | created_at | 3 | timestamp with time zone | NO | NO | now() |
| dashboard_preferences | updated_at | 4 | timestamp with time zone | NO | NO | now() |
| dashboard_rate_limits | user_id | 1 | uuid | NO | NO |  |
| dashboard_rate_limits | rpc_name | 2 | text | NO | NO |  |
| dashboard_rate_limits | call_count | 3 | integer | NO | NO | 0 |
| dashboard_rate_limits | window_start | 4 | timestamp with time zone | NO | NO | now() |
| dashboard_rate_limits | created_at | 5 | timestamp with time zone | NO | NO | now() |
| dashboard_rate_limits | updated_at | 6 | timestamp with time zone | NO | NO | now() |
| data_subject_requests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| data_subject_requests | user_id | 2 | uuid | NO | NO |  |
| data_subject_requests | request_type | 3 | text | NO | NO |  |
| data_subject_requests | status | 4 | text | NO | NO | 'pending'::text |
| data_subject_requests | details | 5 | text | YES | NO |  |
| data_subject_requests | admin_notes | 6 | text | YES | NO |  |
| data_subject_requests | completed_at | 7 | timestamp with time zone | YES | NO |  |
| data_subject_requests | created_at | 8 | timestamp with time zone | NO | NO | now() |
| data_subject_requests | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| data_subject_requests | grievance_deadline | 10 | timestamp with time zone | YES | NO |  |
| data_subject_requests | grievance_status | 11 | text | YES | NO | 'pending'::text |
| data_subject_requests | grievance_resolved_at | 12 | timestamp with time zone | YES | NO |  |
| data_subject_requests | nomination_contact | 13 | jsonb | YES | NO |  |
| data_validation_runs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| data_validation_runs | run_by | 2 | uuid | YES | NO |  |
| data_validation_runs | scope | 3 | text | NO | NO | 'all'::text |
| data_validation_runs | started_at | 4 | timestamp with time zone | NO | NO | now() |
| data_validation_runs | finished_at | 5 | timestamp with time zone | YES | NO |  |
| data_validation_runs | status | 6 | text | NO | NO | 'running'::text |
| data_validation_runs | summary | 7 | jsonb | YES | NO | '{}'::jsonb |
| data_validation_runs | error_message | 8 | text | YES | NO |  |
| degree_programs | code | 1 | text | NO | NO |  |
| degree_programs | label | 2 | text | NO | NO |  |
| degrees | code | 1 | text | NO | NO |  |
| degrees | label | 2 | text | NO | NO |  |
| deletion_queue | id | 1 | uuid | NO | NO | gen_random_uuid() |
| deletion_queue | user_id | 2 | uuid | NO | NO |  |
| deletion_queue | reason | 3 | text | YES | NO |  |
| deletion_queue | status | 4 | text | NO | NO | 'pending'::text |
| deletion_queue | error | 5 | text | YES | NO |  |
| deletion_queue | created_at | 6 | timestamp with time zone | NO | NO | now() |
| deletion_queue | processed_at | 7 | timestamp with time zone | YES | NO |  |
| departments | id | 1 | uuid | NO | NO | gen_random_uuid() |
| departments | degree_code | 2 | text | NO | NO |  |
| departments | name | 3 | text | NO | NO |  |
| departments | created_at | 4 | timestamp with time zone | NO | NO | now() |
| departments | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| departments | slug | 6 | text | YES | yes |  |
| departments | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| detailed_event_feedback | feedback_id | 1 | uuid | YES | NO |  |
| detailed_event_feedback | rating | 2 | integer | YES | NO |  |
| detailed_event_feedback | comments | 3 | text | YES | NO |  |
| detailed_event_feedback | feedback_submitted_at | 4 | timestamp with time zone | YES | NO |  |
| detailed_event_feedback | event_id | 5 | uuid | YES | NO |  |
| detailed_event_feedback | event_title | 6 | text | YES | NO |  |
| detailed_event_feedback | user_id | 7 | uuid | YES | NO |  |
| detailed_event_feedback | full_name | 8 | text | YES | NO |  |
| detailed_event_feedback | avatar_url | 9 | text | YES | NO |  |
| directory_audit_logs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| directory_audit_logs | actor_id | 2 | uuid | NO | NO |  |
| directory_audit_logs | action | 3 | text | NO | NO |  |
| directory_audit_logs | target_profile_id | 4 | uuid | YES | NO |  |
| directory_audit_logs | meta | 5 | jsonb | YES | NO | '{}'::jsonb |
| directory_audit_logs | ip_address | 6 | inet | YES | NO |  |
| directory_audit_logs | user_agent | 7 | text | YES | NO |  |
| directory_audit_logs | created_at | 8 | timestamp with time zone | NO | NO | now() |
| directory_audit_logs | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| directory_audit_logs | scope_type | 10 | text | NO | NO | 'tenant'::text |
| directory_profiles_base | id | 1 | uuid | YES | NO |  |
| directory_profiles_base | first_name | 2 | text | YES | NO |  |
| directory_profiles_base | last_name | 3 | text | YES | NO |  |
| directory_profiles_base | full_name | 4 | text | YES | NO |  |
| directory_profiles_base | graduation_year | 5 | integer | YES | NO |  |
| directory_profiles_base | degree_program | 6 | text | YES | NO |  |
| directory_profiles_base | department | 7 | text | YES | NO |  |
| directory_profiles_base | current_job_title | 8 | text | YES | NO |  |
| directory_profiles_base | company_name | 9 | text | YES | NO |  |
| directory_profiles_base | location | 10 | text | YES | NO |  |
| directory_profiles_base | location_city | 11 | text | YES | NO |  |
| directory_profiles_base | location_country | 12 | text | YES | NO |  |
| directory_profiles_base | avatar_url | 13 | text | YES | NO |  |
| directory_profiles_base | role | 14 | USER-DEFINED | YES | NO |  |
| directory_profiles_base | approval_status | 15 | USER-DEFINED | YES | NO |  |
| directory_profiles_base | is_active | 16 | boolean | YES | NO |  |
| directory_profiles_base | is_deleted | 17 | boolean | YES | NO |  |
| directory_profiles_base | show_in_directory | 18 | boolean | YES | NO |  |
| directory_profiles_base | is_hidden | 19 | boolean | YES | NO |  |
| directory_profiles_base | bio | 20 | text | YES | NO |  |
| directory_profiles_base | about | 21 | text | YES | NO |  |
| directory_profiles_base | headline | 22 | text | YES | NO |  |
| directory_profiles_base | linkedin_url | 23 | text | YES | NO |  |
| directory_profiles_base | twitter_url | 24 | text | YES | NO |  |
| directory_profiles_base | website_url | 25 | text | YES | NO |  |
| directory_profiles_base | achievements | 26 | jsonb | YES | NO |  |
| directory_profiles_base | interests | 27 | jsonb | YES | NO |  |
| directory_profiles_base | skills | 28 | jsonb | YES | NO |  |
| directory_profiles_base | social_links | 29 | jsonb | YES | NO |  |
| directory_profiles_base | languages | 30 | ARRAY | YES | NO |  |
| directory_profiles_base | batch_year | 31 | integer | YES | NO |  |
| directory_profiles_base | batch | 32 | text | YES | NO |  |
| directory_profiles_base | degree | 33 | text | YES | NO |  |
| directory_profiles_base | major | 34 | text | YES | NO |  |
| directory_profiles_base | major_specialization | 35 | text | YES | NO |  |
| directory_profiles_base | specialization | 36 | text | YES | NO |  |
| directory_profiles_base | profession | 37 | text | YES | NO |  |
| directory_profiles_base | experience | 38 | text | YES | NO |  |
| directory_profiles_base | work_experience | 39 | jsonb | YES | NO |  |
| directory_profiles_base | education | 40 | jsonb | YES | NO |  |
| directory_profiles_base | positions | 41 | jsonb | YES | NO |  |
| directory_profiles_base | is_mentor | 42 | boolean | YES | NO |  |
| directory_profiles_base | is_available_for_mentorship | 43 | boolean | YES | NO |  |
| directory_profiles_base | mentor_topics | 44 | ARRAY | YES | NO |  |
| directory_profiles_base | mentorship_topics | 45 | ARRAY | YES | NO |  |
| directory_profiles_base | mentor_status | 46 | text | YES | NO |  |
| directory_profiles_base | mentee_status | 47 | text | YES | NO |  |
| directory_profiles_base | is_verified | 48 | boolean | YES | NO |  |
| directory_profiles_base | verified | 49 | boolean | YES | NO |  |
| directory_profiles_base | verified_at | 50 | timestamp with time zone | YES | NO |  |
| directory_profiles_base | created_at | 51 | timestamp with time zone | YES | NO |  |
| directory_profiles_base | updated_at | 52 | timestamp with time zone | YES | NO |  |
| directory_profiles_base | last_seen | 53 | timestamp with time zone | YES | NO |  |
| directory_profiles_base | is_online | 54 | boolean | YES | NO |  |
| directory_profiles_base | privacy_level | 55 | text | YES | NO |  |
| directory_profiles_base | privacy_settings | 56 | jsonb | YES | NO |  |
| directory_profiles_base | expected_graduation_year | 57 | integer | YES | NO |  |
| directory_profiles_base | plan | 58 | text | YES | NO |  |
| directory_profiles_base | onboarding_completed_at | 59 | timestamp with time zone | YES | NO |  |
| directory_profiles_base | onboarding_skipped | 60 | boolean | YES | NO |  |
| directory_profiles_public | id | 1 | uuid | YES | NO |  |
| directory_profiles_public | first_name | 2 | text | YES | NO |  |
| directory_profiles_public | last_name | 3 | text | YES | NO |  |
| directory_profiles_public | full_name | 4 | text | YES | NO |  |
| directory_profiles_public | graduation_year | 5 | integer | YES | NO |  |
| directory_profiles_public | degree_program | 6 | text | YES | NO |  |
| directory_profiles_public | department | 7 | text | YES | NO |  |
| directory_profiles_public | current_job_title | 8 | text | YES | NO |  |
| directory_profiles_public | company_name | 9 | text | YES | NO |  |
| directory_profiles_public | location | 10 | text | YES | NO |  |
| directory_profiles_public | location_city | 11 | text | YES | NO |  |
| directory_profiles_public | location_country | 12 | text | YES | NO |  |
| directory_profiles_public | avatar_url | 13 | text | YES | NO |  |
| directory_profiles_public | role | 14 | USER-DEFINED | YES | NO |  |
| directory_profiles_public | approval_status | 15 | USER-DEFINED | YES | NO |  |
| directory_profiles_public | is_active | 16 | boolean | YES | NO |  |
| directory_profiles_public | is_deleted | 17 | boolean | YES | NO |  |
| directory_profiles_public | show_in_directory | 18 | boolean | YES | NO |  |
| directory_profiles_public | batch_year | 19 | integer | YES | NO |  |
| directory_profiles_public | about | 20 | text | YES | NO |  |
| directory_profiles_public | education | 21 | jsonb | YES | NO |  |
| directory_profiles_public | work_experience | 22 | jsonb | YES | NO |  |
| directory_profiles_public | skills | 23 | jsonb | YES | NO |  |
| directory_profiles_public | achievements | 24 | jsonb | YES | NO |  |
| directory_profiles_public | interests | 25 | jsonb | YES | NO |  |
| directory_profiles_public | languages | 26 | ARRAY | YES | NO |  |
| directory_profiles_public | degree_code | 27 | text | YES | NO |  |
| directory_profiles_public | department_id | 28 | uuid | YES | NO |  |
| directory_profiles_public | cover_image | 29 | text | YES | NO |  |
| directory_profiles_public | is_verified | 30 | boolean | YES | NO |  |
| directory_profiles_public | created_at | 31 | timestamp with time zone | YES | NO |  |
| directory_profiles_public | updated_at | 32 | timestamp with time zone | YES | NO |  |
| dm_messages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| dm_messages | thread_id | 2 | uuid | NO | NO |  |
| dm_messages | sender_id | 3 | uuid | NO | NO |  |
| dm_messages | body | 4 | text | NO | NO |  |
| dm_messages | created_at | 5 | timestamp with time zone | NO | NO | now() |
| dm_messages | deleted_at | 6 | timestamp with time zone | YES | NO |  |
| dm_messages | deleted_by | 7 | uuid | YES | NO |  |
| dm_messages | read_at | 8 | timestamp with time zone | YES | NO |  |
| dm_messages | client_id | 9 | text | YES | NO |  |
| dm_messages | metadata | 10 | jsonb | YES | NO | '{}'::jsonb |
| dm_messages | e2e_run_id | 11 | text | YES | NO |  |
| dm_participants | thread_id | 1 | uuid | NO | NO |  |
| dm_participants | user_id | 2 | uuid | NO | NO |  |
| dm_participants | joined_at | 3 | timestamp with time zone | NO | NO | now() |
| dm_participants | e2e_run_id | 4 | text | YES | NO |  |
| dm_threads | id | 1 | uuid | NO | NO | gen_random_uuid() |
| dm_threads | user_a | 2 | uuid | NO | NO |  |
| dm_threads | user_b | 3 | uuid | NO | NO |  |
| dm_threads | created_at | 4 | timestamp with time zone | NO | NO | now() |
| dm_threads | last_message_at | 5 | timestamp with time zone | YES | NO |  |
| dm_threads | last_message_excerpt | 6 | text | YES | NO |  |
| dm_threads | context_type | 7 | text | YES | NO |  |
| dm_threads | e2e_run_id | 8 | text | YES | NO |  |
| dm_threads | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| education_history | id | 1 | uuid | NO | NO | gen_random_uuid() |
| education_history | user_id | 2 | uuid | YES | NO |  |
| education_history | institution_name | 3 | text | NO | NO |  |
| education_history | degree_type | 4 | text | NO | NO |  |
| education_history | major | 5 | text | YES | NO |  |
| education_history | graduation_year | 6 | integer | YES | NO |  |
| education_history | gpa | 7 | numeric | YES | NO |  |
| education_history | honors | 8 | text | YES | NO |  |
| education_history | notable_achievements | 9 | text | YES | NO |  |
| education_history | created_at | 10 | timestamp with time zone | YES | NO | now() |
| education_history | profile_id | 11 | uuid | YES | NO |  |
| education_history | degree | 12 | text | YES | yes |  |
| education_history | specialization | 13 | text | YES | yes |  |
| email_action_tokens | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_action_tokens | token | 2 | text | NO | NO | encode(gen_random_bytes(32), 'hex'::text) |
| email_action_tokens | action_type | 3 | text | NO | NO |  |
| email_action_tokens | target_id | 4 | uuid | NO | NO |  |
| email_action_tokens | target_type | 5 | text | NO | NO | 'job'::text |
| email_action_tokens | created_by | 6 | uuid | NO | NO |  |
| email_action_tokens | recipient_email | 7 | text | NO | NO |  |
| email_action_tokens | used_at | 8 | timestamp with time zone | YES | NO |  |
| email_action_tokens | expires_at | 9 | timestamp with time zone | NO | NO | (now() + '24:00:00'::interval) |
| email_action_tokens | created_at | 10 | timestamp with time zone | YES | NO | now() |
| email_consent_audit | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_consent_audit | user_id | 2 | uuid | YES | NO |  |
| email_consent_audit | email | 3 | text | YES | NO |  |
| email_consent_audit | consent_type | 4 | text | NO | NO |  |
| email_consent_audit | old_value | 5 | boolean | YES | NO |  |
| email_consent_audit | new_value | 6 | boolean | YES | NO |  |
| email_consent_audit | source | 7 | text | YES | NO | 'app'::text |
| email_consent_audit | ip_address | 8 | text | YES | NO |  |
| email_consent_audit | user_agent | 9 | text | YES | NO |  |
| email_consent_audit | created_at | 10 | timestamp with time zone | YES | NO | now() |
| email_logs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_logs | template_key | 2 | text | NO | NO |  |
| email_logs | subject | 3 | text | NO | NO |  |
| email_logs | status | 4 | text | YES | NO | 'sent'::text |
| email_logs | error_message | 5 | text | YES | NO |  |
| email_logs | created_at | 6 | timestamp with time zone | YES | NO | now() |
| email_logs | recipient_email | 7 | text | YES | NO |  |
| email_logs | recipient_user_id | 8 | uuid | YES | NO |  |
| email_logs | category | 9 | text | YES | NO |  |
| email_logs | provider | 10 | text | YES | NO | 'resend'::text |
| email_logs | provider_message_id | 11 | text | YES | NO |  |
| email_logs | provider_response | 12 | jsonb | YES | NO |  |
| email_logs | metadata | 13 | jsonb | YES | NO | '{}'::jsonb |
| email_logs | body_preview | 14 | text | YES | NO |  |
| email_logs | delivered_at | 15 | timestamp with time zone | YES | NO |  |
| email_logs | bounced_at | 16 | timestamp with time zone | YES | NO |  |
| email_logs | complained_at | 17 | timestamp with time zone | YES | NO |  |
| email_logs | opened_at | 18 | timestamp with time zone | YES | NO |  |
| email_logs | clicked_at | 19 | timestamp with time zone | YES | NO |  |
| email_logs | queue_id | 20 | uuid | YES | NO |  |
| email_logs | sent_at | 21 | timestamp with time zone | YES | NO |  |
| email_logs | esp_message_id | 22 | text | YES | NO |  |
| email_logs | cost_usd | 23 | numeric | YES | NO |  |
| email_logs | delivery_latency_ms | 24 | integer | YES | NO |  |
| email_logs | delivery_status | 25 | text | YES | NO |  |
| email_logs | bounce_reason | 26 | text | YES | NO |  |
| email_logs | complaint_feedback | 27 | text | YES | NO |  |
| email_logs | tenant_id | 28 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| email_preferences | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_preferences | user_id | 2 | uuid | NO | NO |  |
| email_preferences | email | 3 | text | YES | NO |  |
| email_preferences | transactional_enabled | 4 | boolean | YES | NO | true |
| email_preferences | marketing_enabled | 5 | boolean | YES | NO | false |
| email_preferences | job_alerts_enabled | 6 | boolean | YES | NO | true |
| email_preferences | event_updates_enabled | 7 | boolean | YES | NO | true |
| email_preferences | mentorship_enabled | 8 | boolean | YES | NO | true |
| email_preferences | messaging_enabled | 9 | boolean | YES | NO | true |
| email_preferences | quiet_hours_enabled | 10 | boolean | YES | NO | false |
| email_preferences | quiet_hours_start | 11 | time without time zone | YES | NO |  |
| email_preferences | quiet_hours_end | 12 | time without time zone | YES | NO |  |
| email_preferences | timezone | 13 | text | YES | NO | 'Asia/Kolkata'::text |
| email_preferences | created_at | 14 | timestamp with time zone | YES | NO | now() |
| email_preferences | updated_at | 15 | timestamp with time zone | YES | NO | now() |
| email_preferences | newsletter_enabled | 16 | boolean | YES | NO | false |
| email_queue | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_queue | template_key | 2 | text | NO | NO |  |
| email_queue | status | 3 | text | YES | NO | 'pending'::text |
| email_queue | attempts | 4 | integer | YES | NO | 0 |
| email_queue | error_message | 5 | text | YES | NO |  |
| email_queue | created_at | 6 | timestamp with time zone | YES | NO | now() |
| email_queue | to_email | 7 | text | YES | NO |  |
| email_queue | from_email | 8 | text | YES | NO |  |
| email_queue | from_name | 9 | text | YES | NO |  |
| email_queue | category | 10 | text | YES | NO | 'transactional'::text |
| email_queue | priority | 11 | integer | YES | NO | 5 |
| email_queue | idempotency_key | 12 | text | YES | NO |  |
| email_queue | scheduled_at | 13 | timestamp with time zone | YES | NO | now() |
| email_queue | recipient_user_id | 14 | uuid | YES | NO |  |
| email_queue | template_data | 15 | jsonb | YES | NO | '{}'::jsonb |
| email_queue | max_retries | 16 | integer | YES | NO | 3 |
| email_queue | provider_message_id | 17 | text | YES | NO |  |
| email_queue | updated_at | 18 | timestamp with time zone | YES | NO | now() |
| email_queue | sent_at | 19 | timestamp with time zone | YES | NO |  |
| email_queue | retry_count | 20 | integer | YES | NO | 0 |
| email_queue | next_retry_at | 21 | timestamp with time zone | YES | NO |  |
| email_queue | template_id | 22 | uuid | YES | NO |  |
| email_queue | tenant_id | 23 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| email_rate_limits | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_rate_limits | bucket_key | 2 | text | NO | NO |  |
| email_rate_limits | count | 3 | integer | NO | NO | 0 |
| email_rate_limits | window_start | 4 | timestamp with time zone | NO | NO | now() |
| email_rate_limits | window_end | 5 | timestamp with time zone | NO | NO |  |
| email_rate_limits | created_at | 6 | timestamp with time zone | YES | NO | now() |
| email_rate_limits | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| email_suppression | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_suppression | email | 2 | text | NO | NO |  |
| email_suppression | user_id | 3 | uuid | YES | NO |  |
| email_suppression | reason | 4 | text | NO | NO |  |
| email_suppression | source | 5 | text | YES | NO | 'system'::text |
| email_suppression | details | 6 | jsonb | YES | NO | '{}'::jsonb |
| email_suppression | created_at | 7 | timestamp with time zone | YES | NO | now() |
| email_suppression | created_by | 8 | uuid | YES | NO |  |
| email_suppression | category | 9 | text | YES | NO |  |
| email_template_versions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_template_versions | template_id | 2 | uuid | YES | NO |  |
| email_template_versions | template_key | 3 | text | NO | NO |  |
| email_template_versions | version | 4 | integer | NO | NO |  |
| email_template_versions | subject | 5 | text | NO | NO |  |
| email_template_versions | html_body | 6 | text | YES | NO |  |
| email_template_versions | text_body | 7 | text | YES | NO |  |
| email_template_versions | variables | 8 | jsonb | YES | NO | '[]'::jsonb |
| email_template_versions | changed_by | 9 | uuid | YES | NO |  |
| email_template_versions | change_reason | 10 | text | YES | NO |  |
| email_template_versions | created_at | 11 | timestamp with time zone | YES | NO | now() |
| email_templates | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_templates | template_key | 2 | text | NO | NO |  |
| email_templates | subject | 3 | text | NO | NO |  |
| email_templates | html_body | 4 | text | NO | NO |  |
| email_templates | text_body | 5 | text | YES | NO |  |
| email_templates | from_email | 6 | text | YES | NO | 'noreply@circle.forgeash.in'::text |
| email_templates | from_name | 7 | text | YES | NO | 'Forgecircle'::text |
| email_templates | description | 8 | text | YES | NO |  |
| email_templates | variables | 9 | jsonb | YES | NO | '[]'::jsonb |
| email_templates | is_active | 10 | boolean | YES | NO | true |
| email_templates | created_at | 11 | timestamp with time zone | YES | NO | now() |
| email_templates | updated_at | 12 | timestamp with time zone | YES | NO | now() |
| email_templates | is_approved | 13 | boolean | YES | NO | false |
| email_templates | version | 14 | integer | YES | NO | 1 |
| email_templates | locale | 15 | text | YES | NO | 'en'::text |
| email_templates | is_rtl | 16 | boolean | YES | NO | false |
| email_templates | category | 17 | text | YES | NO | 'transactional'::text |
| email_templates | reply_to_email | 18 | text | YES | NO |  |
| email_templates | created_by | 19 | uuid | YES | NO |  |
| email_webhook_events | id | 1 | uuid | NO | NO | gen_random_uuid() |
| email_webhook_events | provider | 2 | text | YES | NO | 'resend'::text |
| email_webhook_events | event_id | 3 | text | NO | NO |  |
| email_webhook_events | event_type | 4 | text | NO | NO |  |
| email_webhook_events | provider_message_id | 5 | text | YES | NO |  |
| email_webhook_events | payload | 6 | jsonb | NO | NO |  |
| email_webhook_events | processed | 7 | boolean | YES | NO | false |
| email_webhook_events | processing_error | 8 | text | YES | NO |  |
| email_webhook_events | created_at | 9 | timestamp with time zone | YES | NO | now() |
| email_webhook_events | processed_at | 10 | timestamp with time zone | YES | NO |  |
| employer_pipeline_stages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| employer_pipeline_stages | company_id | 2 | uuid | NO | NO |  |
| employer_pipeline_stages | stage_key | 3 | text | NO | NO |  |
| employer_pipeline_stages | stage_label | 4 | text | NO | NO |  |
| employer_pipeline_stages | stage_color | 5 | text | YES | NO | '#4165E1'::text |
| employer_pipeline_stages | stage_bg | 6 | text | YES | NO | '#EEF3FF'::text |
| employer_pipeline_stages | sort_order | 7 | integer | NO | NO | 0 |
| employer_pipeline_stages | is_terminal | 8 | boolean | YES | NO | false |
| employer_pipeline_stages | is_active | 9 | boolean | YES | NO | true |
| employer_pipeline_stages | created_at | 10 | timestamp with time zone | YES | NO | now() |
| employer_pipeline_stages | updated_at | 11 | timestamp with time zone | YES | NO | now() |
| environment_marker | id | 1 | integer | NO | NO | 1 |
| environment_marker | environment | 2 | text | NO | NO |  |
| environment_marker | project_name | 3 | text | NO | NO |  |
| environment_marker | is_production | 4 | boolean | NO | NO | false |
| environment_marker | reset_allowed | 5 | boolean | NO | NO | false |
| environment_marker | updated_at | 6 | timestamp with time zone | YES | NO | now() |
| event_attendance_counts | event_id | 1 | uuid | YES | NO |  |
| event_attendance_counts | total_attendees | 2 | bigint | YES | NO |  |
| event_attendees | id | 1 | uuid | NO | NO | gen_random_uuid() |
| event_attendees | created_at | 2 | timestamp with time zone | NO | NO | now() |
| event_attendees | updated_at | 3 | timestamp with time zone | YES | NO | now() |
| event_attendees | event_id | 4 | uuid | NO | NO |  |
| event_attendees | user_id | 5 | uuid | NO | NO |  |
| event_attendees | attendance_status | 6 | text | NO | NO | 'registered'::text |
| event_attendees | check_in_time | 7 | timestamp with time zone | YES | NO |  |
| event_attendees | attendee_id | 8 | uuid | YES | NO |  |
| event_attendees | registration_date | 9 | timestamp with time zone | YES | NO | timezone('utc'::text, now()) |
| event_attendees | is_waitlisted | 10 | boolean | NO | NO | false |
| event_attendees | reminder_1day_sent_at | 11 | timestamp with time zone | YES | NO |  |
| event_attendees | reminder_1hour_sent_at | 12 | timestamp with time zone | YES | NO |  |
| event_attendees | reminder_email_opened | 13 | boolean | YES | NO | false |
| event_attendees | e2e_run_id | 14 | text | YES | NO |  |
| event_attendees_with_profiles | id | 1 | uuid | YES | NO |  |
| event_attendees_with_profiles | created_at | 2 | timestamp with time zone | YES | NO |  |
| event_attendees_with_profiles | event_id | 3 | uuid | YES | NO |  |
| event_attendees_with_profiles | user_id | 4 | uuid | YES | NO |  |
| event_attendees_with_profiles | status | 5 | text | YES | NO |  |
| event_attendees_with_profiles | check_in_time | 6 | timestamp with time zone | YES | NO |  |
| event_attendees_with_profiles | profile_id | 7 | uuid | YES | NO |  |
| event_attendees_with_profiles | full_name | 8 | text | YES | NO |  |
| event_attendees_with_profiles | avatar_url | 9 | text | YES | NO |  |
| event_attendees_with_profiles | event_title | 10 | text | YES | NO |  |
| event_attendees_with_profiles | event_start_date | 11 | timestamp with time zone | YES | NO |  |
| event_feedback | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| event_feedback | event_id | 2 | uuid | YES | NO |  |
| event_feedback | user_id | 3 | uuid | YES | NO |  |
| event_feedback | rating | 4 | integer | YES | NO |  |
| event_feedback | comments | 5 | text | YES | NO |  |
| event_feedback | submitted_at | 6 | timestamp with time zone | YES | NO | now() |
| event_feedback | created_at | 7 | timestamp with time zone | YES | NO | timezone('utc'::text, now()) |
| event_feedback | comment | 8 | text | YES | NO |  |
| event_feedback | rsvp_status | 9 | text | YES | NO |  |
| event_feedback | overall_rating | 10 | smallint | YES | NO |  |
| event_feedback | content_rating | 11 | smallint | YES | NO |  |
| event_feedback | speakers_rating | 12 | smallint | YES | NO |  |
| event_feedback | logistics_rating | 13 | smallint | YES | NO |  |
| event_feedback | venue_rating | 14 | smallint | YES | NO |  |
| event_feedback | communication_rating | 15 | smallint | YES | NO |  |
| event_feedback | worked_well | 16 | text | YES | NO |  |
| event_feedback | could_improve | 17 | text | YES | NO |  |
| event_feedback | future_suggestions | 18 | text | YES | NO |  |
| event_feedback | interest_level | 19 | USER-DEFINED | YES | NO |  |
| event_feedback | updated_at | 20 | timestamp with time zone | YES | NO | now() |
| event_feedback | e2e_run_id | 21 | text | YES | NO |  |
| event_groups | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| event_groups | event_id | 2 | uuid | NO | NO |  |
| event_groups | group_id | 3 | uuid | NO | NO |  |
| event_groups | created_at | 4 | timestamp with time zone | NO | NO | now() |
| event_groups | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| event_groups | created_by | 6 | uuid | YES | NO |  |
| event_payment_records | id | 1 | uuid | NO | NO | gen_random_uuid() |
| event_payment_records | event_id | 2 | uuid | NO | NO |  |
| event_payment_records | user_id | 3 | uuid | NO | NO |  |
| event_payment_records | amount | 4 | numeric | NO | NO |  |
| event_payment_records | currency | 5 | text | NO | NO | 'INR'::text |
| event_payment_records | status | 6 | USER-DEFINED | YES | NO | 'pending_payment'::event_payment_status |
| event_payment_records | proof_reference | 7 | text | YES | NO |  |
| event_payment_records | proof_notes | 8 | text | YES | NO |  |
| event_payment_records | proof_upload_url | 9 | text | YES | NO |  |
| event_payment_records | submitted_at | 10 | timestamp with time zone | YES | NO |  |
| event_payment_records | verified_by | 11 | uuid | YES | NO |  |
| event_payment_records | verified_at | 12 | timestamp with time zone | YES | NO |  |
| event_payment_records | verification_notes | 13 | text | YES | NO |  |
| event_payment_records | created_at | 14 | timestamp with time zone | YES | NO | now() |
| event_payment_records | updated_at | 15 | timestamp with time zone | YES | NO | now() |
| event_payment_settings | id | 1 | uuid | NO | NO | gen_random_uuid() |
| event_payment_settings | event_id | 2 | uuid | NO | NO |  |
| event_payment_settings | payment_mode | 3 | USER-DEFINED | YES | NO | 'none'::payment_mode |
| event_payment_settings | amount | 4 | numeric | YES | NO |  |
| event_payment_settings | currency | 5 | text | NO | NO | 'INR'::text |
| event_payment_settings | manual_instructions | 6 | text | YES | NO |  |
| event_payment_settings | reference_label | 7 | text | YES | NO | 'Transaction Reference / UTR'::text |
| event_payment_settings | requires_proof | 8 | boolean | YES | NO | true |
| event_payment_settings | is_refundable | 9 | boolean | YES | NO | false |
| event_payment_settings | refund_policy | 10 | text | YES | NO |  |
| event_payment_settings | created_at | 11 | timestamp with time zone | YES | NO | now() |
| event_payment_settings | updated_at | 12 | timestamp with time zone | YES | NO | now() |
| event_rsvps | id | 1 | uuid | NO | NO | gen_random_uuid() |
| event_rsvps | created_at | 2 | timestamp with time zone | NO | NO | now() |
| event_rsvps | event_id | 3 | uuid | NO | NO |  |
| event_rsvps | user_id | 4 | uuid | NO | NO |  |
| event_rsvps | attendance_status | 5 | text | YES | NO |  |
| event_rsvps | wants_to_volunteer | 6 | boolean | NO | NO | false |
| event_stats | event_id | 1 | uuid | YES | NO |  |
| event_stats | title | 2 | text | YES | NO |  |
| event_stats | start_date | 3 | timestamp with time zone | YES | NO |  |
| event_stats | end_date | 4 | timestamp with time zone | YES | NO |  |
| event_stats | location | 5 | text | YES | NO |  |
| event_stats | is_virtual | 6 | boolean | YES | NO |  |
| event_stats | category | 7 | text | YES | NO |  |
| event_stats | is_featured | 8 | boolean | YES | NO |  |
| event_stats | is_published | 9 | boolean | YES | NO |  |
| event_stats | max_attendees | 10 | integer | YES | NO |  |
| event_stats | organizer_id | 11 | uuid | YES | NO |  |
| event_stats | organizer_name | 12 | text | YES | NO |  |
| event_stats | attendee_count | 13 | bigint | YES | NO |  |
| event_stats | spots_remaining | 14 | bigint | YES | NO |  |
| events | id | 1 | uuid | NO | NO | gen_random_uuid() |
| events | created_at | 2 | timestamp with time zone | NO | NO | now() |
| events | updated_at | 3 | timestamp with time zone | YES | NO | now() |
| events | title | 4 | text | NO | NO |  |
| events | description | 5 | text | NO | NO |  |
| events | start_date | 6 | timestamp with time zone | NO | NO |  |
| events | end_date | 7 | timestamp with time zone | NO | NO |  |
| events | venue | 8 | text | YES | NO |  |
| events | is_virtual | 9 | boolean | YES | NO | false |
| events | virtual_link | 10 | text | YES | NO |  |
| events | organizer_id | 11 | uuid | NO | NO | auth.uid() |
| events | featured_image_url | 12 | text | YES | NO |  |
| events | is_featured | 13 | boolean | YES | NO | false |
| events | category | 14 | text | NO | NO | 'General'::text |
| events | max_attendees | 15 | integer | YES | NO |  |
| events | is_published | 16 | boolean | YES | NO | false |
| events | tags | 17 | ARRAY | YES | NO |  |
| events | slug | 18 | text | YES | NO |  |
| events | agenda | 19 | jsonb | YES | NO |  |
| events | event_type | 20 | text | YES | NO | 'networking'::text |
| events | cost | 21 | text | YES | NO |  |
| events | sponsors | 22 | text | YES | NO |  |
| events | registration_url | 23 | text | YES | NO |  |
| events | registration_deadline | 24 | timestamp with time zone | YES | NO |  |
| events | created_by | 25 | uuid | YES | NO |  |
| events | creator_id | 26 | uuid | YES | NO |  |
| events | virtual_meeting_link | 27 | text | YES | NO |  |
| events | user_id | 28 | uuid | YES | NO |  |
| events | is_approved | 29 | boolean | YES | NO | false |
| events | reminder_sent | 30 | boolean | YES | NO | false |
| events | address | 31 | text | YES | NO |  |
| events | organizer_email | 32 | text | YES | NO |  |
| events | organizer_name | 33 | text | YES | NO |  |
| events | organizer_phone | 34 | text | YES | NO |  |
| events | price | 35 | numeric | YES | NO |  |
| events | price_type | 36 | text | YES | NO |  |
| events | long_description | 37 | text | YES | NO |  |
| events | requirements | 38 | ARRAY | YES | NO |  |
| events | amenities | 39 | ARRAY | YES | NO |  |
| events | gallery | 40 | ARRAY | YES | NO |  |
| events | status | 41 | text | YES | NO | 'pending'::text |
| events | additional_info | 42 | text | YES | NO |  |
| events | requires_approval | 43 | boolean | YES | NO | true |
| events | is_public | 44 | boolean | YES | NO | true |
| events | registration_required | 45 | boolean | YES | NO | true |
| events | updated_by | 46 | uuid | YES | NO |  |
| events | location | 47 | text | YES | NO |  |
| events | rejection_reason | 48 | text | YES | NO |  |
| events | approval_status | 49 | USER-DEFINED | NO | NO | 'pending'::approval_status |
| events | reviewed_by | 50 | uuid | YES | NO |  |
| events | reviewed_at | 51 | timestamp with time zone | YES | NO |  |
| events | group_id | 52 | uuid | YES | NO |  |
| events | short_description | 53 | text | YES | NO |  |
| events | is_rejected | 54 | boolean | YES | NO | false |
| events | start_at | 55 | timestamp with time zone | YES | NO |  |
| events | end_at | 56 | timestamp with time zone | YES | NO |  |
| events | featured_image_path | 57 | text | YES | NO |  |
| events | has_cost | 58 | boolean | NO | NO | false |
| events | sponsor_info | 59 | text | YES | NO |  |
| events | allow_volunteering | 60 | boolean | YES | NO | false |
| events | e2e_run_id | 61 | text | YES | NO |  |
| events | allow_waitlist | 62 | boolean | YES | NO | false |
| events | tenant_id | 63 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| events | metadata | 64 | jsonb | YES | NO |  |
| events_count_by_status | approval_status | 1 | USER-DEFINED | YES | NO |  |
| events_count_by_status | total | 2 | bigint | YES | NO |  |
| events_moderation_queue | id | 1 | uuid | YES | NO |  |
| events_moderation_queue | created_at | 2 | timestamp with time zone | YES | NO |  |
| events_moderation_queue | updated_at | 3 | timestamp with time zone | YES | NO |  |
| events_moderation_queue | title | 4 | text | YES | NO |  |
| events_moderation_queue | description | 5 | text | YES | NO |  |
| events_moderation_queue | start_date | 6 | timestamp with time zone | YES | NO |  |
| events_moderation_queue | end_date | 7 | timestamp with time zone | YES | NO |  |
| events_moderation_queue | venue | 8 | text | YES | NO |  |
| events_moderation_queue | is_virtual | 9 | boolean | YES | NO |  |
| events_moderation_queue | virtual_link | 10 | text | YES | NO |  |
| events_moderation_queue | organizer_id | 11 | uuid | YES | NO |  |
| events_moderation_queue | featured_image_url | 12 | text | YES | NO |  |
| events_moderation_queue | is_featured | 13 | boolean | YES | NO |  |
| events_moderation_queue | category | 14 | text | YES | NO |  |
| events_moderation_queue | max_attendees | 15 | integer | YES | NO |  |
| events_moderation_queue | is_published | 16 | boolean | YES | NO |  |
| events_moderation_queue | tags | 17 | ARRAY | YES | NO |  |
| events_moderation_queue | slug | 18 | text | YES | NO |  |
| events_moderation_queue | agenda | 19 | jsonb | YES | NO |  |
| events_moderation_queue | event_type | 20 | text | YES | NO |  |
| events_moderation_queue | cost | 21 | text | YES | NO |  |
| events_moderation_queue | sponsors | 22 | text | YES | NO |  |
| events_moderation_queue | registration_url | 23 | text | YES | NO |  |
| events_moderation_queue | registration_deadline | 24 | timestamp with time zone | YES | NO |  |
| events_moderation_queue | created_by | 25 | uuid | YES | NO |  |
| events_moderation_queue | creator_id | 26 | uuid | YES | NO |  |
| events_moderation_queue | virtual_meeting_link | 27 | text | YES | NO |  |
| events_moderation_queue | user_id | 28 | uuid | YES | NO |  |
| events_moderation_queue | is_approved | 29 | boolean | YES | NO |  |
| events_moderation_queue | reminder_sent | 30 | boolean | YES | NO |  |
| events_moderation_queue | address | 31 | text | YES | NO |  |
| events_moderation_queue | organizer_email | 32 | text | YES | NO |  |
| events_moderation_queue | organizer_name | 33 | text | YES | NO |  |
| events_moderation_queue | organizer_phone | 34 | text | YES | NO |  |
| events_moderation_queue | price | 35 | numeric | YES | NO |  |
| events_moderation_queue | price_type | 36 | text | YES | NO |  |
| events_moderation_queue | long_description | 37 | text | YES | NO |  |
| events_moderation_queue | requirements | 38 | ARRAY | YES | NO |  |
| events_moderation_queue | amenities | 39 | ARRAY | YES | NO |  |
| events_moderation_queue | gallery | 40 | ARRAY | YES | NO |  |
| events_moderation_queue | status | 41 | text | YES | NO |  |
| events_moderation_queue | additional_info | 42 | text | YES | NO |  |
| events_moderation_queue | requires_approval | 43 | boolean | YES | NO |  |
| events_moderation_queue | is_public | 44 | boolean | YES | NO |  |
| events_moderation_queue | registration_required | 45 | boolean | YES | NO |  |
| events_moderation_queue | updated_by | 46 | uuid | YES | NO |  |
| events_moderation_queue | location | 47 | text | YES | NO |  |
| events_moderation_queue | rejection_reason | 48 | text | YES | NO |  |
| events_moderation_queue | approval_status | 49 | USER-DEFINED | YES | NO |  |
| events_moderation_queue | reviewed_by | 50 | uuid | YES | NO |  |
| events_moderation_queue | reviewed_at | 51 | timestamp with time zone | YES | NO |  |
| events_moderation_queue | group_id | 52 | uuid | YES | NO |  |
| events_moderation_queue | short_description | 53 | text | YES | NO |  |
| events_moderation_queue | is_rejected | 54 | boolean | YES | NO |  |
| events_moderation_queue | start_at | 55 | timestamp with time zone | YES | NO |  |
| events_moderation_queue | end_at | 56 | timestamp with time zone | YES | NO |  |
| export_audit_logs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| export_audit_logs | actor_id | 2 | uuid | NO | NO |  |
| export_audit_logs | actor_role | 3 | text | NO | NO |  |
| export_audit_logs | action | 4 | text | NO | NO |  |
| export_audit_logs | module | 5 | text | NO | NO |  |
| export_audit_logs | export_scope | 6 | text | NO | NO |  |
| export_audit_logs | filters | 7 | jsonb | YES | NO | '{}'::jsonb |
| export_audit_logs | estimated_row_count | 8 | integer | YES | NO |  |
| export_audit_logs | reason | 9 | text | YES | NO |  |
| export_audit_logs | approval_status | 10 | text | NO | NO | 'not_required'::text |
| export_audit_logs | approved_by | 11 | uuid | YES | NO |  |
| export_audit_logs | approved_at | 12 | timestamp with time zone | YES | NO |  |
| export_audit_logs | file_path | 13 | text | YES | NO |  |
| export_audit_logs | expires_at | 14 | timestamp with time zone | YES | NO |  |
| export_audit_logs | created_at | 15 | timestamp with time zone | NO | NO | now() |
| export_audit_logs | metadata | 16 | jsonb | YES | NO | '{}'::jsonb |
| export_audit_logs | tenant_id | 17 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| export_audit_logs | scope_type | 18 | text | NO | NO | 'tenant'::text |
| export_requests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| export_requests | requester_id | 2 | uuid | NO | NO |  |
| export_requests | requester_role | 3 | text | NO | NO |  |
| export_requests | module | 4 | text | NO | NO |  |
| export_requests | scope | 5 | text | NO | NO |  |
| export_requests | reason | 6 | text | NO | NO |  |
| export_requests | filters | 7 | jsonb | YES | NO | '{}'::jsonb |
| export_requests | estimated_row_count | 8 | integer | YES | NO |  |
| export_requests | sensitive_fields_included | 9 | ARRAY | YES | NO | '{}'::text[] |
| export_requests | status | 10 | text | NO | NO | 'pending'::text |
| export_requests | approved_by | 11 | uuid | YES | NO |  |
| export_requests | approved_at | 12 | timestamp with time zone | YES | NO |  |
| export_requests | executed_at | 13 | timestamp with time zone | YES | NO |  |
| export_requests | file_path | 14 | text | YES | NO |  |
| export_requests | expires_at | 15 | timestamp with time zone | YES | NO |  |
| export_requests | created_at | 16 | timestamp with time zone | NO | NO | now() |
| export_requests | updated_at | 17 | timestamp with time zone | NO | NO | now() |
| export_requests | tenant_id | 18 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| export_requests | scope_type | 19 | text | NO | NO | 'tenant'::text |
| feature_access_audit | id | 1 | uuid | NO | NO | gen_random_uuid() |
| feature_access_audit | user_id | 2 | uuid | NO | NO |  |
| feature_access_audit | feature_key | 3 | text | NO | NO |  |
| feature_access_audit | action | 4 | text | NO | NO | 'view'::text |
| feature_access_audit | granted | 5 | boolean | NO | NO |  |
| feature_access_audit | reason | 6 | text | YES | NO |  |
| feature_access_audit | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| feature_access_audit | metadata | 8 | jsonb | NO | NO | '{}'::jsonb |
| feature_access_audit | created_at | 9 | timestamp with time zone | NO | NO | now() |
| feature_catalog | id | 1 | uuid | NO | NO | gen_random_uuid() |
| feature_catalog | feature_key | 2 | text | NO | NO |  |
| feature_catalog | module | 3 | text | NO | NO |  |
| feature_catalog | display_name | 4 | text | NO | NO |  |
| feature_catalog | description | 5 | text | YES | NO |  |
| feature_catalog | routes | 6 | jsonb | NO | NO | '[]'::jsonb |
| feature_catalog | flag_key | 7 | text | YES | NO |  |
| feature_catalog | backend_bindings | 8 | jsonb | NO | NO | '{}'::jsonb |
| feature_catalog | readiness_status | 9 | text | NO | NO | 'unknown'::text |
| feature_catalog | source_manifest_path | 10 | text | NO | NO |  |
| feature_catalog | manifest_checksum | 11 | text | YES | NO |  |
| feature_catalog | created_at | 12 | timestamp with time zone | NO | NO | now() |
| feature_catalog | updated_at | 13 | timestamp with time zone | NO | NO | now() |
| feature_dependencies | id | 1 | uuid | NO | NO | gen_random_uuid() |
| feature_dependencies | feature_key | 2 | text | NO | NO |  |
| feature_dependencies | depends_on_feature_key | 3 | text | NO | NO |  |
| feature_dependencies | dependency_type | 4 | text | NO | NO |  |
| feature_dependencies | notes | 5 | text | YES | NO |  |
| feature_dependencies | created_at | 6 | timestamp with time zone | NO | NO | now() |
| feature_flags | key | 1 | text | NO | NO |  |
| feature_flags | enabled | 2 | boolean | NO | NO | false |
| feature_role_permissions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| feature_role_permissions | feature_key | 2 | text | NO | NO |  |
| feature_role_permissions | role | 3 | text | NO | NO |  |
| feature_role_permissions | permission_key | 4 | text | NO | NO |  |
| feature_role_permissions | created_at | 5 | timestamp with time zone | NO | NO | now() |
| group_audit_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_audit_log | group_id | 2 | uuid | YES | NO |  |
| group_audit_log | actor_id | 3 | uuid | NO | NO |  |
| group_audit_log | action | 4 | text | NO | NO |  |
| group_audit_log | details | 5 | jsonb | YES | NO | '{}'::jsonb |
| group_audit_log | created_at | 6 | timestamp with time zone | NO | NO | now() |
| group_audit_log | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| group_audit_log | scope_type | 8 | text | NO | NO | 'tenant'::text |
| group_campaigns | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_campaigns | group_id | 2 | uuid | NO | NO |  |
| group_campaigns | created_by | 3 | uuid | NO | NO |  |
| group_campaigns | title | 4 | text | NO | NO |  |
| group_campaigns | description | 5 | text | YES | NO |  |
| group_campaigns | goal_amount | 6 | numeric | YES | NO |  |
| group_campaigns | currency | 7 | text | NO | NO | 'INR'::text |
| group_campaigns | status | 8 | USER-DEFINED | YES | NO | 'draft'::campaign_status |
| group_campaigns | starts_at | 9 | timestamp with time zone | YES | NO |  |
| group_campaigns | ends_at | 10 | timestamp with time zone | YES | NO |  |
| group_campaigns | compliance_disclaimer | 11 | text | YES | NO |  |
| group_campaigns | allow_anonymous | 12 | boolean | YES | NO | false |
| group_campaigns | reviewed_by | 13 | uuid | YES | NO |  |
| group_campaigns | reviewed_at | 14 | timestamp with time zone | YES | NO |  |
| group_campaigns | review_notes | 15 | text | YES | NO |  |
| group_campaigns | created_at | 16 | timestamp with time zone | YES | NO | now() |
| group_campaigns | updated_at | 17 | timestamp with time zone | YES | NO | now() |
| group_comments | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_comments | post_id | 2 | uuid | NO | NO |  |
| group_comments | author_id | 3 | uuid | NO | NO |  |
| group_comments | content | 4 | text | NO | NO |  |
| group_comments | created_at | 5 | timestamp with time zone | NO | NO | now() |
| group_comments | edited_at | 6 | timestamp with time zone | YES | NO |  |
| group_comments | is_edited | 7 | boolean | NO | NO | false |
| group_document_pins | group_id | 1 | uuid | NO | NO |  |
| group_document_pins | document_id | 2 | uuid | NO | NO |  |
| group_document_pins | pinned_by | 3 | uuid | YES | NO |  |
| group_document_pins | pinned_at | 4 | timestamp with time zone | NO | NO | now() |
| group_documents | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_documents | group_id | 2 | uuid | NO | NO |  |
| group_documents | title | 3 | text | NO | NO |  |
| group_documents | url | 4 | text | NO | NO |  |
| group_documents | description | 5 | text | YES | NO |  |
| group_documents | created_by | 6 | uuid | YES | NO |  |
| group_documents | created_at | 7 | timestamp with time zone | NO | NO | now() |
| group_documents | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| group_invitations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_invitations | group_id | 2 | uuid | NO | NO |  |
| group_invitations | inviter_id | 3 | uuid | NO | NO |  |
| group_invitations | invitee_id | 4 | uuid | YES | NO |  |
| group_invitations | invitee_email | 5 | text | YES | NO |  |
| group_invitations | status | 6 | text | NO | NO | 'pending'::text |
| group_invitations | created_at | 7 | timestamp with time zone | NO | NO | now() |
| group_invitations | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| group_invitations | expires_at | 9 | timestamp with time zone | YES | NO | (now() + '30 days'::interval) |
| group_invitations | responded_at | 10 | timestamp with time zone | YES | NO |  |
| group_members | group_id | 1 | uuid | NO | NO |  |
| group_members | user_id | 2 | uuid | NO | NO |  |
| group_members | role | 3 | text | NO | NO | 'member'::text |
| group_members | joined_at | 4 | timestamp with time zone | YES | NO | now() |
| group_members | created_at | 5 | timestamp with time zone | YES | yes |  |
| group_members | status | 6 | text | YES | NO | 'active'::text |
| group_members | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| group_members | invitation_email_sent_at | 8 | timestamp with time zone | YES | NO |  |
| group_members | invitation_token | 9 | text | YES | NO |  |
| group_members | invitation_expires_at | 10 | timestamp with time zone | YES | NO |  |
| group_membership_audit | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_membership_audit | group_id | 2 | uuid | NO | NO |  |
| group_membership_audit | target_user_id | 3 | uuid | NO | NO |  |
| group_membership_audit | actor_user_id | 4 | uuid | NO | NO |  |
| group_membership_audit | action | 5 | text | NO | NO |  |
| group_membership_audit | old_role | 6 | text | YES | NO |  |
| group_membership_audit | new_role | 7 | text | YES | NO |  |
| group_membership_audit | created_at | 8 | timestamp with time zone | NO | NO | now() |
| group_memberships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_memberships | group_id | 2 | uuid | NO | NO |  |
| group_memberships | user_id | 3 | uuid | NO | NO | auth.uid() |
| group_memberships | role | 4 | USER-DEFINED | NO | NO | 'member'::group_member_role_enum |
| group_memberships | status | 5 | USER-DEFINED | NO | NO | 'pending'::membership_status_enum |
| group_memberships | created_at | 6 | timestamp with time zone | NO | NO | now() |
| group_memberships | e2e_run_id | 7 | text | YES | NO |  |
| group_moderation_state | id | 1 | uuid | YES | NO |  |
| group_moderation_state | is_approved | 2 | boolean | YES | NO |  |
| group_moderation_state | is_rejected | 3 | boolean | YES | NO |  |
| group_moderation_state | approval_status | 4 | USER-DEFINED | YES | NO |  |
| group_moderation_state | state | 5 | text | YES | NO |  |
| group_poll_options | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_poll_options | poll_id | 2 | uuid | NO | NO |  |
| group_poll_options | option_text | 3 | text | NO | NO |  |
| group_poll_options | position | 4 | integer | NO | NO | 0 |
| group_poll_options | created_at | 5 | timestamp with time zone | NO | NO | now() |
| group_poll_options | sort_order | 6 | integer | YES | NO | 0 |
| group_poll_votes | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_poll_votes | poll_id | 2 | uuid | NO | NO |  |
| group_poll_votes | option_id | 3 | uuid | NO | NO |  |
| group_poll_votes | user_id | 4 | uuid | NO | NO |  |
| group_poll_votes | created_at | 5 | timestamp with time zone | NO | NO | now() |
| group_poll_votes | updated_at | 6 | timestamp with time zone | NO | NO | now() |
| group_poll_votes | voter_id | 7 | uuid | YES | NO |  |
| group_polls | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_polls | group_id | 2 | uuid | NO | NO |  |
| group_polls | question | 3 | text | NO | NO |  |
| group_polls | created_by | 4 | uuid | YES | NO |  |
| group_polls | created_at | 5 | timestamp with time zone | NO | NO | now() |
| group_polls | closes_at | 6 | timestamp with time zone | YES | NO |  |
| group_polls | is_closed | 7 | boolean | NO | NO | false |
| group_polls | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| group_polls | description | 9 | text | YES | NO |  |
| group_polls | status | 10 | text | YES | NO | 'active'::text |
| group_polls | is_multiple_choice | 11 | boolean | YES | NO | false |
| group_polls | ends_at | 12 | timestamp with time zone | YES | NO |  |
| group_post_reactions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_post_reactions | post_id | 2 | uuid | NO | NO |  |
| group_post_reactions | user_id | 3 | uuid | NO | NO |  |
| group_post_reactions | reaction | 4 | text | NO | NO |  |
| group_post_reactions | created_at | 5 | timestamp with time zone | YES | NO | now() |
| group_post_reports_archived | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_post_reports_archived | post_id | 2 | uuid | NO | NO |  |
| group_post_reports_archived | reporter_id | 3 | uuid | NO | NO |  |
| group_post_reports_archived | reason | 4 | text | YES | NO |  |
| group_post_reports_archived | status | 5 | text | NO | NO | 'open'::text |
| group_post_reports_archived | created_at | 6 | timestamp with time zone | NO | NO | now() |
| group_posts | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| group_posts | group_id | 2 | uuid | NO | NO |  |
| group_posts | user_id | 3 | uuid | NO | NO |  |
| group_posts | parent_post_id | 4 | uuid | YES | NO |  |
| group_posts | content | 5 | text | NO | NO |  |
| group_posts | created_at | 6 | timestamp with time zone | YES | NO | now() |
| group_posts | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| group_posts | image_url | 8 | text | YES | NO |  |
| group_posts | has_image | 9 | boolean | YES | NO | false |
| group_posts | status | 10 | text | YES | NO | 'approved'::text |
| group_posts | title | 11 | text | YES | NO |  |
| group_posts | tenant_id | 12 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| group_rate_limits | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_rate_limits | user_id | 2 | uuid | NO | NO |  |
| group_rate_limits | action_type | 3 | text | NO | NO |  |
| group_rate_limits | window_start | 4 | timestamp with time zone | NO | NO | date_trunc('hour'::text, now()) |
| group_rate_limits | count | 5 | integer | NO | NO | 1 |
| group_resources | id | 1 | uuid | NO | NO | gen_random_uuid() |
| group_resources | group_id | 2 | uuid | NO | NO |  |
| group_resources | uploaded_by | 3 | uuid | NO | NO |  |
| group_resources | title | 4 | text | NO | NO |  |
| group_resources | description | 5 | text | YES | NO |  |
| group_resources | resource_type | 6 | text | NO | NO | 'link'::text |
| group_resources | url | 7 | text | YES | NO |  |
| group_resources | storage_path | 8 | text | YES | NO |  |
| group_resources | storage_bucket | 9 | text | YES | NO | 'group-resources'::text |
| group_resources | file_size | 10 | integer | YES | NO |  |
| group_resources | mime_type | 11 | text | YES | NO |  |
| group_resources | is_pinned | 12 | boolean | YES | NO | false |
| group_resources | pin_order | 13 | integer | YES | NO | 0 |
| group_resources | download_count | 14 | integer | YES | NO | 0 |
| group_resources | created_at | 15 | timestamp with time zone | YES | NO | now() |
| group_resources | updated_at | 16 | timestamp with time zone | YES | NO | now() |
| groups | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| groups | name | 2 | text | NO | NO |  |
| groups | description | 3 | text | YES | NO |  |
| groups | created_by | 4 | uuid | YES | NO |  |
| groups | created_at | 5 | timestamp with time zone | YES | NO | now() |
| groups | updated_at | 6 | timestamp with time zone | YES | NO | now() |
| groups | is_private | 7 | boolean | NO | NO | false |
| groups | group_avatar_url | 8 | text | YES | NO |  |
| groups | tags | 9 | ARRAY | YES | NO |  |
| groups | is_admin_only_posts | 10 | boolean | YES | NO | false |
| groups | is_approved | 11 | boolean | NO | NO | false |
| groups | approval_status | 12 | USER-DEFINED | NO | NO | 'pending'::approval_status |
| groups | reviewed_by | 13 | uuid | YES | NO |  |
| groups | reviewed_at | 14 | timestamp with time zone | YES | NO |  |
| groups | is_rejected | 15 | boolean | YES | NO | false |
| groups | rejection_reason | 16 | text | YES | NO |  |
| groups | name_norm | 17 | text | YES | yes |  |
| groups | is_archived | 18 | boolean | NO | NO | false |
| groups | visibility | 19 | USER-DEFINED | NO | NO | 'public'::group_visibility_enum |
| groups | approved_by | 20 | uuid | YES | NO |  |
| groups | approved_at | 21 | timestamp with time zone | YES | NO |  |
| groups | review_notes | 22 | text | YES | NO |  |
| groups | alumni_only | 23 | boolean | NO | NO | false |
| groups | e2e_run_id | 24 | text | YES | NO |  |
| groups | category | 25 | text | YES | NO |  |
| groups | archived_at | 26 | timestamp with time zone | YES | NO |  |
| groups | archive_ttl_days | 27 | integer | YES | NO | 30 |
| groups | unarchived_at | 28 | timestamp with time zone | YES | NO |  |
| groups | tenant_id | 29 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| groups | metadata | 30 | jsonb | YES | NO |  |
| import_batch_rows | id | 1 | uuid | NO | NO | gen_random_uuid() |
| import_batch_rows | batch_id | 2 | uuid | YES | NO |  |
| import_batch_rows | tenant_id | 3 | uuid | YES | NO |  |
| import_batch_rows | source_row_index | 4 | integer | NO | NO |  |
| import_batch_rows | raw_data | 5 | jsonb | NO | NO | '{}'::jsonb |
| import_batch_rows | status | 6 | text | NO | NO | 'pending'::text |
| import_batch_rows | error_message | 7 | text | YES | NO |  |
| import_batch_rows | target_table | 8 | text | YES | NO |  |
| import_batch_rows | target_id | 9 | uuid | YES | NO |  |
| import_batch_rows | created_at | 10 | timestamp with time zone | NO | NO | now() |
| import_batches | id | 1 | uuid | NO | NO | gen_random_uuid() |
| import_batches | csv_import_history_id | 2 | uuid | YES | NO |  |
| import_batches | tenant_id | 3 | uuid | NO | NO |  |
| import_batches | created_by | 4 | uuid | YES | NO |  |
| import_batches | status | 5 | text | NO | NO | 'pending'::text |
| import_batches | summary | 6 | jsonb | NO | NO | '{}'::jsonb |
| import_batches | created_at | 7 | timestamp with time zone | NO | NO | now() |
| import_batches | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| ip_rate_limits | ip_address | 1 | text | NO | NO |  |
| ip_rate_limits | endpoint | 2 | text | NO | NO |  |
| ip_rate_limits | window_start | 3 | timestamp with time zone | NO | NO | now() |
| ip_rate_limits | request_count | 4 | integer | NO | NO | 1 |
| ip_rate_limits | blocked_until | 5 | timestamp with time zone | YES | NO |  |
| job_alert_matches | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_alert_matches | alert_id | 2 | uuid | NO | NO |  |
| job_alert_matches | job_id | 3 | uuid | NO | NO |  |
| job_alert_matches | match_score | 4 | double precision | NO | NO |  |
| job_alert_matches | matched_at | 5 | timestamp with time zone | YES | NO | now() |
| job_alert_matches | email_sent_at | 6 | timestamp with time zone | YES | NO |  |
| job_alert_matches | click_through | 7 | boolean | YES | NO | false |
| job_alert_matches | clicked_at | 8 | timestamp with time zone | YES | NO |  |
| job_alert_matches | created_at | 9 | timestamp with time zone | YES | NO | now() |
| job_alerts | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| job_alerts | user_id | 2 | uuid | NO | NO |  |
| job_alerts | alert_name | 3 | text | NO | NO |  |
| job_alerts | job_titles | 4 | ARRAY | YES | NO |  |
| job_alerts | industries | 5 | ARRAY | YES | NO |  |
| job_alerts | locations | 6 | ARRAY | YES | NO |  |
| job_alerts | job_types | 7 | ARRAY | YES | NO |  |
| job_alerts | min_salary | 8 | integer | YES | NO |  |
| job_alerts | keywords | 9 | ARRAY | YES | NO |  |
| job_alerts | frequency | 10 | text | NO | NO |  |
| job_alerts | is_active | 11 | boolean | NO | NO | true |
| job_alerts | created_at | 12 | timestamp with time zone | NO | NO | now() |
| job_alerts | updated_at | 13 | timestamp with time zone | YES | NO | now() |
| job_alerts | job_type | 14 | text | YES | NO |  |
| job_alerts | location | 15 | text | YES | NO |  |
| job_alerts | max_salary | 16 | integer | YES | NO |  |
| job_alerts | experience_level | 17 | text | YES | NO |  |
| job_alerts | desired_roles | 18 | ARRAY | YES | NO |  |
| job_alerts | desired_industries | 19 | ARRAY | YES | NO |  |
| job_alerts | alert_frequency | 20 | text | YES | NO |  |
| job_alerts | name | 21 | text | YES | NO |  |
| job_alerts | last_sent_at | 22 | timestamp with time zone | YES | NO |  |
| job_alerts | last_email_sent_at | 23 | timestamp with time zone | YES | NO |  |
| job_alerts | e2e_run_id | 24 | text | YES | NO |  |
| job_application_audit | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_application_audit | application_id | 2 | uuid | NO | NO |  |
| job_application_audit | job_id | 3 | uuid | NO | NO |  |
| job_application_audit | applicant_id | 4 | uuid | NO | NO |  |
| job_application_audit | actor_id | 5 | uuid | NO | NO |  |
| job_application_audit | actor_role | 6 | text | NO | NO |  |
| job_application_audit | source | 7 | text | NO | NO |  |
| job_application_audit | old_status | 8 | text | YES | NO |  |
| job_application_audit | new_status | 9 | text | NO | NO |  |
| job_application_audit | reason | 10 | text | YES | NO |  |
| job_application_audit | metadata | 11 | jsonb | YES | NO | '{}'::jsonb |
| job_application_audit | created_at | 12 | timestamp with time zone | NO | NO | now() |
| job_applications | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_applications | job_id | 2 | uuid | YES | NO |  |
| job_applications | applicant_id | 3 | uuid | YES | NO | auth.uid() |
| job_applications | resume_url | 4 | text | YES | NO |  |
| job_applications | cover_letter | 5 | text | YES | NO |  |
| job_applications | status | 6 | text | YES | NO | 'submitted'::text |
| job_applications | created_at | 7 | timestamp with time zone | YES | NO | now() |
| job_applications | updated_at | 8 | timestamp with time zone | YES | NO | now() |
| job_applications | submitted_at | 9 | timestamp with time zone | YES | NO | now() |
| job_applications | job_owner | 10 | uuid | YES | NO |  |
| job_applications | resume_path | 11 | text | YES | NO |  |
| job_applications | version | 12 | integer | YES | NO | 1 |
| job_applications | rejection_reason | 13 | text | YES | NO |  |
| job_applications | employer_internal_notes | 14 | text | YES | NO |  |
| job_applications | offer_letter_url | 15 | text | YES | NO |  |
| job_applications | internal_notes | 16 | text | YES | NO |  |
| job_applications | employer_rating | 17 | integer | YES | NO |  |
| job_applications | tags | 18 | ARRAY | YES | NO | '{}'::text[] |
| job_applications | interview_scheduled_at | 19 | timestamp with time zone | YES | NO |  |
| job_applications | interview_notes | 20 | text | YES | NO |  |
| job_applications | last_status_changed_at | 21 | timestamp with time zone | YES | NO | now() |
| job_applications | status_changed_by | 22 | uuid | YES | NO |  |
| job_applications | employer_message_sent_at | 23 | timestamp with time zone | YES | NO |  |
| job_applications | employer_message_content | 24 | text | YES | NO |  |
| job_applications | offer_response_status | 25 | text | YES | NO |  |
| job_applications | offer_response_timestamp | 26 | timestamp with time zone | YES | NO |  |
| job_applications | offer_expiry_date | 27 | date | YES | NO |  |
| job_applications | offer_letter_signed_url | 28 | text | YES | NO |  |
| job_applications | withdrawal_reason | 29 | text | YES | NO |  |
| job_applications | withdrawn_at | 30 | timestamp with time zone | YES | NO |  |
| job_applications | e2e_run_id | 31 | text | YES | NO |  |
| job_applications | placement_drive_id | 32 | uuid | YES | NO |  |
| job_applications | placement_notes | 33 | text | YES | NO |  |
| job_applications | shortlisted_at | 34 | timestamp with time zone | YES | NO |  |
| job_applications | interview_round | 35 | integer | YES | NO |  |
| job_applications | interview_feedback | 36 | jsonb | YES | NO | '[]'::jsonb |
| job_applications | placement_status | 37 | text | YES | NO | 'applied'::text |
| job_applications | offered_at | 38 | timestamp with time zone | YES | NO |  |
| job_applications | tenant_id | 39 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| job_bookmarks | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_bookmarks | created_at | 2 | timestamp with time zone | NO | NO | now() |
| job_bookmarks | job_id | 3 | uuid | NO | NO |  |
| job_bookmarks | user_id | 4 | uuid | NO | NO |  |
| job_offer_responses | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_offer_responses | application_id | 2 | uuid | NO | NO |  |
| job_offer_responses | response_status | 3 | text | NO | NO |  |
| job_offer_responses | response_timestamp | 4 | timestamp with time zone | YES | NO | now() |
| job_offer_responses | response_notes | 5 | text | YES | NO |  |
| job_offer_responses | created_at | 6 | timestamp with time zone | YES | NO | now() |
| job_offer_responses | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| job_portal_audit_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_portal_audit_log | table_name | 2 | text | NO | NO |  |
| job_portal_audit_log | record_id | 3 | uuid | NO | NO |  |
| job_portal_audit_log | action | 4 | text | NO | NO |  |
| job_portal_audit_log | old_data | 5 | jsonb | YES | NO |  |
| job_portal_audit_log | new_data | 6 | jsonb | YES | NO |  |
| job_portal_audit_log | performed_by | 7 | uuid | YES | NO |  |
| job_portal_audit_log | performed_at | 8 | timestamp with time zone | NO | NO | now() |
| job_portal_audit_log | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| job_portal_audit_log | scope_type | 10 | text | NO | NO | 'tenant'::text |
| job_portal_config | id | 1 | uuid | NO | NO | gen_random_uuid() |
| job_portal_config | key | 2 | text | NO | NO |  |
| job_portal_config | value | 3 | text | NO | NO |  |
| job_portal_config | description | 4 | text | YES | NO |  |
| job_portal_config | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| job_portal_config | created_at | 6 | timestamp with time zone | NO | NO | now() |
| job_portal_config | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| job_postings | id | 1 | uuid | YES | NO |  |
| job_postings | title | 2 | text | YES | NO |  |
| job_postings | company_name | 3 | text | YES | NO |  |
| job_postings | location | 4 | text | YES | NO |  |
| job_postings | job_type | 5 | text | YES | NO |  |
| job_postings | description | 6 | text | YES | NO |  |
| job_postings | requirements | 7 | text | YES | NO |  |
| job_postings | salary_range | 8 | text | YES | NO |  |
| job_postings | application_url | 9 | text | YES | NO |  |
| job_postings | contact_email | 10 | text | YES | NO |  |
| job_postings | expires_at | 11 | timestamp with time zone | YES | NO |  |
| job_postings | posted_by | 12 | uuid | YES | NO |  |
| job_postings | is_active | 13 | boolean | YES | NO |  |
| job_postings | created_at | 14 | timestamp with time zone | YES | NO |  |
| job_postings | updated_at | 15 | timestamp with time zone | YES | NO |  |
| job_postings | education_required | 16 | text | YES | NO |  |
| job_postings | required_skills | 17 | text | YES | NO |  |
| job_postings | deadline | 18 | timestamp with time zone | YES | NO |  |
| job_postings | experience_required | 19 | text | YES | NO |  |
| job_postings | education_level | 20 | text | YES | NO |  |
| job_postings | external_url | 21 | text | YES | NO |  |
| job_postings | industry | 22 | text | YES | NO |  |
| job_postings | application_instructions | 23 | text | YES | NO |  |
| job_postings | user_id | 24 | uuid | YES | NO |  |
| job_postings | is_approved | 25 | boolean | YES | NO |  |
| job_postings | company_id | 26 | uuid | YES | NO |  |
| job_postings | apply_url | 27 | text | YES | NO |  |
| job_postings | is_verified | 28 | boolean | YES | NO |  |
| job_postings | created_by | 29 | uuid | YES | NO |  |
| jobs | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| jobs | title | 2 | text | NO | NO |  |
| jobs | company_name | 3 | text | YES | NO |  |
| jobs | location | 4 | text | NO | NO |  |
| jobs | job_type | 5 | text | YES | NO |  |
| jobs | description | 6 | text | YES | NO |  |
| jobs | requirements | 7 | text | YES | NO |  |
| jobs | salary_range | 8 | text | YES | NO |  |
| jobs | application_url | 9 | text | YES | NO |  |
| jobs | contact_email | 10 | text | YES | NO |  |
| jobs | expires_at | 11 | timestamp with time zone | YES | NO |  |
| jobs | posted_by | 12 | uuid | NO | NO | auth.uid() |
| jobs | is_active | 13 | boolean | YES | NO | true |
| jobs | created_at | 14 | timestamp with time zone | YES | NO | now() |
| jobs | updated_at | 15 | timestamp with time zone | YES | NO | now() |
| jobs | education_required | 16 | text | YES | NO |  |
| jobs | required_skills | 17 | text | YES | NO |  |
| jobs | deadline | 18 | timestamp with time zone | YES | NO |  |
| jobs | experience_required | 19 | text | YES | NO |  |
| jobs | education_level | 20 | text | YES | NO |  |
| jobs | external_url | 21 | text | YES | NO |  |
| jobs | industry | 22 | text | YES | NO |  |
| jobs | application_instructions | 23 | text | YES | NO |  |
| jobs | user_id | 24 | uuid | YES | NO |  |
| jobs | is_approved | 25 | boolean | YES | NO | false |
| jobs | company_id | 26 | uuid | YES | NO |  |
| jobs | apply_url | 27 | text | YES | NO |  |
| jobs | is_verified | 28 | boolean | NO | NO | false |
| jobs | created_by | 29 | uuid | YES | NO |  |
| jobs | primary_role | 30 | text | YES | NO |  |
| jobs | approval_status | 31 | USER-DEFINED | NO | NO | 'pending'::approval_status |
| jobs | reviewed_by | 32 | uuid | YES | NO |  |
| jobs | reviewed_at | 33 | timestamp with time zone | YES | NO |  |
| jobs | is_rejected | 34 | boolean | YES | NO | false |
| jobs | rejection_reason | 35 | text | YES | NO |  |
| jobs | application_deadline | 36 | timestamp with time zone | YES | NO |  |
| jobs | department | 37 | text | YES | NO |  |
| jobs | experience_level | 38 | text | YES | NO |  |
| jobs | salary_min | 39 | bigint | YES | NO |  |
| jobs | salary_max | 40 | bigint | YES | NO |  |
| jobs | skills | 41 | ARRAY | YES | NO |  |
| jobs | status | 42 | text | YES | NO | 'draft'::text |
| jobs | open_at | 43 | timestamp with time zone | YES | NO |  |
| jobs | close_at | 44 | timestamp with time zone | YES | NO |  |
| jobs | logo_url | 45 | text | YES | NO |  |
| jobs | education_requirements | 46 | ARRAY | YES | NO | '{}'::job_education_level[] |
| jobs | contact_name | 47 | text | YES | NO |  |
| jobs | contact_phone | 48 | text | YES | NO |  |
| jobs | e2e_run_id | 49 | text | YES | NO |  |
| jobs | shared_by_profile_id | 50 | uuid | YES | NO |  |
| jobs | raw_job_text | 51 | text | YES | NO |  |
| jobs | job_origin | 52 | text | NO | NO | 'employer_posted'::text |
| jobs | employer_owner_id | 53 | uuid | YES | NO |  |
| jobs | application_management_enabled | 54 | boolean | NO | NO | true |
| jobs | external_apply_url | 55 | text | YES | NO |  |
| jobs | archived_at | 56 | timestamp with time zone | YES | NO |  |
| jobs | archived_by | 57 | uuid | YES | NO |  |
| jobs | placement_drive_id | 58 | uuid | YES | NO |  |
| jobs | placement_visibility | 59 | text | YES | NO | 'all'::text |
| jobs | placement_status | 60 | text | YES | NO | 'not_participating'::text |
| jobs | co_owner_id | 61 | uuid | YES | NO |  |
| jobs | tenant_id | 62 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| jobs | source_type | 63 | text | YES | yes |  |
| mentee_profiles | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentee_profiles | user_id | 2 | uuid | NO | NO |  |
| mentee_profiles | career_goals | 3 | text | YES | NO |  |
| mentee_profiles | areas_seeking_mentorship | 4 | ARRAY | YES | NO |  |
| mentee_profiles | specific_skills_to_develop | 5 | ARRAY | YES | NO |  |
| mentee_profiles | preferred_mentor_characteristics | 6 | ARRAY | YES | NO |  |
| mentee_profiles | time_commitment_available | 7 | text | YES | NO |  |
| mentee_profiles | preferred_communication_method | 8 | ARRAY | YES | NO |  |
| mentee_profiles | statement_of_expectations | 9 | text | YES | NO |  |
| mentee_profiles | created_at | 10 | timestamp with time zone | YES | NO | now() |
| mentee_profiles | updated_at | 11 | timestamp with time zone | YES | NO | now() |
| mentee_profiles | career_direction | 12 | text | YES | NO |  |
| mentee_profiles | areas_to_excel_in | 13 | ARRAY | YES | NO |  |
| mentee_profiles | help_needed | 14 | text | YES | NO |  |
| mentee_profiles | mentor_visibility_consent | 15 | boolean | NO | NO | false |
| mentees | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentees | user_id | 2 | uuid | YES | NO |  |
| mentees | status | 3 | text | YES | NO | 'pending'::text |
| mentees | career_goals | 4 | text | YES | NO |  |
| mentees | preferred_industry | 5 | ARRAY | YES | NO |  |
| mentees | created_at | 6 | timestamp with time zone | YES | NO | now() |
| mentees | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| mentor_availability | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentor_availability | mentor_id | 2 | uuid | YES | NO |  |
| mentor_availability | date | 3 | date | NO | NO |  |
| mentor_availability | start_time | 4 | time without time zone | NO | NO |  |
| mentor_availability | end_time | 5 | time without time zone | NO | NO |  |
| mentor_availability | is_booked | 6 | boolean | YES | NO | false |
| mentor_availability | created_at | 7 | timestamp with time zone | YES | NO | now() |
| mentor_availability | updated_at | 8 | timestamp with time zone | YES | NO | now() |
| mentor_calendar_auth | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentor_calendar_auth | mentor_id | 2 | uuid | NO | NO |  |
| mentor_calendar_auth | google_access_token | 3 | text | NO | NO |  |
| mentor_calendar_auth | google_refresh_token | 4 | text | NO | NO |  |
| mentor_calendar_auth | token_expiry | 5 | timestamp with time zone | NO | NO |  |
| mentor_calendar_auth | consent_status | 6 | text | NO | NO | 'active'::text |
| mentor_calendar_auth | consent_timestamp | 7 | timestamp with time zone | YES | NO | now() |
| mentor_calendar_auth | calendar_sync_enabled | 8 | boolean | YES | NO | true |
| mentor_calendar_auth | calendar_sync_provider | 9 | text | YES | NO | 'google'::text |
| mentor_calendar_auth | metadata | 10 | jsonb | YES | NO | '{}'::jsonb |
| mentor_calendar_auth | created_at | 11 | timestamp with time zone | YES | NO | now() |
| mentor_calendar_auth | updated_at | 12 | timestamp with time zone | YES | NO | now() |
| mentor_profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentor_profiles | user_id | 2 | uuid | YES | NO |  |
| mentor_profiles | mentoring_capacity_hours | 3 | integer | YES | NO | 2 |
| mentor_profiles | areas_of_expertise | 4 | ARRAY | YES | NO |  |
| mentor_profiles | mentoring_preferences | 5 | text | YES | NO |  |
| mentor_profiles | mentoring_experience | 6 | text | YES | NO |  |
| mentor_profiles | mentoring_statement | 7 | text | YES | NO |  |
| mentor_profiles | max_mentees | 8 | integer | YES | NO | 3 |
| mentor_profiles | is_accepting_mentees | 9 | boolean | YES | NO | true |
| mentor_profiles | created_at | 10 | timestamp with time zone | YES | NO | now() |
| mentor_profiles | updated_at | 11 | timestamp with time zone | YES | NO | now() |
| mentor_profiles | default_meeting_link | 12 | text | YES | NO |  |
| mentors | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentors | user_id | 2 | uuid | YES | NO |  |
| mentors | status | 3 | text | YES | NO | 'pending'::text |
| mentors | expertise | 4 | ARRAY | YES | NO |  |
| mentors | mentoring_experience_years | 5 | integer | YES | NO |  |
| mentors | max_mentees | 6 | integer | YES | NO | 5 |
| mentors | created_at | 7 | timestamp with time zone | YES | NO | now() |
| mentors | updated_at | 8 | timestamp with time zone | YES | NO | now() |
| mentors | mentoring_capacity_hours_per_month | 9 | integer | YES | NO |  |
| mentors | mentoring_preferences | 10 | jsonb | YES | NO |  |
| mentors | mentoring_statement | 11 | text | YES | NO |  |
| mentors | mentoring_experience_description | 12 | text | YES | NO |  |
| mentors | visibility_consent | 13 | boolean | NO | NO | true |
| mentors_directory | id | 1 | uuid | YES | NO |  |
| mentors_directory | full_name | 2 | text | YES | NO |  |
| mentors_directory | avatar_url | 3 | text | YES | NO |  |
| mentors_directory | location | 4 | text | YES | NO |  |
| mentors_directory | is_available_for_mentorship | 5 | boolean | YES | NO |  |
| mentors_directory | mentor_status | 6 | text | YES | NO |  |
| mentors_directory | expertise | 7 | ARRAY | YES | NO |  |
| mentors_directory | mentoring_preferences | 8 | jsonb | YES | NO |  |
| mentorship_appointments | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentorship_appointments | availability_id | 2 | uuid | YES | NO |  |
| mentorship_appointments | mentee_id | 3 | uuid | YES | NO |  |
| mentorship_appointments | topic | 4 | text | NO | NO |  |
| mentorship_appointments | notes | 5 | text | YES | NO |  |
| mentorship_appointments | status | 6 | text | YES | NO | 'scheduled'::text |
| mentorship_appointments | feedback_provided | 7 | boolean | YES | NO | false |
| mentorship_appointments | created_at | 8 | timestamp with time zone | YES | NO | now() |
| mentorship_appointments | updated_at | 9 | timestamp with time zone | YES | NO | now() |
| mentorship_appointments | meeting_url | 10 | text | YES | NO |  |
| mentorship_audit_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_audit_log | actor_id | 2 | uuid | YES | NO |  |
| mentorship_audit_log | actor_role | 3 | text | YES | NO |  |
| mentorship_audit_log | entity_type | 4 | text | NO | NO |  |
| mentorship_audit_log | entity_id | 5 | uuid | NO | NO |  |
| mentorship_audit_log | action | 6 | text | NO | NO |  |
| mentorship_audit_log | old_status | 7 | text | YES | NO |  |
| mentorship_audit_log | new_status | 8 | text | YES | NO |  |
| mentorship_audit_log | reason | 9 | text | YES | NO |  |
| mentorship_audit_log | metadata | 10 | jsonb | YES | NO | '{}'::jsonb |
| mentorship_audit_log | created_at | 11 | timestamp with time zone | YES | NO | now() |
| mentorship_audit_log | tenant_id | 12 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| mentorship_audit_log | scope_type | 13 | text | NO | NO | 'tenant'::text |
| mentorship_feedback | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentorship_feedback | mentorship_request_id | 2 | uuid | YES | NO |  |
| mentorship_feedback | submitted_by | 3 | uuid | YES | NO |  |
| mentorship_feedback | rating | 4 | integer | YES | NO |  |
| mentorship_feedback | comments | 5 | text | YES | NO |  |
| mentorship_feedback | created_at | 6 | timestamp with time zone | YES | NO | now() |
| mentorship_goals | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_goals | mentorship_id | 2 | uuid | NO | NO |  |
| mentorship_goals | goal_description | 3 | text | NO | NO |  |
| mentorship_goals | goal_category | 4 | text | YES | NO | 'learning'::text |
| mentorship_goals | created_by | 5 | uuid | NO | NO |  |
| mentorship_goals | target_date | 6 | date | YES | NO |  |
| mentorship_goals | status | 7 | text | YES | NO | 'not_started'::text |
| mentorship_goals | progress_percentage | 8 | integer | YES | NO | 0 |
| mentorship_goals | notes | 9 | text | YES | NO |  |
| mentorship_goals | completed_at | 10 | timestamp with time zone | YES | NO |  |
| mentorship_goals | created_at | 11 | timestamp with time zone | YES | NO | now() |
| mentorship_goals | updated_at | 12 | timestamp with time zone | YES | NO | now() |
| mentorship_messages | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentorship_messages | mentorship_request_id | 2 | uuid | YES | NO |  |
| mentorship_messages | sender_id | 3 | uuid | YES | NO |  |
| mentorship_messages | message | 4 | text | NO | NO |  |
| mentorship_messages | sent_at | 5 | timestamp with time zone | YES | NO | now() |
| mentorship_messages | pinned | 6 | boolean | NO | NO | false |
| mentorship_plans | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_plans | mentee_id | 2 | uuid | YES | NO |  |
| mentorship_plans | mentor_id | 3 | uuid | YES | NO |  |
| mentorship_plans | plan | 4 | jsonb | NO | NO | '[]'::jsonb |
| mentorship_plans | status | 5 | text | YES | NO | 'pending_acceptance'::text |
| mentorship_plans | created_at | 6 | timestamp with time zone | YES | NO | now() |
| mentorship_plans | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| mentorship_programs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_programs | title | 2 | text | NO | NO |  |
| mentorship_programs | description | 3 | text | YES | NO |  |
| mentorship_programs | start_date | 4 | timestamp with time zone | YES | NO |  |
| mentorship_programs | end_date | 5 | timestamp with time zone | YES | NO |  |
| mentorship_programs | is_active | 6 | boolean | YES | NO | true |
| mentorship_programs | created_at | 7 | timestamp with time zone | YES | NO | now() |
| mentorship_programs | updated_at | 8 | timestamp with time zone | YES | NO | now() |
| mentorship_programs | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| mentorship_progress | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_progress | mentorship_id | 2 | uuid | NO | NO |  |
| mentorship_progress | milestone_name | 3 | text | NO | NO |  |
| mentorship_progress | description | 4 | text | YES | NO |  |
| mentorship_progress | status | 5 | text | YES | NO | 'not_started'::text |
| mentorship_progress | target_completion_date | 6 | date | YES | NO |  |
| mentorship_progress | completed_at | 7 | timestamp with time zone | YES | NO |  |
| mentorship_progress | notes | 8 | text | YES | NO |  |
| mentorship_progress | updated_by | 9 | uuid | YES | NO |  |
| mentorship_progress | created_at | 10 | timestamp with time zone | YES | NO | now() |
| mentorship_progress | updated_at | 11 | timestamp with time zone | YES | NO | now() |
| mentorship_rate_limits | user_id | 1 | uuid | NO | NO |  |
| mentorship_rate_limits | request_count | 2 | integer | NO | NO | 0 |
| mentorship_rate_limits | window_start | 3 | timestamp with time zone | NO | NO | now() |
| mentorship_rate_limits | created_at | 4 | timestamp with time zone | NO | NO | now() |
| mentorship_rate_limits | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| mentorship_relationships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_relationships | program_id | 2 | uuid | YES | NO |  |
| mentorship_relationships | mentor_id | 3 | uuid | YES | NO |  |
| mentorship_relationships | mentee_id | 4 | uuid | YES | NO |  |
| mentorship_relationships | status | 5 | text | YES | NO |  |
| mentorship_relationships | created_at | 6 | timestamp with time zone | YES | NO | now() |
| mentorship_relationships | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| mentorship_relationships | start_date | 8 | timestamp with time zone | YES | NO | now() |
| mentorship_relationships | end_date | 9 | timestamp with time zone | YES | NO |  |
| mentorship_relationships | dm_thread_id | 10 | uuid | YES | NO |  |
| mentorship_relationships | mentorship_request_id | 11 | uuid | YES | NO |  |
| mentorship_relationships | goals | 12 | jsonb | YES | NO | '[]'::jsonb |
| mentorship_relationships | progress_percentage | 13 | integer | YES | NO | 0 |
| mentorship_relationships | mentor_feedback | 14 | text | YES | NO |  |
| mentorship_relationships | mentee_feedback | 15 | text | YES | NO |  |
| mentorship_relationships | completion_date | 16 | timestamp with time zone | YES | NO |  |
| mentorship_relationships | calendar_event_id | 17 | text | YES | NO |  |
| mentorship_relationships | calendar_event_status | 18 | text | YES | NO | 'pending'::text |
| mentorship_relationships | acceptance_email_sent_at | 19 | timestamp with time zone | YES | NO |  |
| mentorship_relationships | e2e_run_id | 20 | text | YES | NO |  |
| mentorship_relationships | end_reason | 21 | text | YES | NO |  |
| mentorship_relationships | is_deleted | 22 | boolean | NO | NO | false |
| mentorship_relationships | deleted_at | 23 | timestamp with time zone | YES | NO |  |
| mentorship_relationships | deleted_by | 24 | uuid | YES | NO |  |
| mentorship_relationships | tenant_id | 25 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| mentorship_requests | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentorship_requests | mentee_id | 2 | uuid | YES | NO |  |
| mentorship_requests | mentor_id | 3 | uuid | YES | NO |  |
| mentorship_requests | status | 4 | USER-DEFINED | YES | NO |  |
| mentorship_requests | message | 5 | text | YES | NO |  |
| mentorship_requests | goals | 6 | text | YES | NO |  |
| mentorship_requests | created_at | 7 | timestamp with time zone | YES | NO | now() |
| mentorship_requests | updated_at | 8 | timestamp with time zone | YES | NO | now() |
| mentorship_requests | responded_at | 9 | timestamp with time zone | YES | NO |  |
| mentorship_requests | version | 10 | integer | YES | NO | 1 |
| mentorship_requests | video_meeting_link | 11 | text | YES | NO |  |
| mentorship_requests | google_calendar_event_id | 12 | text | YES | NO |  |
| mentorship_requests | scheduled_start_time | 13 | timestamp with time zone | YES | NO |  |
| mentorship_requests | scheduled_end_time | 14 | timestamp with time zone | YES | NO |  |
| mentorship_requests | is_video_session_scheduled | 15 | boolean | YES | NO | false |
| mentorship_requests | meeting_url | 16 | text | YES | NO |  |
| mentorship_requests | session_notes | 17 | text | YES | NO |  |
| mentorship_requests | duration_minutes | 18 | integer | YES | NO | 30 |
| mentorship_requests | notification_email_sent_at | 19 | timestamp with time zone | YES | NO |  |
| mentorship_requests | e2e_run_id | 20 | text | YES | NO |  |
| mentorship_requests | rejection_reason | 21 | text | YES | NO |  |
| mentorship_requests | is_deleted | 22 | boolean | NO | NO | false |
| mentorship_requests | deleted_at | 23 | timestamp with time zone | YES | NO |  |
| mentorship_requests | deleted_by | 24 | uuid | YES | NO |  |
| mentorship_requests | expires_at | 25 | timestamp with time zone | YES | NO | (now() + '7 days'::interval) |
| mentorship_schedule_audit | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_schedule_audit | mentorship_request_id | 2 | uuid | NO | NO |  |
| mentorship_schedule_audit | action | 3 | text | NO | NO |  |
| mentorship_schedule_audit | old_scheduled_start_time | 4 | timestamp with time zone | YES | NO |  |
| mentorship_schedule_audit | new_scheduled_start_time | 5 | timestamp with time zone | YES | NO |  |
| mentorship_schedule_audit | old_scheduled_end_time | 6 | timestamp with time zone | YES | NO |  |
| mentorship_schedule_audit | new_scheduled_end_time | 7 | timestamp with time zone | YES | NO |  |
| mentorship_schedule_audit | old_meeting_link | 8 | text | YES | NO |  |
| mentorship_schedule_audit | new_meeting_link | 9 | text | YES | NO |  |
| mentorship_schedule_audit | performed_by | 10 | uuid | YES | NO |  |
| mentorship_schedule_audit | created_at | 11 | timestamp with time zone | YES | NO | now() |
| mentorship_schedule_audit | tenant_id | 12 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| mentorship_schedule_audit | scope_type | 13 | text | NO | NO | 'tenant'::text |
| mentorship_session_feedback | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorship_session_feedback | session_id | 2 | uuid | NO | NO |  |
| mentorship_session_feedback | submitted_by | 3 | uuid | NO | NO |  |
| mentorship_session_feedback | rating | 4 | integer | YES | NO |  |
| mentorship_session_feedback | topics_covered | 5 | ARRAY | YES | NO |  |
| mentorship_session_feedback | action_items | 6 | text | YES | NO |  |
| mentorship_session_feedback | feedback_notes | 7 | text | YES | NO |  |
| mentorship_session_feedback | submitted_at | 8 | timestamp with time zone | YES | NO | now() |
| mentorship_sessions | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| mentorship_sessions | mentorship_request_id | 2 | uuid | YES | NO |  |
| mentorship_sessions | scheduled_time | 3 | timestamp with time zone | NO | NO |  |
| mentorship_sessions | duration_minutes | 4 | integer | YES | NO | 30 |
| mentorship_sessions | meeting_url | 5 | text | YES | NO |  |
| mentorship_sessions | notes | 6 | text | YES | NO |  |
| mentorship_sessions | created_at | 7 | timestamp with time zone | YES | NO | now() |
| mentorship_sessions | start_time | 8 | timestamp with time zone | YES | NO |  |
| mentorship_sessions | end_time | 9 | timestamp with time zone | YES | NO |  |
| mentorship_sessions | status | 10 | text | YES | NO |  |
| mentorship_sessions | tenant_id | 11 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| mentorship_stats | total_approved | 1 | bigint | YES | NO |  |
| mentorship_stats | pending_requests | 2 | bigint | YES | NO |  |
| mentorship_stats | rejected_requests | 3 | bigint | YES | NO |  |
| mentorships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| mentorships | created_at | 2 | timestamp with time zone | NO | NO | now() |
| mentorships | mentor_id | 3 | uuid | NO | NO |  |
| mentorships | mentee_id | 4 | uuid | NO | NO |  |
| mentorships | status | 5 | text | NO | NO | 'requested'::text |
| mentorships | goals | 6 | text | YES | NO |  |
| mentorships | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| messages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| messages | conversation_id | 2 | uuid | NO | NO |  |
| messages | sender_id | 3 | uuid | NO | NO |  |
| messages | content | 4 | text | NO | NO |  |
| messages | created_at | 5 | timestamp with time zone | NO | NO | now() |
| messages | read_at | 6 | timestamp with time zone | YES | NO |  |
| messages | recipient_id | 7 | uuid | YES | NO |  |
| messages | updated_at | 8 | timestamp with time zone | YES | NO | now() |
| messages | client_id | 9 | uuid | YES | NO |  |
| messages | client_uuid | 10 | uuid | YES | NO |  |
| messages | tenant_id | 11 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| module_templates | id | 1 | uuid | NO | NO | gen_random_uuid() |
| module_templates | template_key | 2 | text | NO | NO |  |
| module_templates | discipline | 3 | text | NO | NO |  |
| module_templates | module | 4 | text | NO | NO |  |
| module_templates | config | 5 | jsonb | NO | NO | '{}'::jsonb |
| module_templates | is_active | 6 | boolean | NO | NO | true |
| module_templates | version | 7 | integer | NO | NO | 1 |
| module_templates | status | 8 | text | NO | NO | 'draft'::text |
| module_templates | source | 9 | text | YES | NO |  |
| module_templates | publisher | 10 | text | YES | NO |  |
| module_templates | compatibility | 11 | jsonb | NO | NO | '[]'::jsonb |
| module_templates | change_summary | 12 | text | YES | NO |  |
| module_templates | created_at | 13 | timestamp with time zone | NO | NO | now() |
| module_templates | updated_at | 14 | timestamp with time zone | NO | NO | now() |
| networking_group_members | id | 1 | uuid | NO | NO | gen_random_uuid() |
| networking_group_members | group_id | 2 | uuid | YES | NO |  |
| networking_group_members | user_id | 3 | uuid | YES | NO |  |
| networking_group_members | role | 4 | text | YES | NO | 'member'::text |
| networking_group_members | joined_at | 5 | timestamp with time zone | YES | NO | now() |
| networking_groups | id | 1 | uuid | NO | NO | gen_random_uuid() |
| networking_groups | name | 2 | text | NO | NO |  |
| networking_groups | description | 3 | text | YES | NO |  |
| networking_groups | type | 4 | text | YES | NO |  |
| networking_groups | image_url | 5 | text | YES | NO |  |
| networking_groups | visibility | 6 | text | YES | NO | 'public'::text |
| networking_groups | admin_user_ids | 7 | ARRAY | YES | NO |  |
| networking_groups | created_at | 8 | timestamp with time zone | YES | NO | now() |
| networking_groups | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| news | id | 1 | uuid | NO | NO | gen_random_uuid() |
| news | title | 2 | text | NO | NO |  |
| news | slug | 3 | text | NO | NO |  |
| news | content | 4 | text | NO | NO |  |
| news | excerpt | 5 | text | YES | NO |  |
| news | category_id | 6 | uuid | YES | NO |  |
| news | author_id | 7 | uuid | YES | NO |  |
| news | status | 8 | text | NO | NO | 'draft'::text |
| news | featured | 9 | boolean | YES | NO | false |
| news | view_count | 10 | integer | YES | NO | 0 |
| news | published_at | 11 | timestamp with time zone | YES | NO |  |
| news | expires_at | 12 | timestamp with time zone | YES | NO |  |
| news | created_at | 13 | timestamp with time zone | YES | NO | now() |
| news | updated_at | 14 | timestamp with time zone | YES | NO | now() |
| news | group_id | 15 | uuid | YES | NO |  |
| news | featured_image_url | 16 | text | YES | NO |  |
| news | featured_image_path | 17 | text | YES | NO |  |
| news | scheduled_at | 18 | timestamp with time zone | YES | NO |  |
| news | seo_title | 19 | text | YES | NO |  |
| news | seo_description | 20 | text | YES | NO |  |
| news | tenant_id | 21 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| news_audit_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| news_audit_log | actor_id | 2 | uuid | YES | NO |  |
| news_audit_log | entity_id | 3 | uuid | NO | NO |  |
| news_audit_log | action | 4 | text | NO | NO |  |
| news_audit_log | old_status | 5 | text | YES | NO |  |
| news_audit_log | new_status | 6 | text | YES | NO |  |
| news_audit_log | old_featured | 7 | boolean | YES | NO |  |
| news_audit_log | new_featured | 8 | boolean | YES | NO |  |
| news_audit_log | metadata | 9 | jsonb | YES | NO | '{}'::jsonb |
| news_audit_log | created_at | 10 | timestamp with time zone | YES | NO | now() |
| news_audit_log | tenant_id | 11 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| news_audit_log | scope_type | 12 | text | NO | NO | 'tenant'::text |
| news_categories | id | 1 | uuid | NO | NO | gen_random_uuid() |
| news_categories | name | 2 | text | NO | NO |  |
| news_categories | slug | 3 | text | NO | NO |  |
| news_categories | description | 4 | text | YES | NO |  |
| news_categories | created_at | 5 | timestamp with time zone | YES | NO | now() |
| news_comment_audit_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| news_comment_audit_log | actor_id | 2 | uuid | YES | NO |  |
| news_comment_audit_log | comment_id | 3 | uuid | NO | NO |  |
| news_comment_audit_log | news_id | 4 | uuid | NO | NO |  |
| news_comment_audit_log | action | 5 | text | NO | NO |  |
| news_comment_audit_log | old_content | 6 | text | YES | NO |  |
| news_comment_audit_log | new_content | 7 | text | YES | NO |  |
| news_comment_audit_log | created_at | 8 | timestamp with time zone | YES | NO | now() |
| news_comment_audit_log | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| news_comment_audit_log | scope_type | 10 | text | NO | NO | 'tenant'::text |
| news_comments | id | 1 | uuid | NO | NO | gen_random_uuid() |
| news_comments | news_id | 2 | uuid | NO | NO |  |
| news_comments | user_id | 3 | uuid | NO | NO |  |
| news_comments | content | 4 | text | NO | NO |  |
| news_comments | parent_id | 5 | uuid | YES | NO |  |
| news_comments | created_at | 6 | timestamp with time zone | YES | NO | now() |
| news_comments | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| news_views | id | 1 | uuid | NO | NO | gen_random_uuid() |
| news_views | news_id | 2 | uuid | NO | NO |  |
| news_views | user_id | 3 | uuid | YES | NO |  |
| news_views | ip_address | 4 | text | YES | NO |  |
| news_views | viewed_at | 5 | timestamp with time zone | YES | NO | now() |
| notification_audit | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| notification_audit | notification_id | 2 | uuid | NO | NO |  |
| notification_audit | created_by | 3 | uuid | YES | NO |  |
| notification_audit | created_at | 4 | timestamp with time zone | NO | NO | now() |
| notification_audit | event_type | 5 | text | NO | NO |  |
| notification_audit | metadata | 6 | jsonb | NO | NO | '{}'::jsonb |
| notification_audit | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| notification_audit | scope_type | 8 | text | NO | NO | 'tenant'::text |
| notification_audit_log | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| notification_audit_log | notification_id | 2 | uuid | YES | NO |  |
| notification_audit_log | recipient_id | 3 | uuid | NO | NO |  |
| notification_audit_log | notification_type | 4 | text | NO | NO |  |
| notification_audit_log | sent_via | 5 | ARRAY | YES | NO |  |
| notification_audit_log | success | 6 | boolean | NO | NO | true |
| notification_audit_log | error_message | 7 | text | YES | NO |  |
| notification_audit_log | metadata | 8 | jsonb | YES | NO | '{}'::jsonb |
| notification_audit_log | created_at | 9 | timestamp with time zone | NO | NO | now() |
| notification_audit_log | tenant_id | 10 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| notification_audit_log | scope_type | 11 | text | NO | NO | 'tenant'::text |
| notification_delivery_log | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_delivery_log | notification_id | 2 | uuid | YES | NO |  |
| notification_delivery_log | recipient_id | 3 | uuid | YES | NO |  |
| notification_delivery_log | notification_type | 4 | text | YES | NO |  |
| notification_delivery_log | channel | 5 | text | YES | NO |  |
| notification_delivery_log | status | 6 | text | YES | NO |  |
| notification_delivery_log | idempotency_key | 7 | text | YES | NO |  |
| notification_delivery_log | error_message | 8 | text | YES | NO |  |
| notification_delivery_log | provider_message_id | 9 | text | YES | NO |  |
| notification_delivery_log | created_at | 10 | timestamp with time zone | NO | NO | now() |
| notification_digest_queue | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_digest_queue | recipient_id | 2 | uuid | NO | NO |  |
| notification_digest_queue | category | 3 | text | NO | NO |  |
| notification_digest_queue | severity | 4 | USER-DEFINED | NO | NO | 'P4_bulk'::notification_severity |
| notification_digest_queue | item_count | 5 | integer | NO | NO | 1 |
| notification_digest_queue | first_item_at | 6 | timestamp with time zone | NO | NO | now() |
| notification_digest_queue | window_expires_at | 7 | timestamp with time zone | NO | NO | (now() + '00:30:00'::interval) |
| notification_digest_queue | digest_sent | 8 | boolean | NO | NO | false |
| notification_digest_queue | metadata | 9 | jsonb | YES | NO | '{}'::jsonb |
| notification_digest_queue | created_at | 10 | timestamp with time zone | NO | NO | now() |
| notification_digests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_digests | recipient_id | 2 | uuid | NO | NO |  |
| notification_digests | digest_type | 3 | text | NO | NO |  |
| notification_digests | payload | 4 | jsonb | NO | NO | '[]'::jsonb |
| notification_digests | item_count | 5 | integer | NO | NO | 0 |
| notification_digests | scheduled_at | 6 | timestamp with time zone | NO | NO | (now() + '00:15:00'::interval) |
| notification_digests | status | 7 | text | NO | NO | 'pending'::text |
| notification_digests | created_at | 8 | timestamp with time zone | YES | NO | now() |
| notification_digests | updated_at | 9 | timestamp with time zone | YES | NO | now() |
| notification_events | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_events | event_type | 2 | USER-DEFINED | NO | NO |  |
| notification_events | module | 3 | USER-DEFINED | NO | NO |  |
| notification_events | actor_profile_id | 4 | uuid | NO | NO |  |
| notification_events | entity_table | 5 | text | NO | NO |  |
| notification_events | entity_id | 6 | uuid | NO | NO |  |
| notification_events | metadata | 7 | jsonb | NO | NO | '{}'::jsonb |
| notification_events | idempotency_key | 8 | text | YES | NO |  |
| notification_events | created_at | 9 | timestamp with time zone | NO | NO | now() |
| notification_events | processed_at | 10 | timestamp with time zone | YES | NO |  |
| notification_preferences | id | 1 | uuid | NO | NO | gen_random_uuid() |
| notification_preferences | user_id | 2 | uuid | YES | NO |  |
| notification_preferences | notification_type | 3 | text | NO | NO |  |
| notification_preferences | email_enabled | 4 | boolean | YES | NO | true |
| notification_preferences | push_enabled | 5 | boolean | YES | NO | true |
| notification_preferences | in_app_enabled | 6 | boolean | YES | NO | true |
| notification_preferences | created_at | 7 | timestamp with time zone | YES | NO | now() |
| notification_preferences | updated_at | 8 | timestamp with time zone | YES | NO | now() |
| notification_preferences | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| notification_preferences | category | 10 | USER-DEFINED | YES | NO |  |
| notification_preferences | frequency | 11 | USER-DEFINED | YES | NO | 'immediate'::notification_frequency |
| notification_preferences | priority | 12 | USER-DEFINED | YES | NO | 'normal'::notification_priority_level |
| notification_preferences | telegram_enabled | 13 | boolean | YES | NO | false |
| notification_preferences | digest_enabled | 14 | boolean | YES | NO | false |
| notification_provider_configs | key | 1 | text | NO | NO |  |
| notification_provider_configs | enabled | 2 | boolean | NO | NO | false |
| notification_provider_configs | is_mock | 3 | boolean | NO | NO | false |
| notification_provider_configs | metadata | 4 | jsonb | YES | NO | '{}'::jsonb |
| notification_provider_configs | updated_at | 5 | timestamp with time zone | NO | NO | now() |
| notification_stats | type | 1 | text | YES | NO |  |
| notification_stats | total_sent | 2 | bigint | YES | NO |  |
| notification_stats | read_count | 3 | bigint | YES | NO |  |
| notification_stats | unread_count | 4 | bigint | YES | NO |  |
| notification_stats | avg_read_time_seconds | 5 | numeric | YES | NO |  |
| notification_stats | last_sent_at | 6 | timestamp with time zone | YES | NO |  |
| notifications | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| notifications | title | 2 | text | YES | NO |  |
| notifications | message | 3 | text | NO | NO |  |
| notifications | link | 4 | text | YES | NO |  |
| notifications | is_read | 5 | boolean | YES | NO | false |
| notifications | created_at | 6 | timestamp with time zone | YES | NO | now() |
| notifications | updated_at | 7 | timestamp with time zone | YES | NO | now() |
| notifications | type | 8 | text | NO | NO | 'system'::text |
| notifications | recipient_id | 9 | uuid | NO | NO |  |
| notifications | sender_id | 10 | uuid | YES | NO |  |
| notifications | event_id | 11 | uuid | YES | NO |  |
| notifications | profile_id | 12 | uuid | YES | NO |  |
| notifications | read_at | 13 | timestamp with time zone | YES | NO |  |
| notifications | user_id | 14 | uuid | YES | NO |  |
| notifications | metadata | 15 | jsonb | NO | NO | '{}'::jsonb |
| notifications | body | 16 | text | YES | NO |  |
| notifications | module | 17 | USER-DEFINED | NO | NO | 'system'::notification_module |
| notifications | type_enum | 18 | USER-DEFINED | YES | NO |  |
| notifications | idempotency_key | 19 | text | YES | NO |  |
| notifications | audience | 20 | USER-DEFINED | YES | NO | 'user'::notification_audience_enum |
| notifications | tenant_id | 21 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| notifications | is_bell_visible | 22 | boolean | YES | NO |  |
| notifications | group_id | 23 | uuid | YES | NO |  |
| notifications | subject_user_id | 24 | uuid | YES | NO |  |
| notifications | e2e_run_id | 25 | text | YES | NO |  |
| offer_letters | id | 1 | uuid | NO | NO | gen_random_uuid() |
| offer_letters | job_id | 2 | uuid | NO | NO |  |
| offer_letters | application_id | 3 | uuid | NO | NO |  |
| offer_letters | employer_id | 4 | uuid | NO | NO |  |
| offer_letters | applicant_id | 5 | uuid | NO | NO |  |
| offer_letters | file_path | 6 | text | NO | NO |  |
| offer_letters | file_name | 7 | text | NO | NO |  |
| offer_letters | sent_at | 8 | timestamp with time zone | YES | NO | now() |
| offer_letters | viewed_at | 9 | timestamp with time zone | YES | NO |  |
| offer_letters | status | 10 | text | NO | NO | 'sent'::text |
| offer_letters | notes | 11 | text | YES | NO |  |
| offer_letters | created_at | 12 | timestamp with time zone | YES | NO | now() |
| offer_letters | updated_at | 13 | timestamp with time zone | YES | NO | now() |
| offer_letters | expires_at | 14 | timestamp with time zone | YES | NO |  |
| offer_letters | offer_source | 15 | text | NO | NO | 'employer'::text |
| offer_letters | ctc | 16 | numeric | YES | NO |  |
| offer_letters | role | 17 | text | YES | NO |  |
| offer_letters | location | 18 | text | YES | NO |  |
| offer_letters | joining_date | 19 | date | YES | NO |  |
| offer_letters | responded_at | 20 | timestamp with time zone | YES | NO |  |
| offer_letters | response_notes | 21 | text | YES | NO |  |
| package_features | id | 1 | uuid | NO | NO | gen_random_uuid() |
| package_features | package_id | 2 | uuid | NO | NO |  |
| package_features | feature_key | 3 | text | NO | NO |  |
| package_features | is_included | 4 | boolean | NO | NO | true |
| package_features | is_addon | 5 | boolean | NO | NO | false |
| package_features | created_at | 6 | timestamp with time zone | NO | NO | now() |
| packages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| packages | package_key | 2 | text | NO | NO |  |
| packages | display_name | 3 | text | NO | NO |  |
| packages | description | 4 | text | YES | NO |  |
| packages | tier_order | 5 | integer | NO | NO | 0 |
| packages | price_monthly_cents | 6 | integer | NO | NO | 0 |
| packages | price_annual_cents | 7 | integer | NO | NO | 0 |
| packages | currency | 8 | text | NO | NO | 'USD'::text |
| packages | is_active | 9 | boolean | NO | NO | true |
| packages | is_custom | 10 | boolean | NO | NO | false |
| packages | metadata | 11 | jsonb | NO | NO | '{}'::jsonb |
| packages | created_at | 12 | timestamp with time zone | NO | NO | now() |
| packages | updated_at | 13 | timestamp with time zone | NO | NO | now() |
| password_reset_tokens | id | 1 | uuid | NO | NO | gen_random_uuid() |
| password_reset_tokens | profile_id | 2 | uuid | NO | NO |  |
| password_reset_tokens | token_hash | 3 | text | NO | NO |  |
| password_reset_tokens | expires_at | 4 | timestamp with time zone | NO | NO |  |
| password_reset_tokens | used_at | 5 | timestamp with time zone | YES | NO |  |
| password_reset_tokens | created_at | 6 | timestamp with time zone | NO | NO | now() |
| payment_rate_limits | id | 1 | uuid | NO | NO | gen_random_uuid() |
| payment_rate_limits | user_id | 2 | uuid | NO | NO |  |
| payment_rate_limits | action_type | 3 | text | NO | NO |  |
| payment_rate_limits | request_count | 4 | integer | NO | NO | 1 |
| payment_rate_limits | window_start | 5 | timestamp with time zone | NO | NO | date_trunc('hour'::text, now()) |
| payment_settings | key | 1 | text | NO | NO |  |
| payment_settings | value | 2 | text | NO | NO |  |
| payment_settings | value_type | 3 | text | NO | NO |  |
| payment_settings | description | 4 | text | YES | NO |  |
| payment_settings | updated_by | 5 | uuid | YES | NO |  |
| payment_settings | updated_at | 6 | timestamp with time zone | YES | NO | now() |
| permissions | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| permissions | name | 2 | text | NO | NO |  |
| permissions | description | 3 | text | YES | NO |  |
| permissions | created_at | 4 | timestamp with time zone | NO | NO | timezone('utc'::text, now()) |
| permissions | updated_at | 5 | timestamp with time zone | NO | NO | timezone('utc'::text, now()) |
| placement_drives | id | 1 | uuid | NO | NO | gen_random_uuid() |
| placement_drives | title | 2 | text | NO | NO |  |
| placement_drives | description | 3 | text | YES | NO |  |
| placement_drives | company_id | 4 | uuid | YES | NO |  |
| placement_drives | academic_year | 5 | text | NO | NO |  |
| placement_drives | season | 6 | text | NO | NO |  |
| placement_drives | drive_type | 7 | text | NO | NO | 'campus'::text |
| placement_drives | status | 8 | text | NO | NO | 'draft'::text |
| placement_drives | open_at | 9 | timestamp with time zone | YES | NO |  |
| placement_drives | close_at | 10 | timestamp with time zone | YES | NO |  |
| placement_drives | created_by | 11 | uuid | YES | NO |  |
| placement_drives | updated_by | 12 | uuid | YES | NO |  |
| placement_drives | created_at | 13 | timestamp with time zone | NO | NO | now() |
| placement_drives | updated_at | 14 | timestamp with time zone | NO | NO | now() |
| placement_drives | is_deleted | 15 | boolean | NO | NO | false |
| placement_drives | tenant_id | 16 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| placement_eligibility_overrides | id | 1 | uuid | NO | NO | gen_random_uuid() |
| placement_eligibility_overrides | application_id | 2 | uuid | NO | NO |  |
| placement_eligibility_overrides | eligible | 3 | boolean | NO | NO |  |
| placement_eligibility_overrides | reason | 4 | text | NO | NO |  |
| placement_eligibility_overrides | created_by | 5 | uuid | YES | NO |  |
| placement_eligibility_overrides | created_at | 6 | timestamp with time zone | NO | NO | now() |
| placement_eligibility_rules | id | 1 | uuid | NO | NO | gen_random_uuid() |
| placement_eligibility_rules | placement_drive_id | 2 | uuid | YES | NO |  |
| placement_eligibility_rules | job_id | 3 | uuid | YES | NO |  |
| placement_eligibility_rules | rule_name | 4 | text | NO | NO |  |
| placement_eligibility_rules | rule_json | 5 | jsonb | YES | NO | '{}'::jsonb |
| placement_eligibility_rules | min_cgpa | 6 | numeric | YES | NO |  |
| placement_eligibility_rules | max_backlogs | 7 | integer | YES | NO | 0 |
| placement_eligibility_rules | eligible_departments | 8 | ARRAY | YES | NO | '{}'::text[] |
| placement_eligibility_rules | eligible_batches | 9 | ARRAY | YES | NO | '{}'::text[] |
| placement_eligibility_rules | manual_override_allowed | 10 | boolean | YES | NO | false |
| placement_eligibility_rules | is_active | 11 | boolean | YES | NO | true |
| placement_eligibility_rules | created_by | 12 | uuid | YES | NO |  |
| placement_eligibility_rules | updated_by | 13 | uuid | YES | NO |  |
| placement_eligibility_rules | created_at | 14 | timestamp with time zone | NO | NO | now() |
| placement_eligibility_rules | updated_at | 15 | timestamp with time zone | NO | NO | now() |
| privacy_consents | id | 1 | uuid | NO | NO | gen_random_uuid() |
| privacy_consents | user_id | 2 | uuid | NO | NO |  |
| privacy_consents | consent_type | 3 | text | NO | NO |  |
| privacy_consents | granted | 4 | boolean | NO | NO | false |
| privacy_consents | consent_version | 5 | text | NO | NO |  |
| privacy_consents | source | 6 | text | YES | NO |  |
| privacy_consents | created_at | 7 | timestamp with time zone | NO | NO | now() |
| privacy_consents | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| privacy_incidents | id | 1 | uuid | NO | NO | gen_random_uuid() |
| privacy_incidents | incident_type | 2 | text | NO | NO |  |
| privacy_incidents | severity | 3 | text | NO | NO |  |
| privacy_incidents | status | 4 | text | NO | NO | 'open'::text |
| privacy_incidents | summary | 5 | text | NO | NO |  |
| privacy_incidents | details | 6 | text | YES | NO |  |
| privacy_incidents | affected_users_count | 7 | integer | YES | NO |  |
| privacy_incidents | reported_by | 8 | uuid | YES | NO |  |
| privacy_incidents | resolved_at | 9 | timestamp with time zone | YES | NO |  |
| privacy_incidents | created_at | 10 | timestamp with time zone | NO | NO | now() |
| privacy_incidents | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| profile_about_view | id | 1 | uuid | YES | NO |  |
| profile_about_view | about_display | 2 | text | YES | NO |  |
| profile_achievements | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_achievements | profile_id | 2 | uuid | NO | NO |  |
| profile_achievements | category | 3 | USER-DEFINED | NO | NO |  |
| profile_achievements | title | 4 | text | NO | NO |  |
| profile_achievements | organization | 5 | text | YES | NO |  |
| profile_achievements | year | 6 | integer | YES | NO |  |
| profile_achievements | url | 7 | text | YES | NO |  |
| profile_achievements | description | 8 | text | YES | NO |  |
| profile_achievements | created_at | 9 | timestamp with time zone | NO | NO | now() |
| profile_achievements | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| profile_achievements_view | id | 1 | uuid | YES | NO |  |
| profile_achievements_view | achievements | 2 | jsonb | YES | NO |  |
| profile_achievements_view | skills | 3 | jsonb | YES | NO |  |
| profile_approval_audit | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_approval_audit | profile_id | 2 | uuid | NO | NO |  |
| profile_approval_audit | admin_id | 3 | uuid | YES | NO |  |
| profile_approval_audit | old_approval_status | 4 | USER-DEFINED | YES | NO |  |
| profile_approval_audit | new_approval_status | 5 | USER-DEFINED | YES | NO |  |
| profile_approval_audit | old_is_approved | 6 | boolean | YES | NO |  |
| profile_approval_audit | new_is_approved | 7 | boolean | YES | NO |  |
| profile_approval_audit | old_alumni_verification_status | 8 | text | YES | NO |  |
| profile_approval_audit | new_alumni_verification_status | 9 | text | YES | NO |  |
| profile_approval_audit | decision | 10 | text | NO | NO |  |
| profile_approval_audit | notes | 11 | text | YES | NO |  |
| profile_approval_audit | created_at | 12 | timestamp with time zone | NO | NO | now() |
| profile_approval_log | id | 1 | bigint | NO | NO | nextval('profile_approval_log_id_seq'::regclass) |
| profile_approval_log | profile_id | 2 | uuid | NO | NO |  |
| profile_approval_log | changed_at | 3 | timestamp with time zone | NO | NO | now() |
| profile_approval_log | changed_by | 4 | uuid | YES | NO |  |
| profile_approval_log | old_approval_status | 5 | USER-DEFINED | YES | NO |  |
| profile_approval_log | new_approval_status | 6 | USER-DEFINED | YES | NO |  |
| profile_approval_log | old_is_active | 7 | boolean | YES | NO |  |
| profile_approval_log | new_is_active | 8 | boolean | YES | NO |  |
| profile_approval_log | old_is_deleted | 9 | boolean | YES | NO |  |
| profile_approval_log | new_is_deleted | 10 | boolean | YES | NO |  |
| profile_approval_log | old_show_in_directory | 11 | boolean | YES | NO |  |
| profile_approval_log | new_show_in_directory | 12 | boolean | YES | NO |  |
| profile_approval_log | notes | 13 | text | YES | NO |  |
| profile_bookmarks | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_bookmarks | user_id | 2 | uuid | NO | NO |  |
| profile_bookmarks | profile_id | 3 | uuid | NO | NO |  |
| profile_bookmarks | notes | 4 | text | YES | NO |  |
| profile_bookmarks | created_at | 5 | timestamp with time zone | NO | NO | now() |
| profile_degrees | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_degrees | profile_id | 2 | uuid | NO | NO |  |
| profile_degrees | degree_code | 3 | text | NO | NO |  |
| profile_degrees | institution_name | 4 | text | YES | NO |  |
| profile_degrees | graduation_year | 5 | integer | YES | NO |  |
| profile_degrees | is_primary | 6 | boolean | NO | NO | false |
| profile_degrees | created_at | 7 | timestamp with time zone | NO | NO | now() |
| profile_degrees | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| profile_degrees | program_name | 9 | text | YES | NO |  |
| profile_education_view | id | 1 | uuid | YES | NO |  |
| profile_education_view | education_display | 2 | jsonb | YES | NO |  |
| profile_experience_view | profile_id | 1 | uuid | YES | NO |  |
| profile_experience_view | years_experience | 2 | integer | YES | NO |  |
| profile_field_templates | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_field_templates | template_key | 2 | text | NO | NO |  |
| profile_field_templates | discipline | 3 | text | NO | NO |  |
| profile_field_templates | field_key | 4 | text | NO | NO |  |
| profile_field_templates | field_type | 5 | text | NO | NO |  |
| profile_field_templates | label | 6 | text | NO | NO |  |
| profile_field_templates | placeholder | 7 | text | YES | NO |  |
| profile_field_templates | help_text | 8 | text | YES | NO |  |
| profile_field_templates | default_value | 9 | jsonb | NO | NO | '{}'::jsonb |
| profile_field_templates | is_required | 10 | boolean | NO | NO | false |
| profile_field_templates | validation_rule | 11 | jsonb | NO | NO | '{}'::jsonb |
| profile_field_templates | display_order | 12 | integer | NO | NO | 0 |
| profile_field_templates | is_active | 13 | boolean | NO | NO | true |
| profile_field_templates | version | 14 | integer | NO | NO | 1 |
| profile_field_templates | status | 15 | text | NO | NO | 'draft'::text |
| profile_field_templates | source | 16 | text | YES | NO |  |
| profile_field_templates | publisher | 17 | text | YES | NO |  |
| profile_field_templates | compatibility | 18 | jsonb | NO | NO | '[]'::jsonb |
| profile_field_templates | change_summary | 19 | text | YES | NO |  |
| profile_field_templates | created_at | 20 | timestamp with time zone | NO | NO | now() |
| profile_field_templates | updated_at | 21 | timestamp with time zone | NO | NO | now() |
| profile_social_links | id | 1 | uuid | YES | NO |  |
| profile_social_links | social_links | 2 | jsonb | YES | NO |  |
| profile_views | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profile_views | viewer_id | 2 | uuid | NO | NO |  |
| profile_views | viewed_id | 3 | uuid | NO | NO |  |
| profile_views | source | 4 | text | YES | NO | 'directory'::text |
| profile_views | created_at | 5 | timestamp with time zone | NO | NO | now() |
| profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| profiles | email | 2 | text | NO | NO |  |
| profiles | first_name | 3 | text | YES | NO |  |
| profiles | last_name | 4 | text | YES | NO |  |
| profiles | full_name | 5 | text | YES | NO |  |
| profiles | avatar_url | 6 | text | YES | NO |  |
| profiles | graduation_year | 7 | integer | YES | NO |  |
| profiles | degree | 8 | text | YES | NO |  |
| profiles | major | 9 | text | YES | NO |  |
| profiles | current_company | 10 | text | YES | NO |  |
| profiles | current_position | 11 | text | YES | NO |  |
| profiles | location | 12 | text | YES | NO |  |
| profiles | bio | 13 | text | YES | NO |  |
| profiles | linkedin_url | 14 | text | YES | NO |  |
| profiles | twitter_url | 15 | text | YES | NO |  |
| profiles | website_url | 16 | text | YES | NO |  |
| profiles | is_verified | 17 | boolean | YES | NO | false |
| profiles | is_mentor | 18 | boolean | YES | NO | false |
| profiles | created_at | 19 | timestamp with time zone | YES | NO | now() |
| profiles | updated_at | 20 | timestamp with time zone | YES | NO | now() |
| profiles | mentor_availability | 21 | text | YES | NO |  |
| profiles | mentor_topics | 22 | ARRAY | YES | NO |  |
| profiles | mentor_status | 23 | text | YES | NO | 'pending'::text |
| profiles | mentee_status | 24 | text | YES | NO | 'pending'::text |
| profiles | alumni_verification_status | 25 | text | YES | NO | 'pending'::text |
| profiles | verification_document_url | 26 | text | YES | NO |  |
| profiles | verification_notes | 27 | text | YES | NO |  |
| profiles | verification_reviewed_by | 28 | uuid | YES | NO |  |
| profiles | verification_reviewed_at | 29 | timestamp with time zone | YES | NO |  |
| profiles | department | 30 | text | YES | NO |  |
| profiles | phone | 31 | text | YES | NO |  |
| profiles | facebook_id | 32 | text | YES | NO |  |
| profiles | skills | 33 | jsonb | YES | NO | '[]'::jsonb |
| profiles | account_type | 34 | text | YES | NO |  |
| profiles | student_id | 35 | text | YES | NO |  |
| profiles | is_employer | 36 | boolean | YES | NO | false |
| profiles | company_name | 37 | text | YES | NO |  |
| profiles | company_website | 38 | text | YES | NO |  |
| profiles | industry | 39 | text | YES | NO |  |
| profiles | phone_number | 40 | text | YES | NO |  |
| profiles | is_admin | 41 | boolean | YES | NO | false |
| profiles | role | 42 | USER-DEFINED | NO | NO | 'alumni'::app_role_enum |
| profiles | job_title | 43 | text | YES | NO |  |
| profiles | years_experience | 44 | integer | YES | NO |  |
| profiles | current_location | 45 | text | YES | NO |  |
| profiles | degree_program | 46 | text | YES | NO |  |
| profiles | current_job_title | 47 | text | YES | NO |  |
| profiles | major_specialization | 48 | text | YES | NO |  |
| profiles | biography | 49 | text | YES | NO |  |
| profiles | privacy_level | 50 | text | YES | NO | 'public'::text |
| profiles | is_online | 51 | boolean | YES | NO | false |
| profiles | last_seen | 52 | timestamp with time zone | YES | NO |  |
| profiles | username | 53 | text | YES | NO |  |
| profiles | about | 54 | text | YES | NO |  |
| profiles | headline | 55 | text | YES | NO |  |
| profiles | company | 56 | text | YES | NO |  |
| profiles | experience | 57 | text | YES | NO |  |
| profiles | specialization | 58 | text | YES | NO |  |
| profiles | achievements | 59 | jsonb | YES | NO | '[]'::jsonb |
| profiles | interests | 60 | jsonb | YES | NO | '[]'::jsonb |
| profiles | languages | 61 | ARRAY | YES | NO | '{}'::text[] |
| profiles | social_links | 62 | jsonb | YES | NO | '{}'::jsonb |
| profiles | verified | 63 | boolean | NO | NO | false |
| profiles | batch_year | 64 | integer | YES | NO |  |
| profiles | resume_url | 65 | text | YES | NO |  |
| profiles | wants_job_alerts | 66 | boolean | YES | NO | false |
| profiles | website | 67 | text | YES | NO |  |
| profiles | is_available_for_mentorship | 68 | boolean | YES | NO | false |
| profiles | mentorship_topics | 69 | ARRAY | YES | NO |  |
| profiles | date_of_birth | 70 | date | YES | NO |  |
| profiles | company_location | 71 | text | YES | NO |  |
| profiles | primary_role | 72 | text | YES | NO |  |
| profiles | batch | 73 | text | YES | NO |  |
| profiles | show_in_directory | 74 | boolean | YES | NO | true |
| profiles | privacy_settings | 75 | jsonb | YES | NO | '{}'::jsonb |
| profiles | rejection_comment | 76 | text | YES | NO |  |
| profiles | rejected_by | 77 | uuid | YES | NO |  |
| profiles | rejection_date | 78 | timestamp with time zone | YES | NO |  |
| profiles | admin_notes | 79 | text | YES | NO |  |
| profiles | clarification_comment | 80 | text | YES | NO |  |
| profiles | rejection_reason | 81 | text | YES | NO |  |
| profiles | is_deleted | 82 | boolean | NO | NO | false |
| profiles | deleted_at | 83 | timestamp with time zone | YES | NO |  |
| profiles | deleted_by | 84 | uuid | YES | NO |  |
| profiles | is_approved | 85 | boolean | NO | NO | false |
| profiles | verified_at | 86 | timestamp with time zone | YES | NO |  |
| profiles | degree_code | 87 | text | YES | NO |  |
| profiles | education | 88 | jsonb | YES | NO | '[]'::jsonb |
| profiles | work_experience | 89 | jsonb | YES | NO | '[]'::jsonb |
| profiles | positions | 90 | jsonb | YES | NO | '[]'::jsonb |
| profiles | profession | 91 | text | YES | NO |  |
| profiles | location_city | 92 | text | YES | NO |  |
| profiles | location_country | 93 | text | YES | NO |  |
| profiles | company_size | 94 | text | YES | NO |  |
| profiles | approval_status | 95 | USER-DEFINED | NO | NO | 'pending'::profile_approval_status |
| profiles | is_hidden | 96 | boolean | NO | NO | false |
| profiles | visibility | 97 | text | YES | NO | 'public'::text |
| profiles | extra | 98 | jsonb | YES | NO | '{}'::jsonb |
| profiles | is_active | 99 | boolean | YES | NO | true |
| profiles | verified_by | 100 | uuid | YES | NO |  |
| profiles | approved_at | 101 | timestamp with time zone | YES | NO |  |
| profiles | approval_reason | 102 | text | YES | NO |  |
| profiles | department_id | 103 | uuid | YES | NO |  |
| profiles | avatar_path | 104 | text | YES | NO |  |
| profiles | expected_graduation_year | 105 | integer | YES | NO |  |
| profiles | approval_reviewed_by | 106 | uuid | YES | NO |  |
| profiles | approval_reviewed_at | 107 | timestamp with time zone | YES | NO |  |
| profiles | avatar_source | 108 | text | YES | NO |  |
| profiles | avatar_storage_bucket | 109 | text | YES | NO |  |
| profiles | max_mentees | 110 | integer | NO | NO | 5 |
| profiles | is_data_purged | 111 | boolean | YES | NO | false |
| profiles | blocked_at | 112 | timestamp with time zone | YES | NO |  |
| profiles | blocked_reason | 113 | text | YES | NO |  |
| profiles | version | 114 | integer | YES | NO | 1 |
| profiles | calendar_sync_enabled | 115 | boolean | YES | NO | false |
| profiles | calendar_sync_provider | 116 | text | YES | NO |  |
| profiles | calendar_sync_consent | 117 | boolean | YES | NO | false |
| profiles | calendar_sync_consent_at | 118 | timestamp with time zone | YES | NO |  |
| profiles | calendar_sync_consent_ip | 119 | text | YES | NO |  |
| profiles | calendar_sync_consent_user_agent | 120 | text | YES | NO |  |
| profiles | calendar_sync_revoked_at | 121 | timestamp with time zone | YES | NO |  |
| profiles | calendar_sync_revocation_reason | 122 | text | YES | NO |  |
| profiles | digest_preference | 123 | text | YES | NO | 'weekly'::text |
| profiles | profile_completion_percentage | 124 | integer | YES | NO | 0 |
| profiles | ai_profile_generated | 125 | boolean | YES | NO | false |
| profiles | e2e_run_id | 126 | text | YES | NO |  |
| profiles | telegram_chat_id | 127 | text | YES | NO |  |
| profiles | telegram_connected_at | 128 | timestamp with time zone | YES | NO |  |
| profiles | telegram_username | 129 | text | YES | NO |  |
| profiles | placement_profile_complete | 130 | boolean | YES | NO | false |
| profiles | plan | 131 | text | YES | NO | 'starter'::text |
| profiles | onboarding_completed_at | 132 | timestamp with time zone | YES | NO |  |
| profiles | onboarding_skipped | 133 | boolean | YES | NO | false |
| profiles | onboarding_version | 134 | text | YES | NO | 'v1'::text |
| profiles | warned_until | 135 | timestamp with time zone | YES | NO |  |
| profiles | warning_reason | 136 | text | YES | NO |  |
| profiles | warned_at | 137 | timestamp with time zone | YES | NO |  |
| profiles | warning_count | 138 | integer | NO | NO | 0 |
| profiles | mindset | 139 | text | YES | NO |  |
| profiles | mental_health | 140 | text | YES | NO |  |
| profiles | approach | 141 | text | YES | NO |  |
| profiles | thought_process | 142 | text | YES | NO |  |
| profiles | cognitive_skills | 143 | text | YES | NO |  |
| profiles | tenant_id | 144 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| profiles | is_profile_complete | 145 | boolean | YES | yes |  |
| profiles | cover_image | 146 | text | YES | NO |  |
| programs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| programs | name | 2 | text | NO | NO |  |
| programs | created_at | 3 | timestamp with time zone | NO | NO | now() |
| programs | slug | 4 | text | YES | yes |  |
| programs | tenant_id | 5 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| public_profiles_view | id | 1 | uuid | YES | NO |  |
| public_profiles_view | full_name | 2 | text | YES | NO |  |
| public_profiles_view | avatar_url | 3 | text | YES | NO |  |
| public_profiles_view | current_location | 4 | text | YES | NO |  |
| public_profiles_view | company_name | 5 | text | YES | NO |  |
| public_profiles_view | graduation_year | 6 | integer | YES | NO |  |
| public_profiles_view_old | id | 1 | uuid | YES | NO |  |
| public_profiles_view_old | first_name | 2 | text | YES | NO |  |
| public_profiles_view_old | last_name | 3 | text | YES | NO |  |
| public_profiles_view_old | full_name | 4 | text | YES | NO |  |
| public_profiles_view_old | avatar_url | 5 | text | YES | NO |  |
| public_profiles_view_old | graduation_year | 6 | integer | YES | NO |  |
| public_profiles_view_old | degree_program | 7 | text | YES | NO |  |
| public_profiles_view_old | current_job_title | 8 | text | YES | NO |  |
| public_profiles_view_old | company_name | 9 | text | YES | NO |  |
| public_profiles_view_old | location | 10 | text | YES | NO |  |
| public_profiles_view_old | social_links | 11 | jsonb | YES | NO |  |
| public_profiles_view_old | headline | 12 | text | YES | NO |  |
| public_profiles_view_old | is_mentor | 13 | boolean | YES | NO |  |
| public_profiles_view_old | is_employer | 14 | boolean | YES | NO |  |
| public_profiles_view_v2 | id | 1 | uuid | YES | NO |  |
| public_profiles_view_v2 | full_name | 2 | text | YES | NO |  |
| public_profiles_view_v2 | avatar_url | 3 | text | YES | NO |  |
| public_profiles_view_v2 | current_location | 4 | text | YES | NO |  |
| public_profiles_view_v2 | company_name | 5 | text | YES | NO |  |
| public_profiles_view_v2 | graduation_year | 6 | integer | YES | NO |  |
| push_mock_outbox | id | 1 | uuid | NO | NO | gen_random_uuid() |
| push_mock_outbox | user_id | 2 | uuid | YES | NO |  |
| push_mock_outbox | token | 3 | text | YES | NO |  |
| push_mock_outbox | title | 4 | text | YES | NO |  |
| push_mock_outbox | body | 5 | text | YES | NO |  |
| push_mock_outbox | status | 6 | text | NO | NO | 'mock_sent'::text |
| push_mock_outbox | created_at | 7 | timestamp with time zone | NO | NO | now() |
| push_tokens | id | 1 | uuid | NO | NO | gen_random_uuid() |
| push_tokens | user_id | 2 | uuid | NO | NO |  |
| push_tokens | token | 3 | text | NO | NO |  |
| push_tokens | platform | 4 | text | NO | NO | 'web'::text |
| push_tokens | is_active | 5 | boolean | NO | NO | true |
| push_tokens | created_at | 6 | timestamp with time zone | NO | NO | now() |
| push_tokens | updated_at | 7 | timestamp with time zone | NO | NO | now() |
| rate_limit_buckets | id | 1 | uuid | NO | NO | gen_random_uuid() |
| rate_limit_buckets | user_id | 2 | uuid | NO | NO |  |
| rate_limit_buckets | action | 3 | text | NO | NO |  |
| rate_limit_buckets | tokens | 4 | integer | NO | NO | 0 |
| rate_limit_buckets | last_refill | 5 | timestamp with time zone | NO | NO | now() |
| rate_limit_buckets | created_at | 6 | timestamp with time zone | NO | NO | now() |
| registration_rate_limits | ip_address | 1 | inet | NO | NO |  |
| registration_rate_limits | email_lower | 2 | text | NO | NO |  |
| registration_rate_limits | attempt_count | 3 | integer | YES | NO | 1 |
| registration_rate_limits | first_attempt_at | 4 | timestamp with time zone | YES | NO | now() |
| registration_rate_limits | last_attempt_at | 5 | timestamp with time zone | YES | NO | now() |
| reported_messages_archived | id | 1 | uuid | NO | NO | gen_random_uuid() |
| reported_messages_archived | reporter_id | 2 | uuid | NO | NO |  |
| reported_messages_archived | message_id | 3 | uuid | NO | NO |  |
| reported_messages_archived | thread_id | 4 | uuid | NO | NO |  |
| reported_messages_archived | reason | 5 | text | NO | NO |  |
| reported_messages_archived | details | 6 | text | YES | NO |  |
| reported_messages_archived | status | 7 | text | NO | NO | 'open'::text |
| reported_messages_archived | resolved_by | 8 | uuid | YES | NO |  |
| reported_messages_archived | resolution_notes | 9 | text | YES | NO |  |
| reported_messages_archived | created_at | 10 | timestamp with time zone | NO | NO | now() |
| reported_messages_archived | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| reported_messages_archived | resolved_at | 12 | timestamp with time zone | YES | NO |  |
| reports | id | 1 | uuid | NO | NO | gen_random_uuid() |
| reports | reporter_id | 2 | uuid | NO | NO |  |
| reports | target_user_id | 3 | uuid | NO | NO |  |
| reports | dm_message_id | 4 | uuid | YES | NO |  |
| reports | group_post_id | 5 | uuid | YES | NO |  |
| reports | source | 6 | text | NO | NO |  |
| reports | group_id | 7 | uuid | YES | NO |  |
| reports | reason | 8 | text | NO | NO |  |
| reports | details | 9 | text | YES | NO |  |
| reports | screenshot_path | 10 | text | YES | NO |  |
| reports | status | 11 | text | NO | NO | 'open'::text |
| reports | resolution | 12 | text | YES | NO |  |
| reports | resolved_by | 13 | uuid | YES | NO |  |
| reports | resolution_notes | 14 | text | YES | NO |  |
| reports | resolved_at | 15 | timestamp with time zone | YES | NO |  |
| reports | created_at | 16 | timestamp with time zone | NO | NO | now() |
| reports | updated_at | 17 | timestamp with time zone | NO | NO | now() |
| reports | tenant_id | 18 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| resources | id | 1 | uuid | NO | NO | gen_random_uuid() |
| resources | created_at | 2 | timestamp with time zone | NO | NO | now() |
| resources | title | 3 | text | NO | NO |  |
| resources | description | 4 | text | YES | NO |  |
| resources | url | 5 | text | YES | NO |  |
| resources | resource_type | 6 | text | NO | NO |  |
| resources | created_by | 7 | uuid | YES | NO |  |
| resources | is_approved | 8 | boolean | NO | NO | false |
| resources | tenant_id | 9 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| resume_profiles | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| resume_profiles | user_id | 2 | uuid | NO | NO |  |
| resume_profiles | resume_url | 3 | text | YES | NO |  |
| resume_profiles | cover_letter_url | 4 | text | YES | NO |  |
| resume_profiles | portfolio_link | 5 | text | YES | NO |  |
| resume_profiles | linkedin_profile | 6 | text | YES | NO |  |
| resume_profiles | desired_job_titles | 7 | ARRAY | YES | NO |  |
| resume_profiles | desired_industries | 8 | ARRAY | YES | NO |  |
| resume_profiles | preferred_locations | 9 | ARRAY | YES | NO |  |
| resume_profiles | willing_to_relocate | 10 | boolean | YES | NO | false |
| resume_profiles | job_alert_active | 11 | boolean | YES | NO | true |
| resume_profiles | job_alert_frequency | 12 | text | YES | NO | 'daily'::text |
| resume_profiles | job_alert_keywords | 13 | ARRAY | YES | NO |  |
| resume_profiles | created_at | 14 | timestamp with time zone | YES | NO | now() |
| resume_profiles | updated_at | 15 | timestamp with time zone | YES | NO | now() |
| retention_policies | id | 1 | uuid | NO | NO | gen_random_uuid() |
| retention_policies | module | 2 | text | NO | NO |  |
| retention_policies | retention_period | 3 | text | NO | NO |  |
| retention_policies | deletion_action | 4 | text | NO | NO |  |
| retention_policies | legal_basis | 5 | text | YES | NO |  |
| retention_policies | is_active | 6 | boolean | NO | NO | true |
| retention_policies | created_at | 7 | timestamp with time zone | NO | NO | now() |
| retention_policies | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| retention_policies | description | 9 | text | YES | NO |  |
| revoked_sessions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| revoked_sessions | user_id | 2 | uuid | NO | NO |  |
| revoked_sessions | session_id | 3 | uuid | NO | NO |  |
| revoked_sessions | revoked_at | 4 | timestamp with time zone | NO | NO | now() |
| revoked_sessions | expires_at | 5 | timestamp with time zone | YES | NO |  |
| role_permissions | role_id | 1 | uuid | NO | NO |  |
| role_permissions | permission_id | 2 | uuid | NO | NO |  |
| role_permissions | created_at | 3 | timestamp with time zone | NO | NO | timezone('utc'::text, now()) |
| roles | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| roles | name | 2 | text | NO | NO |  |
| roles | description | 3 | text | YES | NO |  |
| roles | permissions | 4 | jsonb | NO | NO | '{}'::jsonb |
| roles | created_at | 5 | timestamp with time zone | YES | NO | now() |
| roles | updated_at | 6 | timestamp with time zone | YES | NO | now() |
| security_question_attempts | id | 1 | uuid | NO | NO | gen_random_uuid() |
| security_question_attempts | email | 2 | text | NO | NO |  |
| security_question_attempts | ip_address | 3 | text | YES | NO |  |
| security_question_attempts | attempt_type | 4 | text | NO | NO |  |
| security_question_attempts | success | 5 | boolean | NO | NO | false |
| security_question_attempts | created_at | 6 | timestamp with time zone | NO | NO | now() |
| security_questions | id | 1 | uuid | NO | NO | gen_random_uuid() |
| security_questions | profile_id | 2 | uuid | NO | NO |  |
| security_questions | question | 3 | text | NO | NO |  |
| security_questions | answer_hash | 4 | text | NO | NO |  |
| security_questions | created_at | 5 | timestamp with time zone | NO | NO | now() |
| security_questions | updated_at | 6 | timestamp with time zone | NO | NO | now() |
| sessions_history | id | 1 | uuid | NO | NO | gen_random_uuid() |
| sessions_history | mentorship_request_id | 2 | uuid | NO | NO |  |
| sessions_history | mentor_id | 3 | uuid | NO | NO |  |
| sessions_history | mentee_id | 4 | uuid | NO | NO |  |
| sessions_history | scheduled_start_time | 5 | timestamp with time zone | NO | NO |  |
| sessions_history | scheduled_end_time | 6 | timestamp with time zone | NO | NO |  |
| sessions_history | actual_start_time | 7 | timestamp with time zone | YES | NO |  |
| sessions_history | actual_end_time | 8 | timestamp with time zone | YES | NO |  |
| sessions_history | duration_minutes | 9 | integer | NO | NO |  |
| sessions_history | meeting_url | 10 | text | YES | NO |  |
| sessions_history | session_notes | 11 | text | YES | NO |  |
| sessions_history | topics_discussed | 12 | ARRAY | YES | NO |  |
| sessions_history | preparation_materials | 13 | text | YES | NO |  |
| sessions_history | mentor_feedback | 14 | text | YES | NO |  |
| sessions_history | mentor_rating | 15 | integer | YES | NO |  |
| sessions_history | mentor_feedback_topics | 16 | ARRAY | YES | NO |  |
| sessions_history | mentee_feedback | 17 | text | YES | NO |  |
| sessions_history | mentee_rating | 18 | integer | YES | NO |  |
| sessions_history | mentee_feedback_topics | 19 | ARRAY | YES | NO |  |
| sessions_history | session_status | 20 | text | NO | NO | 'completed'::text |
| sessions_history | completion_reason | 21 | text | YES | NO |  |
| sessions_history | created_at | 22 | timestamp with time zone | YES | NO | now() |
| sessions_history | updated_at | 23 | timestamp with time zone | YES | NO | now() |
| sessions_history | completed_at | 24 | timestamp with time zone | YES | NO | now() |
| sessions_history | completed_by | 25 | uuid | YES | NO |  |
| smtp_settings | id | 1 | uuid | NO | NO | gen_random_uuid() |
| smtp_settings | provider_name | 2 | text | NO | NO |  |
| smtp_settings | is_active | 3 | boolean | YES | NO | true |
| smtp_settings | smtp_host | 4 | text | YES | NO |  |
| smtp_settings | smtp_port | 5 | integer | YES | NO |  |
| smtp_settings | smtp_username | 6 | text | YES | NO |  |
| smtp_settings | smtp_password | 7 | text | YES | NO |  |
| smtp_settings | use_tls | 8 | boolean | YES | NO | true |
| smtp_settings | from_email | 9 | text | NO | NO |  |
| smtp_settings | from_name | 10 | text | YES | NO |  |
| smtp_settings | reply_to_email | 11 | text | YES | NO |  |
| smtp_settings | api_key | 12 | text | YES | NO |  |
| smtp_settings | webhook_secret | 13 | text | YES | NO |  |
| smtp_settings | daily_limit | 14 | integer | YES | NO | 1000 |
| smtp_settings | rate_limit_per_second | 15 | integer | YES | NO | 10 |
| smtp_settings | metadata | 16 | jsonb | YES | NO | '{}'::jsonb |
| smtp_settings | created_at | 17 | timestamp with time zone | YES | NO | now() |
| smtp_settings | updated_at | 18 | timestamp with time zone | YES | NO | now() |
| smtp_settings | created_by | 19 | uuid | YES | NO |  |
| social_links | id | 1 | bigint | NO | NO | nextval('social_links_id_seq'::regclass) |
| social_links | profile_id | 2 | uuid | YES | NO |  |
| social_links | type | 3 | USER-DEFINED | NO | NO |  |
| social_links | url | 4 | text | NO | NO |  |
| sso_provider_configs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| sso_provider_configs | provider_name | 2 | text | NO | NO |  |
| sso_provider_configs | protocol | 3 | text | NO | NO |  |
| sso_provider_configs | domain_hint | 4 | text | YES | NO |  |
| sso_provider_configs | entity_id | 5 | text | YES | NO |  |
| sso_provider_configs | metadata_url | 6 | text | YES | NO |  |
| sso_provider_configs | enabled | 7 | boolean | NO | NO | false |
| sso_provider_configs | config | 8 | jsonb | NO | NO | '{}'::jsonb |
| sso_provider_configs | created_at | 9 | timestamp with time zone | NO | NO | now() |
| sso_provider_configs | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| student_placement_profiles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| student_placement_profiles | profile_id | 2 | uuid | NO | NO |  |
| student_placement_profiles | cgpa | 3 | numeric | YES | NO |  |
| student_placement_profiles | backlog_status | 4 | text | YES | NO | 'none'::text |
| student_placement_profiles | certifications | 5 | jsonb | YES | NO | '[]'::jsonb |
| student_placement_profiles | placement_profile_complete | 6 | boolean | YES | NO | false |
| student_placement_profiles | created_at | 7 | timestamp with time zone | NO | NO | now() |
| student_placement_profiles | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| student_placement_profiles | skills | 9 | jsonb | YES | NO | '[]'::jsonb |
| student_placement_profiles | projects | 10 | text | YES | NO |  |
| student_placement_profiles | internship_experience | 11 | text | YES | NO |  |
| student_placement_profiles | linkedin_url | 12 | text | YES | NO |  |
| student_placement_profiles | github_url | 13 | text | YES | NO |  |
| student_placement_profiles | portfolio_url | 14 | text | YES | NO |  |
| sub_processors | id | 1 | uuid | NO | NO | gen_random_uuid() |
| sub_processors | name | 2 | text | NO | NO |  |
| sub_processors | category | 3 | text | NO | NO |  |
| sub_processors | description | 4 | text | YES | NO |  |
| sub_processors | location | 5 | text | YES | NO |  |
| sub_processors | dpa_url | 6 | text | YES | NO |  |
| sub_processors | dpa_signed | 7 | boolean | NO | NO | false |
| sub_processors | is_active | 8 | boolean | NO | NO | true |
| sub_processors | created_at | 9 | timestamp with time zone | NO | NO | now() |
| sub_processors | updated_at | 10 | timestamp with time zone | NO | NO | now() |
| support_article_feedback | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_article_feedback | article_id | 2 | uuid | YES | NO |  |
| support_article_feedback | user_id | 3 | uuid | YES | NO |  |
| support_article_feedback | rating | 4 | text | YES | NO |  |
| support_article_feedback | comment | 5 | text | YES | NO |  |
| support_article_feedback | created_at | 6 | timestamp with time zone | NO | NO | now() |
| support_articles | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_articles | slug | 2 | text | NO | NO |  |
| support_articles | title | 3 | text | NO | NO |  |
| support_articles | content | 4 | text | NO | NO |  |
| support_articles | module | 5 | text | YES | NO |  |
| support_articles | allowed_roles | 6 | ARRAY | NO | NO | '{}'::text[] |
| support_articles | tags | 7 | ARRAY | NO | NO | '{}'::text[] |
| support_articles | search_vector | 8 | tsvector | YES | NO |  |
| support_articles | sort_order | 9 | integer | NO | NO | 0 |
| support_articles | is_published | 10 | boolean | NO | NO | false |
| support_articles | created_by | 11 | uuid | YES | NO |  |
| support_articles | updated_by | 12 | uuid | YES | NO |  |
| support_articles | created_at | 13 | timestamp with time zone | NO | NO | now() |
| support_articles | updated_at | 14 | timestamp with time zone | NO | NO | now() |
| support_search_logs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_search_logs | user_id | 2 | uuid | YES | NO |  |
| support_search_logs | role_at_search | 3 | text | YES | NO |  |
| support_search_logs | page | 4 | text | YES | NO |  |
| support_search_logs | module | 5 | text | YES | NO |  |
| support_search_logs | query_redacted | 6 | text | YES | NO |  |
| support_search_logs | query_hash | 7 | text | YES | NO |  |
| support_search_logs | results_count | 8 | integer | NO | NO | 0 |
| support_search_logs | clicked_article_id | 9 | uuid | YES | NO |  |
| support_search_logs | created_at | 10 | timestamp with time zone | NO | NO | now() |
| support_ticket_messages | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_ticket_messages | ticket_id | 2 | uuid | NO | NO |  |
| support_ticket_messages | sender_id | 3 | uuid | YES | NO |  |
| support_ticket_messages | sender_role | 4 | text | NO | NO |  |
| support_ticket_messages | body | 5 | text | NO | NO |  |
| support_ticket_messages | is_internal | 6 | boolean | NO | NO | false |
| support_ticket_messages | attachment_paths | 7 | ARRAY | NO | NO | '{}'::text[] |
| support_ticket_messages | created_at | 8 | timestamp with time zone | NO | NO | now() |
| support_ticket_status_history | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_ticket_status_history | ticket_id | 2 | uuid | NO | NO |  |
| support_ticket_status_history | changed_by | 3 | uuid | YES | NO |  |
| support_ticket_status_history | old_status | 4 | text | YES | NO |  |
| support_ticket_status_history | new_status | 5 | text | NO | NO |  |
| support_ticket_status_history | reason | 6 | text | YES | NO |  |
| support_ticket_status_history | created_at | 7 | timestamp with time zone | NO | NO | now() |
| support_tickets | id | 1 | uuid | NO | NO | gen_random_uuid() |
| support_tickets | ticket_number | 2 | text | NO | NO |  |
| support_tickets | legacy_feedback_id | 3 | uuid | YES | NO |  |
| support_tickets | user_id | 4 | uuid | NO | NO |  |
| support_tickets | role_at_creation | 5 | text | NO | NO |  |
| support_tickets | page | 6 | text | NO | NO | '/'::text |
| support_tickets | module | 7 | text | YES | NO |  |
| support_tickets | ticket_type | 8 | text | NO | NO |  |
| support_tickets | severity | 9 | text | NO | NO | 'medium'::text |
| support_tickets | subject | 10 | text | NO | NO |  |
| support_tickets | description | 11 | text | NO | NO |  |
| support_tickets | screenshot_path | 12 | text | YES | NO |  |
| support_tickets | diagnostics | 13 | jsonb | NO | NO | '{}'::jsonb |
| support_tickets | status | 14 | text | NO | NO | 'open'::text |
| support_tickets | assigned_to | 15 | uuid | YES | NO |  |
| support_tickets | admin_notes | 16 | text | YES | NO |  |
| support_tickets | resolution_reason | 17 | text | YES | NO |  |
| support_tickets | created_at | 18 | timestamp with time zone | NO | NO | now() |
| support_tickets | updated_at | 19 | timestamp with time zone | NO | NO | now() |
| support_tickets | resolved_at | 20 | timestamp with time zone | YES | NO |  |
| support_tickets | tenant_id | 21 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| system_alerts | id | 1 | uuid | NO | NO | gen_random_uuid() |
| system_alerts | alert_type | 2 | text | NO | NO |  |
| system_alerts | title | 3 | text | NO | NO |  |
| system_alerts | message | 4 | text | NO | NO |  |
| system_alerts | is_resolved | 5 | boolean | YES | NO | false |
| system_alerts | resolved_by | 6 | uuid | YES | NO |  |
| system_alerts | resolved_at | 7 | timestamp with time zone | YES | NO |  |
| system_alerts | metadata | 8 | jsonb | YES | NO | '{}'::jsonb |
| system_alerts | created_at | 9 | timestamp with time zone | YES | NO | now() |
| system_alerts | tenant_id | 10 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| system_alerts | scope_type | 11 | text | NO | NO | 'tenant'::text |
| system_analytics | id | 1 | uuid | NO | NO | gen_random_uuid() |
| system_analytics | metric_name | 2 | text | NO | NO |  |
| system_analytics | metric_value | 3 | numeric | YES | NO |  |
| system_analytics | metric_type | 4 | text | YES | NO |  |
| system_analytics | tags | 5 | jsonb | YES | NO |  |
| system_analytics | recorded_at | 6 | timestamp with time zone | YES | NO | now() |
| system_analytics | tenant_id | 7 | uuid | NO | NO | '00000000-0000-0000-0000-000000000001'::uuid |
| system_analytics | scope_type | 8 | text | NO | NO | 'platform'::text |
| telegram_verification_tokens | token | 1 | uuid | NO | NO | gen_random_uuid() |
| telegram_verification_tokens | user_id | 2 | uuid | NO | NO |  |
| telegram_verification_tokens | created_at | 3 | timestamp with time zone | YES | NO | now() |
| telegram_verification_tokens | expires_at | 4 | timestamp with time zone | YES | NO | (now() + '00:10:00'::interval) |
| template_approvals | id | 1 | uuid | NO | NO | gen_random_uuid() |
| template_approvals | template_id | 2 | uuid | YES | NO |  |
| template_approvals | requested_by | 3 | uuid | YES | NO |  |
| template_approvals | approved_by | 4 | uuid | YES | NO |  |
| template_approvals | status | 5 | text | YES | NO | 'pending'::text |
| template_approvals | notes | 6 | text | YES | NO |  |
| template_approvals | created_at | 7 | timestamp with time zone | YES | NO | now() |
| template_approvals | approved_at | 8 | timestamp with time zone | YES | NO |  |
| template_pack_items | id | 1 | uuid | NO | NO | gen_random_uuid() |
| template_pack_items | pack_id | 2 | uuid | NO | NO |  |
| template_pack_items | item_type | 3 | text | NO | NO |  |
| template_pack_items | item_id | 4 | uuid | NO | NO |  |
| template_pack_items | created_at | 5 | timestamp with time zone | NO | NO | now() |
| template_packs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| template_packs | pack_key | 2 | text | NO | NO |  |
| template_packs | discipline | 3 | text | NO | NO |  |
| template_packs | display_name | 4 | text | NO | NO |  |
| template_packs | description | 5 | text | YES | NO |  |
| template_packs | is_active | 6 | boolean | NO | NO | true |
| template_packs | version | 7 | integer | NO | NO | 1 |
| template_packs | status | 8 | text | NO | NO | 'draft'::text |
| template_packs | source | 9 | text | YES | NO |  |
| template_packs | publisher | 10 | text | YES | NO |  |
| template_packs | compatibility | 11 | jsonb | NO | NO | '[]'::jsonb |
| template_packs | change_summary | 12 | text | YES | NO |  |
| template_packs | created_at | 13 | timestamp with time zone | NO | NO | now() |
| template_packs | updated_at | 14 | timestamp with time zone | NO | NO | now() |
| tenant_customizations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_customizations | tenant_id | 2 | uuid | NO | NO |  |
| tenant_customizations | customization_type | 3 | text | NO | NO |  |
| tenant_customizations | key | 4 | text | NO | NO |  |
| tenant_customizations | value | 5 | jsonb | NO | NO | '{}'::jsonb |
| tenant_customizations | is_active | 6 | boolean | NO | NO | true |
| tenant_customizations | metadata | 7 | jsonb | NO | NO | '{}'::jsonb |
| tenant_customizations | created_at | 8 | timestamp with time zone | NO | NO | now() |
| tenant_customizations | updated_at | 9 | timestamp with time zone | NO | NO | now() |
| tenant_entitlements | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_entitlements | tenant_id | 2 | uuid | NO | NO |  |
| tenant_entitlements | package_id | 3 | uuid | NO | NO |  |
| tenant_entitlements | status | 4 | text | NO | NO | 'active'::text |
| tenant_entitlements | billing_cycle | 5 | text | NO | NO | 'monthly'::text |
| tenant_entitlements | current_period_start | 6 | timestamp with time zone | YES | NO |  |
| tenant_entitlements | current_period_end | 7 | timestamp with time zone | YES | NO |  |
| tenant_entitlements | trial_ends_at | 8 | timestamp with time zone | YES | NO |  |
| tenant_entitlements | is_addon | 9 | boolean | NO | NO | false |
| tenant_entitlements | metadata | 10 | jsonb | NO | NO | '{}'::jsonb |
| tenant_entitlements | created_at | 11 | timestamp with time zone | NO | NO | now() |
| tenant_entitlements | updated_at | 12 | timestamp with time zone | NO | NO | now() |
| tenant_feature_flags | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_feature_flags | tenant_id | 2 | uuid | NO | NO |  |
| tenant_feature_flags | flag_key | 3 | text | NO | NO |  |
| tenant_feature_flags | enabled | 4 | boolean | NO | NO | false |
| tenant_feature_flags | overrides_global | 5 | boolean | NO | NO | true |
| tenant_feature_flags | created_at | 6 | timestamp with time zone | NO | NO | now() |
| tenant_invitations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_invitations | tenant_id | 2 | uuid | NO | NO |  |
| tenant_invitations | email | 3 | text | NO | NO |  |
| tenant_invitations | role | 4 | text | NO | NO | 'member'::text |
| tenant_invitations | status | 5 | text | NO | NO | 'pending'::text |
| tenant_invitations | invited_by | 6 | uuid | NO | NO |  |
| tenant_invitations | token | 7 | text | NO | NO | encode(gen_random_bytes(32), 'hex'::text) |
| tenant_invitations | metadata | 8 | jsonb | NO | NO | '{}'::jsonb |
| tenant_invitations | expires_at | 9 | timestamp with time zone | NO | NO | (now() + '7 days'::interval) |
| tenant_invitations | accepted_at | 10 | timestamp with time zone | YES | NO |  |
| tenant_invitations | created_at | 11 | timestamp with time zone | NO | NO | now() |
| tenant_invitations | updated_at | 12 | timestamp with time zone | NO | NO | now() |
| tenant_memberships | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenant_memberships | tenant_id | 2 | uuid | NO | NO |  |
| tenant_memberships | user_id | 3 | uuid | NO | NO |  |
| tenant_memberships | role | 4 | text | NO | NO | 'member'::text |
| tenant_memberships | created_at | 5 | timestamp with time zone | NO | NO | now() |
| tenant_memberships | is_active | 6 | boolean | NO | NO | true |
| tenant_memberships | is_default | 7 | boolean | NO | NO | false |
| tenants | id | 1 | uuid | NO | NO | gen_random_uuid() |
| tenants | slug | 2 | text | NO | NO |  |
| tenants | name | 3 | text | NO | NO |  |
| tenants | domain | 4 | text | YES | NO |  |
| tenants | logo_url | 5 | text | YES | NO |  |
| tenants | primary_color | 6 | text | YES | NO | '#2563EB'::text |
| tenants | plan | 7 | text | NO | NO | 'starter'::text |
| tenants | is_active | 8 | boolean | NO | NO | true |
| tenants | settings | 9 | jsonb | NO | NO | '{}'::jsonb |
| tenants | created_at | 10 | timestamp with time zone | NO | NO | now() |
| tenants | updated_at | 11 | timestamp with time zone | NO | NO | now() |
| user_2fa_settings | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_2fa_settings | user_id | 2 | uuid | NO | NO |  |
| user_2fa_settings | totp_secret | 3 | text | NO | NO |  |
| user_2fa_settings | is_enabled | 4 | boolean | NO | NO | false |
| user_2fa_settings | backup_codes | 5 | jsonb | YES | NO | '[]'::jsonb |
| user_2fa_settings | enabled_at | 6 | timestamp with time zone | YES | NO |  |
| user_2fa_settings | created_at | 7 | timestamp with time zone | NO | NO | now() |
| user_2fa_settings | updated_at | 8 | timestamp with time zone | NO | NO | now() |
| user_activity_logs | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_activity_logs | user_id | 2 | uuid | YES | NO |  |
| user_activity_logs | action | 3 | text | NO | NO |  |
| user_activity_logs | resource_type | 4 | text | YES | NO |  |
| user_activity_logs | resource_id | 5 | uuid | YES | NO |  |
| user_activity_logs | metadata | 6 | jsonb | YES | NO |  |
| user_activity_logs | ip_address | 7 | inet | YES | NO |  |
| user_activity_logs | user_agent | 8 | text | YES | NO |  |
| user_activity_logs | created_at | 9 | timestamp with time zone | YES | NO | now() |
| user_activity_logs | route | 10 | text | YES | NO |  |
| user_activity_logs | meta | 11 | jsonb | YES | NO |  |
| user_activity_logs | ua | 12 | text | YES | NO |  |
| user_data_deletion_requests | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_data_deletion_requests | user_id | 2 | uuid | NO | NO |  |
| user_data_deletion_requests | request_timestamp | 3 | timestamp with time zone | YES | NO | now() |
| user_data_deletion_requests | confirmation_sent_at | 4 | timestamp with time zone | YES | NO |  |
| user_data_deletion_requests | grace_period_ends_at | 5 | timestamp with time zone | YES | NO |  |
| user_data_deletion_requests | status | 6 | text | YES | NO | 'pending'::text |
| user_data_deletion_requests | reason | 7 | text | YES | NO |  |
| user_data_deletion_requests | completed_at | 8 | timestamp with time zone | YES | NO |  |
| user_data_deletion_requests | created_at | 9 | timestamp with time zone | YES | NO | now() |
| user_data_exports | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_data_exports | user_id | 2 | uuid | NO | NO |  |
| user_data_exports | requested_at | 3 | timestamp with time zone | YES | NO | now() |
| user_data_exports | status | 4 | text | YES | NO | 'pending'::text |
| user_data_exports | file_path | 5 | text | YES | NO |  |
| user_data_exports | file_size_bytes | 6 | integer | YES | NO |  |
| user_data_exports | expires_at | 7 | timestamp with time zone | YES | NO | (now() + '7 days'::interval) |
| user_data_exports | completed_at | 8 | timestamp with time zone | YES | NO |  |
| user_data_exports | metadata | 9 | jsonb | YES | NO | '{}'::jsonb |
| user_data_exports | export_status | 10 | text | YES | NO | 'pending'::text |
| user_data_exports | storage_path | 11 | text | YES | NO |  |
| user_data_exports | download_link | 12 | text | YES | NO |  |
| user_data_exports | expiry_date | 13 | timestamp with time zone | YES | NO |  |
| user_data_exports | file_size | 14 | bigint | YES | NO |  |
| user_data_exports | processing_started_at | 15 | timestamp with time zone | YES | NO |  |
| user_data_exports | processing_completed_at | 16 | timestamp with time zone | YES | NO |  |
| user_feedback_archived | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| user_feedback_archived | user_id | 2 | uuid | YES | NO |  |
| user_feedback_archived | page | 3 | text | NO | NO |  |
| user_feedback_archived | feedback_type | 4 | text | NO | NO |  |
| user_feedback_archived | description | 5 | text | NO | NO |  |
| user_feedback_archived | screenshot_url | 6 | text | YES | NO |  |
| user_feedback_archived | created_at | 7 | timestamp with time zone | YES | NO | now() |
| user_feedback_archived | status | 8 | text | NO | NO | 'pending'::text |
| user_invitations | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_invitations | email | 2 | text | NO | NO |  |
| user_invitations | role | 3 | USER-DEFINED | NO | NO |  |
| user_invitations | inviter_id | 4 | uuid | NO | NO |  |
| user_invitations | token | 5 | text | NO | NO | encode(gen_random_bytes(32), 'hex'::text) |
| user_invitations | status | 6 | text | NO | NO | 'pending'::text |
| user_invitations | first_name | 7 | text | YES | NO |  |
| user_invitations | last_name | 8 | text | YES | NO |  |
| user_invitations | department_id | 9 | uuid | YES | NO |  |
| user_invitations | metadata | 10 | jsonb | YES | NO | '{}'::jsonb |
| user_invitations | expires_at | 11 | timestamp with time zone | NO | NO | (now() + '7 days'::interval) |
| user_invitations | accepted_at | 12 | timestamp with time zone | YES | NO |  |
| user_invitations | revoked_at | 13 | timestamp with time zone | YES | NO |  |
| user_invitations | revoked_by | 14 | uuid | YES | NO |  |
| user_invitations | created_at | 15 | timestamp with time zone | NO | NO | now() |
| user_invitations | updated_at | 16 | timestamp with time zone | NO | NO | now() |
| user_jobs_with_bookmark | id | 1 | uuid | YES | NO |  |
| user_jobs_with_bookmark | title | 2 | text | YES | NO |  |
| user_jobs_with_bookmark | company_name | 3 | text | YES | NO |  |
| user_jobs_with_bookmark | location | 4 | text | YES | NO |  |
| user_jobs_with_bookmark | job_type | 5 | text | YES | NO |  |
| user_jobs_with_bookmark | description | 6 | text | YES | NO |  |
| user_jobs_with_bookmark | requirements | 7 | text | YES | NO |  |
| user_jobs_with_bookmark | salary_range | 8 | text | YES | NO |  |
| user_jobs_with_bookmark | application_url | 9 | text | YES | NO |  |
| user_jobs_with_bookmark | contact_email | 10 | text | YES | NO |  |
| user_jobs_with_bookmark | expires_at | 11 | timestamp with time zone | YES | NO |  |
| user_jobs_with_bookmark | posted_by | 12 | uuid | YES | NO |  |
| user_jobs_with_bookmark | is_active | 13 | boolean | YES | NO |  |
| user_jobs_with_bookmark | created_at | 14 | timestamp with time zone | YES | NO |  |
| user_jobs_with_bookmark | updated_at | 15 | timestamp with time zone | YES | NO |  |
| user_jobs_with_bookmark | education_required | 16 | text | YES | NO |  |
| user_jobs_with_bookmark | required_skills | 17 | text | YES | NO |  |
| user_jobs_with_bookmark | deadline | 18 | timestamp with time zone | YES | NO |  |
| user_jobs_with_bookmark | experience_required | 19 | text | YES | NO |  |
| user_jobs_with_bookmark | education_level | 20 | text | YES | NO |  |
| user_jobs_with_bookmark | external_url | 21 | text | YES | NO |  |
| user_jobs_with_bookmark | industry | 22 | text | YES | NO |  |
| user_jobs_with_bookmark | application_instructions | 23 | text | YES | NO |  |
| user_jobs_with_bookmark | user_id | 24 | uuid | YES | NO |  |
| user_jobs_with_bookmark | is_approved | 25 | boolean | YES | NO |  |
| user_jobs_with_bookmark | company_id | 26 | uuid | YES | NO |  |
| user_jobs_with_bookmark | apply_url | 27 | text | YES | NO |  |
| user_jobs_with_bookmark | is_verified | 28 | boolean | YES | NO |  |
| user_jobs_with_bookmark | created_by | 29 | uuid | YES | NO |  |
| user_jobs_with_bookmark | is_bookmarked | 30 | boolean | YES | NO |  |
| user_jobs_with_bookmark | bookmarked_at | 31 | timestamp with time zone | YES | NO |  |
| user_jobs_with_bookmark | bookmarked_by | 32 | uuid | YES | NO |  |
| user_rate_limits | user_id | 1 | uuid | NO | NO |  |
| user_rate_limits | action_type | 2 | text | NO | NO |  |
| user_rate_limits | request_count | 3 | integer | YES | NO | 1 |
| user_rate_limits | window_start | 4 | timestamp with time zone | NO | NO | now() |
| user_rate_limits | last_request | 5 | timestamp with time zone | NO | NO | now() |
| user_resumes | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_resumes | user_id | 2 | uuid | NO | NO |  |
| user_resumes | filename | 3 | text | NO | NO |  |
| user_resumes | file_url | 4 | text | NO | NO |  |
| user_resumes | file_size | 5 | integer | YES | NO |  |
| user_resumes | is_primary | 6 | boolean | YES | NO | false |
| user_resumes | uploaded_at | 7 | timestamp with time zone | YES | NO | now() |
| user_resumes | file_path | 8 | text | NO | NO |  |
| user_roles | id | 1 | uuid | NO | NO | uuid_generate_v4() |
| user_roles | profile_id | 2 | uuid | NO | NO |  |
| user_roles | role_id | 3 | uuid | NO | NO |  |
| user_roles | assigned_by | 4 | uuid | YES | NO |  |
| user_roles | created_at | 5 | timestamp with time zone | YES | NO | now() |
| user_roles | updated_at | 6 | timestamp with time zone | YES | NO | now() |
| user_warnings | id | 1 | uuid | NO | NO | gen_random_uuid() |
| user_warnings | user_id | 2 | uuid | NO | NO |  |
| user_warnings | reason | 3 | text | NO | NO |  |
| user_warnings | report_id | 4 | uuid | YES | NO |  |
| user_warnings | warned_by | 5 | uuid | NO | NO |  |
| user_warnings | warned_until | 6 | timestamp with time zone | NO | NO |  |
| user_warnings | created_at | 7 | timestamp with time zone | NO | NO | now() |
| user_warnings | expired_at | 8 | timestamp with time zone | YES | NO |  |
| v_activity_log_admin | id | 1 | uuid | YES | NO |  |
| v_activity_log_admin | user_id | 2 | uuid | YES | NO |  |
| v_activity_log_admin | category | 3 | text | YES | NO |  |
| v_activity_log_admin | action | 4 | text | YES | NO |  |
| v_activity_log_admin | action_label | 5 | text | YES | NO |  |
| v_activity_log_admin | resource_type | 6 | text | YES | NO |  |
| v_activity_log_admin | resource_id | 7 | uuid | YES | NO |  |
| v_activity_log_admin | entity_name | 8 | text | YES | NO |  |
| v_activity_log_admin | metadata | 9 | jsonb | YES | NO |  |
| v_activity_log_admin | old_values | 10 | jsonb | YES | NO |  |
| v_activity_log_admin | new_values | 11 | jsonb | YES | NO |  |
| v_activity_log_admin | route | 12 | text | YES | NO |  |
| v_activity_log_admin | source | 13 | text | YES | NO |  |
| v_activity_log_admin | impact | 14 | jsonb | YES | NO |  |
| v_activity_log_admin | ip_address | 15 | inet | YES | NO |  |
| v_activity_log_admin | user_agent | 16 | text | YES | NO |  |
| v_activity_log_admin | created_at | 17 | timestamp with time zone | YES | NO |  |
| v_activity_log_admin | log_source | 18 | text | YES | NO |  |
| v_activity_log_admin | first_name | 19 | text | YES | NO |  |
| v_activity_log_admin | last_name | 20 | text | YES | NO |  |
| v_activity_log_admin | full_name | 21 | text | YES | NO |  |
| v_activity_log_admin | email | 22 | text | YES | NO |  |
| v_activity_log_admin | avatar_url | 23 | text | YES | NO |  |
| v_activity_log_admin | actor_display_name | 24 | text | YES | NO |  |
| v_audit_export | source_table | 1 | text | YES | NO |  |
| v_audit_export | event_id | 2 | text | YES | NO |  |
| v_audit_export | event_time | 3 | timestamp with time zone | YES | NO |  |
| v_audit_export | user_id | 4 | text | YES | NO |  |
| v_audit_export | event_type | 5 | text | YES | NO |  |
| v_audit_export | resource_type | 6 | text | YES | NO |  |
| v_audit_export | resource_id | 7 | text | YES | NO |  |
| v_audit_export | metadata | 8 | jsonb | YES | NO |  |
| v_degree_department_groups | degree_code | 1 | text | YES | NO |  |
| v_degree_department_groups | degree_label | 2 | text | YES | NO |  |
| v_degree_department_groups | departments | 3 | jsonb | YES | NO |  |
| v_degrees | degree_code | 1 | text | YES | NO |  |
| v_degrees | degree_label | 2 | text | YES | NO |  |
| v_departments | id | 1 | uuid | YES | NO |  |
| v_departments | degree_code | 2 | text | YES | NO |  |
| v_departments | degree_label | 3 | text | YES | NO |  |
| v_departments | department_name | 4 | text | YES | NO |  |
| v_departments | slug | 5 | text | YES | NO |  |
| v_directory_connection_states | other_user_id | 1 | uuid | YES | NO |  |
| v_directory_connection_states | status | 2 | text | YES | NO |  |
| v_directory_connection_states | pending_side | 3 | text | YES | NO |  |
| v_directory_connection_states | edge_ts | 4 | timestamp with time zone | YES | NO |  |
| v_event_feedback_detailed | event_id | 1 | uuid | YES | NO |  |
| v_event_feedback_detailed | user_id | 2 | uuid | YES | NO |  |
| v_event_feedback_detailed | attendee_name | 3 | text | YES | NO |  |
| v_event_feedback_detailed | attendee_email | 4 | text | YES | NO |  |
| v_event_feedback_detailed | rating | 5 | integer | YES | NO |  |
| v_event_feedback_detailed | comment | 6 | text | YES | NO |  |
| v_event_feedback_detailed | created_at | 7 | timestamp with time zone | YES | NO |  |
| v_event_organizer | event_id | 1 | uuid | YES | NO |  |
| v_event_organizer | organizer_id | 2 | uuid | YES | NO |  |
| v_event_organizer | name | 3 | text | YES | NO |  |
| v_event_organizer | email | 4 | text | YES | NO |  |
| v_event_organizer | phone | 5 | text | YES | NO |  |
| v_event_organizer | avatar_url | 6 | text | YES | NO |  |
| v_event_organizer | current_location | 7 | text | YES | NO |  |
| v_event_organizer | company_name | 8 | text | YES | NO |  |
| v_event_organizer | graduation_year | 9 | integer | YES | NO |  |
| v_events_with_end_at | id | 1 | uuid | YES | NO |  |
| v_events_with_end_at | created_at | 2 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | updated_at | 3 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | title | 4 | text | YES | NO |  |
| v_events_with_end_at | description | 5 | text | YES | NO |  |
| v_events_with_end_at | start_date | 6 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | end_date | 7 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | venue | 8 | text | YES | NO |  |
| v_events_with_end_at | is_virtual | 9 | boolean | YES | NO |  |
| v_events_with_end_at | virtual_link | 10 | text | YES | NO |  |
| v_events_with_end_at | organizer_id | 11 | uuid | YES | NO |  |
| v_events_with_end_at | featured_image_url | 12 | text | YES | NO |  |
| v_events_with_end_at | is_featured | 13 | boolean | YES | NO |  |
| v_events_with_end_at | category | 14 | text | YES | NO |  |
| v_events_with_end_at | max_attendees | 15 | integer | YES | NO |  |
| v_events_with_end_at | is_published | 16 | boolean | YES | NO |  |
| v_events_with_end_at | tags | 17 | ARRAY | YES | NO |  |
| v_events_with_end_at | slug | 18 | text | YES | NO |  |
| v_events_with_end_at | agenda | 19 | jsonb | YES | NO |  |
| v_events_with_end_at | event_type | 20 | text | YES | NO |  |
| v_events_with_end_at | cost | 21 | text | YES | NO |  |
| v_events_with_end_at | sponsors | 22 | text | YES | NO |  |
| v_events_with_end_at | registration_url | 23 | text | YES | NO |  |
| v_events_with_end_at | registration_deadline | 24 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | created_by | 25 | uuid | YES | NO |  |
| v_events_with_end_at | creator_id | 26 | uuid | YES | NO |  |
| v_events_with_end_at | virtual_meeting_link | 27 | text | YES | NO |  |
| v_events_with_end_at | user_id | 28 | uuid | YES | NO |  |
| v_events_with_end_at | is_approved | 29 | boolean | YES | NO |  |
| v_events_with_end_at | reminder_sent | 30 | boolean | YES | NO |  |
| v_events_with_end_at | address | 31 | text | YES | NO |  |
| v_events_with_end_at | organizer_email | 32 | text | YES | NO |  |
| v_events_with_end_at | organizer_name | 33 | text | YES | NO |  |
| v_events_with_end_at | organizer_phone | 34 | text | YES | NO |  |
| v_events_with_end_at | price | 35 | numeric | YES | NO |  |
| v_events_with_end_at | price_type | 36 | text | YES | NO |  |
| v_events_with_end_at | long_description | 37 | text | YES | NO |  |
| v_events_with_end_at | requirements | 38 | ARRAY | YES | NO |  |
| v_events_with_end_at | amenities | 39 | ARRAY | YES | NO |  |
| v_events_with_end_at | gallery | 40 | ARRAY | YES | NO |  |
| v_events_with_end_at | status | 41 | text | YES | NO |  |
| v_events_with_end_at | additional_info | 42 | text | YES | NO |  |
| v_events_with_end_at | requires_approval | 43 | boolean | YES | NO |  |
| v_events_with_end_at | is_public | 44 | boolean | YES | NO |  |
| v_events_with_end_at | registration_required | 45 | boolean | YES | NO |  |
| v_events_with_end_at | updated_by | 46 | uuid | YES | NO |  |
| v_events_with_end_at | location | 47 | text | YES | NO |  |
| v_events_with_end_at | rejection_reason | 48 | text | YES | NO |  |
| v_events_with_end_at | approval_status | 49 | USER-DEFINED | YES | NO |  |
| v_events_with_end_at | reviewed_by | 50 | uuid | YES | NO |  |
| v_events_with_end_at | reviewed_at | 51 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | group_id | 52 | uuid | YES | NO |  |
| v_events_with_end_at | short_description | 53 | text | YES | NO |  |
| v_events_with_end_at | is_rejected | 54 | boolean | YES | NO |  |
| v_events_with_end_at | start_at | 55 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | end_at | 56 | timestamp with time zone | YES | NO |  |
| v_events_with_end_at | featured_image_path | 57 | text | YES | NO |  |
| v_events_with_end_at | computed_end_at | 58 | timestamp with time zone | YES | NO |  |
| v_groups_for_list | id | 1 | uuid | YES | NO |  |
| v_groups_for_list | name | 2 | text | YES | NO |  |
| v_groups_for_list | description | 3 | text | YES | NO |  |
| v_groups_for_list | name_norm | 4 | text | YES | NO |  |
| v_groups_for_list | group_avatar_url | 5 | text | YES | NO |  |
| v_groups_for_list | tags | 6 | ARRAY | YES | NO |  |
| v_groups_for_list | is_private | 7 | boolean | YES | NO |  |
| v_groups_for_list | visibility | 8 | USER-DEFINED | YES | NO |  |
| v_groups_for_list | is_admin_only_posts | 9 | boolean | YES | NO |  |
| v_groups_for_list | is_archived | 10 | boolean | YES | NO |  |
| v_groups_for_list | is_approved | 11 | boolean | YES | NO |  |
| v_groups_for_list | approval_status | 12 | USER-DEFINED | YES | NO |  |
| v_groups_for_list | created_at | 13 | timestamp with time zone | YES | NO |  |
| v_groups_for_list | created_by | 14 | uuid | YES | NO |  |
| v_job_error_codes | error_code | 1 | text | YES | NO |  |
| v_job_error_codes | user_message | 2 | text | YES | NO |  |
| v_jobs_feed | id | 1 | uuid | YES | NO |  |
| v_jobs_feed | title | 2 | text | YES | NO |  |
| v_jobs_feed | created_at | 3 | timestamp with time zone | YES | NO |  |
| v_jobs_feed | updated_at | 4 | timestamp with time zone | YES | NO |  |
| v_jobs_feed | location | 5 | text | YES | NO |  |
| v_jobs_feed | job_type | 6 | text | YES | NO |  |
| v_jobs_feed | experience_level | 7 | text | YES | NO |  |
| v_jobs_feed | salary_min | 8 | bigint | YES | NO |  |
| v_jobs_feed | salary_max | 9 | bigint | YES | NO |  |
| v_jobs_feed | application_deadline | 10 | timestamp with time zone | YES | NO |  |
| v_jobs_feed | is_active | 11 | boolean | YES | NO |  |
| v_jobs_feed | is_approved | 12 | boolean | YES | NO |  |
| v_jobs_feed | application_url | 13 | text | YES | NO |  |
| v_jobs_feed | source_type | 14 | text | YES | NO |  |
| v_jobs_feed | company_id | 15 | uuid | YES | NO |  |
| v_jobs_feed | company_name | 16 | text | YES | NO |  |
| v_jobs_feed | company_logo_url | 17 | text | YES | NO |  |
| v_jobs_feed | applicant_count | 18 | bigint | YES | NO |  |
| v_jobs_feed | salary_range | 19 | text | YES | NO |  |
| v_jobs_feed | salary_display | 20 | text | YES | NO |  |
| v_jobs_feed_all | id | 1 | uuid | YES | NO |  |
| v_jobs_feed_all | title | 2 | text | YES | NO |  |
| v_jobs_feed_all | created_at | 3 | timestamp with time zone | YES | NO |  |
| v_jobs_feed_all | updated_at | 4 | timestamp with time zone | YES | NO |  |
| v_jobs_feed_all | posted_by | 5 | uuid | YES | NO |  |
| v_jobs_feed_all | location | 6 | text | YES | NO |  |
| v_jobs_feed_all | job_type | 7 | text | YES | NO |  |
| v_jobs_feed_all | experience_level | 8 | text | YES | NO |  |
| v_jobs_feed_all | salary_min | 9 | bigint | YES | NO |  |
| v_jobs_feed_all | salary_max | 10 | bigint | YES | NO |  |
| v_jobs_feed_all | application_deadline | 11 | timestamp with time zone | YES | NO |  |
| v_jobs_feed_all | is_active | 12 | boolean | YES | NO |  |
| v_jobs_feed_all | is_approved | 13 | boolean | YES | NO |  |
| v_jobs_feed_all | application_url | 14 | text | YES | NO |  |
| v_jobs_feed_all | source_type | 15 | text | YES | NO |  |
| v_jobs_feed_all | company_id | 16 | uuid | YES | NO |  |
| v_jobs_feed_all | company_name | 17 | text | YES | NO |  |
| v_jobs_feed_all | company_logo_url | 18 | text | YES | NO |  |
| v_jobs_feed_all | applicant_count | 19 | bigint | YES | NO |  |
| v_jobs_feed_inr | id | 1 | uuid | YES | NO |  |
| v_jobs_feed_inr | title | 2 | text | YES | NO |  |
| v_jobs_feed_inr | created_at | 3 | timestamp with time zone | YES | NO |  |
| v_jobs_feed_inr | updated_at | 4 | timestamp with time zone | YES | NO |  |
| v_jobs_feed_inr | location | 5 | text | YES | NO |  |
| v_jobs_feed_inr | job_type | 6 | text | YES | NO |  |
| v_jobs_feed_inr | experience_level | 7 | text | YES | NO |  |
| v_jobs_feed_inr | salary_min | 8 | bigint | YES | NO |  |
| v_jobs_feed_inr | salary_max | 9 | bigint | YES | NO |  |
| v_jobs_feed_inr | application_deadline | 10 | timestamp with time zone | YES | NO |  |
| v_jobs_feed_inr | is_active | 11 | boolean | YES | NO |  |
| v_jobs_feed_inr | is_approved | 12 | boolean | YES | NO |  |
| v_jobs_feed_inr | application_url | 13 | text | YES | NO |  |
| v_jobs_feed_inr | source_type | 14 | text | YES | NO |  |
| v_jobs_feed_inr | company_id | 15 | uuid | YES | NO |  |
| v_jobs_feed_inr | company_name | 16 | text | YES | NO |  |
| v_jobs_feed_inr | company_logo_url | 17 | text | YES | NO |  |
| v_jobs_feed_inr | applicant_count | 18 | bigint | YES | NO |  |
| v_jobs_feed_inr | salary_range | 19 | text | YES | NO |  |
| v_jobs_feed_inr | salary_display | 20 | text | YES | NO |  |
| v_jobs_feed_inr | salary_display_inr | 21 | text | YES | NO |  |
| v_jobs_feed_inr | description | 22 | text | YES | NO |  |
| v_jobs_feed_inr | placement_drive_id | 23 | uuid | YES | NO |  |
| v_jobs_feed_inr | placement_drive_title | 24 | text | YES | NO |  |
| v_jobs_public | id | 1 | uuid | YES | NO |  |
| v_jobs_public | title | 2 | text | YES | NO |  |
| v_jobs_public | company_name | 3 | text | YES | NO |  |
| v_jobs_public | location | 4 | text | YES | NO |  |
| v_jobs_public | job_type | 5 | text | YES | NO |  |
| v_jobs_public | description | 6 | text | YES | NO |  |
| v_jobs_public | requirements | 7 | text | YES | NO |  |
| v_jobs_public | salary_range | 8 | text | YES | NO |  |
| v_jobs_public | application_url | 9 | text | YES | NO |  |
| v_jobs_public | contact_email | 10 | text | YES | NO |  |
| v_jobs_public | expires_at | 11 | timestamp with time zone | YES | NO |  |
| v_jobs_public | posted_by | 12 | uuid | YES | NO |  |
| v_jobs_public | is_active | 13 | boolean | YES | NO |  |
| v_jobs_public | created_at | 14 | timestamp with time zone | YES | NO |  |
| v_jobs_public | updated_at | 15 | timestamp with time zone | YES | NO |  |
| v_jobs_public | education_required | 16 | text | YES | NO |  |
| v_jobs_public | required_skills | 17 | text | YES | NO |  |
| v_jobs_public | deadline | 18 | timestamp with time zone | YES | NO |  |
| v_jobs_public | experience_required | 19 | text | YES | NO |  |
| v_jobs_public | education_level | 20 | text | YES | NO |  |
| v_jobs_public | external_url | 21 | text | YES | NO |  |
| v_jobs_public | industry | 22 | text | YES | NO |  |
| v_jobs_public | application_instructions | 23 | text | YES | NO |  |
| v_jobs_public | user_id | 24 | uuid | YES | NO |  |
| v_jobs_public | is_approved | 25 | boolean | YES | NO |  |
| v_jobs_public | company_id | 26 | uuid | YES | NO |  |
| v_jobs_public | apply_url | 27 | text | YES | NO |  |
| v_jobs_public | is_verified | 28 | boolean | YES | NO |  |
| v_jobs_public | created_by | 29 | uuid | YES | NO |  |
| v_jobs_public | primary_role | 30 | text | YES | NO |  |
| v_jobs_public | approval_status | 31 | USER-DEFINED | YES | NO |  |
| v_jobs_public | reviewed_by | 32 | uuid | YES | NO |  |
| v_jobs_public | reviewed_at | 33 | timestamp with time zone | YES | NO |  |
| v_jobs_public | is_rejected | 34 | boolean | YES | NO |  |
| v_jobs_public | rejection_reason | 35 | text | YES | NO |  |
| v_jobs_public | application_deadline | 36 | timestamp with time zone | YES | NO |  |
| v_jobs_public | department | 37 | text | YES | NO |  |
| v_jobs_public | experience_level | 38 | text | YES | NO |  |
| v_jobs_public | salary_min | 39 | bigint | YES | NO |  |
| v_jobs_public | salary_max | 40 | bigint | YES | NO |  |
| v_jobs_public | skills | 41 | ARRAY | YES | NO |  |
| v_jobs_public | status | 42 | text | YES | NO |  |
| v_jobs_public | open_at | 43 | timestamp with time zone | YES | NO |  |
| v_jobs_public | close_at | 44 | timestamp with time zone | YES | NO |  |
| v_jobs_public | company_logo_url | 45 | text | YES | NO |  |
| v_jobs_public_left | id | 1 | uuid | YES | NO |  |
| v_jobs_public_left | title | 2 | text | YES | NO |  |
| v_jobs_public_left | location | 3 | text | YES | NO |  |
| v_jobs_public_left | job_type | 4 | text | YES | NO |  |
| v_jobs_public_left | description | 5 | text | YES | NO |  |
| v_jobs_public_left | requirements | 6 | text | YES | NO |  |
| v_jobs_public_left | salary_range | 7 | text | YES | NO |  |
| v_jobs_public_left | application_url | 8 | text | YES | NO |  |
| v_jobs_public_left | apply_url | 9 | text | YES | NO |  |
| v_jobs_public_left | external_url | 10 | text | YES | NO |  |
| v_jobs_public_left | contact_email | 11 | text | YES | NO |  |
| v_jobs_public_left | expires_at | 12 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | posted_by | 13 | uuid | YES | NO |  |
| v_jobs_public_left | is_active | 14 | boolean | YES | NO |  |
| v_jobs_public_left | created_at | 15 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | updated_at | 16 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | education_required | 17 | text | YES | NO |  |
| v_jobs_public_left | required_skills | 18 | text | YES | NO |  |
| v_jobs_public_left | deadline | 19 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | experience_required | 20 | text | YES | NO |  |
| v_jobs_public_left | education_level | 21 | text | YES | NO |  |
| v_jobs_public_left | industry | 22 | text | YES | NO |  |
| v_jobs_public_left | application_instructions | 23 | text | YES | NO |  |
| v_jobs_public_left | user_id | 24 | uuid | YES | NO |  |
| v_jobs_public_left | is_approved | 25 | boolean | YES | NO |  |
| v_jobs_public_left | company_id | 26 | uuid | YES | NO |  |
| v_jobs_public_left | is_verified | 27 | boolean | YES | NO |  |
| v_jobs_public_left | created_by | 28 | uuid | YES | NO |  |
| v_jobs_public_left | primary_role | 29 | text | YES | NO |  |
| v_jobs_public_left | approval_status | 30 | USER-DEFINED | YES | NO |  |
| v_jobs_public_left | reviewed_by | 31 | uuid | YES | NO |  |
| v_jobs_public_left | reviewed_at | 32 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | is_rejected | 33 | boolean | YES | NO |  |
| v_jobs_public_left | rejection_reason | 34 | text | YES | NO |  |
| v_jobs_public_left | application_deadline | 35 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | department | 36 | text | YES | NO |  |
| v_jobs_public_left | experience_level | 37 | text | YES | NO |  |
| v_jobs_public_left | salary_min | 38 | bigint | YES | NO |  |
| v_jobs_public_left | salary_max | 39 | bigint | YES | NO |  |
| v_jobs_public_left | skills | 40 | ARRAY | YES | NO |  |
| v_jobs_public_left | status | 41 | text | YES | NO |  |
| v_jobs_public_left | open_at | 42 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | close_at | 43 | timestamp with time zone | YES | NO |  |
| v_jobs_public_left | company_name | 44 | text | YES | NO |  |
| v_jobs_public_left | company_logo_url | 45 | text | YES | NO |  |
| v_jobs_public_with_qualification | id | 1 | uuid | YES | NO |  |
| v_jobs_public_with_qualification | title | 2 | text | YES | NO |  |
| v_jobs_public_with_qualification | created_at | 3 | timestamp with time zone | YES | NO |  |
| v_jobs_public_with_qualification | updated_at | 4 | timestamp with time zone | YES | NO |  |
| v_jobs_public_with_qualification | location | 5 | text | YES | NO |  |
| v_jobs_public_with_qualification | job_type | 6 | text | YES | NO |  |
| v_jobs_public_with_qualification | experience_level | 7 | text | YES | NO |  |
| v_jobs_public_with_qualification | salary_min | 8 | bigint | YES | NO |  |
| v_jobs_public_with_qualification | salary_max | 9 | bigint | YES | NO |  |
| v_jobs_public_with_qualification | application_deadline | 10 | timestamp with time zone | YES | NO |  |
| v_jobs_public_with_qualification | is_active | 11 | boolean | YES | NO |  |
| v_jobs_public_with_qualification | is_approved | 12 | boolean | YES | NO |  |
| v_jobs_public_with_qualification | application_url | 13 | text | YES | NO |  |
| v_jobs_public_with_qualification | source_type | 14 | text | YES | NO |  |
| v_jobs_public_with_qualification | company_id | 15 | uuid | YES | NO |  |
| v_jobs_public_with_qualification | company_name | 16 | text | YES | NO |  |
| v_jobs_public_with_qualification | company_logo_url | 17 | text | YES | NO |  |
| v_jobs_public_with_qualification | applicant_count | 18 | bigint | YES | NO |  |
| v_jobs_public_with_qualification | salary_range | 19 | text | YES | NO |  |
| v_jobs_public_with_qualification | salary_display | 20 | text | YES | NO |  |
| v_jobs_public_with_qualification | qualification | 21 | text | YES | NO |  |
| v_mentors_public | id | 1 | uuid | YES | NO |  |
| v_mentors_public | user_id | 2 | uuid | YES | NO |  |
| v_mentors_public | status | 3 | text | YES | NO |  |
| v_mentors_public | expertise | 4 | ARRAY | YES | NO |  |
| v_mentors_public | created_at | 5 | timestamp with time zone | YES | NO |  |
| v_mentors_public | full_name | 6 | text | YES | NO |  |
| v_mentors_public | avatar_url | 7 | text | YES | NO |  |
| v_mentors_public | location | 8 | text | YES | NO |  |
| v_mentors_public | is_available_for_mentorship | 9 | boolean | YES | NO |  |
| v_mentors_public | approval_status | 10 | USER-DEFINED | YES | NO |  |
| v_mentors_public | mentoring_experience_years | 11 | integer | YES | NO |  |
| v_mentors_public | max_mentees | 12 | integer | YES | NO |  |
| v_mentors_public | updated_at | 13 | timestamp with time zone | YES | NO |  |
| v_mentors_public | mentoring_capacity_hours_per_month | 14 | integer | YES | NO |  |
| v_mentors_public | mentoring_preferences | 15 | jsonb | YES | NO |  |
| v_mentors_public | mentoring_statement | 16 | text | YES | NO |  |
| v_mentors_public | mentoring_experience_description | 17 | text | YES | NO |  |
| v_mentors_public | current_mentees_count | 18 | bigint | YES | NO |  |
| v_mentors_public | title | 19 | text | YES | NO |  |
| v_mentors_public | organization | 20 | text | YES | NO |  |
| v_my_applications | id | 1 | uuid | YES | NO |  |
| v_my_applications | applicant_id | 2 | uuid | YES | NO |  |
| v_my_applications | job_id | 3 | uuid | YES | NO |  |
| v_my_applications | status | 4 | text | YES | NO |  |
| v_my_applications | created_at | 5 | timestamp with time zone | YES | NO |  |
| v_my_applications | resume_url | 6 | text | YES | NO |  |
| v_my_applications | title | 7 | text | YES | NO |  |
| v_my_applications | company_name | 8 | text | YES | NO |  |
| v_my_applications | source_type | 9 | text | YES | NO |  |
| v_my_dm_threads | thread_id | 1 | uuid | YES | NO |  |
| v_my_dm_threads | user_a | 2 | uuid | YES | NO |  |
| v_my_dm_threads | user_b | 3 | uuid | YES | NO |  |
| v_my_dm_threads | other_user_id | 4 | uuid | YES | NO |  |
| v_my_dm_threads | other_user_name | 5 | text | YES | NO |  |
| v_my_dm_threads | other_user_avatar_url | 6 | text | YES | NO |  |
| v_my_dm_threads | other_user_title | 7 | text | YES | NO |  |
| v_my_dm_threads | other_user_company | 8 | text | YES | NO |  |
| v_my_dm_threads | other_user_role | 9 | USER-DEFINED | YES | NO |  |
| v_my_dm_threads | can_send | 10 | boolean | YES | NO |  |
| v_my_dm_threads | unread_count | 11 | bigint | YES | NO |  |
| v_my_dm_threads | created_at | 12 | timestamp with time zone | YES | NO |  |
| v_my_dm_threads | last_message_at | 13 | timestamp with time zone | YES | NO |  |
| v_my_dm_threads | last_message_excerpt | 14 | text | YES | NO |  |
| v_my_dm_threads | context_type | 15 | text | YES | NO |  |
| v_my_event_rsvp | event_id | 1 | uuid | YES | NO |  |
| v_my_event_rsvp | attendance_status | 2 | text | YES | NO |  |
| v_my_event_rsvp | is_waitlisted | 3 | boolean | YES | NO |  |
| v_my_event_rsvp | wants_to_volunteer | 4 | boolean | YES | NO |  |
| v_my_groups | id | 1 | uuid | YES | NO |  |
| v_my_groups | name | 2 | text | YES | NO |  |
| v_my_groups | description | 3 | text | YES | NO |  |
| v_my_groups | group_avatar_url | 4 | text | YES | NO |  |
| v_my_groups | tags | 5 | ARRAY | YES | NO |  |
| v_my_groups | is_private | 6 | boolean | YES | NO |  |
| v_my_groups | visibility | 7 | USER-DEFINED | YES | NO |  |
| v_my_groups | is_admin_only_posts | 8 | boolean | YES | NO |  |
| v_my_groups | is_archived | 9 | boolean | YES | NO |  |
| v_my_groups | is_approved | 10 | boolean | YES | NO |  |
| v_my_groups | membership_role | 11 | text | YES | NO |  |
| v_my_groups | membership_status | 12 | text | YES | NO |  |
| v_my_groups | joined_at | 13 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_dashboard | id | 1 | uuid | YES | NO |  |
| v_my_mentorship_dashboard | mentee_id | 2 | uuid | YES | NO |  |
| v_my_mentorship_dashboard | mentor_id | 3 | uuid | YES | NO |  |
| v_my_mentorship_dashboard | status | 4 | USER-DEFINED | YES | NO |  |
| v_my_mentorship_dashboard | message | 5 | text | YES | NO |  |
| v_my_mentorship_dashboard | goals | 6 | text | YES | NO |  |
| v_my_mentorship_dashboard | created_at | 7 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_dashboard | updated_at | 8 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_dashboard | responded_at | 9 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_dashboard | mentee_full_name | 10 | text | YES | NO |  |
| v_my_mentorship_dashboard | mentee_avatar | 11 | text | YES | NO |  |
| v_my_mentorship_dashboard | mentee_location | 12 | text | YES | NO |  |
| v_my_mentorship_relationships | id | 1 | uuid | YES | NO |  |
| v_my_mentorship_relationships | program_id | 2 | uuid | YES | NO |  |
| v_my_mentorship_relationships | mentor_id | 3 | uuid | YES | NO |  |
| v_my_mentorship_relationships | mentee_id | 4 | uuid | YES | NO |  |
| v_my_mentorship_relationships | status | 5 | text | YES | NO |  |
| v_my_mentorship_relationships | created_at | 6 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_relationships | updated_at | 7 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_relationships | start_date | 8 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_relationships | end_date | 9 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_relationships | dm_thread_id | 10 | uuid | YES | NO |  |
| v_my_mentorship_relationships | mentorship_request_id | 11 | uuid | YES | NO |  |
| v_my_mentorship_relationships | mentor_name | 12 | text | YES | NO |  |
| v_my_mentorship_relationships | mentee_name | 13 | text | YES | NO |  |
| v_my_mentorship_relationships | scheduled_start_time | 14 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_relationships | scheduled_end_time | 15 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_relationships | video_meeting_link | 16 | text | YES | NO |  |
| v_my_mentorship_relationships | is_video_session_scheduled | 17 | boolean | YES | NO |  |
| v_my_mentorship_requests | id | 1 | uuid | YES | NO |  |
| v_my_mentorship_requests | mentee_id | 2 | uuid | YES | NO |  |
| v_my_mentorship_requests | mentor_id | 3 | uuid | YES | NO |  |
| v_my_mentorship_requests | status | 4 | USER-DEFINED | YES | NO |  |
| v_my_mentorship_requests | message | 5 | text | YES | NO |  |
| v_my_mentorship_requests | goals | 6 | text | YES | NO |  |
| v_my_mentorship_requests | created_at | 7 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_requests | updated_at | 8 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_requests | responded_at | 9 | timestamp with time zone | YES | NO |  |
| v_my_mentorship_requests | mentor_full_name | 10 | text | YES | NO |  |
| v_my_mentorship_requests | mentor_avatar | 11 | text | YES | NO |  |
| v_my_mentorship_requests | mentor_location | 12 | text | YES | NO |  |
| v_notification_prefs | user_id | 1 | uuid | YES | NO |  |
| v_notification_prefs | type | 2 | text | YES | NO |  |
| v_notification_prefs | in_app_enabled | 3 | boolean | YES | NO |  |
| v_notification_prefs | email_enabled | 4 | boolean | YES | NO |  |
| v_notification_prefs | push_enabled | 5 | boolean | YES | NO |  |
| v_notification_prefs | updated_at | 6 | timestamp with time zone | YES | NO |  |
| v_profile_degrees_education | profile_id | 1 | uuid | YES | NO |  |
| v_profile_degrees_education | education | 2 | jsonb | YES | NO |  |
| v_profile_degrees_summary | profile_id | 1 | uuid | YES | NO |  |
| v_profile_degrees_summary | primary_degree_code | 2 | text | YES | NO |  |
| v_profile_degrees_summary | extra_degrees_count | 3 | integer | YES | NO |  |
| v_profiles_directory_card | id | 1 | uuid | YES | NO |  |
| v_profiles_directory_card | full_name | 2 | text | YES | NO |  |
| v_profiles_directory_card | graduation_year | 3 | integer | YES | NO |  |
| v_profiles_directory_card | current_title | 4 | text | YES | NO |  |
| v_profiles_directory_card | current_company | 5 | text | YES | NO |  |
| v_profiles_directory_card | profession | 6 | text | YES | NO |  |
| v_profiles_directory_card | location_label | 7 | text | YES | NO |  |
| v_profiles_directory_card | degree_department | 8 | text | YES | NO |  |
| v_profiles_directory_card | skills | 9 | jsonb | YES | NO |  |
| v_profiles_directory_card | is_approved | 10 | boolean | YES | NO |  |
| v_programs | id | 1 | uuid | YES | NO |  |
| v_programs | name | 2 | text | YES | NO |  |
| v_programs | slug | 3 | text | YES | NO |  |
| v_recent_activities | user_id | 1 | uuid | YES | NO |  |
| v_recent_activities | activity_type | 2 | text | YES | NO |  |
| v_recent_activities | activity_text | 3 | text | YES | NO |  |
| v_recent_activities | target_id | 4 | uuid | YES | NO |  |
| v_recent_activities | created_at | 5 | timestamp with time zone | YES | NO |  |
| vw_job_alerts | id | 1 | uuid | YES | NO |  |
| vw_job_alerts | user_id | 2 | uuid | YES | NO |  |
| vw_job_alerts | alert_name | 3 | text | YES | NO |  |
| vw_job_alerts | keywords | 4 | ARRAY | YES | NO |  |
| vw_job_alerts | location | 5 | text | YES | NO |  |
| vw_job_alerts | job_type | 6 | text | YES | NO |  |
| vw_job_alerts | experience_level | 7 | text | YES | NO |  |
| vw_job_alerts | min_salary | 8 | integer | YES | NO |  |
| vw_job_alerts | max_salary | 9 | integer | YES | NO |  |
| vw_job_alerts | frequency | 10 | text | YES | NO |  |
| vw_job_alerts | is_active | 11 | boolean | YES | NO |  |
| vw_job_alerts | created_at | 12 | timestamp with time zone | YES | NO |  |
| vw_job_alerts | updated_at | 13 | timestamp with time zone | YES | NO |  |
| vw_job_alerts | last_sent_at | 14 | timestamp with time zone | YES | NO |  |
| whatsapp_mock_outbox | id | 1 | uuid | NO | NO | gen_random_uuid() |
| whatsapp_mock_outbox | user_id | 2 | uuid | YES | NO |  |
| whatsapp_mock_outbox | phone | 3 | text | YES | NO |  |
| whatsapp_mock_outbox | template_key | 4 | text | YES | NO |  |
| whatsapp_mock_outbox | context | 5 | jsonb | YES | NO | '{}'::jsonb |
| whatsapp_mock_outbox | status | 6 | text | NO | NO | 'mock_sent'::text |
| whatsapp_mock_outbox | created_at | 7 | timestamp with time zone | NO | NO | now() |

