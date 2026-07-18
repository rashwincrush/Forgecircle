# ForgeCircle Phase 0 Live Tenant Isolation Discovery

**Date:** 2026-07-20
**Supabase project ref:** `sjksibkuxvduuuvakwqx`
**Environment:** production
**Run by:** Devin (via ForgeCircle MCP `execute_sql`)

> **All 15 queries executed against the live production database.** Raw JSON outputs for large sections (columns, RLS policies, functions) are saved in `./raw_json/`. Classification-relevant summaries are inline below.

---

## 1. Public Table Inventory

**Total base tables: 222**

| # | Table | Comment |
|---|---|---|
| 1 | _migration_staging | — |
| 2 | account_deletion_requests | — |
| 3 | achievements | — |
| 4 | activity_events | Canonical audit trail for all user and admin actions. Append-only, admin-visible. |
| 5 | activity_log | — |
| 6 | activity_logs | — |
| 7 | admin_actions | — |
| 8 | admin_analytics_audit_log | — |
| 9 | admin_deletion_audit_log | — |
| 10 | admin_impersonation_sessions | Tracks admin impersonation sessions for debugging and support |
| 11 | admin_invalid_degree_programs_audit | — |
| 12 | admin_narratives | — |
| 13 | admin_notifications | Admin-only notifications. RLS enforces is_admin = true or role IN (admin, super_admin). |
| 14 | ai_rate_limit_windows | — |
| 15 | ai_usage_logs | — |
| 16 | alert_transition_suggestions | — |
| 17 | alumni_giving_audit_events | — |
| 18 | alumni_giving_contributions | — |
| 19 | alumni_giving_item_links | — |
| 20 | alumni_giving_items | — |
| 21 | alumni_referrals | Alumni referral tracking. Referrers see only their own impact summary. |
| 22 | api_versions | — |
| 23 | application_insights | — |
| 24 | auth_config | Reference table for Auth/SMTP configuration settings |
| 25 | auth_deletion_queue | — |
| 26 | avatar_oauth_backup | Legacy backup of OAuth-derived avatar data; not used for live avatar rendering. |
| 27 | avatar_upload_log | — |
| 28 | blocked_user_actions_log | — |
| 29 | calendar_consent_audit | — |
| 30 | campaign_contributions | — |
| 31 | clarification_requests | — |
| 32 | companies | — |
| 33 | company_team_members | — |
| 34 | connections | — |
| 35 | consent_versions | Published versions of consent policies. |
| 36 | contact_submissions | Public contact form submissions from unauthenticated visitors. Admin-visible only. |
| 37 | content_approvals | Manages the approval workflow for user-submitted content like posts, comments, etc. |
| 38 | conversation_members | — |
| 39 | conversation_participants | — |
| 40 | conversations | — |
| 41 | cookie_consent_logs | Cookie consent choices with hashed identifiers only. |
| 42 | cron_execution_log | — |
| 43 | csv_import_history | — |
| 44 | dashboard_preferences | Stores per-user dashboard widget layout and visibility preferences. |
| 45 | dashboard_rate_limits | — |
| 46 | data_subject_requests | Data subject / data principal rights requests. |
| 47 | data_validation_runs | — |
| 48 | degree_programs | — |
| 49 | degrees | — |
| 50 | deletion_queue | — |
| 51 | departments | — |
| 52 | directory_audit_logs | — |
| 53 | dm_messages | — |
| 54 | dm_participants | — |
| 55 | dm_threads | — |
| 56 | education_history | — |
| 57 | email_action_tokens | Secure one-time tokens for email-based admin actions |
| 58 | email_consent_audit | — |
| 59 | email_logs | — |
| 60 | email_preferences | — |
| 61 | email_queue | — |
| 62 | email_rate_limits | — |
| 63 | email_suppression | — |
| 64 | email_template_versions | — |
| 65 | email_templates | Email template definitions. RLS: authenticated can read active templates. |
| 66 | email_webhook_events | — |
| 67 | employer_pipeline_stages | Custom pipeline stages per company. Falls back to default 8 stages. |
| 68 | environment_marker | — |
| 69 | event_attendees | Tracks user RSVPs for events. |
| 70 | event_feedback | — |
| 71 | event_groups | — |
| 72 | event_payment_records | — |
| 73 | event_payment_settings | — |
| 74 | event_rsvps | — |
| 75 | events | — |
| 76 | export_audit_logs | Immutable audit trail for all export actions. |
| 77 | export_requests | Requests for admin/PO exports; Super Admin approves/rejects. |
| 78 | feature_access_audit | Audit log for can_access_feature() decisions. |
| 79 | feature_catalog | Feature Registry (Founder Control Plane Phase 1) |
| 80 | feature_dependencies | Declared dependency edges between features |
| 81 | feature_flags | — |
| 82 | feature_role_permissions | Declared role -> permission_key mappings per feature |
| 83 | group_audit_log | — |
| 84 | group_campaigns | — |
| 85 | group_comments | — |
| 86 | group_document_pins | — |
| 87 | group_documents | — |
| 88 | group_invitations | — |
| 89 | group_members | — |
| 90 | group_membership_audit | — |
| 91 | group_memberships | — |
| 92 | group_poll_options | — |
| 93 | group_poll_votes | — |
| 94 | group_polls | — |
| 95 | group_post_reactions | — |
| 96 | group_post_reports_archived | — |
| 97 | group_posts | — |
| 98 | group_rate_limits | — |
| 99 | group_resources | — |
| 100 | groups | — |
| 101 | import_batch_rows | — |
| 102 | import_batches | — |
| 103 | ip_rate_limits | — |
| 104 | job_alert_matches | — |
| 105 | job_alerts | — |
| 106 | job_application_audit | — |
| 107 | job_applications | — |
| 108 | job_bookmarks | — |
| 109 | job_offer_responses | — |
| 110 | job_portal_audit_log | — |
| 111 | job_portal_config | — |
| 112 | jobs | — |
| 113 | mentee_profiles | — |
| 114 | mentees | — |
| 115 | mentor_availability | — |
| 116 | mentor_calendar_auth | — |
| 117 | mentor_profiles | — |
| 118 | mentors | — |
| 119 | mentorship_appointments | — |
| 120 | mentorship_audit_log | — |
| 121 | mentorship_feedback | — |
| 122 | mentorship_goals | — |
| 123 | mentorship_messages | — |
| 124 | mentorship_plans | — |
| 125 | mentorship_programs | — |
| 126 | mentorship_progress | — |
| 127 | mentorship_rate_limits | — |
| 128 | mentorship_relationships | — |
| 129 | mentorship_requests | — |
| 130 | mentorship_schedule_audit | — |
| 131 | mentorship_session_feedback | — |
| 132 | mentorship_sessions | — |
| 133 | mentorships | — |
| 134 | messages | — |
| 135 | module_templates | — |
| 136 | networking_group_members | — |
| 137 | networking_groups | — |
| 138 | news | — |
| 139 | news_audit_log | — |
| 140 | news_categories | — |
| 141 | news_comment_audit_log | — |
| 142 | news_comments | — |
| 143 | news_views | — |
| 144 | notification_audit | — |
| 145 | notification_audit_log | — |
| 146 | notification_delivery_log | — |
| 147 | notification_digest_queue | — |
| 148 | notification_digests | — |
| 149 | notification_events | — |
| 150 | notification_preferences | — |
| 151 | notification_provider_configs | — |
| 152 | notifications | — |
| 153 | offer_letters | — |
| 154 | package_features | — |
| 155 | packages | — |
| 156 | password_reset_tokens | — |
| 157 | payment_rate_limits | — |
| 158 | payment_settings | — |
| 159 | permissions | — |
| 160 | placement_drives | — |
| 161 | placement_eligibility_overrides | — |
| 162 | placement_eligibility_rules | — |
| 163 | privacy_consents | — |
| 164 | privacy_incidents | — |
| 165 | profile_achievements | — |
| 166 | profile_approval_audit | — |
| 167 | profile_approval_log | — |
| 168 | profile_bookmarks | — |
| 169 | profile_degrees | — |
| 170 | profile_field_templates | — |
| 171 | profile_views | — |
| 172 | profiles | — |
| 173 | programs | — |
| 174 | push_mock_outbox | — |
| 175 | push_tokens | — |
| 176 | rate_limit_buckets | — |
| 177 | registration_rate_limits | — |
| 178 | reported_messages_archived | — |
| 179 | reports | — |
| 180 | resources | — |
| 181 | resume_profiles | — |
| 182 | retention_policies | — |
| 183 | revoked_sessions | — |
| 184 | role_permissions | — |
| 185 | roles | — |
| 186 | security_question_attempts | — |
| 187 | security_questions | — |
| 188 | sessions_history | — |
| 189 | smtp_settings | — |
| 190 | social_links | — |
| 191 | sso_provider_configs | — |
| 192 | student_placement_profiles | — |
| 193 | sub_processors | — |
| 194 | support_article_feedback | — |
| 195 | support_articles | — |
| 196 | support_search_logs | — |
| 197 | support_ticket_messages | — |
| 198 | support_ticket_status_history | — |
| 199 | support_tickets | — |
| 200 | system_alerts | — |
| 201 | system_analytics | — |
| 202 | telegram_verification_tokens | — |
| 203 | template_approvals | — |
| 204 | template_pack_items | — |
| 205 | template_packs | — |
| 206 | tenant_customizations | — |
| 207 | tenant_entitlements | — |
| 208 | tenant_feature_flags | — |
| 209 | tenant_invitations | — |
| 210 | tenant_memberships | — |
| 211 | tenants | — |
| 212 | user_2fa_settings | — |
| 213 | user_activity_logs | — |
| 214 | user_data_deletion_requests | — |
| 215 | user_data_exports | — |
| 216 | user_feedback_archived | — |
| 217 | user_invitations | — |
| 218 | user_rate_limits | — |
| 219 | user_resumes | — |
| 220 | user_roles | — |
| 221 | user_warnings | — |
| 222 | whatsapp_mock_outbox | — |

