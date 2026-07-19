# ForgeCircle V2 — Data Migration Map

**Generated:** 2026-07-19T10:09:24.850019+00:00Z
**Source (live schema snapshot):** `postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live`  
_(Loaded from `supabase/main_schema.sql` committed `2026-07-19 04:06`. This is a schema-only dump; production row counts will differ.)_
**Target (V2):** `postgresql://postgres:postgres@127.0.0.1:54322/postgres`

## 1. Summary

- Live tables: **189**
- V2 tables: **109**
- Common tables: **84**
- Tables only in live (to drop / migrate): **105**
- Tables only in V2 (new): **25**
- Tables with column/RLS/PK changes: **214**

## 2. Tables Only in Live (not in V2)

These tables exist in the current live DB but have no equivalent in the V2 blueprint. For each, decide: drop, archive, or merge into a V2 table.

| # | Table | Approx rows | Suggested action |
|---|-------|-------------|------------------|
| 1 | `_migration_staging` | 0 | Map or archive |
| 2 | `achievements` | 0 | Map or archive |
| 3 | `activity_events` | 0 | Map or archive |
| 4 | `activity_log` | 0 | Map or archive |
| 5 | `admin_actions` | 0 | Map or archive |
| 6 | `admin_analytics_audit_log` | 0 | Map or archive |
| 7 | `admin_deletion_audit_log` | 0 | Map or archive |
| 8 | `admin_invalid_degree_programs_audit` | 0 | Map or archive |
| 9 | `admin_narratives` | 0 | Map or archive |
| 10 | `admin_notifications` | 0 | Map or archive |
| 11 | `ai_rate_limit_windows` | 0 | Map or archive |
| 12 | `ai_usage_logs` | 0 | Map or archive |
| 13 | `alert_transition_suggestions` | 0 | Map or archive |
| 14 | `alumni_giving_audit_events` | 0 | Map or archive |
| 15 | `alumni_giving_contributions` | 0 | Map or archive |
| 16 | `alumni_giving_item_links` | 0 | Map or archive |
| 17 | `alumni_giving_items` | 0 | Map or archive |
| 18 | `alumni_referrals` | 0 | Map or archive |
| 19 | `application_insights` | 0 | Map or archive |
| 20 | `auth_config` | 0 | Map or archive |
| 21 | `auth_deletion_queue` | 0 | Map or archive |
| 22 | `avatar_oauth_backup` | 0 | Map or archive |
| 23 | `avatar_upload_log` | 0 | Map or archive |
| 24 | `blocked_user_actions_log` | 0 | Map or archive |
| 25 | `calendar_consent_audit` | 0 | Map or archive |
| 26 | `campaign_contributions` | 0 | Map or archive |
| 27 | `clarification_requests` | 0 | Map or archive |
| 28 | `contact_submissions` | 0 | Map or archive |
| 29 | `content_approvals` | 0 | Map or archive |
| 30 | `cookie_consent_logs` | 0 | Map or archive |
| 31 | `cron_execution_log` | 0 | Map or archive |
| 32 | `dashboard_preferences` | 0 | Map or archive |
| 33 | `dashboard_rate_limits` | 0 | Map or archive |
| 34 | `data_subject_requests` | 0 | Map or archive |
| 35 | `data_validation_runs` | 0 | Map or archive |
| 36 | `deletion_queue` | 0 | Map or archive |
| 37 | `directory_audit_logs` | 0 | Map or archive |
| 38 | `email_consent_audit` | 0 | Map or archive |
| 39 | `email_logs` | 0 | Map or archive |
| 40 | `email_preferences` | 0 | Map or archive |
| 41 | `email_queue` | 0 | Map or archive |
| 42 | `email_rate_limits` | 0 | Map or archive |
| 43 | `email_suppression` | 0 | Map or archive |
| 44 | `email_webhook_events` | 0 | Map or archive |
| 45 | `environment_marker` | 0 | Map or archive |
| 46 | `export_audit_logs` | 0 | Map or archive |
| 47 | `export_requests` | 0 | Map or archive |
| 48 | `feature_access_audit` | 0 | Map or archive |
| 49 | `feature_flags` | 0 | Map or archive |
| 50 | `group_audit_log` | 0 | Map or archive |
| 51 | `group_campaigns` | 0 | Map or archive |
| 52 | `group_document_pins` | 0 | Map or archive |
| 53 | `group_membership_audit` | 0 | Map or archive |
| 54 | `group_post_reports_archived` | 0 | Map or archive |
| 55 | `group_rate_limits` | 0 | Map or archive |
| 56 | `ip_rate_limits` | 0 | Map or archive |
| 57 | `job_application_audit` | 0 | Map or archive |
| 58 | `job_portal_audit_log` | 0 | Map or archive |
| 59 | `job_portal_config` | 0 | Map or archive |
| 60 | `mentorship_audit_log` | 0 | Map or archive |
| 61 | `mentorship_rate_limits` | 0 | Map or archive |
| 62 | `mentorship_schedule_audit` | 0 | Map or archive |
| 63 | `news` | 0 | Map or archive |
| 64 | `news_audit_log` | 0 | Map or archive |
| 65 | `news_categories` | 0 | Map or archive |
| 66 | `news_comment_audit_log` | 0 | Map or archive |
| 67 | `news_comments` | 0 | Map or archive |
| 68 | `news_views` | 0 | Map or archive |
| 69 | `password_reset_tokens` | 0 | Map or archive |
| 70 | `payment_rate_limits` | 0 | Map or archive |
| 71 | `payment_settings` | 0 | Map or archive |
| 72 | `privacy_consents` | 0 | Map or archive |
| 73 | `privacy_incidents` | 0 | Map or archive |
| 74 | `profile_approval_audit` | 0 | Map or archive |
| 75 | `profile_approval_log` | 0 | Map or archive |
| 76 | `push_mock_outbox` | 0 | Map or archive |
| 77 | `rate_limit_buckets` | 0 | Map or archive |
| 78 | `registration_rate_limits` | 0 | Map or archive |
| 79 | `reported_messages_archived` | 0 | Map or archive |
| 80 | `reports` | 0 | Map or archive |
| 81 | `resources` | 0 | Map or archive |
| 82 | `retention_policies` | 0 | Map or archive |
| 83 | `revoked_sessions` | 0 | Map or archive |
| 84 | `role_permissions` | 0 | Map or archive |
| 85 | `security_question_attempts` | 0 | Map or archive |
| 86 | `security_questions` | 0 | Map or archive |
| 87 | `sessions_history` | 0 | Map or archive |
| 88 | `smtp_settings` | 0 | Map or archive |
| 89 | `sso_provider_configs` | 0 | Map or archive |
| 90 | `support_article_feedback` | 0 | Map or archive |
| 91 | `support_articles` | 0 | Map or archive |
| 92 | `support_search_logs` | 0 | Map or archive |
| 93 | `support_ticket_status_history` | 0 | Map or archive |
| 94 | `system_alerts` | 0 | Map or archive |
| 95 | `system_analytics` | 0 | Map or archive |
| 96 | `telegram_verification_tokens` | 0 | Map or archive |
| 97 | `tenant_entitlements` | 0 | Map or archive |
| 98 | `tenant_feature_flags` | 0 | Map or archive |
| 99 | `user_2fa_settings` | 0 | Map or archive |
| 100 | `user_activity_logs` | 0 | Map or archive |
| 101 | `user_data_deletion_requests` | 0 | Map or archive |
| 102 | `user_data_exports` | 0 | Map or archive |
| 103 | `user_rate_limits` | 0 | Map or archive |
| 104 | `user_warnings` | 0 | Map or archive |
| 105 | `whatsapp_mock_outbox` | 0 | Map or archive |

