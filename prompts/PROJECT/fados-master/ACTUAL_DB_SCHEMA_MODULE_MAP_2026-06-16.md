# Actual Production Database Schema — Module-by-Module Map

**Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)  
**Date:** 2026-06-16  
**Method:** Live MCP queries against production database  
**Status:** ✅ Most post-June-10 migrations ARE applied

---

## TL;DR — What Actually Exists

| Category | Count | Status |
|----------|-------|--------|
| **Public tables** | 159 | ✅ Heavily applied |
| **Custom enum types** | 29 | ✅ All present |
| **Functions (RPCs)** | 300+ | ✅ Vast majority present |
| **RLS policies** | 400+ | ✅ Extensive coverage |
| **Triggers** | 150+ | ✅ Active |
| **Auth trigger** | `on_auth_user_created` on `auth.users` | ✅ Present |

**Key finding:** The production database is **significantly more built-out** than historical documents suggested. The "unapplied migration" narrative was stale. Most June 11–16 migrations have been applied via MCP.

---

## Module-by-Module Schema Inventory

### 1. AUTH & PROFILES (Core)

**Tables — 7**
| Table | RLS | Rows | Notes |
|-------|-----|------|-------|
| `profiles` | ✅ | 20 | Full column set including `alumni_verification_status`, `mentor_status`, `mentee_status`, `role` (enum), `avatar_url` with URL validation |
| `security_questions` | ✅ | ? | Security Q&A for password reset |
| `security_question_attempts` | ✅ | ? | Rate-limiting attempts |
| `password_reset_tokens` | ✅ | ? | Token management |
| `sessions_history` | ✅ | ? | Session tracking |
| `sso_provider_configs` | ✅ | ? | SSO integration |
| `profile_approval_audit` | ✅ | 0 | Audit log of admin approve/reject/block |

**Enums:** `app_role_enum`, `profile_approval_status`

**Key RPCs:** `app_is_admin`, `app_role_of`, `app_profile_is_approved`, `_check_sq_rate_limit`, `_record_sq_attempt`, `get_security_question_for_email`, `verify_security_answer_for_reset`, `reset_password_with_security_token`, `resolve_sso_provider`

**Auth Trigger:** `on_auth_user_created` on `auth.users` ✅ — auto-creates profile on signup

---

### 2. DIRECTORY & CONNECTIONS (Networking)

**Tables — 11**
| Table | Notes |
|-------|-------|
| `connections` | Core connection requests/approvals. Has `status`, `version`, extensive triggers |
| `conversations` | Legacy or DM-related |
| `conversation_participants` | Legacy or DM-related |
| `conversation_members` | Legacy or DM-related |
| `networking_groups` | Networking sub-groups |
| `networking_group_members` | Memberships |
| `profile_views` | Who viewed whose profile |
| `social_links` | External social URLs |
| `education_history` | Academic background |
| `profile_degrees` | Degree associations |
| `resume_profiles` / `user_resumes` | Resume data |

**Key RPCs:** `_conn_min`, `_conn_max`, connection-related functions

---

### 3. GROUPS (Community)

**Tables — 18**
| Table | Notes |
|-------|-------|
| `groups` | Core groups table |
| `group_members` | Members |
| `group_memberships` | Alternative membership table |
| `group_posts` | Posts |
| `group_comments` | Comments on posts |
| `group_polls` | ✅ Polls feature exists |
| `group_poll_options` | Poll options |
| `group_poll_votes` | Votes |
| `group_resources` | ✅ Resources feature exists |
| `group_invitations` | Invite system |
| `group_audit_log` | Audit trail |
| `group_documents` | Document uploads |
| `group_document_pins` | Pinned documents |
| `group_post_reports` | Reported posts |
| `group_post_reactions` | Reactions |
| `group_rate_limits` | Rate limiting |
| `group_campaigns` | ✅ Fundraising campaigns |
| `group_membership_audit` | Membership changes |

**Enums:** `group_member_role_enum`, `group_visibility_enum`

---

### 4. EVENTS

**Tables — 7**
| Table | Notes |
|-------|-------|
| `events` | Core events |
| `event_rsvps` | RSVP tracking |
| `event_attendees` | Attendee list |
| `event_feedback` | Post-event feedback |
| `event_groups` | Event-to-group linking |
| `event_payment_settings` | ✅ Payment config per event |
| `event_payment_records` | ✅ Payment transactions |

**Enums:** `rsvp_status`

---

### 5. JOB PORTAL

