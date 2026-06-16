# Alumni Standalone Database Schema Relationships

**Project:** sjksibkuxvduuuvakwqx  
**Generated:** 2025-06-05  
**Total Tables:** 119  
**Total Foreign Keys:** 200+

---

## Central Hub: `profiles`

The `profiles` table is the central identity table, referenced by 50+ other tables.

```
profiles (id)
├── achievements (profile_id)
├── activity_events (actor_id)
├── activity_logs (profile_id)
├── admin_actions (admin_id)
├── admin_analytics_audit_log (admin_id)
├── admin_narratives (admin_id)
├── ai_usage_logs (user_id)
├── alert_transition_suggestions (user_id)
├── application_insights (user_id)
├── avatar_upload_log (user_id)
├── blocked_user_actions_log (user_id, performed_by)
├── calendar_consent_audit (user_id)
├── clarification_requests (user_id)
├── connections (requester_id, receiver_id)
├── conversation_participants (user_id)
├── degrees (profile_id)
├── dm_participants (user_id)
├── dm_threads (created_by)
├── email_queue (recipient_id)
├── email_templates (created_by)
├── events (created_by)
├── groups (created_by)
├── job_applications (applicant_id)
├── jobs (posted_by)
├── mentorship_progress (updated_by)
├── mentorship_relationships (mentor_id, mentee_id)
├── mentorship_requests (mentor_id, mentee_id)
├── mentorship_session_feedback (submitted_by)
├── notifications (user_id)
├── offer_letters (employer_id, candidate_id)
├── password_reset_tokens (user_id)
├── profile_approval_audit (profile_id, admin_id)
├── profile_degrees (profile_id)
├── security_questions (profile_id)
├── sessions_history (mentor_id, mentee_id, completed_by)
├── smtp_settings (created_by)
├── social_links (profile_id)
├── system_alerts (resolved_by)
├── template_approvals (requested_by, approved_by)
├── user_activity_logs (user_id)
├── user_data_deletion_requests (user_id)
├── user_data_exports (user_id)
├── user_feedback (user_id)
├── user_resumes (user_id)
└── user_roles (profile_id)
```

---

## Domain: Jobs & Employment

```
companies (id)
├── jobs (company_id)
│   ├── job_applications (job_id)
│   │   ├── application_insights (application_id)
│   │   └── job_application_audit (application_id)
│   ├── job_alerts (job_id)
│   │   └── job_alert_matches (alert_id, job_id)
│   └── job_bookmarks (job_id)
├── company_team_members (company_id)
└── offer_letters (company_id)
    └── job_offer_responses (offer_letter_id)
```

**Relationships:**
- `jobs.posted_by` → `profiles.id`
- `job_applications.applicant_id` → `profiles.id`
- `job_alerts.user_id` → `profiles.id`
- `job_alert_matches` tracks matches between alerts and jobs

---

## Domain: Events

```
events (id)
├── event_attendees (event_id)
├── event_feedback (event_id)
├── event_groups (event_id)
└── event_rsvps (event_id)
```

**Relationships:**
- `events.created_by` → `profiles.id`
- `event_attendees.user_id` → `profiles.id`
- `event_feedback.user_id` → `profiles.id`

---

## Domain: Groups

```
groups (id)
├── group_audit_log (group_id)
├── group_comments (group_id)
├── group_document_pins (group_id)
├── group_documents (group_id)
├── group_invitations (group_id)
├── group_members (group_id)
├── group_membership_audit (group_id)
├── group_memberships (group_id)
├── group_poll_options (group_id)
├── group_poll_votes (group_id)
├── group_polls (group_id)
├── group_post_reports (group_id)
└── group_posts (group_id)
```

**Relationships:**
- `groups.created_by` → `profiles.id`
- `group_members.user_id` → `profiles.id`
- `group_posts.author_id` → `profiles.id`
- `group_comments.author_id` → `profiles.id`

---

## Domain: Mentorship

```
mentorship_relationships (id)
├── mentorship_goals (mentorship_id)
├── mentorship_progress (mentorship_id)
└── mentorship_requests (request_id) [reverse FK]

mentorship_requests (id)
└── mentorship_relationships (request_id) [forward FK]

sessions_history (id)
├── mentorship_session_feedback (session_id)
└── mentorship_request_id → mentorship_requests (id)
```

**Relationships:**
- `mentorship_relationships.mentor_id` → `profiles.id`
- `mentorship_relationships.mentee_id` → `profiles.id`
- `mentorship_requests.mentor_id` → `profiles.id`
- `mentorship_requests.mentee_id` → `profiles.id`
- `sessions_history.mentor_id` → `profiles.id`
- `sessions_history.mentee_id` → `profiles.id`

---

## Domain: Messaging

```
dm_threads (id)
├── dm_participants (thread_id)
└── dm_messages (thread_id) [if exists]

conversations (id)
├── conversation_members (conversation_id)
└── conversation_participants (conversation_id)
```

**Relationships:**
- `dm_threads.created_by` → `profiles.id`
- `dm_participants.user_id` → `profiles.id`
- `conversation_participants.user_id` → `profiles.id`