## 3. Tables Only in V2 (new)

These tables are new in V2. They will be created empty and populated from live data or seed fixtures.

| # | Table | Purpose hint |
|---|-------|--------------|
| 1 | `alumni_profiles` | V2 domain table |
| 2 | `audit_events` | V2 domain table |
| 3 | `event_feedback` | V2 domain table |
| 4 | `event_groups` | V2 domain table |
| 5 | `events` | V2 domain table |
| 6 | `group_memberships` | V2 domain table |
| 7 | `group_posts` | V2 domain table |
| 8 | `groups` | V2 domain table |
| 9 | `job_alerts` | V2 domain table |
| 10 | `job_applications` | V2 domain table |
| 11 | `jobs` | V2 domain table |
| 12 | `mentee_profiles` | V2 domain table |
| 13 | `mentor_availability` | V2 domain table |
| 14 | `mentorship_appointments` | V2 domain table |
| 15 | `mentorship_feedback` | V2 domain table |
| 16 | `mentorship_messages` | V2 domain table |
| 17 | `mentorship_requests` | V2 domain table |
| 18 | `mentorship_sessions` | V2 domain table |
| 19 | `module_catalog` | Module entitlement / catalog |
| 20 | `notifications` | V2 domain table |
| 21 | `platform_memberships` | V2 domain table |
| 22 | `profile_approval_workflow` | V2 domain table |
| 23 | `resume_profiles` | V2 domain table |
| 24 | `support_access_sessions` | V2 domain table |
| 25 | `tenant_module_entitlements` | Module entitlement / catalog |

## 4. Common Tables with Structural Differences

### 4.1 Added columns in V2