---

## 2. Columns Per Table

> **Raw JSON:** `raw_json/section_02_columns.json` (654KB — too large for inline)
>
> **Summary:** 222 tables, ~3000+ columns total. All columns queried via `information_schema.columns` ordered by `table_name, ordinal_position`.

---

## 3. Primary Keys

> **Raw JSON:** `raw_json/section_03_primary_keys.json`
>
> **Summary:** 222 tables, all have primary keys. Most use `id uuid DEFAULT gen_random_uuid()`. Composite PKs exist on: `conversation_members(conversation_id, user_id)`, `conversation_participants(conversation_id, user_id)`, `dm_participants(thread_id, user_id)`, `group_members(group_id, user_id)`, `group_document_pins(group_id, document_id)`, `ip_rate_limits(ip_address, endpoint, window_start)`, `dashboard_rate_limits(user_id, rpc_name)`, `auth_deletion_queue(user_id)`, `dashboard_preferences(user_id)`, `mentorship_rate_limits(user_id)`, `degree_programs(code)`, `degrees(code)`, `feature_flags(key)`, `ai_rate_limit_windows(bucket_key)`.

---

## 4. Foreign Keys

> **Raw JSON:** `raw_json/section_04_foreign_keys.json`
>
> **Summary:** Most FKs reference `profiles(id)`. Key parent entities: `jobs`, `events`, `groups`, `conversations`, `companies`, `placement_drives`, `mentorship_relationships`, `alumni_giving_items`, `group_campaigns`, `dm_threads`, `news`, `news_categories`, `feature_catalog`, `packages`, `degrees`, `departments`, `degree_programs`.

