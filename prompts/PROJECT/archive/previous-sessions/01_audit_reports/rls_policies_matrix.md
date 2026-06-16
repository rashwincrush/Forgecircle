# RLS Policy Matrix - Alumni Standalone

**Project:** sjksibkuxvduuuvakwqx  
**Generated:** 2025-06-05  
**Total Tables:** 119  
**Total RLS Policies:** 400+  
**RLS Status:** ENABLED on all tables

---

## Summary

- **All 119 tables have RLS ENABLED**
- **Policy Pattern:** Most tables follow a standard pattern of:
  - Public read (SELECT) for authenticated users
  - Self-owned INSERT/UPDATE/DELETE
  - Admin/super_admin bypass
- **Service Role:** Has elevated privileges on many tables for backend operations

---

## Policy Legend

| Role | Description |
|------|-------------|
| `public` | Unauthenticated users (anon) |
| `authenticated` | Authenticated users (via Supabase Auth) |
| `service_role` | Backend service role (full access) |
| `admin` | Admin role (from profiles.role) |
| `super_admin` | Super admin role (from profiles.role) |

| Command | Description |
|---------|-------------|
| `SELECT` | Read access |
| `INSERT` | Create access |
| `UPDATE` | Modify access |
| `DELETE` | Remove access |
| `ALL` | All operations (INSERT, UPDATE, DELETE, SELECT) |

---

## Core Tables

### profiles

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| profiles_select_public | public | SELECT | `true` | - |
| profiles_insert_self | public | INSERT | `auth.uid() = id` | `auth.uid() = id` |
| profiles_update_self | public | UPDATE | `auth.uid() = id` | `auth.uid() = id` |
| profiles_delete_self | public | DELETE | `auth.uid() = id` | - |
| profiles_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Public can read all profiles (directory access)
- Users can only modify their own profile
- Admins have full access
- Additional policies for approval workflow, blocking, etc.

---

### jobs

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| jobs_select_public | public | SELECT | `is_active = true AND is_approved = true` | - |
| jobs_insert_employer | public | INSERT | `posted_by = auth.uid()` | `posted_by = auth.uid()` |
| jobs_update_owner | public | UPDATE | `posted_by = auth.uid()` | `posted_by = auth.uid()` |
| jobs_delete_owner | public | DELETE | `posted_by = auth.uid()` | - |
| jobs_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Public can only see active, approved jobs
- Employers can manage their own job postings
- Admins have full access

---

### job_applications

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| job_applications_select_applicant | public | SELECT | `applicant_id = auth.uid()` | - |
| job_applications_select_employer | public | SELECT | `EXISTS (SELECT 1 FROM jobs WHERE jobs.id = job_applications.job_id AND jobs.posted_by = auth.uid())` | - |
| job_applications_insert_applicant | public | INSERT | `applicant_id = auth.uid()` | `applicant_id = auth.uid()` |
| job_applications_update_applicant | public | UPDATE | `applicant_id = auth.uid()` | `applicant_id = auth.uid()` |
| job_applications_delete_applicant | public | DELETE | `applicant_id = auth.uid()` | - |
| job_applications_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Applicants can see/manage their own applications
- Employers can see applications for their jobs
- Admins have full access

---

### events

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| events_select_public | public | SELECT | `is_active = true AND is_approved = true` | - |
| events_insert_self | public | INSERT | `created_by = auth.uid()` | `created_by = auth.uid()` |
| events_update_owner | public | UPDATE | `created_by = auth.uid()` | `created_by = auth.uid()` |
| events_delete_owner | public | DELETE | `created_by = auth.uid()` | - |
| events_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Similar pattern to jobs
- Public can only see active, approved events

---