**Tables — 18**
| Table | Notes |
|-------|-------|
| `jobs` | Job postings |
| `job_applications` | Applications |
| `job_alerts` | Alert subscriptions |
| `job_alert_matches` | Matched alerts |
| `job_bookmarks` | Saved jobs |
| `job_offer_responses` | Offer replies |
| `offer_letters` | Offer letter tracking |
| `job_portal_audit_log` | Audit trail |
| `job_portal_config` | Config/settings |
| `companies` | Company profiles |
| `company_team_members` | Team members |
| `degrees` | Degree catalog |
| `degree_programs` | Program catalog |
| `departments` | Department catalog |
| `application_insights` | Analytics |
| `resume_profiles` | Resume data |
| `user_resumes` | Resume uploads |
| `clarification_requests` | Employer clarification |

**Enums:** `job_status_enum`, `job_education_level`, `employment_type`

**Key RPCs:** `respond_to_offer`, `accept_job_offer`, `get_alert_performance_stats`, many admin job functions

---

### 6. MENTORSHIP

**Tables — 20**
| Table | Notes |
|-------|-------|
| `mentorship_relationships` | Core mentorships |
| `mentorship_requests` | Requests |
| `mentorship_sessions` | Scheduled sessions |
| `mentorship_messages` | Session messages |
| `mentorship_feedback` | Feedback |
| `mentorship_goals` | Goals tracking |
| `mentorship_plans` | Learning plans |
| `mentorship_programs` | Programs |
| `mentorship_progress` | Progress tracking |
| `mentorship_audit_log` | Audit |
| `mentorship_schedule_audit` | Schedule changes |
| `mentorship_rate_limits` | Rate limiting |
| `mentors` | Mentor profiles |
| `mentees` | Mentee profiles |
| `mentor_profiles` | Extended mentor data |
| `mentee_profiles` | Extended mentee data |
| `mentor_availability` | Calendar slots |
| `mentor_calendar_auth` | Google/Cal auth |
| `mentorship_appointments` | Appointments |
| `mentorships` | Alias/alternative |

**Enums:** `mentorship_relationship_status`, `mentorship_request_status`

---

### 7. DIRECT MESSAGING (DM)

**Tables — 4**
| Table | Notes |
|-------|-------|
| `dm_messages` | ✅ Messages |
| `dm_threads` | ✅ Conversation threads |
| `dm_participants` | ✅ Thread participants |
| `reported_messages` | Message reports (note: `dm_message_reports` may be this) |

**Key RPCs:** `admin_message_reports_paginated`, `admin_bulk_resolve_message_reports`, `admin_export_message_reports`

---

### 8. NEWS

**Tables — 3**
| Table | Notes |
|-------|-------|
| `news` | Articles |
| `news_categories` | Categories |
| `news_views` | Read tracking |

**⚠️ Missing:** `news_comments`, `news_audit_log` — these may not exist yet or may be named differently

---

### 9. NOTIFICATIONS

**Tables — 6**
| Table | Notes |
|-------|-------|
| `notifications` | Core notifications |
| `notification_preferences` | User prefs |
| `notification_events` | Event log |
| `notification_audit` | Audit |
| `notification_audit_log` | Detailed audit |
| `email_preferences` | Email-specific prefs |

**Enums:** `notification_type_enum`, `notification_audience_enum`, `notification_module`

---

### 10. SUPPORT / HELP & FEEDBACK

**Tables — 5**
| Table | Notes |
|-------|-------|
| `support_tickets` | ✅ Ticket system |
| `support_ticket_messages` | ✅ Replies |
| `support_articles` | Knowledge base |
| `support_article_feedback` | Article ratings |
| `support_search_logs` | Search analytics |
| `support_ticket_status_history` | Status changes |

**Key RPCs:** `add_support_ticket_message`, `admin_assign_support_ticket`, `admin_list_support_tickets`, `admin_update_support_ticket_status`

---

### 11. ALUMNI GIVING & PAYMENTS

**Tables — 9**
| Table | Notes |
|-------|-------|
| `alumni_giving_items` | ✅ Giving opportunities |
| `alumni_giving_contributions` | ✅ Contributions |
| `alumni_giving_item_links` | Linked content |
| `alumni_giving_audit_events` | Audit trail |
| `group_campaigns` | ✅ Campaigns (shared with Groups) |
| `campaign_contributions` | ✅ Campaign donations |
| `event_payment_settings` | ✅ (shared with Events) |
| `event_payment_records` | ✅ (shared with Events) |
| `payment_settings` | Global payment config |
| `payment_rate_limits` | Rate limiting |
| `rate_limit_buckets` | Token bucket |