- `api_versions`: `is_active`, `release_notes`, `sunset_at`, `updated_at`
- `companies`: `description`, `is_featured`, `status`
- `company_team_members`: `is_primary_contact`, `tenant_membership_id`
- `consent_versions`: `consent_key`, `content`, `effective_from`, `effective_until`, `title`, `updated_at`
- `conversation_members`: `created_at`, `id`, `role`, `updated_at`
- `conversation_participants`: `created_at`, `id`, `is_muted`, `last_read_at`, `updated_at`
- `conversations`: `created_by`, `description`, `is_public`, `title`, `type`
- `csv_import_history`: `file_name`, `file_size_bytes`, `import_batch_id`, `row_count`
- `degree_programs`: `created_at`, `degree_id`, `description`, `duration_months`, `id`, `is_active`, `name`, `updated_at`
- `degrees`: `created_at`, `description`, `id`, `is_active`, `level`, `name`, `updated_at`
- `departments`: `code`, `is_active`, `parent_department_id`
- `dm_messages`: `content`, `dm_thread_id`, `sent_at`
- `dm_participants`: `created_at`, `dm_thread_id`, `id`
- `dm_threads`: `created_by`, `updated_at`
- `education_history`: `degree_earned`, `description`, `end_year`, `field_of_study`, `grade`, `is_current`, `start_year`, `updated_at`, `visibility`
- `email_template_versions`: `body_html`, `body_text`, `effective_from`, `effective_until`, `email_template_id`, `is_active`, `updated_at`, `version_number`
- `email_templates`: `body_html`, `body_text`, `name`
- `employer_pipeline_stages`: `color`, `created_by`, `is_default`, `name`, `tenant_id`
- `event_attendees`: `attended_at`, `checked_in_by`, `status`
- `event_payment_records`: `paid_at`, `transaction_ref`
- `event_payment_settings`: `is_active`, `payment_provider`, `settings`, `tenant_id`
- `event_rsvps`: `status`, `updated_at`
- `feature_catalog`: `category`, `is_active`, `name`
- `feature_dependencies`: `child_feature_id`, `is_required`, `parent_feature_id`, `updated_at`
- `feature_role_permissions`: `feature_id`, `is_allowed`, `updated_at`
- `group_comments`: `parent_comment_id`, `updated_at`
- `group_documents`: `file_name`, `file_size`, `file_type`, `file_url`
- `group_invitations`: `email`, `invited_by`, `role`
- `group_members`: `id`
- `group_poll_options`: `updated_at`
- `group_polls`: `author_id`
- `group_post_reactions`: `reaction_type`, `updated_at`
- `group_resources`: `created_by`, `file_url`, `resource_url`, `visibility`
- `import_batch_rows`: `error_messages`, `import_batch_id`, `normalized_data`, `row_number`, `updated_at`
- `import_batches`: `completed_at`, `error_count`, `file_url`, `initiated_by`, `metadata`, `module_key`, `original_filename`, `processed_count`, `row_count`, `source`, `started_at`, `success_count`
- `job_alert_matches`: `job_alert_id`, `notified_at`
- `job_offer_responses`: `notes`, `offer_letter_id`, `responded_at`, `responded_by`, `response`
- `mentor_calendar_auth`: `access_token_encrypted`, `is_active`, `mentor_profile_id`, `provider`, `provider_account_id`, `refresh_token_encrypted`, `scopes`, `token_expires_at`
- `mentor_profiles`: `bio`, `expertise`, `is_active`, `rating`, `tenant_id`, `total_sessions`
- `mentorship_goals`: `description`, `relationship_id`, `title`
- `mentorship_plans`: `created_by`, `description`, `ends_at`, `relationship_id`, `starts_at`, `title`
- `mentorship_programs`: `created_by`, `max_mentees_per_mentor`, `name`, `program_id`, `settings`, `status`
- `mentorship_progress`: `achieved_at`, `goal_id`, `milestone`
- `mentorship_relationships`: `mentorship_id`, `notes`, `relationship_type`
- `mentorship_session_feedback`: `comment`, `created_at`, `from_user_id`
- `mentorships`: `end_date`, `mentorship_program_id`, `start_date`, `updated_at`
- `messages`: `sent_at`
- `module_templates`: `config_schema`, `default_config`, `description`, `module_key`, `name`
- `networking_group_members`: `created_at`, `networking_group_id`, `status`, `updated_at`
- `networking_groups`: `created_by`, `updated_at`
- `notification_delivery_log`: `delivered_at`, `failed_at`, `provider`, `provider_response`, `sent_at`, `updated_at`
- `notification_digest_queue`: `digest_type`, `processed_at`, `result`, `scheduled_for`, `status`, `tenant_id`, `updated_at`, `user_id`
- `notification_digests`: `frequency`, `is_enabled`, `last_digest_at`, `next_digest_at`, `tenant_id`, `user_id`
- `notification_events`: `payload`, `severity`, `tenant_id`, `triggered_by`, `updated_at`
- `notification_preferences`: `channel`, `is_enabled`, `quiet_hours_end`, `quiet_hours_start`
- `notification_provider_configs`: `channel`, `config`, `created_at`, `created_by`, `id`, `is_active`, `provider`, `tenant_id`
- `offer_letters`: `currency`, `job_application_id`, `offer_amount`, `sent_by`
- `package_features`: `feature_id`, `is_active`, `notes`, `quota`, `updated_at`
- `packages`: `code`, `is_public`, `name`
- `placement_drives`: `ends_at`, `name`, `starts_at`
- `placement_eligibility_overrides`: `is_eligible`, `placement_eligibility_rule_id`, `student_placement_profile_id`, `updated_at`
- `placement_eligibility_rules`: `criteria`, `description`, `name`, `tenant_id`
- `profile_achievements`: `date_achieved`, `issuer`, `visibility`
- `profile_bookmarks`: `bookmarked_profile_id`, `updated_at`
- `profile_degrees`: `degree_name`, `end_year`, `field_of_study`, `is_verified`, `start_year`, `visibility`
- `profile_field_templates`: `options`, `sort_order`, `tenant_id`
- `profile_views`: `updated_at`, `viewed_profile_id`, `viewer_profile_id`
- `profiles`: `default_tenant_id`, `lifecycle_status`
- `programs`: `created_by`, `description`, `ends_at`, `program_type`, `starts_at`, `status`, `updated_at`
- `push_tokens`: `device_id`, `device_type`, `last_used_at`, `tenant_id`
- `social_links`: `created_at`, `platform`, `updated_at`, `visibility`
- `student_placement_profiles`: `branch`, `course`, `graduation_year`, `is_active`, `resume_url`, `tenant_id`, `user_id`
- `sub_processors`: `privacy_url`, `purpose`
- `support_ticket_messages`: `author_id`, `support_ticket_id`, `updated_at`
- `support_tickets`: `assignee_id`, `category`, `closed_at`, `priority`, `requester_id`, `source`
- `template_approvals`: `template_pack_id`, `updated_at`
- `template_pack_items`: `is_active`, `module_template_id`, `sort_order`, `template_pack_id`, `updated_at`
- `template_packs`: `code`, `is_public`, `name`
- `tenant_customizations`: `catalog_record_id`, `catalog_table`, `created_by`, `override_data`
- `tenant_memberships`: `granted_at`, `granted_by`, `revoked_at`, `revoked_by`
- `tenants`: `activated_at`, `approved_by`, `country_code`, `created_by`, `display_name`, `legal_name`, `onboarding_owner_id`, `primary_domain`, `retired_at`, `retirement_approved_by`, `retirement_requested_by`, `status`, `timezone`
- `user_resumes`: `created_at`, `file_name`, `is_default`, `parsed_text`, `updated_at`, `visibility`