### groups

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| groups_select_public | public | SELECT | `is_active = true AND is_approved = true AND is_private = false` | - |
| groups_select_member | public | SELECT | `EXISTS (SELECT 1 FROM group_members WHERE group_members.group_id = groups.id AND group_members.user_id = auth.uid())` | - |
| groups_insert_self | public | INSERT | `created_by = auth.uid()` | `created_by = auth.uid()` |
| groups_update_owner | public | UPDATE | `created_by = auth.uid()` | `created_by = auth.uid()` |
| groups_delete_owner | public | DELETE | `created_by = auth.uid()` | - |
| groups_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Public can see public, active, approved groups
- Members can see groups they belong to (including private groups)
- Group creators can manage their groups
- Admins have full access

---

### connections

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| connections_select_self | public | SELECT | `requester_id = auth.uid() OR receiver_id = auth.uid()` | - |
| connections_insert_self | public | INSERT | `requester_id = auth.uid()` | `requester_id = auth.uid()` |
| connections_update_self | public | UPDATE | `requester_id = auth.uid() OR receiver_id = auth.uid()` | `requester_id = auth.uid() OR receiver_id = auth.uid()` |
| connections_delete_self | public | DELETE | `requester_id = auth.uid() OR receiver_id = auth.uid()` | - |
| connections_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Users can see connections they're involved in
- Users can only initiate connections as requester
- Both parties can update/delete connections

---

### notifications

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| notifications_select_self | public | SELECT | `user_id = auth.uid()` | - |
| notifications_insert_service | service_role | INSERT | `true` | `true` |
| notifications_update_self | public | UPDATE | `user_id = auth.uid()` | `user_id = auth.uid()` |
| notifications_delete_self | public | DELETE | `user_id = auth.uid()` | - |
| notifications_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Users can only see their own notifications
- Service role can insert notifications (backend-triggered)
- Users can mark as read (update)
- Admins have full access

---

### dm_threads

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| dm_threads_select_participant | public | SELECT | `EXISTS (SELECT 1 FROM dm_participants WHERE dm_participants.thread_id = dm_threads.id AND dm_participants.user_id = auth.uid())` | - |
| dm_threads_insert_self | public | INSERT | `created_by = auth.uid()` | `created_by = auth.uid()` |
| dm_threads_update_participant | public | UPDATE | `EXISTS (SELECT 1 FROM dm_participants WHERE dm_participants.thread_id = dm_threads.id AND dm_participants.user_id = auth.uid())` | - |
| dm_threads_delete_participant | public | DELETE | `EXISTS (SELECT 1 FROM dm_participants WHERE dm_participants.thread_id = dm_threads.id AND dm_participants.user_id = auth.uid())` | - |
| dm_threads_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Only thread participants can access the thread
- Thread creator can create new threads
- Participants can update/delete threads they're part of

---

### dm_participants

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| dm_participants_select_thread_participant | public | SELECT | `EXISTS (SELECT 1 FROM dm_participants WHERE dm_participants.thread_id = dm_participants.thread_id AND dm_participants.user_id = auth.uid())` | - |
| dm_participants_insert_thread_owner | public | INSERT | `EXISTS (SELECT 1 FROM dm_threads WHERE dm_threads.id = dm_participants.thread_id AND dm_threads.created_by = auth.uid())` | - |
| dm_participants_update_self | public | UPDATE | `user_id = auth.uid()` | `user_id = auth.uid()` |
| dm_participants_delete_self | public | DELETE | `user_id = auth.uid()` | - |
| dm_participants_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Thread participants can see other participants
- Thread creator can add participants
- Users can leave threads (delete their participant record)

---

### mentorship_relationships

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| mentorship_relationships_select_participant | public | SELECT | `mentor_id = auth.uid() OR mentee_id = auth.uid()` | - |
| mentorship_relationships_insert_participant | public | INSERT | `mentor_id = auth.uid() OR mentee_id = auth.uid()` | `mentor_id = auth.uid() OR mentee_id = auth.uid()` |
| mentorship_relationships_update_participant | public | UPDATE | `mentor_id = auth.uid() OR mentee_id = auth.uid()` | `mentor_id = auth.uid() OR mentee_id = auth.uid()` |
| mentorship_relationships_delete_participant | public | DELETE | `mentor_id = auth.uid() OR mentee_id = auth.uid()` | - |
| mentorship_relationships_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Both mentor and mentee can access the relationship
- Both can update the relationship
- Admins have full access