**Enums:** `alumni_giving_item_status`, `alumni_giving_contribution_status`, `alumni_giving_payment_mode`, `alumni_giving_item_purpose_type`, `alumni_giving_item_link_type`, `campaign_status`, `contribution_status`, `event_payment_status`, `payment_mode`

---

### 12. ADMIN & ANALYTICS

**Tables — 15**
| Table | Notes |
|-------|-------|
| `admin_actions` | Admin activity |
| `admin_analytics_audit_log` | Analytics audit |
| `admin_deletion_audit_log` | Deletion audit |
| `admin_impersonation_sessions` | Impersonation |
| `admin_invalid_degree_programs_audit` | Data quality |
| `admin_narratives` | Narrative reports |
| `admin_notifications` | Admin alerts |
| `activity_log` / `activity_logs` | Activity tracking |
| `activity_events` | Event stream |
| `system_alerts` | System health |
| `system_analytics` | System metrics |
| `dashboard_preferences` | Admin dashboard |
| `dashboard_rate_limits` | Dashboard limits |
| `data_validation_runs` | Validation |
| `csv_import_history` | Imports |

---

### 13. EMAIL SYSTEM

**Tables — 11**
| Table | Notes |
|-------|-------|
| `email_templates` | Template store |
| `email_template_versions` | Versioned templates |
| `email_logs` | Send log |
| `email_queue` | Outbound queue |
| `email_preferences` | User prefs |
| `email_rate_limits` | Rate limits |
| `email_suppression` | Suppressed addresses |
| `email_webhook_events` | Webhook events |
| `email_action_tokens` | Action tokens |
| `email_consent_audit` | Consent tracking |
| `smtp_settings` | SMTP config |

---

### 14. CONTENT MODERATION

**Tables — 3**
| Table | Notes |
|-------|-------|
| `content_approvals` | Approval workflow |
| `content_moderation` | Moderation queue |
| `reported_messages` | Reported content |

---

### 15. FEATURE FLAGS & MULTITENANCY

**Tables — 4**
| Table | Notes |
|-------|-------|
| `feature_flags` | Feature toggles |
| `tenant_feature_flags` | Per-tenant flags |
| `tenants` | ✅ Multitenancy foundation |
| `tenant_memberships` | ✅ Tenant users |

---

### 16. DATA MANAGEMENT & GDPR

**Tables — 10**
| Table | Notes |
|-------|-------|
| `user_data_deletion_requests` | GDPR deletion |
| `user_data_exports` | GDPR export |
| `user_activity_logs` | Activity |
| `user_feedback` | Feedback |
| `user_rate_limits` | Rate limiting |
| `registration_rate_limits` | Registration limits |
| `ip_rate_limits` | IP-based limits |
| `deletion_queue` | Async deletion |
| `auth_deletion_queue` | Auth deletion |
| `blocked_user_actions_log` | Blocked actions |

---

### 17. STORAGE & FILES

**Tables — 3**
| Table | Notes |
|-------|-------|
| `avatar_upload_log` | Avatar tracking |
| `avatar_oauth_backup` | OAuth avatar backup |
| `resources` | Generic resources |

---

### 18. ACHIEVEMENTS & GAMIFICATION

**Tables — 3**
| Table | Notes |
|-------|-------|
| `achievements` | Achievements catalog |
| `profile_achievements` | User achievements |
| `achievement_category` | Categories (enum) |

---

### 19. ROLES & PERMISSIONS

**Tables — 4**
| Table | Notes |
|-------|-------|
| `roles` | Role definitions |
| `permissions` | Permission definitions |
| `role_permissions` | Role-permission map |
| `user_roles` | User-role assignments |

---

### 20. CRON & MONITORING

**Tables — 2**
| Table | Notes |
|-------|-------|
| `cron_execution_log` | Cron job runs |
| `environment_marker` | Environment tagging |

---

## Custom Enum Types (29 total)

| Enum | Used By |
|------|---------|
| `app_role_enum` | profiles.role |
| `profile_approval_status` | profile approval workflows |
| `group_member_role_enum` | group membership roles |
| `group_visibility_enum` | group visibility settings |
| `mentorship_request_status` | mentorship requests |
| `mentorship_relationship_status` | mentorship relationships |
| `job_status_enum` | job postings |
| `employment_type` | job details |
| `rsvp_status` | event RSVPs |
| `notification_type_enum` | notification types |
| `notification_audience_enum` | notification targeting |
| `notification_module` | notification modules |
| `event_payment_status` | payment tracking |
| `payment_mode` | payment methods |
| `campaign_status` | fundraising campaigns |
| `contribution_status` | donations |
| `alumni_giving_item_status` | giving items |
| `alumni_giving_contribution_status` | giving contributions |
| `alumni_giving_payment_mode` | giving payments |
| `alumni_giving_item_purpose_type` | giving purpose |
| `alumni_giving_item_link_type` | giving links |
| `social_type` | social link types |
| `achievement_category` | achievement categories |
| `activity_category` | activity categories |
| `activity_entity_type` | activity entities |
| `feedback_interest_level` | feedback |
| `approval_status` | generic approvals |
| `job_education_level` | job requirements |
| `membership_status_enum` | membership status |