### 4.2 Removed columns in V2

- `api_versions`: `deprecated_at`, `notes`, `released_at`, `retired_at`
- `companies`: `industry`, `is_deleted`, `is_public`, `linkedin_url`, `location`, `notes`, `placement_owner_id`, `relationship_status`, `verification_status`
- `company_team_members`: `invited_at`, `invited_by`, `joined_at`, `permissions`
- `consent_versions`: `policy_type`, `published_at`, `retention_until`, `summary`
- `conversation_participants`: `joined_at`
- `conversations`: `last_message_at`, `mentorship_relationship_id`, `participant_1`, `participant_2`
- `csv_import_history`: `action_type`, `batch_id`, `duplicate_strategy`, `error_details`, `filename`, `mapping_config`, `record_count`, `target_table`, `validation_mode`, `validation_summary`
- `degree_programs`: `label`
- `degrees`: `label`
- `departments`: `degree_code`, `slug`
- `dm_messages`: `body`, `client_id`, `deleted_at`, `deleted_by`, `e2e_run_id`, `metadata`, `read_at`, `thread_id`
- `dm_participants`: `e2e_run_id`, `joined_at`, `thread_id`
- `dm_threads`: `context_type`, `e2e_run_id`, `last_message_at`, `last_message_excerpt`, `user_a`, `user_b`
- `education_history`: `degree`, `degree_type`, `gpa`, `graduation_year`, `honors`, `major`, `notable_achievements`, `specialization`, `user_id`
- `email_template_versions`: `change_reason`, `changed_by`, `html_body`, `template_id`, `template_key`, `text_body`, `variables`, `version`
- `email_templates`: `created_by`, `description`, `from_email`, `from_name`, `html_body`, `is_approved`, `is_rtl`, `locale`, `reply_to_email`, `text_body`, `version`
- `employer_pipeline_stages`: `company_id`, `is_active`, `is_terminal`, `stage_bg`, `stage_color`, `stage_key`, `stage_label`
- `event_attendees`: `attendance_status`, `attendee_id`, `check_in_time`, `e2e_run_id`, `is_waitlisted`, `registration_date`, `reminder_1day_sent_at`, `reminder_1hour_sent_at`, `reminder_email_opened`
- `event_payment_records`: `proof_notes`, `proof_reference`, `proof_upload_url`, `submitted_at`, `verification_notes`, `verified_at`, `verified_by`
- `event_payment_settings`: `amount`, `currency`, `is_refundable`, `manual_instructions`, `payment_mode`, `reference_label`, `refund_policy`, `requires_proof`
- `event_rsvps`: `attendance_status`, `wants_to_volunteer`
- `feature_catalog`: `backend_bindings`, `display_name`, `flag_key`, `manifest_checksum`, `module`, `readiness_status`, `routes`, `source_manifest_path`
- `feature_dependencies`: `dependency_type`, `depends_on_feature_key`, `feature_key`, `notes`
- `feature_role_permissions`: `feature_key`, `permission_key`
- `group_comments`: `edited_at`, `is_edited`
- `group_documents`: `description`, `title`, `url`
- `group_invitations`: `expires_at`, `invitee_email`, `invitee_id`, `inviter_id`, `responded_at`
- `group_members`: `created_at`, `invitation_email_sent_at`, `invitation_expires_at`, `invitation_token`, `status`
- `group_poll_options`: `position`
- `group_poll_votes`: `poll_id`, `voter_id`
- `group_polls`: `closes_at`, `created_by`, `is_closed`, `is_multiple_choice`
- `group_post_reactions`: `reaction`
- `group_resources`: `download_count`, `file_size`, `is_pinned`, `mime_type`, `pin_order`, `resource_type`, `storage_bucket`, `storage_path`, `uploaded_by`, `url`
- `import_batch_rows`: `batch_id`, `error_message`, `source_row_index`, `target_id`, `target_table`, `tenant_id`
- `import_batches`: `created_by`, `csv_import_history_id`, `summary`
- `job_alert_matches`: `alert_id`, `click_through`, `clicked_at`, `email_sent_at`, `match_score`, `matched_at`
- `job_offer_responses`: `application_id`, `response_notes`, `response_status`, `response_timestamp`
- `mentor_calendar_auth`: `calendar_sync_enabled`, `calendar_sync_provider`, `consent_status`, `consent_timestamp`, `google_access_token`, `google_refresh_token`, `mentor_id`, `metadata`, `token_expiry`
- `mentor_profiles`: `areas_of_expertise`, `default_meeting_link`, `is_accepting_mentees`, `mentoring_capacity_hours`, `mentoring_experience`, `mentoring_preferences`, `mentoring_statement`
- `mentorship_goals`: `completed_at`, `goal_category`, `goal_description`, `mentorship_id`, `notes`, `progress_percentage`
- `mentorship_plans`: `mentee_id`, `mentor_id`, `plan`
- `mentorship_programs`: `end_date`, `start_date`, `title`
- `mentorship_progress`: `completed_at`, `description`, `mentorship_id`, `milestone_name`, `target_completion_date`, `updated_by`
- `mentorship_relationships`: `acceptance_email_sent_at`, `calendar_event_id`, `calendar_event_status`, `completion_date`, `deleted_at`, `deleted_by`, `dm_thread_id`, `e2e_run_id`, `end_date`, `end_reason`, `goals`, `is_deleted`, `mentee_feedback`, `mentee_id`, `mentor_feedback`, `mentor_id`, `mentorship_request_id`, `program_id`, `progress_percentage`, `start_date`, `tenant_id`
- `mentorship_session_feedback`: `action_items`, `feedback_notes`, `submitted_at`, `submitted_by`, `topics_covered`
- `mentorships`: `goals`, `tenant_id`
- `messages`: `client_id`, `client_uuid`, `read_at`, `recipient_id`, `tenant_id`, `updated_at`
- `module_templates`: `change_summary`, `compatibility`, `config`, `discipline`, `module`, `publisher`, `source`, `status`, `version`
- `networking_group_members`: `group_id`, `joined_at`
- `networking_groups`: `admin_user_ids`, `image_url`, `type`
- `notification_delivery_log`: `idempotency_key`, `notification_type`, `provider_message_id`, `recipient_id`
- `notification_digest_queue`: `category`, `digest_sent`, `first_item_at`, `item_count`, `metadata`, `recipient_id`, `severity`, `window_expires_at`
- `notification_digests`: `item_count`, `payload`, `recipient_id`, `scheduled_at`, `status`
- `notification_events`: `actor_profile_id`, `entity_id`, `entity_table`, `idempotency_key`, `metadata`, `module`
- `notification_preferences`: `category`, `digest_enabled`, `email_enabled`, `frequency`, `in_app_enabled`, `priority`, `push_enabled`, `telegram_enabled`
- `notification_provider_configs`: `enabled`, `is_mock`, `key`, `metadata`
- `offer_letters`: `applicant_id`, `application_id`, `ctc`, `employer_id`, `file_name`, `file_path`, `job_id`, `location`, `notes`, `offer_source`, `responded_at`, `response_notes`, `role`, `viewed_at`
- `package_features`: `feature_key`, `is_addon`
- `packages`: `currency`, `display_name`, `is_custom`, `metadata`, `package_key`, `price_annual_cents`, `price_monthly_cents`, `tier_order`
- `placement_drives`: `academic_year`, `close_at`, `company_id`, `drive_type`, `is_deleted`, `open_at`, `season`, `title`, `updated_by`
- `placement_eligibility_overrides`: `application_id`, `eligible`
- `placement_eligibility_rules`: `eligible_batches`, `eligible_departments`, `job_id`, `manual_override_allowed`, `max_backlogs`, `min_cgpa`, `placement_drive_id`, `rule_json`, `rule_name`, `updated_by`
- `profile_achievements`: `category`, `organization`, `year`
- `profile_bookmarks`: `notes`, `user_id`
- `profile_degrees`: `degree_code`, `graduation_year`, `is_primary`, `program_name`
- `profile_field_templates`: `change_summary`, `compatibility`, `default_value`, `discipline`, `display_order`, `help_text`, `placeholder`, `publisher`, `source`, `status`, `template_key`, `validation_rule`, `version`
- `profile_views`: `source`, `viewed_id`, `viewer_id`
- `profiles`: `about`, `account_type`, `achievements`, `admin_notes`, `ai_profile_generated`, `alumni_verification_status`, `approach`, `approval_reason`, `approval_reviewed_at`, `approval_reviewed_by`, `approval_status`, `approved_at`, `avatar_path`, `avatar_source`, `avatar_storage_bucket`, `batch`, `batch_year`, `bio`, `biography`, `blocked_at`, `blocked_reason`, `calendar_sync_consent`, `calendar_sync_consent_at`, `calendar_sync_consent_ip`, `calendar_sync_consent_user_agent`, `calendar_sync_enabled`, `calendar_sync_provider`, `calendar_sync_revocation_reason`, `calendar_sync_revoked_at`, `clarification_comment`, `cognitive_skills`, `company`, `company_location`, `company_name`, `company_size`, `company_website`, `cover_image`, `current_company`, `current_job_title`, `current_location`, `current_position`, `date_of_birth`, `degree`, `degree_code`, `degree_program`, `deleted_at`, `deleted_by`, `department`, `department_id`, `digest_preference`, `e2e_run_id`, `education`, `expected_graduation_year`, `experience`, `extra`, `facebook_id`, `first_name`, `graduation_year`, `headline`, `industry`, `interests`, `is_active`, `is_admin`, `is_approved`, `is_available_for_mentorship`, `is_data_purged`, `is_employer`, `is_hidden`, `is_mentor`, `is_online`, `is_profile_complete`, `is_verified`, `job_title`, `languages`, `last_name`, `last_seen`, `linkedin_url`, `location`, `location_city`, `location_country`, `major`, `major_specialization`, `max_mentees`, `mental_health`, `mentee_status`, `mentor_availability`, `mentor_status`, `mentor_topics`, `mentorship_topics`, `mindset`, `onboarding_completed_at`, `onboarding_skipped`, `onboarding_version`, `phone`, `phone_number`, `placement_profile_complete`, `plan`, `positions`, `primary_role`, `privacy_level`, `privacy_settings`, `profession`, `profile_completion_percentage`, `rejected_by`, `rejection_comment`, `rejection_date`, `rejection_reason`, `resume_url`, `role`, `show_in_directory`, `skills`, `social_links`, `specialization`, `student_id`, `telegram_chat_id`, `telegram_connected_at`, `telegram_username`, `thought_process`, `twitter_url`, `username`, `verification_document_url`, `verification_notes`, `verification_reviewed_at`, `verification_reviewed_by`, `verified`, `verified_at`, `verified_by`, `version`, `visibility`, `wants_job_alerts`, `warned_at`, `warned_until`, `warning_count`, `warning_reason`, `website`, `website_url`, `work_experience`, `years_experience`
- `programs`: `slug`
- `push_tokens`: `platform`
- `social_links`: `type`
- `student_placement_profiles`: `backlog_status`, `certifications`, `github_url`, `internship_experience`, `linkedin_url`, `placement_profile_complete`, `portfolio_url`, `profile_id`, `projects`, `skills`
- `sub_processors`: `category`, `description`, `dpa_signed`, `dpa_url`
- `support_ticket_messages`: `attachment_paths`, `sender_id`, `sender_role`, `ticket_id`
- `support_tickets`: `admin_notes`, `assigned_to`, `diagnostics`, `legacy_feedback_id`, `module`, `page`, `resolution_reason`, `role_at_creation`, `screenshot_path`, `severity`, `ticket_number`, `ticket_type`, `user_id`
- `template_approvals`: `approved_at`, `template_id`
- `template_pack_items`: `item_id`, `item_type`, `pack_id`
- `template_packs`: `change_summary`, `compatibility`, `discipline`, `display_name`, `pack_key`, `publisher`, `source`, `status`, `version`
- `tenant_customizations`: `customization_type`, `key`, `metadata`, `value`
- `tenant_memberships`: `created_at`
- `tenants`: `domain`, `is_active`, `logo_url`, `name`, `plan`, `primary_color`, `settings`
- `user_resumes`: `file_path`, `file_size`, `filename`, `is_primary`, `uploaded_at`