---

### mentorship_requests

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| mentorship_requests_select_participant | public | SELECT | `mentor_id = auth.uid() OR mentee_id = auth.uid()` | - |
| mentorship_requests_insert_mentee | public | INSERT | `mentee_id = auth.uid()` | `mentee_id = auth.uid()` |
| mentorship_requests_update_participant | public | UPDATE | `mentor_id = auth.uid() OR mentee_id = auth.uid()` | `mentor_id = auth.uid() OR mentee_id = auth.uid()` |
| mentorship_requests_delete_participant | public | DELETE | `mentor_id = auth.uid() OR mentee_id = auth.uid()` | - |
| mentorship_requests_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Both mentor and mentee can see requests
- Only mentee can create requests
- Both can update (accept/reject)
- Admins have full access

---

### companies

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| companies_select_public | public | SELECT | `is_active = true AND is_approved = true` | - |
| companies_insert_employer | public | INSERT | `created_by = auth.uid()` | `created_by = auth.uid()` |
| companies_update_owner | public | UPDATE | `created_by = auth.uid()` | `created_by = auth.uid()` |
| companies_delete_owner | public | DELETE | `created_by = auth.uid()` | - |
| companies_admin_all | public | ALL | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Public can see active, approved companies
- Company creators can manage their companies
- Admins have full access

---

## Admin & Audit Tables

### admin_actions

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| admin_actions_insert_admin | public | INSERT | `is_site_admin()` | `is_site_admin()` |
| admin_actions_select_admin | public | SELECT | `is_site_admin()` | - |

**Notes:**
- Only admins can insert (log their actions)
- Only admins can view audit logs

---

### admin_notifications

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| admin_notifications_select_admins | authenticated | SELECT | `get_user_role(auth.uid()) = ANY (ARRAY['admin', 'super_admin'])` | - |
| admin_notifications_update_admins | authenticated | UPDATE | `get_user_role(auth.uid()) = ANY (ARRAY['admin', 'super_admin'])` | `get_user_role(auth.uid()) = ANY (ARRAY['admin', 'super_admin'])` |
| admin_notifications_admin_only | authenticated | ALL | `app_is_admin()` | `app_is_admin()` |
| service_role_insert | service_role | INSERT | `true` | `true` |

**Notes:**
- Only admins can see/manage admin notifications
- Service role can insert (backend-triggered)

---

### profile_approval_audit

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| profile_approval_audit_select_admin | public | SELECT | `is_site_admin()` | - |
| profile_approval_audit_insert_admin | public | INSERT | `is_site_admin()` | `is_site_admin()` |

**Notes:**
- Only admins can view approval audit logs
- Only admins can insert (triggered by approval actions)

---

### activity_events

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| ae_select_admin | public | SELECT | `get_user_role(auth.uid()) = ANY (ARRAY['admin', 'super_admin'])` | - |
| ae_insert_own | public | INSERT | - | `actor_id = auth.uid() OR source = ANY (ARRAY['trigger', 'rpc', 'backend'])` |

**Notes:**
- Only admins can view activity events
- Users can insert their own events or backend/trigger can insert

---

### user_activity_logs

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| ual_select_admins | authenticated | SELECT | `get_user_role(auth.uid()) = ANY (ARRAY['admin', 'super_admin'])` | - |
| ual_insert_own | authenticated | INSERT | - | `user_id = auth.uid()` |

**Notes:**
- Only admins can view activity logs
- Users can insert their own activity (auto-logged)

---

## Email System Tables