---

## 5. RLS Status

**All 222 tables have RLS enabled except 1:** `_migration_staging` (RLS disabled).

| RLS Status | Count |
|---|---|
| RLS enabled, not forced | 149 |
| RLS enabled, forced | 72 |
| RLS disabled | 1 |

**Tables with RLS FORCED (72):** activity_events, activity_log, activity_logs, admin_actions, admin_analytics_audit_log, admin_deletion_audit_log, admin_notifications, alumni_giving_audit_events, alumni_giving_contributions, alumni_giving_item_links, alumni_giving_items, alumni_referrals, blocked_user_actions_log, campaign_contributions, conversation_participants, conversations, event_payment_records, event_payment_settings, event_rsvps, events, export_audit_logs, group_audit_log, group_campaigns, group_members, group_post_reactions, group_post_reports_archived, groups, job_alerts, job_application_audit, job_applications, job_portal_audit_log, jobs, mentees, mentor_availability, mentor_profiles, mentors, mentorship_appointments, mentorship_relationships, mentorship_sessions, mentorships, notifications, placement_drives, reports, and more.

> **Raw JSON:** `raw_json/section_05_rls_status.json`

---

## 6. RLS Policies

> **Raw JSON:** `raw_json/section_06_rls_policies.json` (215KB — too large for inline)
>
> **Summary:** ~500+ RLS policies across 222 tables. Common patterns:
> - `auth.uid() = user_id` or `auth.uid() = profile_id` (self-scoped access)
> - `is_admin()` or `profiles.role IN (admin, super_admin)` (admin access)
> - `is_platform_admin(auth.uid())` (platform-level admin access)
> - `service_role` has full access on most tables
> - `tenant_id` appears in some policies but is NOT consistently used

---

## 7. Tables Already Having Tenant Columns

**27 tables have a tenant-scoped column.** This is the critical finding for classification.

### Tables with `tenant_id` (25 tables)

| Table | Nullable | Default |
|---|---|---|
| admin_notifications | YES | `00000000-0000-0000-0000-000000000001` |
| companies | YES | `00000000-0000-0000-0000-000000000001` |
| conversations | YES | `00000000-0000-0000-0000-000000000001` |
| csv_import_history | YES | NULL |
| events | YES | `00000000-0000-0000-0000-000000000001` |
| feature_access_audit | YES | `00000000-0000-0000-0000-000000000001` |
| group_posts | YES | `00000000-0000-0000-0000-000000000001` |
| groups | YES | `00000000-0000-0000-0000-000000000001` |
| import_batch_rows | YES | NULL |
| import_batches | YES | NULL |
| job_applications | YES | `00000000-0000-0000-0000-000000000001` |
| jobs | YES | `00000000-0000-0000-0000-000000000001` |
| mentorship_relationships | YES | `00000000-0000-0000-0000-000000000001` |
| mentorship_sessions | YES | `00000000-0000-0000-0000-000000000001` |
| messages | YES | `00000000-0000-0000-0000-000000000001` |
| notification_preferences | YES | `00000000-0000-0000-0000-000000000001` |
| notifications | YES | `00000000-0000-0000-0000-000000000001` |
| placement_drives | YES | `00000000-0000-0000-0000-000000000001` |
| **profiles** | **NO** | `00000000-0000-0000-0000-000000000001` |
| reports | YES | `00000000-0000-0000-0000-000000000001` |
| tenant_customizations | NO | NULL |
| tenant_entitlements | NO | NULL |
| tenant_feature_flags | NO | NULL |
| tenant_invitations | NO | NULL |
| tenant_memberships | NO | NULL |

### Tables with `college_id` (2 tables — legacy naming)

| Table | Nullable | Default |
|---|---|---|
| admin_narratives | YES | NULL |
| ai_usage_logs | YES | NULL |

### Key Finding

- **Only `profiles` has `tenant_id` as NOT NULL** — all others are nullable with a default of `00000000-0000-0000-0000-000000000001` (the single default tenant).
- **195 tables have NO tenant column at all** — these are the majority and need classification.
- The default tenant UUID `00000000-0000-0000-0000-000000000001` is a placeholder for the single-tenant era.

---

## 8. User/Profile Ownership Columns