### 4.3 Columns with type/nullability changes

| Table | Column | Live | V2 |
|-------|--------|------|----|
| `api_versions` | `id` | integer(int4) NOT NULL DEFAULT nextval('api_versions_id_seq'::regclass) | uuid NOT NULL DEFAULT gen_random_uuid() |
| `company_team_members` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `company_team_members` | `is_active` | boolean(bool) DEFAULT true | boolean(bool) NOT NULL DEFAULT true |
| `company_team_members` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `conversation_members` | `joined_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `csv_import_history` | `status` | text NOT NULL DEFAULT 'pending'::text | USER-DEFINED(import_status_enum) NOT NULL DEFAULT 'pending'::import_status_enum |
| `education_history` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `education_history` | `profile_id` | uuid | uuid NOT NULL |
| `email_template_versions` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `email_templates` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `email_templates` | `is_active` | boolean(bool) DEFAULT true | boolean(bool) NOT NULL DEFAULT true |
| `email_templates` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `email_templates` | `variables` | jsonb DEFAULT '[]'::jsonb | jsonb NOT NULL DEFAULT '{}'::jsonb |
| `employer_pipeline_stages` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `employer_pipeline_stages` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `event_attendees` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `event_payment_records` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `event_payment_records` | `status` | USER-DEFINED(event_payment_status) DEFAULT 'pending_payment'::event_payment_status | text NOT NULL DEFAULT 'pending'::text |
| `event_payment_records` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `event_payment_settings` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `event_payment_settings` | `event_id` | uuid NOT NULL | uuid |
| `event_payment_settings` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `feature_role_permissions` | `role` | text NOT NULL | USER-DEFINED(tenant_role_enum) NOT NULL |
| `group_members` | `joined_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `group_poll_options` | `sort_order` | integer(int4) DEFAULT 0 | integer(int4) NOT NULL DEFAULT 0 |
| `group_polls` | `status` | text DEFAULT 'active'::text | text NOT NULL DEFAULT 'active'::text |
| `group_post_reactions` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `group_resources` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `group_resources` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `import_batch_rows` | `status` | text NOT NULL DEFAULT 'pending'::text | USER-DEFINED(import_status_enum) NOT NULL DEFAULT 'pending'::import_status_enum |
| `import_batches` | `status` | text NOT NULL DEFAULT 'pending'::text | USER-DEFINED(import_status_enum) NOT NULL DEFAULT 'pending'::import_status_enum |
| `job_alert_matches` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `job_offer_responses` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `job_offer_responses` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentor_calendar_auth` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentor_calendar_auth` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentor_profiles` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentor_profiles` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentor_profiles` | `user_id` | uuid | uuid NOT NULL |
| `mentorship_goals` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_goals` | `created_by` | uuid NOT NULL | uuid |
| `mentorship_goals` | `status` | text DEFAULT 'not_started'::text | text NOT NULL DEFAULT 'active'::text |
| `mentorship_goals` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_plans` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_plans` | `status` | text DEFAULT 'pending_acceptance'::text | text NOT NULL DEFAULT 'active'::text |
| `mentorship_plans` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_programs` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_programs` | `is_active` | boolean(bool) DEFAULT true | boolean(bool) NOT NULL DEFAULT true |
| `mentorship_programs` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_progress` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_progress` | `status` | text DEFAULT 'not_started'::text | text NOT NULL DEFAULT 'in_progress'::text |
| `mentorship_progress` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_relationships` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `mentorship_relationships` | `status` | text | text NOT NULL DEFAULT 'active'::text |
| `mentorship_relationships` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `networking_group_members` | `role` | text DEFAULT 'member'::text | text NOT NULL DEFAULT 'member'::text |
| `networking_group_members` | `user_id` | uuid | uuid NOT NULL |
| `networking_groups` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `networking_groups` | `visibility` | text DEFAULT 'public'::text | text NOT NULL DEFAULT 'tenant'::text |
| `notification_delivery_log` | `channel` | text | USER-DEFINED(notification_channel_enum) NOT NULL |
| `notification_delivery_log` | `notification_id` | uuid | uuid NOT NULL |
| `notification_delivery_log` | `status` | text | USER-DEFINED(notification_status_enum) NOT NULL |
| `notification_digests` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `notification_digests` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `notification_events` | `event_type` | USER-DEFINED(notification_type_enum) NOT NULL | text NOT NULL |
| `notification_preferences` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `notification_preferences` | `notification_type` | text NOT NULL | text |
| `notification_preferences` | `tenant_id` | uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid | uuid |
| `notification_preferences` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `notification_preferences` | `user_id` | uuid | uuid NOT NULL |
| `offer_letters` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `offer_letters` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `placement_eligibility_overrides` | `reason` | text NOT NULL | text |
| `placement_eligibility_rules` | `is_active` | boolean(bool) DEFAULT true | boolean(bool) NOT NULL DEFAULT true |
| `profiles` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `profiles` | `updated_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `social_links` | `id` | bigint(int8) NOT NULL DEFAULT nextval('social_links_id_seq'::regclass) | uuid NOT NULL DEFAULT gen_random_uuid() |
| `social_links` | `profile_id` | uuid | uuid NOT NULL |
| `support_tickets` | `description` | text NOT NULL | text |
| `support_tickets` | `status` | text NOT NULL DEFAULT 'open'::text | USER-DEFINED(support_ticket_status_enum) NOT NULL DEFAULT 'open'::support_ticket_status_enum |
| `template_approvals` | `created_at` | timestamp with time zone(timestamptz) DEFAULT now() | timestamp with time zone(timestamptz) NOT NULL DEFAULT now() |
| `template_approvals` | `status` | text DEFAULT 'pending'::text | text NOT NULL DEFAULT 'pending'::text |
| `tenant_memberships` | `role` | text NOT NULL DEFAULT 'member'::text | USER-DEFINED(tenant_role_enum) NOT NULL DEFAULT 'member'::tenant_role_enum |
| `user_resumes` | `file_url` | text NOT NULL | text |