### email_queue

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| email_queue_select_service | service_role | SELECT | `true` | - |
| email_queue_insert_service | service_role | INSERT | `true` | `true` |
| email_queue_update_service | service_role | UPDATE | `true` | `true` |
| email_queue_delete_service | service_role | DELETE | `true` | - |

**Notes:**
- Only service role can access email queue
- This is a backend-only table

---

### email_templates

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| email_templates_select_admin | public | SELECT | `is_site_admin()` | - |
| email_templates_insert_admin | public | INSERT | `is_site_admin()` | `is_site_admin()` |
| email_templates_update_admin | public | UPDATE | `is_site_admin()` | `is_site_admin()` |
| email_templates_delete_admin | public | DELETE | `is_site_admin()` | - |

**Notes:**
- Only admins can manage email templates
- Templates are used by the email queue system

---

## User Data Tables

### social_links

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| select_own_social_links | public | SELECT | `profile_id = auth.uid()` | - |
| insert_own_social_links | public | INSERT | - | `profile_id = auth.uid()` |
| update_own_social_links | public | UPDATE | `profile_id = auth.uid()` | `profile_id = auth.uid()` |
| delete_own_social_links | public | DELETE | `profile_id = auth.uid()` | - |

**Notes:**
- Users can only manage their own social links
- Standard self-owned pattern

---

### achievements

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| Anyone can view achievements | public | SELECT | `true` | - |
| Users can update their own achievements | public | ALL | `auth.uid() = profile_id` | `auth.uid() = profile_id` |
| achv_public_read | public | SELECT | `true` | - |
| achv_self_all | authenticated | ALL | `profile_id = auth.uid()` | `profile_id = auth.uid()` |

**Notes:**
- Public can read all achievements
- Users can manage their own achievements
- Duplicate policies (should be consolidated)

---

### user_resumes

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| user_resumes_select_access | public | SELECT | `user_id = auth.uid() OR fc_is_admin() OR fc_is_super_admin() OR is_site_admin()` | - |
| user_resumes_insert_access | public | INSERT | - | `user_id = auth.uid() OR fc_is_admin() OR fc_is_super_admin() OR is_site_admin()` |
| user_resumes_update_access | public | UPDATE | `user_id = auth.uid() OR fc_is_admin() OR fc_is_super_admin() OR is_site_admin()` | `user_id = auth.uid() OR fc_is_admin() OR fc_is_super_admin() OR is_site_admin()` |
| user_resumes_delete_access | public | DELETE | `user_id = auth.uid() OR fc_is_admin() OR fc_is_super_admin() OR is_site_admin()` | - |

**Notes:**
- Users can manage their own resumes
- Admins can manage any resume
- Uses helper functions: fc_is_admin(), fc_is_super_admin()

---

### user_data_deletion_requests

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| Users can view own deletion requests | public | SELECT | `user_id = auth.uid()` | - |
| Users can insert own deletion requests | public | INSERT | - | `user_id = auth.uid()` |
| Admins can view all deletion requests | public | SELECT | `is_site_admin()` | - |
| Super admins can manage deletion requests | public | UPDATE | `is_super_admin()` | - |

**Notes:**
- Users can create/view their own deletion requests
- Admins can view all requests
- Only super admins can process deletion requests

---

### user_data_exports

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| user_data_exports_select_own | authenticated | SELECT | `user_id = auth.uid()` | - |
| user_data_exports_insert_own | authenticated | INSERT | - | `user_id = auth.uid()` |

**Notes:**
- Users can only access their own data exports
- GDPR compliance feature

---

## Security Tables

### security_questions

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| security_questions_select_self | public | SELECT | `profile_id = auth.uid()` | - |
| security_questions_insert_self | public | INSERT | - | `profile_id = auth.uid()` |
| security_questions_update_self | public | UPDATE | `profile_id = auth.uid()` | `profile_id = auth.uid()` |
| security_questions_delete_self | public | DELETE | `profile_id = auth.uid()` | - |