---

## Triggers (Sample — 150+ total)

**Auth / Profile Creation**
- `on_auth_user_created` on `auth.users` → auto-creates profile ✅

**Connections**
- `connections_ensure_thread_for_connection` (INSERT/UPDATE)
- `trg_connections_notify` (INSERT)
- `trg_connections_prevent_new_if_blocked` (INSERT)
- `trg_connections_to_dm_thread` (UPDATE)
- `trg_notify_connection_accepted` (UPDATE)
- `trg_notify_connection_request` (INSERT)

**DM Messages**
- `trg_bump_last_message` (INSERT) → updates conversation timestamp
- `trg_check_connection_before_message` (INSERT) → verifies connection exists
- `trg_dm_message_notify` (INSERT) → sends notifications
- `trg_touch_thread_after_message` (INSERT) → updates thread

**DM Threads**
- `trg_dm_threads_insert_participants` (INSERT) → auto-adds participants

**Email**
- `email_queue_trigger` (INSERT) → sends emails
- `trg_hard_bounce_auto_suppress` (INSERT/UPDATE)

**Groups**
- `trg_add_creator_to_group_members` (INSERT)
- `trg_group_audit` (various operations)

**Company**
- `trg_companies_set_created_by` (INSERT)
- `handle_updated_at` (UPDATE)

---

## What's Actually Missing (Confirmed via MCP)

| Expected Object | Status | Likely Reason |
|-----------------|--------|---------------|
| `dm_message_reports` | ❌ NOT FOUND | May be named `reported_messages` instead |
| `news_comments` | ❌ NOT FOUND | Not yet applied or not yet built |
| `news_audit_log` | ❌ NOT FOUND | Not yet applied or not yet built |
| `user_subscriptions` | ❌ NOT FOUND | Feature not yet enabled |
| `feature_flag_states` | ❌ NOT FOUND | Not yet built |

---

## RLS Policy Coverage

**Total policies:** 400+ across all tables

**Every major table has RLS enabled.** Examples:
- `profiles` — multiple policies for own-profile access, admin access
- `support_tickets` — user sees own, admin sees all
- `dm_messages` — participant-based access
- `group_posts` — member-based access
- `events` — public read + admin write
- `jobs` — public read + employer write
- `alumni_giving_items` — authenticated read + admin write
- `event_payment_records` — payer read + admin read

**Notable pattern:** Many policies use `get_user_role(auth.uid())` or `app_is_admin()` helper functions for centralized authorization.

---

## Function Count by Module (Approximate from Query Results)

| Module | Approx. Function Count |
|--------|----------------------|
| Admin | 60+ |
| Auth/Profiles | 30+ |
| Connections/Directory | 20+ |
| Events | 15+ |
| Groups | 25+ |
| Jobs | 30+ |
| Mentorship | 35+ |
| Messaging/DM | 20+ |
| News | 10+ |
| Notifications | 15+ |
| Payments/Giving | 20+ |
| Support | 15+ |
| Email | 15+ |
| Analytics/Utilities | 30+ |
| **TOTAL** | **300+** |

---

## Conclusion

**The production database is in a much better state than historical documents suggested.**

Most of the post-June-10 migrations HAVE been successfully applied via MCP:
- ✅ Support ticket system is fully present
- ✅ Alumni giving tables are present
- ✅ Payment tables are present
- ✅ Event payments are present
- ✅ Group campaigns are present
- ✅ DM messaging is present with triggers
- ✅ Auth trigger is present
- ✅ Rate limiting infrastructure is present
- ✅ Multitenancy foundation is present
- ✅ Email system is present
- ✅ Feature flags are present

**The few confirmed gaps are minor:**
- `news_comments` and `news_audit_log` tables may not be applied yet
- `user_subscriptions` not yet present (if needed for tiered plans)
- Some naming differences (`reported_messages` vs `dm_message_reports`)

**Recommendation:** Rather than worrying about "unapplied migrations," focus on:
1. Testing the features that depend on the confirmed-present tables
2. Seeding data for empty tables (alumni_giving_items, group_campaigns, etc.)
3. Applying any remaining news-related migrations if the news comments feature is needed