> **Raw JSON:** `raw_json/section_08_user_columns.json`
>
> **Summary:** ~140 tables have at least one user/profile ownership column. Most common patterns:
> - `user_id` → references `profiles.id` (most common)
> - `profile_id` → references `profiles.id`
> - `created_by` → references `profiles.id`
> - `admin_id` → references `profiles.id` (admin action tables)
> - `recipient_id`, `sender_id` → messaging/notification tables
> - `mentor_id`, `mentee_id` → mentorship tables
> - `employer_id` → offer_letters
> - `actor_id` → audit tables
> - `target_user_id` → admin action/audit tables

**Tables with NO user/profile column (need tenant_id for isolation):** _migration_staging, activity_events (has actor_id but not standard naming), admin_invalid_degree_programs_audit, alumni_giving_audit_events, alumni_giving_contributions, alumni_giving_item_links, api_versions, auth_config, avatar_oauth_backup, campaign_contributions, consent_versions, contact_submissions, content_approvals, cron_execution_log, data_validation_runs, degree_programs, degrees, departments, email_rate_limits, email_suppression, email_template_versions, email_webhook_events, environment_marker, event_groups, event_payment_records, event_payment_settings, export_audit_logs, feature_catalog, feature_dependencies, feature_flags, feature_role_permissions, group_audit_log, group_document_pins, group_membership_audit, group_poll_options, group_rate_limits, import_batch_rows (has tenant_id), ip_rate_limits, job_portal_audit_log, job_portal_config, mentorship_audit_log, mentorship_rate_limits, mentorship_schedule_audit, module_templates, networking_groups, news_audit_log, news_categories, news_comment_audit_log, notification_provider_configs, package_features, packages, permissions, programs, registration_rate_limits, retention_policies, role_permissions, roles, security_question_attempts, sso_provider_configs, sub_processors, support_article_feedback, support_articles, system_alerts, system_analytics, template_approvals, template_pack_items, template_packs, tenants, tenant_customizations, tenant_entitlements, tenant_feature_flags, tenant_invitations, tenant_memberships, user_rate_limits, whatsapp_mock_outbox.

---

## 9. Likely Parent Entity Columns

> **Raw JSON:** `raw_json/section_09_parent_columns.json`
>
> **Summary:** ~180 tables have at least one `*_id` column referencing a parent entity. Key parent-child relationships:
>
> | Parent | Child Tables |
> |---|---|
> | profiles | ~100+ tables reference profiles.id |
> | jobs | job_applications, job_alerts, job_alert_matches, job_bookmarks, alumni_referrals, offer_letters, placement_eligibility_rules |
> | events | event_attendees, event_feedback, event_groups, event_rsvps, event_payment_records, notifications |
> | groups | group_members, group_posts, group_comments, group_documents, group_invitations, group_polls, group_resources, group_campaigns, news, reports |
> | conversations | conversation_members, conversation_participants, messages |
> | companies | company_team_members, employer_pipeline_stages, placement_drives, jobs |
> | placement_drives | placement_eligibility_rules, placement_eligibility_overrides |
> | mentorship_relationships | mentorship_appointments, mentorship_feedback, mentorship_goals, mentorship_messages, mentorship_plans, mentorship_progress, mentorship_sessions, conversations |
> | dm_threads | dm_messages, dm_participants |
> | news | news_comments, news_views, news_audit_log |
> | alumni_giving_items | alumni_giving_contributions, alumni_giving_item_links, alumni_giving_audit_events |
> | feature_catalog | feature_dependencies, feature_role_permissions, package_features |
> | packages | package_features |
> | degrees | departments, profiles |
> | degree_programs | profiles |

---

## 10. Row Counts