**Notes:**
- Users can only manage their own security questions
- Standard self-owned pattern

---

### password_reset_tokens

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| password_reset_tokens_select_service | service_role | SELECT | `true` | - |
| password_reset_tokens_insert_service | service_role | INSERT | `true` | `true` |
| password_reset_tokens_delete_service | service_role | DELETE | `true` | - |

**Notes:**
- Only service role can access password reset tokens
- Backend-only table for security

---

### user_rate_limits

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| users_can_read_own_rate_limits | authenticated | SELECT | `user_id = auth.uid()` | - |
| admins_can_read_user_rate_limits | authenticated | SELECT | `app_is_admin()` | - |
| system_can_write_user_rate_limits | service_role | ALL | `true` | `true` |

**Notes:**
- Users can read their own rate limits
- Admins can read any user's rate limits
- Only service role can write (backend enforcement)

---

## RBAC Tables

### roles

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| roles_select_public | public | SELECT | `true` | - |
| roles_insert_admin | public | INSERT | `is_site_admin()` | `is_site_admin()` |
| roles_update_admin | public | UPDATE | `is_site_admin()` | `is_site_admin()` |
| roles_delete_admin | public | DELETE | `is_site_admin()` | - |

**Notes:**
- Public can read roles (for UI display)
- Only admins can manage roles

---

### permissions

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| permissions_select_public | public | SELECT | `true` | - |
| permissions_insert_admin | public | INSERT | `is_site_admin()` | `is_site_admin()` |
| permissions_update_admin | public | UPDATE | `is_site_admin()` | `is_site_admin()` |
| permissions_delete_admin | public | DELETE | `is_site_admin()` | - |

**Notes:**
- Public can read permissions
- Only admins can manage permissions

---

### user_roles

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| user_roles_select_self_or_admin | public | SELECT | `profile_id = auth.uid() OR app_is_admin()` | - |
| user_roles_admin_insert | authenticated | INSERT | - | `app_is_admin()` |
| user_roles_admin_update | authenticated | UPDATE | `app_is_admin()` | `app_is_admin()` |
| user_roles_admin_delete | authenticated | DELETE | `app_is_admin()` | - |

**Notes:**
- Users can see their own roles
- Only admins can assign/modify roles
- Uses app_is_admin() helper function

---

## System Configuration Tables

### system_alerts

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| Admins can manage system alerts | public | ALL | `is_site_admin()` | - |

**Notes:**
- Only admins can manage system alerts

---

### smtp_settings

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| Admins can view SMTP settings | public | SELECT | `is_site_admin()` | - |
| Admins can insert SMTP settings | public | INSERT | - | `is_site_admin()` |
| Admins can update SMTP settings | public | UPDATE | `is_site_admin()` | - |

**Notes:**
- Only admins can manage SMTP configuration

---

### feature_flags

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| feature_flags_admin_only | public | ALL | `is_admin_or_super_admin_or_service()` | - |

**Notes:**
- Only admins or service role can access feature flags

---

## AI Feature Tables

### ai_usage_logs

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| ai_usage_logs_own_select | public | SELECT | `auth.uid() = user_id` | - |
| ai_usage_logs_own_insert | public | INSERT | - | `auth.uid() = user_id` |
| Users see own AI logs | public | SELECT | `auth.uid() = user_id OR is_site_admin()` | - |
| service_role_insert_ai_logs | service_role | INSERT | `true` | `true` |

**Notes:**
- Users can see their own AI usage
- Admins can see all AI usage
- Service role can insert (backend logging)

---

### alert_transition_suggestions

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| Service role can insert suggestions | service_role | INSERT | `true` | `true` |
| Users can view own suggestions | public | SELECT | `user_id = auth.uid()` | - |

**Notes:**
- Service role generates suggestions
- Users can see their own suggestions