---

## Domain: Academic Structure

```
departments (id)
├── degree_programs (department_id)
│   ├── degrees (degree_program_id)
│   └── profiles (degree_id)
└── profiles (department_id)

programs (id)
└── profiles (program_id)
```

**Relationships:**
- `degrees.profile_id` → `profiles.id`
- `profile_degrees.profile_id` → `profiles.id`
- `profile_degrees.degree_id` → `degree_programs.id`

---

## Domain: Notifications

```
notifications (id)
└── notification_audit (notification_id)

notification_events (id)
└── notification_preferences (user_id) [linked via user_id]
```

**Relationships:**
- `notifications.user_id` → `profiles.id`
- `notification_preferences.user_id` → `profiles.id`

---

## Domain: Email System

```
email_templates (id)
├── email_queue (template_id)
├── email_template_versions (template_id)
└── template_approvals (template_id)

email_queue (id)
└── email_logs (queue_id) [if exists]
```

**Relationships:**
- `email_queue.recipient_id` → `profiles.id`
- `email_templates.created_by` → `profiles.id`

---

## Domain: RBAC (Role-Based Access Control)

```
roles (id)
├── role_permissions (role_id)
└── user_roles (role_id)

permissions (id)
└── role_permissions (permission_id)
```

**Relationships:**
- `user_roles.profile_id` → `profiles.id`

---

## Domain: Admin & Audit

```
admin_actions (id)
└── admin_id → profiles (id)

admin_notifications (id)
└── No FKs (system-generated)

admin_impersonation_sessions (id)
├── admin_id → profiles (id) [FK missing/null]
└── target_user_id → profiles (id) [FK missing/null]

admin_analytics_audit_log (id)
└── admin_id → profiles (id)

admin_deletion_audit_log (id)
└── No FKs

admin_invalid_degree_programs_audit (id)
└── No FKs

profile_approval_audit (id)
├── profile_id → profiles (id)
└── admin_id → profiles (id)

profile_approval_log (id)
└── profile_id → profiles (id)

activity_events (id)
└── actor_id → profiles (id)

user_activity_logs (id)
└── user_id → profiles (id)

blocked_user_actions_log (id)
├── user_id → profiles (id)
└── performed_by → profiles (id)
```

---

## Domain: GDPR & Data Privacy

```
user_data_deletion_requests (id)
└── user_id → profiles (id)

user_data_exports (id)
└── user_id → profiles (id) [FK missing/null]

deletion_queue (id)
└── No FKs
```

---

## Domain: AI Features

```
ai_usage_logs (id)
└── user_id → profiles (id)

alert_transition_suggestions (id)
├── alert_id → job_alerts (id)
└── user_id → profiles (id)

application_insights (id)
├── application_id → job_applications (id)
└── user_id → profiles (id)
```

---

## Domain: Security

```
security_questions (id)
└── profile_id → profiles (id)

security_question_attempts (id)
└── No FKs

password_reset_tokens (id)
└── user_id → profiles (id)

auth_config (id)
└── No FKs

user_rate_limits (id)
└── user_id → profiles (id) [composite PK]
```

---

## Domain: Social & Profile Extensions

```
social_links (id)
└── profile_id → profiles (id)

achievements (id)
└── profile_id → profiles (id)

profile_achievements (id)
├── profile_id → profiles (id)
└── achievement_id → achievements (id)

user_resumes (id)
└── user_id → profiles (id)

resume_profiles (id)
└── No FKs

user_feedback (id)
└── user_id → profiles (id)
```

---

## Domain: System Configuration

```
system_alerts (id)
└── resolved_by → profiles (id)

system_analytics (id)
└── No FKs

feature_flags (id)
└── No FKs

smtp_settings (id)
└── created_by → profiles (id)

csv_import_history (id)
└── No FKs

data_validation_runs (id)
└── No FKs
```

---

## Orphaned / Broken Foreign Keys

The following tables have foreign key constraints with NULL targets (broken FKs):

1. **admin_impersonation_sessions**
   - `admin_id` → NULL (should reference profiles.id)
   - `target_user_id` → NULL (should reference profiles.id)

2. **user_data_exports**
   - `user_id` → NULL (should reference profiles.id)

---

## Self-Referencing Tables

Tables that reference themselves:

1. **groups** - No self-references
2. **profiles** - No self-references
3. **connections** - No self-references (but has requester_id and receiver_id both pointing to profiles)

---

## Circular Dependencies

No significant circular dependencies detected. The schema follows a hierarchical pattern with `profiles` as the root.

---

## Summary Statistics

- **Central Hub:** `profiles` (50+ incoming FKs)
- **Most Referenced Tables:**
  1. profiles (50+ references)
  2. jobs (5 references)
  3. events (4 references)
  4. groups (13 references)
  5. mentorship_relationships (3 references)
  6. email_templates (3 references)
  7. roles (2 references)

- **Tables with No FKs:** 30+ tables (mostly audit logs, configuration, and system tables)
- **Broken FKs:** 2 tables (admin_impersonation_sessions, user_data_exports)