| Table | Est. Rows |
|---|---|
| _migration_staging | 1 |
| account_deletion_requests | 0 |
| achievements | 0 |
| **activity_events** | **7,379** |
| activity_log | 30 |
| activity_logs | 104 |
| admin_actions | 33 |
| admin_analytics_audit_log | 16 |
| admin_deletion_audit_log | 0 |
| admin_impersonation_sessions | 0 |
| admin_invalid_degree_programs_audit | 0 |
| admin_narratives | 0 |
| admin_notifications | 0 |
| ai_rate_limit_windows | 0 |
| **ai_usage_logs** | **1,448** |
| alert_transition_suggestions | 0 |
| alumni_giving_audit_events | 0 |
| alumni_giving_contributions | 0 |
| alumni_giving_item_links | 0 |
| alumni_giving_items | 0 |
| alumni_referrals | 0 |
| api_versions | 1 |
| application_insights | 0 |
| auth_config | 6 |
| auth_deletion_queue | 0 |
| avatar_oauth_backup | 0 |
| avatar_upload_log | 0 |
| blocked_user_actions_log | 0 |
| calendar_consent_audit | 0 |
| campaign_contributions | 0 |
| clarification_requests | 0 |
| **companies** | **45** |
| company_team_members | 1 |
| connections | 29 |
| consent_versions | 0 |
| contact_submissions | 0 |
| content_approvals | 0 |
| conversation_members | 0 |
| **conversation_participants** | **583** |
| **conversations** | **1,711** |
| cookie_consent_logs | 0 |
| cron_execution_log | 0 |
| csv_import_history | 13 |
| dashboard_preferences | 1 |
| dashboard_rate_limits | 0 |
| data_subject_requests | 0 |
| data_validation_runs | 0 |
| degree_programs | 12 |
| degrees | 12 |
| deletion_queue | 0 |
| **departments** | **89** |
| directory_audit_logs | 10 |
| dm_messages | 2 |
| dm_participants | 14 |
| dm_threads | 13 |
| education_history | 0 |
| email_action_tokens | 0 |
| email_consent_audit | 0 |
| **email_logs** | **730** |
| email_preferences | 0 |
| **email_queue** | **730** |
| **email_rate_limits** | **597** |
| email_suppression | 0 |
| email_template_versions | 0 |
| **email_templates** | **42** |
| email_webhook_events | 0 |
| employer_pipeline_stages | 0 |
| environment_marker | 1 |
| event_attendees | 0 |
| event_feedback | 0 |
| event_groups | 0 |
| event_payment_records | 0 |
| event_payment_settings | 0 |
| event_rsvps | 0 |
| **events** | **36** |
| export_audit_logs | 0 |
| export_requests | 0 |
| feature_access_audit | 0 |
| **feature_catalog** | **15** |
| **feature_dependencies** | **29** |
| **feature_flags** | **70** |
| **feature_role_permissions** | **101** |
| group_audit_log | 32 |
| group_campaigns | 0 |
| group_comments | 19 |
| group_document_pins | 0 |
| group_documents | 0 |
| group_invitations | 0 |
| **group_members** | **243** |
| group_membership_audit | 0 |
| group_memberships | 0 |
| group_poll_options | 32 |
| group_poll_votes | 0 |
| group_polls | 16 |
| group_post_reactions | 0 |
| group_post_reports_archived | 0 |
| **group_posts** | **54** |
| group_rate_limits | 21 |
| group_resources | 7 |
| **groups** | **229** |
| import_batch_rows | 8 |
| import_batches | 8 |
| ip_rate_limits | 0 |
| job_alert_matches | 0 |
| job_alerts | 0 |
| job_application_audit | 0 |
| **job_applications** | **11** |
| job_bookmarks | 2 |
| job_offer_responses | 0 |
| **job_portal_audit_log** | **456** |
| job_portal_config | 0 |
| **jobs** | **298** |
| mentee_profiles | 0 |
| mentees | 0 |
| mentor_availability | 0 |
| mentor_calendar_auth | 0 |
| mentor_profiles | 0 |
| mentors | 0 |
| mentorship_appointments | 0 |
| mentorship_audit_log | 0 |
| mentorship_feedback | 0 |
| mentorship_goals | 0 |
| mentorship_messages | 0 |
| mentorship_plans | 0 |
| mentorship_programs | 0 |
| mentorship_progress | 0 |
| mentorship_rate_limits | 0 |
| mentorship_relationships | 0 |
| mentorship_requests | 0 |
| mentorship_schedule_audit | 0 |
| mentorship_session_feedback | 0 |
| mentorship_sessions | 0 |
| mentorships | 0 |
| messages | 0 |
| module_templates | 0 |
| networking_group_members | 0 |
| networking_groups | 0 |
| **news** | **3** |
| news_audit_log | 3 |
| news_categories | 6 |
| news_comment_audit_log | 0 |
| news_comments | 0 |
| news_views | 0 |
| **notification_audit** | **5,053** |
| notification_audit_log | 0 |
| notification_delivery_log | 1 |
| notification_digest_queue | 100 |
| notification_digests | 0 |
| notification_events | 0 |
| notification_preferences | 0 |
| notification_provider_configs | 6 |
| **notifications** | **7,574** |
| offer_letters | 0 |
| **package_features** | **32** |
| **packages** | **5** |
| password_reset_tokens | 0 |
| payment_rate_limits | 0 |
| **payment_settings** | **7** |
| **permissions** | **16** |
| **placement_drives** | **323** |
| placement_eligibility_overrides | 0 |
| **placement_eligibility_rules** | **49** |
| privacy_consents | 0 |
| privacy_incidents | 0 |
| profile_achievements | 0 |
| **profile_approval_audit** | **14** |
| **profile_approval_log** | **40** |
| **profile_bookmarks** | **29** |
| profile_degrees | 0 |
| **profile_field_templates** | **25** |
| profile_views | 1 |
| **profiles** | **82** |
| **programs** | **16** |
| push_mock_outbox | 0 |
| push_tokens | 0 |
| rate_limit_buckets | 0 |
| registration_rate_limits | 0 |
| reported_messages_archived | 0 |
| reports | 0 |
| resources | 0 |
| resume_profiles | 0 |
| **retention_policies** | **11** |
| revoked_sessions | 4 |
| **role_permissions** | **53** |
| **roles** | **12** |
| security_question_attempts | 0 |
| security_questions | 6 |
| sessions_history | 0 |
| smtp_settings | 1 |
| social_links | 0 |
| sso_provider_configs | 0 |
| student_placement_profiles | 0 |
| **sub_processors** | **12** |
| support_article_feedback | 0 |
| **support_articles** | **10** |
| support_search_logs | 0 |
| **support_ticket_messages** | **15** |
| **support_ticket_status_history** | **10** |
| **support_tickets** | **10** |
| system_alerts | 0 |
| system_analytics | 0 |
| telegram_verification_tokens | 2 |
| template_approvals | 0 |
| **template_pack_items** | **35** |
| **template_packs** | **6** |
| **tenant_customizations** | **2** |
| **tenant_entitlements** | **3** |
| tenant_feature_flags | 0 |
| tenant_invitations | 0 |
| **tenant_memberships** | **82** |
| **tenants** | **1** |
| user_2fa_settings | 0 |
| **user_activity_logs** | **1,195** |
| user_data_deletion_requests | 0 |
| user_data_exports | 0 |
| user_feedback_archived | 0 |
| user_invitations | 0 |
| user_rate_limits | 0 |
| user_resumes | 1 |
| **user_roles** | **7** |
| user_warnings | 0 |
| whatsapp_mock_outbox | 0 |