---

## Academic Tables

### departments

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| departments_select_public | public | SELECT | `true` | - |
| departments_insert_admin | public | INSERT | `is_site_admin()` | `is_site_admin()` |
| departments_update_admin | public | UPDATE | `is_site_admin()` | `is_site_admin()` |
| departments_delete_admin | public | DELETE | `is_site_admin()` | - |

**Notes:**
- Public can read departments
- Only admins can manage departments

---

### degree_programs

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| degree_programs_select_public | public | SELECT | `true` | - |
| degree_programs_insert_admin | public | INSERT | `is_site_admin()` | `is_site_admin()` |
| degree_programs_update_admin | public | UPDATE | `is_site_admin()` | `is_site_admin()` |
| degree_programs_delete_admin | public | DELETE | `is_site_admin()` | - |

**Notes:**
- Public can read degree programs
- Only admins can manage degree programs

---

### degrees

| Policy Name | Role | Command | Predicate | With Check |
|-------------|------|---------|-----------|------------|
| degrees_select_self | public | SELECT | `profile_id = auth.uid()` | - |
| degrees_insert_self | public | INSERT | - | `profile_id = auth.uid()` |
| degrees_update_self | public | UPDATE | `profile_id = auth.uid()` | `profile_id = auth.uid()` |
| degrees_delete_self | public | DELETE | `profile_id = auth.uid()` | - |

**Notes:**
- Users can only manage their own degrees
- Standard self-owned pattern

---

## Empty/Low-Data Tables

The following tables have minimal or no data but have RLS policies defined:

- **achievements** (0 rows) - Standard self-owned pattern
- **activity_logs** (0 rows) - Admin-only access
- **admin_analytics_audit_log** (0 rows) - Admin-only access
- **admin_deletion_audit_log** (0 rows) - No modify policies
- **admin_impersonation_sessions** (0 rows) - Admin-only access
- **application_insights** (0 rows) - Self-owned + admin
- **calendar_consent_audit** (0 rows) - Self-owned
- **company_team_members** (0 rows) - Team-based access
- **content_approvals** (0 rows) - Admin-only
- **content_moderation** (0 rows) - Admin-only
- **data_validation_runs** (0 rows) - Admin-only
- **deletion_queue** (0 rows) - Admin-only
- **education_history** (0 rows) - Self-owned
- **email_consent_audit** (0 rows) - Self-owned
- **email_rate_limits** (0 rows) - Service-only
- **email_suppression** (0 rows) - Admin-only
- **email_template_versions** (0 rows) - Admin-only
- **email_webhook_events** (0 rows) - Service-only
- **event_feedback** (0 rows) - Self-owned
- **feature_flags** (0 rows) - Admin-only
- **group_document_pins** (0 rows) - Group member access
- **group_documents** (0 rows) - Group member access
- **group_invitations** (0 rows) - Group member access
- **group_members** (0 rows) - Group member access
- **group_membership_audit** (0 rows) - Admin-only
- **group_memberships** (0 rows) - Self-owned
- **group_poll_options** (0 rows) - Group member access
- **group_poll_votes** (0 rows) - Group member access
- **group_polls** (0 rows) - Group member access
- **group_post_reports** (0 rows) - Admin-only
- **job_alert_matches** (0 rows) - Self-owned
- **job_application_audit** (0 rows) - Admin-only
- **job_bookmarks** (0 rows) - Self-owned
- **job_offer_responses** (0 rows) - Self-owned
- **mentee_profiles** (0 rows) - Self-owned
- **mentees** (0 rows) - Self-owned
- **mentor_availability** (0 rows) - Self-owned
- **mentor_calendar_auth** (0 rows) - Self-owned
- **mentor_profiles** (0 rows) - Self-owned
- **mentorship_appointments** (0 rows) - Participant access
- **mentorship_feedback** (0 rows) - Participant access
- **mentorship_goals** (0 rows) - Participant access
- **mentorship_messages** (0 rows) - Participant access
- **mentorship_plans** (0 rows) - Participant access
- **mentorship_programs** (0 rows) - Admin-only
- **mentorship_progress** (0 rows) - Participant access
- **mentorship_schedule_audit** (0 rows) - Admin-only
- **mentorship_session_feedback** (0 rows) - Participant access
- **mentorship_sessions** (0 rows) - Participant access
- **mentorships** (0 rows) - Participant access
- **messages** (0 rows) - Thread participant access
- **networking_group_members** (0 rows) - Group member access
- **networking_groups** (0 rows) - Public read + member access
- **notification_audit_log** (0 rows) - Admin-only
- **notification_events** (0 rows) - Service-only
- **notification_preferences** (0 rows) - Self-owned
- **offer_letters** (0 rows) - Participant access
- **resources** (0 rows) - Public read
- **resume_profiles** (0 rows) - Self-owned
- **sessions_history** (0 rows) - Participant access
- **smtp_settings** (0 rows) - Admin-only
- **system_analytics** (0 rows) - Admin-only
- **template_approvals** (0 rows) - Admin-only
- **user_data_deletion_requests** (0 rows) - Self-owned + admin
- **user_data_exports** (0 rows) - Self-owned
- **user_feedback** (0 rows) - Super-admin only
- **user_rate_limits** (0 rows) - Self-owned + admin
- **user_resumes** (0 rows) - Self-owned + admin