### 4.4 RLS / Primary Key changes

| Table | Aspect | Live | V2 |
|-------|--------|------|----|
| `conversation_members` | Primary Key | ('conversation_id', 'user_id') | ('id',) |
| `conversation_participants` | Primary Key | ('conversation_id', 'user_id') | ('id',) |
| `degree_programs` | Primary Key | ('code',) | ('id',) |
| `degrees` | Primary Key | ('code',) | ('id',) |
| `dm_participants` | Primary Key | ('thread_id', 'user_id') | ('id',) |
| `group_members` | Primary Key | ('group_id', 'user_id') | ('id',) |
| `notification_provider_configs` | Primary Key | ('key',) | ('id',) |

## 5. High-Impact Migration Patterns

1. **Tenant isolation retro-fit:** Common tables that exist in both schemas likely need a `tenant_id` column added and backfilled from membership/ownership links before V2 RLS can be enforced.
2. **Module entitlements:** New tables `module_catalog` and `tenant_module_entitlements` must be seeded; existing tenants need default entitlements based on their current package/feature flags.
3. **Auth / profile split:** V2 `profiles` references `auth.users(id)`. Live `profiles` likely also references `auth.users`, but column shapes may differ (e.g., `tenant_id`, `role`, `approval_status`).
4. **Dropped tables:** Live-only tables should be archived before migration unless their data is mapped into a V2 domain (e.g., old feature-specific tables merged into `feature_catalog`).
5. **RLS enablement:** V2 enables RLS on all 109 public tables. The migration job must enable RLS and create policies *after* data is migrated, not before, to avoid blocking the load.