---

## 11. Views

> **Raw JSON:** `raw_json/section_11_views.json`
>
> **Summary:** ~20 views including:
> - `admin_bell_notifications`, `bell_notifications` — notification views
> - `admin_profiles_view`, `admin_user_logins` — admin views
> - `alumni_directory_public`, `directory_profiles_base`, `directory_profiles_public` — directory views
> - `event_attendance_counts`, `event_attendees_with_profiles`, `event_stats`, `events_count_by_status`, `events_moderation_queue` — event views
> - `detailed_event_feedback`, `basic_event_metrics` — feedback views
> - `job_postings`, `mentorship_stats`, `public_profiles_view`, `user_jobs_with_bookmark`, `v_profiles_directory_card` — misc views

---

## 12. Functions That Mention Tenant/Auth/Profile

> **Raw JSON:** `raw_json/section_12_functions.json` (119KB — too large for inline)
>
> **Summary:** ~200+ functions match. Key categories:
> - **Admin functions:** `admin_*` (~50+ functions) — all SECURITY DEFINER, check `is_admin()` or `profiles.role IN (admin, super_admin)`
> - **Tenant functions:** `add_tenant_member`, `is_platform_admin` — tenant control plane
> - **Auth/role functions:** `get_user_role`, `get_my_role`, `is_admin`, `_is_admin`, `app_is_admin`, `is_admin_or_super_admin_or_service`, `user_has_role`, `user_has_permission`, `check_user_role_bypass_rls`, `assign_user_role`, `remove_user_role`, `update_user_role`
> - **Mentorship functions:** `create_or_update_mentor_profile`, `accept_job_offer`, etc.
> - **Group functions:** `create_group_and_add_admin`, `accept_group_invitation`, etc.
> - **Feature access:** `can_access_feature` (referenced in feature_access_audit)
> - **Dangerous functions:** `drop_all_policies`, `purge_old_logs` (should be revoked from anon)

---

## 13. Current Role Enum Values

### `app_role_enum`

| Value | Status |
|---|---|
| alumni | Active |
| employer | Active |
| admin | Active (to be deprecated) |
| super_admin | Active (to be deprecated) |
| student | Active |
| _deprecated_mentor | Deprecated |
| placement_officer | Active |

### Other Enums

| Enum | Values |
|---|---|
| achievement_category | award, publication, patent, certification |
| activity_category | browse, create, update, delete, relationship, permission, auth, system, campaigns, placement |
| activity_entity_type | event, job, group, profile, mentorship, connection, message, conversation, directory, application, rsvp, notification, system, campaign, placement_drive, job_application |
| approval_status | pending, approved, rejected |
| campaign_status | draft, admin_review, active, paused, completed, rejected, cancelled |
| contribution_status | pending, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| employment_type | full-time, part-time, contract, internship |
| event_payment_status | not_required, pending_payment, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| group_member_role_enum | owner, admin, member |
| group_visibility_enum | public, private |
| job_education_level | diploma, bachelors, masters, phd, other |
| job_status_enum | draft, pending_approval, active, paused, closed, rejected |
| membership_status_enum | pending, approved, rejected |
| mentorship_relationship_status | active, completed, terminated |
| mentorship_request_status | pending, accepted, rejected, cancelled_by_user, cancelled_by_system |
| notification_audience_enum | user, admin |
| notification_category | account_security, messages, connections, jobs_applications, mentorship, events, groups, admin_system, ... |
| profile_approval_status | pending, approved, rejected |
| alumni_giving_contribution_status | not_required, pending, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| alumni_giving_item_link_type | event, group, chapter, batch, department, institution |
| alumni_giving_item_purpose_type | event_fee, group_campaign, chapter_fund, batch_gift, department_project, institution_general |
| alumni_giving_item_status | draft, admin_review, active, paused, completed, rejected, cancelled |
| alumni_giving_payment_mode | none, manual, mock |

---

## 14. Tenant Control Plane Data Shape

| Table | Row Count |
|---|---|
| tenants | 1 |
| tenant_memberships | 82 |
| tenant_entitlements | 3 |
| tenant_feature_flags | 0 |
| tenant_customizations | 2 |

**Key Finding:** There is currently **1 tenant** (the default `00000000-0000-0000-0000-000000000001`). All 82 users are members of this single tenant. The multi-tenant control plane exists but is operating in single-tenant mode.

---

## 15. Known Table Purpose Notes