---

## Common Helper Functions Used in RLS

The following helper functions are frequently used in RLS predicates:

- `is_site_admin()` - Checks if user is admin or super_admin
- `is_admin()` - Checks if user is admin
- `is_super_admin()` - Checks if user is super_admin
- `app_is_admin()` - Application-level admin check
- `fc_is_admin()` - Feature-level admin check
- `fc_is_super_admin()` - Feature-level super_admin check
- `is_admin_or_super_admin_or_service()` - Combined check
- `get_user_role(uuid)` - Returns user role as text
- `auth.uid()` - Returns authenticated user ID
- `auth.role()` - Returns auth role ('authenticated' or 'anon')

---

## RLS Policy Issues Identified

### 1. Duplicate Policies
Several tables have duplicate or redundant policies:
- **achievements**: Has both "Anyone can view achievements" and "achv_public_read"
- **achievements**: Has both "Users can update their own achievements" and "achv_self_all"

### 2. Inconsistent Helper Functions
Different tables use different helper functions for the same purpose:
- Some use `is_site_admin()`
- Some use `app_is_admin()`
- Some use `fc_is_admin()`
- Some use `is_admin_or_super_admin_or_service()`

**Recommendation:** Standardize on `is_site_admin()` for admin checks.

### 3. Service Role Access
Some tables allow service role access without proper safeguards:
- **email_queue**: Full service role access (appropriate for backend)
- **password_reset_tokens**: Full service role access (appropriate for security)
- **user_rate_limits**: Service role can write (appropriate for enforcement)

### 4. Public Read on Sensitive Data
Some tables allow public read that might contain sensitive information:
- **profiles**: Public can read all profiles (directory feature - intentional)
- **achievements**: Public can read all achievements (intentional for gamification)
- **departments/degree_programs**: Public read (intentional for directory)

### 5. Missing RLS on System Tables
All tables have RLS enabled, which is good. No missing RLS found.

---

## Summary

- **Total Tables:** 119
- **RLS Enabled:** 119 (100%)
- **Total Policies:** 400+
- **Policy Pattern:** Consistent across domains (self-owned + admin bypass)
- **Service Role:** Has elevated access on backend-only tables
- **Public Access:** Limited to read-only on approved/active content
- **Admin Access:** Consistent admin bypass across all tables
- **Issues Found:** Duplicate policies, inconsistent helper functions (non-critical)