## 6. Suggested Migration Sequence

1. **Pre-migration:** Snapshot live DB, create V2 DB, apply `000`–`012` + indexes.
2. **Stage 0 — system data:** Migrate `auth.users`, roles, and `platform_memberships`.
3. **Stage 1 — tenants:** Migrate `tenants` and seed `tenant_module_entitlements` from live packages/feature flags.
4. **Stage 2 — core identity:** `profiles`, `tenant_memberships`, `departments`, `degree_programs`, `degrees`.
5. **Stage 3 — modules by entitlement:** Alumni, groups, events, jobs, mentorship, messaging, notifications, imports.
6. **Stage 4 — global catalogs & audit:** `module_catalog`, `feature_catalog`, `audit_events`, `support_access_sessions`.
7. **Stage 5 — enable RLS + policies:** After data load, enable RLS and validate with `two_tenant_tests.sql`.
8. **Stage 6 — health check + cutover gate:** Run `db_health_check.sql` and full two-tenant suite in production-like environment.

## 7. Rollback Notes

- Keep the live DB snapshot until cutover is signed off.
- Run the migration into a fresh V2 instance; do not overwrite the live DB until final cutover.
- Validate `tenant_id` backfill with row counts per tenant before enabling RLS.
- If any V2 module entitlement is disabled, skip loading that module's data or mark it archived.

## 8. Next Steps

1. Review the table-level lists above and confirm archive/drop decisions for live-only tables.
2. Produce per-table column mapping SQL for the common tables (especially `profiles`, `tenant_memberships`, `tenants`).
3. Write idempotent migration scripts in `supabase/migrations/` following the sequence above.
4. Dry-run migration in a fresh isolated Supabase environment before any production cutover.