| Table | Purpose |
|---|---|
| profiles | User profile root entity (has tenant_id NOT NULL) |
| jobs | Jobs/opportunities root entity |
| job_applications | Child of jobs and applicant profile |
| events | Event root entity |
| event_attendees | Child of events and user |
| event_rsvps | Child of events and user |
| groups | Group root entity |
| group_members | Child of groups and user |
| group_posts | Child of groups and user |
| conversations | Conversation root entity |
| conversation_participants | Child of conversations and user |
| messages | Child of conversations |
| dm_threads | DM thread root entity |
| dm_messages | Child of dm_threads |
| connections | Connection between two profiles |
| companies | Employer company root entity |
| company_team_members | Child of companies and user |
| placement_drives | Placement drive root entity |
| placement_eligibility_rules | Child of placement_drives and jobs |
| mentorship_relationships | Mentorship relationship root |
| mentorship_sessions | Child of mentorship_relationships |
| mentorship_requests | Mentorship request between two profiles |
| notifications | Notification root entity |
| notification_preferences | Per-user notification prefs |
| news | News article root entity |
| news_comments | Child of news and user |
| tenants | Tenant root entity (control plane) |
| tenant_memberships | User-tenant mapping (control plane) |
| tenant_entitlements | Tenant package entitlements (control plane) |
| tenant_feature_flags | Per-tenant feature overrides (control plane) |
| tenant_customizations | Per-tenant branding/config (control plane) |
| tenant_invitations | Tenant invite tokens (control plane) |
| feature_catalog | Global feature registry (platform-level) |
| feature_dependencies | Feature dependency graph (platform-level) |
| feature_role_permissions | Feature-role permission mapping (platform-level) |
| packages | Billing packages (platform-level) |
| package_features | Package-feature mapping (platform-level) |
| roles | Role definitions (platform-level) |
| permissions | Permission definitions (platform-level) |
| role_permissions | Role-permission mapping (platform-level) |
| user_roles | User-role mapping |
| degrees | Degree catalog (platform-level) |
| degree_programs | Degree program catalog (platform-level) |
| departments | Department catalog (could be tenant-scoped) |
| email_templates | Email template definitions (platform-level) |
| email_logs | Email delivery logs |
| email_queue | Email outbox |
| activity_events | Canonical audit trail |
| admin_actions | Admin action audit log |
| admin_analytics_audit_log | Admin analytics audit |
| admin_deletion_audit_log | Admin deletion audit |
| admin_impersonation_sessions | Admin impersonation tracking |
| profile_approval_audit | Profile approval audit trail |
| profile_field_templates | Profile field templates (platform-level) |
| template_packs | Profile template packs (platform-level) |
| template_pack_items | Items in template packs (platform-level) |
| module_templates | Module templates (platform-level) |
| support_tickets | Support ticket root |
| support_ticket_messages | Child of support_tickets |
| support_articles | Support knowledge base (platform-level) |
| alumni_giving_items | Alumni giving campaign items |
| alumni_giving_contributions | Child of alumni_giving_items |
| group_campaigns | Fundraising campaigns (child of groups) |
| campaign_contributions | Child of group_campaigns |
| offer_letters | Child of job_applications and jobs |
| profile_bookmarks | User-saved profiles |
| job_bookmarks | User-saved jobs |
| resume_profiles | User resume data |
| user_resumes | User resume files |
| education_history | Child of profiles |
| achievements | Child of profiles |
| social_links | Child of profiles |
| profile_achievements | Child of profiles |
| profile_degrees | Child of profiles |
| student_placement_profiles | Child of profiles (placement-specific) |
| consent_versions | Consent policy versions (platform-level) |
| data_subject_requests | GDPR/DPDP requests |
| privacy_consents | User privacy consent records |
| retention_policies | Data retention policies (platform-level) |
| sub_processors | Data sub-processor list (platform-level) |
| export_requests | Admin export requests |
| export_audit_logs | Export audit trail |
| contact_submissions | Public contact form (no auth) |
| csv_import_history | CSV import audit |
| import_batches | Import batch tracking |
| import_batch_rows | Import row tracking |
| rate_limit_buckets | Rate limiting (platform-level) |
| ip_rate_limits | IP rate limiting (platform-level) |
| dashboard_rate_limits | Dashboard RPC rate limiting |
| email_rate_limits | Email rate limiting |
| group_rate_limits | Group action rate limiting |
| mentorship_rate_limits | Mentorship rate limiting |
| payment_rate_limits | Payment rate limiting |
| registration_rate_limits | Registration rate limiting |
| user_rate_limits | User-level rate limiting |
| ai_rate_limit_windows | AI usage rate limiting |
| dashboard_preferences | Per-user dashboard layout |
| notification_provider_configs | Notification provider config (platform-level) |
| smtp_settings | SMTP config (platform-level) |
| sso_provider_configs | SSO config (platform-level) |
| payment_settings | Payment gateway config (platform-level) |
| auth_config | Auth config (platform-level) |
| environment_marker | Environment marker (platform-level) |
| api_versions | API version tracking (platform-level) |
| security_questions | User security questions |
| security_question_attempts | Security question attempts |
| password_reset_tokens | Password reset tokens |
| email_action_tokens | Email action tokens |
| revoked_sessions | Revoked session tracking |
| sessions_history | Mentorship session history |
| user_2fa_settings | User 2FA settings |
| telegram_verification_tokens | Telegram verification |
| push_tokens | Push notification tokens |
| push_mock_outbox | Mock push outbox (dev/test) |
| whatsapp_mock_outbox | Mock WhatsApp outbox (dev/test) |
| cookie_consent_logs | Cookie consent (anonymous) |
| email_consent_audit | Email consent audit |
| calendar_consent_audit | Calendar consent audit |
| privacy_incidents | Privacy incident log |
| user_data_deletion_requests | User data deletion requests |
| user_data_exports | User data export requests |
| user_feedback_archived | Archived user feedback |
| user_invitations | User invitation tokens |
| user_warnings | User warning records |
| user_activity_logs | User activity log |
| blocked_user_actions_log | Blocked action log |
| reported_messages_archived | Archived message reports |
| reports | Content reports (messages, posts) |
| system_alerts | System alerts (platform-level) |
| system_analytics | System analytics (platform-level) |
| data_validation_runs | Data validation runs |
| cron_execution_log | Cron job execution log |
| deletion_queue | Deletion queue |
| auth_deletion_queue | Auth deletion queue |
| account_deletion_requests | Account deletion requests |
| avatar_oauth_backup | Legacy avatar backup |
| avatar_upload_log | Avatar upload log |
| profile_views | Profile view tracking |
| directory_audit_logs | Directory audit log |
| alumni_referrals | Alumni referral tracking |
| application_insights | Job application insights |
| job_alerts | User job alerts |
| job_alert_matches | Job alert match results |
| job_application_audit | Job application audit |
| job_offer_responses | Job offer responses |
| job_portal_audit_log | Job portal audit |
| job_portal_config | Job portal config |
| alert_transition_suggestions | Alert transition suggestions |
| clarification_requests | Clarification requests |
| networking_groups | Networking groups (legacy?) |
| networking_group_members | Networking group members (legacy?) |
| mentor_availability | Mentor availability |
| mentor_calendar_auth | Mentor calendar auth |
| mentor_profiles | Mentor profile data |
| mentee_profiles | Mentee profile data |
| mentors | Mentor records |
| mentees | Mentee records |
| mentorships | Mentorship records (legacy?) |
| mentorship_appointments | Mentorship appointments |
| mentorship_feedback | Mentorship feedback |
| mentorship_goals | Mentorship goals |
| mentorship_messages | Mentorship messages |
| mentorship_plans | Mentorship plans |
| mentorship_programs | Mentorship programs |
| mentorship_progress | Mentorship progress |
| mentorship_audit_log | Mentorship audit |
| mentorship_schedule_audit | Mentorship schedule audit |
| mentorship_session_feedback | Session feedback |
| news_audit_log | News audit |
| news_comment_audit_log | News comment audit |
| notification_audit | Notification audit |
| notification_audit_log | Notification audit log |
| notification_delivery_log | Notification delivery log |
| notification_digest_queue | Notification digest queue |
| notification_digests | Notification digests |
| notification_events | Notification events |
| group_audit_log | Group audit |
| group_membership_audit | Group membership audit |
| group_post_reactions | Post reactions |
| group_post_reports_archived | Archived post reports |
| group_comments | Group comments |
| group_document_pins | Pinned documents |
| group_documents | Group documents |
| group_invitations | Group invitations |
| group_memberships | Group memberships (legacy?) |
| group_poll_options | Poll options |
| group_poll_votes | Poll votes |
| group_polls | Group polls |
| group_resources | Group resources |
| event_feedback | Event feedback |
| event_groups | Event-group mapping |
| event_payment_records | Event payment records |
| event_payment_settings | Event payment settings |
| employer_pipeline_stages | Employer pipeline stages |
| placement_eligibility_overrides | Placement eligibility overrides |
| feature_access_audit | Feature access audit |
| feature_flags | Feature flags |
| admin_narratives | Admin narratives |
| admin_notifications | Admin notifications |
| admin_invalid_degree_programs_audit | Invalid degree audit |
| ai_usage_logs | AI usage logs |
| resources | Resources |
| programs | Programs |
| permissions | Permissions |
| profile_approval_log | Profile approval log |

---

## Consolidated Classification Matrix

> This is the key output derived from Sections 1-14 above. Each table is classified into a tier for tenant isolation planning.

### Tier Classification Summary

| Tier | Description | Count | Action |
|---|---|---|---|
| **Tier 1** | Tenant-owned root entities — need `tenant_id` column + RLS | ~25 | Add tenant_id, backfill, add RLS |
| **Tier 2** | Child tables — RLS via parent FK JOIN | ~80 | RLS via parent (no tenant_id needed) |
| **Tier 3** | User/profile-scoped — RLS via `profiles.tenant_id` | ~60 | RLS via profiles JOIN |
| **Tier 4** | Global catalogs / platform control plane — no change | ~45 | No change needed |
| **Hybrid** | Special cases needing business decision | ~12 | Requires founder decision |

> **Note:** The full Tier 1/2/3/4 matrix with every table classified will be produced as a separate document once this discovery file is reviewed and approved.

---

## Key Findings for Phase 1 Planning

1. **222 total tables** (up from 189 in the June 21 baseline — 33 new tables added by migrations)
2. **Only 27 tables have tenant_id** (25 with `tenant_id`, 2 with `college_id`)
3. **Only `profiles` has `tenant_id` as NOT NULL** — all others are nullable with default `00000000-0000-0000-0000-000000000001`
4. **1 tenant exists** (single-tenant mode) with 82 memberships
5. **RLS is enabled on 221/222 tables** (only `_migration_staging` has no RLS)
6. **RLS is FORCED on 72 tables** — the rest can be bypassed by table owner
7. **~500+ RLS policies exist** — most use `auth.uid() = user_id/profile_id` pattern, NOT tenant-scoped
8. **`app_role_enum` has 7 values**: alumni, employer, admin, super_admin, student, _deprecated_mentor, placement_officer
9. **`admin` and `super_admin` are still active** in the enum (to be migrated to platform roles)
10. **`is_platform_admin()` function exists** — used in some RLS policies already
11. **Tenant control plane is built but in single-tenant mode**: tenants(1), tenant_memberships(82), tenant_entitlements(3), tenant_customizations(2)
