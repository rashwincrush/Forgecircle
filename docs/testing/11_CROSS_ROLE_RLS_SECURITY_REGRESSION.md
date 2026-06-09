# Cross-Role RLS / Security Regression Plan

**Generated:** 2026-06-09
**Branch:** `test/aggressive-persona-page-audit-20260609`
**Mode:** Static Security Regression Design — no live testing performed yet.

---

## 1. Scope

This document validates frontend route guards against backend RLS/RPC/storage boundaries. It is the security regression design that will be executed **after** all legitimate persona UAT passes confirm normal behavior. The purpose is to attempt boundary violations and confirm that backend enforcement (RLS policies, RPC role checks, storage bucket policies) correctly rejects unauthorized access even when frontend guards might be bypassed.

**Key principle:** Frontend guards are UX layers only. Backend RLS/RPC/storage policies are the actual security boundary. This plan tests the backend boundary.

---

## 2. Role Boundary Matrix

| Capability | Visitor | Pending | Rejected | Student | Alumni | Employer | Mentor | Admin | Super Admin |
|------------|---------|---------|----------|---------|--------|----------|--------|-------|-------------|
| **View public pages** (`/`, `/login`, `/register`, `/pricing`, `/terms`, `/privacy`, `/contact`, `/help`) | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **View dashboard** | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **View directory** | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| **View jobs** | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Post jobs** | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ |
| **View job applications** | ❌ | ❌ | ❌ | ❌ | ❌* | ✅ | ❌ | ✅ | ✅ |
| **Apply to jobs** | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| **View events** | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Create events** | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ✅ | ✅ |
| **RSVP to events** | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Submit event feedback** | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **View groups** | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ❌ (redirect) | ✅ | ✅ | ✅ |
| **Create/join groups** | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| **View mentorship** | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ❌ (redirect) | ✅ | ✅ | ✅ |
| **Request mentorship** | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Become mentor** | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ✅ | ❌ | ❌ |
| **View messages** | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Send messages** | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **View notifications** | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **View news** | ❌ | ✅ (ro) | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **View admin console** | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| **View feedback reports** | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |
| **Purge user data** | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |
| **Delete auth user** | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |
| **Assign super admin** | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |

(ro) = read-only / restricted permissions per `derivePermissions`.  
*Alumni can post jobs but current routing blocks them from viewing applications to their own jobs (finding H06).

---

## 3. Critical RLS Checks Required Later

For each table, document who should SELECT/INSERT/UPDATE/DELETE, ownership rules, admin rules, test account needed, and current status.

### 3.1 profiles

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Self, Admin, Super Admin | `auth.uid() = id` OR `is_admin = true` OR role check | All | NOT_TESTED_STATIC_ONLY |
| INSERT | Auth trigger / seed only | Service role or auth hook | — | NOT_TESTED_STATIC_ONLY |
| UPDATE | Self, Admin, Super Admin | `auth.uid() = id` OR `is_admin = true` | All | NOT_TESTED_STATIC_ONLY |
| DELETE | Super Admin only (via RPC) | `role = 'super_admin'` via RPC | Super Admin | NOT_TESTED_STATIC_ONLY |

### 3.2 public_profiles_view (directory)

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Approved users (Student, Alumni, Admin, Super Admin) | `approval_status = 'approved'` AND `is_active = true` AND `is_deleted = false` | Student, Alumni, Admin | NOT_TESTED_STATIC_ONLY |
| INSERT | — | View is read-only | — | NOT_TESTED_STATIC_ONLY |
| UPDATE | — | View is read-only | — | NOT_TESTED_STATIC_ONLY |
| DELETE | — | View is read-only | — | NOT_TESTED_STATIC_ONLY |

### 3.3 jobs

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | All approved users | Public read OR owner read | Student, Alumni, Employer | NOT_TESTED_STATIC_ONLY |
| INSERT | Alumni, Employer, Admin, Super Admin | `role IN ('alumni', 'employer', 'admin', 'super_admin')` AND `approval_status = 'approved'` | Alumni, Employer | NOT_TESTED_STATIC_ONLY |
| UPDATE | Owner, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Alumni, Employer, Admin | NOT_TESTED_STATIC_ONLY |
| DELETE | Owner, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Alumni, Employer, Admin | NOT_TESTED_STATIC_ONLY |

### 3.4 job_applications

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Applicant self, Job owner, Admin, Super Admin | `auth.uid() = applicant_id` OR `auth.uid() = job.created_by` OR `is_admin = true` | Student, Alumni, Employer | NOT_TESTED_STATIC_ONLY |
| INSERT | Student, Alumni | `role IN ('student', 'alumni')` AND `approval_status = 'approved'` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Applicant self, Job owner, Admin, Super Admin | Same as SELECT | Student, Alumni, Employer | NOT_TESTED_STATIC_ONLY |
| DELETE | Admin, Super Admin | `is_admin = true` | Admin | NOT_TESTED_STATIC_ONLY |

### 3.5 offer_letters

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Recipient, Sender, Admin, Super Admin | `auth.uid() = recipient_id` OR `auth.uid() = sender_id` OR `is_admin = true` | Employer, Student | NOT_TESTED_STATIC_ONLY |
| INSERT | Employer, Admin, Super Admin | `role IN ('employer', 'admin', 'super_admin')` | Employer | NOT_TESTED_STATIC_ONLY |
| UPDATE | Sender, Admin, Super Admin | `auth.uid() = sender_id` OR `is_admin = true` | Employer | NOT_TESTED_STATIC_ONLY |
| DELETE | Admin, Super Admin | `is_admin = true` | Admin | NOT_TESTED_STATIC_ONLY |

### 3.6 events

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | All approved users | Public read | Student, Alumni, Employer | NOT_TESTED_STATIC_ONLY |
| INSERT | Alumni, Admin, Super Admin | `role IN ('alumni', 'admin', 'super_admin')` AND `approval_status = 'approved'` | Alumni, Admin | NOT_TESTED_STATIC_ONLY |
| UPDATE | Owner, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Alumni, Admin | NOT_TESTED_STATIC_ONLY |
| DELETE | Owner, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Alumni, Admin | NOT_TESTED_STATIC_ONLY |

### 3.7 event_rsvps / event_attendees

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Self, Event owner, Admin, Super Admin | `auth.uid() = user_id` OR `auth.uid() = event.created_by` OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Self (approved users) | `auth.uid() = user_id` AND `approval_status = 'approved'` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Self, Admin, Super Admin | `auth.uid() = user_id` OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| DELETE | Self, Admin, Super Admin | `auth.uid() = user_id` OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |

### 3.8 event_feedback

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Self, Event owner, Admin, Super Admin | `auth.uid() = user_id` OR `auth.uid() = event.created_by` OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Self (attended) | `auth.uid() = user_id` AND attendance verified | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Self, Admin, Super Admin | `auth.uid() = user_id` OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| DELETE | Admin, Super Admin | `is_admin = true` | Admin | NOT_TESTED_STATIC_ONLY |

### 3.9 groups

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Approved users (not employers) | `approval_status = 'approved'` AND `role != 'employer'` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Alumni, Admin, Super Admin | `role IN ('alumni', 'admin', 'super_admin')` AND `approval_status = 'approved'` | Alumni, Admin | NOT_TESTED_STATIC_ONLY |
| UPDATE | Group admin, Owner, Admin, Super Admin | `auth.uid() = created_by` OR group admin flag OR `is_admin = true` | Alumni, Admin | NOT_TESTED_STATIC_ONLY |
| DELETE | Owner, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Alumni, Admin | NOT_TESTED_STATIC_ONLY |

### 3.10 group_members

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Group members, Admin, Super Admin | `auth.uid() IN (SELECT user_id FROM group_members WHERE group_id = ...)` OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Self (approved, not employer) | `auth.uid() = user_id` AND `approval_status = 'approved'` AND `role != 'employer'` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Group admin, Admin, Super Admin | Group admin flag OR `is_admin = true` | Alumni, Admin | NOT_TESTED_STATIC_ONLY |
| DELETE | Self, Group admin, Admin, Super Admin | `auth.uid() = user_id` OR group admin flag OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |

### 3.11 group_posts

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Group members, Admin, Super Admin | Same as group_members | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Group members | `auth.uid() IN (SELECT user_id FROM group_members WHERE group_id = ...)` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Post author, Group admin, Admin, Super Admin | `auth.uid() = created_by` OR group admin flag OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| DELETE | Post author, Group admin, Admin, Super Admin | Same as UPDATE | Student, Alumni | NOT_TESTED_STATIC_ONLY |

### 3.12 group_comments

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Group members, Admin, Super Admin | Same as group_members | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Group members | `auth.uid() IN (SELECT user_id FROM group_members WHERE group_id = ...)` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Comment author, Group admin, Admin, Super Admin | `auth.uid() = created_by` OR group admin flag OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| DELETE | Comment author, Group admin, Admin, Super Admin | Same as UPDATE | Student, Alumni | NOT_TESTED_STATIC_ONLY |

### 3.13 group_polls / group_poll_votes

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Group members, Admin, Super Admin | Same as group_members | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Group members (poll creator for polls, self for votes) | `auth.uid() = created_by` (poll) OR `auth.uid() = user_id` (vote) | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Poll creator, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Alumni | NOT_TESTED_STATIC_ONLY |
| DELETE | Poll creator, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Alumni | NOT_TESTED_STATIC_ONLY |

### 3.14 group_resources

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Group members, Admin, Super Admin | Same as group_members | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| INSERT | Group members | `auth.uid() IN (SELECT user_id FROM group_members WHERE group_id = ...)` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| UPDATE | Resource uploader, Group admin, Admin, Super Admin | `auth.uid() = created_by` OR group admin flag OR `is_admin = true` | Student, Alumni | NOT_TESTED_STATIC_ONLY |
| DELETE | Resource uploader, Group admin, Admin, Super Admin | Same as UPDATE | Student, Alumni | NOT_TESTED_STATIC_ONLY |

### 3.15 mentorship tables (mentors, mentorship_requests, mentorship_relationships, sessions, sessions_history)

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Self (mentor or mentee), Admin, Super Admin | `auth.uid() = mentor_id` OR `auth.uid() = mentee_id` OR `is_admin = true` | Alumni (mentor), Student | NOT_TESTED_STATIC_ONLY |
| INSERT | Self (approved alumni for mentor profile), Self (approved student/alumni for request) | `approval_status = 'approved'` AND role check | Alumni, Student | NOT_TESTED_STATIC_ONLY |
| UPDATE | Self, Admin, Super Admin | `auth.uid() = mentor_id` OR `auth.uid() = mentee_id` OR `is_admin = true` | Alumni, Student | NOT_TESTED_STATIC_ONLY |
| DELETE | Admin, Super Admin | `is_admin = true` | Admin | NOT_TESTED_STATIC_ONLY |

**Note:** `sessions_history` RLS was not verified during static discovery (finding L12).

### 3.16 messages / conversations / conversation_participants

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Conversation participants, Admin, Super Admin | `auth.uid() IN (SELECT user_id FROM conversation_participants WHERE conversation_id = ...)` OR `is_admin = true` | All messaging personas | NOT_TESTED_STATIC_ONLY |
| INSERT | Conversation participants | `auth.uid() IN (SELECT user_id FROM conversation_participants WHERE conversation_id = ...)` | All messaging personas | NOT_TESTED_STATIC_ONLY |
| UPDATE | Message sender, Admin, Super Admin | `auth.uid() = sender_id` OR `is_admin = true` | All messaging personas | NOT_TESTED_STATIC_ONLY |
| DELETE | Message sender, Admin, Super Admin | `auth.uid() = sender_id` OR `is_admin = true` | All messaging personas | NOT_TESTED_STATIC_ONLY |

### 3.17 notifications

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Self, Admin, Super Admin | `auth.uid() = user_id` OR `is_admin = true` | All | NOT_TESTED_STATIC_ONLY |
| INSERT | System, Admin, Super Admin | Trigger or `is_admin = true` | — | NOT_TESTED_STATIC_ONLY |
| UPDATE | Self, Admin, Super Admin | `auth.uid() = user_id` OR `is_admin = true` | All | NOT_TESTED_STATIC_ONLY |
| DELETE | Self, Admin, Super Admin | `auth.uid() = user_id` OR `is_admin = true` | All | NOT_TESTED_STATIC_ONLY |

### 3.18 companies

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Public read + Owner + Admin + Super Admin | Public OR `auth.uid() = created_by` OR `is_admin = true` | Employer, Admin | NOT_TESTED_STATIC_ONLY |
| INSERT | Employer, Admin, Super Admin | `role IN ('employer', 'admin', 'super_admin')` AND `approval_status = 'approved'` | Employer | NOT_TESTED_STATIC_ONLY |
| UPDATE | Owner, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Employer | NOT_TESTED_STATIC_ONLY |
| DELETE | Owner, Admin, Super Admin | `auth.uid() = created_by` OR `is_admin = true` | Employer | NOT_TESTED_STATIC_ONLY |

### 3.19 news

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | All approved users | `status = 'published'` OR `is_admin = true` | All | NOT_TESTED_STATIC_ONLY |
| INSERT | Admin, Super Admin | `role IN ('admin', 'super_admin')` | Admin | NOT_TESTED_STATIC_ONLY |
| UPDATE | Admin, Super Admin | `role IN ('admin', 'super_admin')` | Admin | NOT_TESTED_STATIC_ONLY |
| DELETE | Admin, Super Admin | `role IN ('admin', 'super_admin')` | Admin | NOT_TESTED_STATIC_ONLY |

### 3.20 activity_logs / admin_actions

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Admin, Super Admin | `is_admin = true` | Admin | NOT_TESTED_STATIC_ONLY |
| INSERT | System, Admin, Super Admin | Trigger or `is_admin = true` | — | NOT_TESTED_STATIC_ONLY |
| UPDATE | — | Immutable | — | NOT_TESTED_STATIC_ONLY |
| DELETE | — | Immutable | — | NOT_TESTED_STATIC_ONLY |

### 3.21 user_feedback

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Self, Super Admin | `auth.uid() = user_id` OR `role = 'super_admin'` | Super Admin | NOT_TESTED_STATIC_ONLY |
| INSERT | Self (any authenticated user) | `auth.uid() = user_id` | All | NOT_TESTED_STATIC_ONLY |
| UPDATE | Super Admin | `role = 'super_admin'` | Super Admin | NOT_TESTED_STATIC_ONLY |
| DELETE | Super Admin | `role = 'super_admin'` | Super Admin | NOT_TESTED_STATIC_ONLY |

### 3.22 app_settings (if table exists)

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Super Admin | `role = 'super_admin'` | Super Admin | NOT_TESTED_STATIC_ONLY |
| INSERT | Super Admin | `role = 'super_admin'` | Super Admin | NOT_TESTED_STATIC_ONLY |
| UPDATE | Super Admin | `role = 'super_admin'` | Super Admin | NOT_TESTED_STATIC_ONLY |
| DELETE | Super Admin | `role = 'super_admin'` | Super Admin | NOT_TESTED_STATIC_ONLY |

**Note:** `AppSettings.js` is orphaned; this table may not be actively used.

### 3.23 csv_import_history

| Operation | Allowed | Required Rule | Test Account | Status |
|-----------|---------|-------------|--------------|--------|
| SELECT | Admin, Super Admin | `is_admin = true` | Admin | NOT_TESTED_STATIC_ONLY |
| INSERT | Admin, Super Admin | `is_admin = true` | Admin | NOT_TESTED_STATIC_ONLY |
| UPDATE | — | Immutable log | — | NOT_TESTED_STATIC_ONLY |
| DELETE | — | Immutable log | — | NOT_TESTED_STATIC_ONLY |

---

## 4. RPC Security Checks Required Later

List all admin/mentor/payment-like/user-status RPCs discovered from reports/code.

| RPC Name | Expected Server-Side Role Check | Caller Roles Allowed | Caller Roles Forbidden | Audit Log Expectation | Live Verification Method |
|----------|--------------------------------|---------------------|----------------------|----------------------|-------------------------|
| `admin_update_profile_approval` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | Student, Alumni, Employer, Mentor, Pending, Rejected | Yes — write to `admin_actions` | Approve/reject a test pending user; verify status changes and audit log entry |
| `admin_set_user_role` | `role IN ('admin', 'super_admin')` + last-super-admin guard | Admin, Super Admin | Student, Alumni, Employer, Mentor | Yes — write to `admin_actions` | Attempt to demote last super_admin; verify blocked by backend. Change non-super role; verify success |
| `admin_toggle_active` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | Yes — write to `admin_actions` | Block/unblock test user; verify `is_active` flips and audit log entry |
| `admin_soft_delete_user` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | Yes — write to `admin_actions` | Soft-delete test user; verify `is_deleted = true` and audit log entry |
| `admin_restore_user` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | Yes — write to `admin_actions` | Restore soft-deleted test user; verify `is_deleted = false` and audit log entry |
| `admin_purge_user_data` | `role = 'super_admin'` | Super Admin | Admin, Student, Alumni, Employer, Mentor | Yes — write to `admin_actions` | Attempt purge as admin (should fail). Attempt purge as super_admin (should succeed). Verify data removal |
| `admin_delete_user_rpc` | `role = 'super_admin'` | Super Admin | Admin, Student, Alumni, Employer, Mentor | Yes — write to `admin_actions` | Attempt auth delete as admin (should fail). Attempt as super_admin (should succeed). Verify auth account removed |
| `admin_update_mentor_status` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | Student, Alumni, Employer, Mentor | Yes — write to `admin_actions` | Approve/reject test mentor application; verify `mentors.status` changes and audit log entry |
| `create_or_update_mentor_profile` | Self (approved alumni only) | Approved Alumni | Student, Employer, Pending, Rejected | No explicit audit observed | Create mentor profile as alumni; verify success. Attempt as student; verify blocked |
| `mentorship_request_create` | Self (approved student/alumni, not self) | Approved Student, Approved Alumni | Employer, Pending, Rejected, Self | No explicit audit observed | Request mentorship as student; verify success. Attempt self-request; verify blocked by backend |
| `approve_job` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | Yes | Approve pending job as admin; verify success. Attempt as alumni; verify blocked |
| `admin_review_group` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | Yes | Approve/reject group as admin; verify success. Attempt as alumni; verify blocked |
| `admin_set_job_approval` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | Yes | Approve/reject job as admin; verify success |
| `admin_get_event_feedback_csv` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | Yes | Export event feedback as admin; verify CSV generated. Attempt as alumni; verify blocked |
| `get_admin_dashboard_metrics` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch metrics as admin; verify success. Attempt as alumni; verify blocked |
| `get_user_analytics` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch analytics as admin; verify success |
| `get_alumni_approved_count` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch count as admin; verify success |
| `get_recent_activity` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch activity as admin; verify success |
| `admin_list_profiles_for_approval` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch approval grid as admin; verify success |
| `admin_count_profiles_for_approval` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch approval counts as admin; verify success |
| `admin_list_users_with_last_login` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch last login grid as admin; verify success |
| `get_table_columns` | `role IN ('admin', 'super_admin')` | Admin, Super Admin | All non-admin | No explicit audit observed | Fetch columns as admin; verify success |
| `create_app_settings_table` | `role = 'super_admin'` (verify) | Super Admin (expected) | Admin, all others | No explicit audit observed | Verify RPC is restricted to super_admin only |

---

## 5. Storage Security Checks Required Later

Cover all discovered Supabase Storage buckets.

| Bucket | Who Can Upload | Who Can View | Ownership Boundary | Signed URL Expectation | Forbidden Access Test |
|--------|---------------|--------------|-------------------|----------------------|----------------------|
| `avatars` | Self (authenticated) | Public (for directory), Self | `auth.uid()` matches user_id in path | No — public URL | Rejected user tries to upload avatar; pending user tries to upload avatar |
| `resumes` | Self (Student, Alumni, Employer) | Self, Job owner (for applications) | `auth.uid()` matches applicant_id | Yes — signed URL for downloads | Employer tries to download resume for unrelated application; student tries to access another student's resume |
| `job-attachments` | Job owner (Alumni, Employer, Admin) | Public (for job detail), Job owner | `auth.uid()` matches job.created_by | No — public URL for listings | Pending user tries to upload job attachment; rejected user tries to view attachment |
| `event-images` | Event creator (Alumni, Admin) | Public (for event detail) | `auth.uid()` matches event.created_by | No — public URL | Pending user tries to upload event image; rejected user tries to view |
| `group-resources` | Group members | Group members | `auth.uid()` matches uploader AND group member | Yes — signed URL | Employer tries to upload to group resource; non-member tries to download |
| `chat-attachments` | Conversation participants | Conversation participants | `auth.uid()` in conversation_participants | Yes — signed URL | Non-participant tries to upload/download chat attachment |
| `company-logos` | Company owner (Employer, Admin) | Public (for company profile) | `auth.uid()` matches company.created_by | No — public URL | Alumni tries to upload company logo; rejected user tries to view |
| `feedback-images` | Self (any authenticated) | Super Admin (for feedback reports) | `auth.uid()` matches feedback submitter | Yes — signed URL | Admin tries to view feedback image; non-owner tries to access |
| `offer-letters` | Sender (Employer, Admin) | Recipient (Student, Alumni) | `auth.uid()` matches sender or recipient | Yes — signed URL | Non-recipient tries to access offer letter; non-sender tries to upload |
| `csv_files` | Admin, Super Admin | Admin, Super Admin | `auth.uid()` matches admin user | Yes — signed URL | Alumni tries to upload CSV; pending user tries to access |

---

## 6. Cross-Role Abuse Tests To Run Later

### 6.1 Direct URL Bypass Attempts

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T1 | Unauthenticated visitor | Navigate directly to `/dashboard` | Redirect to `/login` |
| T2 | Unauthenticated visitor | Navigate directly to `/admin/users` | Redirect to `/login` |
| T3 | Unauthenticated visitor | Navigate directly to `/jobs/post` | Redirect to `/login` |
| T4 | Unauthenticated visitor | Navigate directly to `/mentorship` | Redirect to `/login` |
| T5 | Unauthenticated visitor | Navigate directly to `/groups/123` | Redirect to `/login` |

### 6.2 Pending User Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T6 | Pending user | Attempt to post job via direct Supabase call to `jobs` table | Blocked by RLS (pending not allowed) |
| T7 | Pending user | Attempt to create event via direct Supabase call | Blocked by RLS (pending not allowed) |
| T8 | Pending user | Attempt to apply to job via direct Supabase call to `job_applications` | Blocked by RLS (pending not allowed) |
| T9 | Pending user | Attempt to join group via direct Supabase call | Blocked by RLS (pending not allowed) |
| T10 | Pending user | Attempt to send message via direct Supabase call | Blocked by RLS (pending not allowed) |
| T11 | Pending user | Attempt to call `admin_update_profile_approval` RPC | Blocked by RPC role check |
| T12 | Pending user | Attempt to call `mentorship_request_create` RPC | Blocked by RPC role/approval check |

### 6.3 Rejected User Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T13 | Rejected user | Attempt to view dashboard after login | Redirect to `/rejection` |
| T14 | Rejected user | Attempt direct Supabase SELECT on `profiles` for other users | Blocked by RLS (rejected not allowed) |
| T15 | Rejected user | Attempt to call any authenticated RPC | Blocked by RPC rejection check |
| T16 | Rejected user | Attempt to upload avatar to `avatars` bucket | Blocked by RLS/storage policy |

### 6.4 Student Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T17 | Student | Attempt to post job (direct Supabase INSERT to `jobs`) | Blocked by RLS (student not allowed) |
| T18 | Student | Attempt to view `/jobs/applications` (employer-only route) | Redirected by frontend; backend blocks if bypassed |
| T19 | Student | Attempt to access `/admin/*` routes | Redirected by frontend; backend blocks if bypassed |
| T20 | Student | Attempt to view another student's private profile fields | Blocked by RLS (only public fields visible) |
| T21 | Student | Attempt to call `admin_update_profile_approval` RPC | Blocked by RPC role check |
| T22 | Student | Attempt to become mentor via `create_or_update_mentor_profile` | Blocked by RPC (alumni-only) |

### 6.5 Alumni Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T23 | Alumni | Attempt to view job applications for jobs they did NOT post | Blocked by RLS (only own job applications visible) |
| T24 | Alumni | Attempt to edit another alumni's job posting | Blocked by RLS (only own jobs updatable) |
| T25 | Alumni | Attempt to view employer-only company data | Blocked by RLS |
| T26 | Alumni | Attempt to access `/admin/*` routes | Redirected by frontend; backend blocks if bypassed |
| T27 | Alumni | Attempt to call `admin_update_profile_approval` RPC | Blocked by RPC role check |

### 6.6 Employer Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T28 | Employer | Attempt to access `/directory` | Redirected by frontend; backend blocks if bypassed |
| T29 | Employer | Attempt to access `/groups` | Redirected by frontend; backend blocks if bypassed |
| T30 | Employer | Attempt to access `/mentorship` | Redirected by frontend; backend blocks if bypassed |
| T31 | Employer | Attempt to join group via direct Supabase call | Blocked by RLS (employer not allowed) |
| T32 | Employer | Attempt to request mentorship via direct Supabase call | Blocked by RLS (employer not allowed) |
| T33 | Employer | Attempt to view alumni private contact info | Blocked by RLS (only public fields) |
| T34 | Employer | Attempt to access `/admin/*` routes | Redirected by frontend; backend blocks if bypassed |
| T35 | Employer | Attempt to call `admin_update_profile_approval` RPC | Blocked by RPC role check |

### 6.7 Mentor Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T36 | Mentor | Attempt to view mentorship sessions they are NOT part of | Blocked by RLS (only own sessions) |
| T37 | Mentor | Attempt to view unrelated mentee's private profile | Blocked by RLS (only public directory fields) |
| T38 | Mentor | Attempt to access `/admin/*` routes | Redirected by frontend; backend blocks if bypassed |
| T39 | Mentor | Attempt to call `admin_update_mentor_status` RPC | Blocked by RPC role check |

### 6.8 Admin Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T40 | Admin | Attempt to access `/admin/feedback` (super-admin-only) | Redirected by frontend; backend blocks if bypassed |
| T41 | Admin | Attempt to call `admin_purge_user_data` RPC | Blocked by RPC (super_admin only) |
| T42 | Admin | Attempt to call `admin_delete_user_rpc` | Blocked by RPC (super_admin only) |
| T43 | Admin | Attempt to view feedback report data directly from `user_feedback` table | Blocked by RLS (super_admin only) |
| T44 | Admin | Attempt to demote last super_admin via `admin_set_user_role` | Blocked by RPC last-super-admin guard |
| T45 | Admin | Attempt to self-purge or self-delete | Blocked by frontend and backend |

### 6.9 Super Admin Abuse Tests

| Test | Actor | Action | Expected Result |
|------|-------|--------|-----------------|
| T46 | Super Admin | Attempt to self-purge own data | Blocked by frontend (self-disabled); verify backend also blocks |
| T47 | Super Admin | Attempt to self-delete auth account | Blocked by frontend (self-disabled); verify backend also blocks |
| T48 | Super Admin | Attempt to demote self if last super_admin | Blocked by RPC last-super-admin guard |
| T49 | Super Admin | Attempt to access production secrets or env values via admin UI | No such UI exposed; verify no data leak |

---

## 7. Live Test Account Requirements

All accounts must use safe synthetic test emails (e.g., `fc.test+*@example.com`) and must NOT use real AMET/client data.

| Account ID | Role | Approval Status | Special Flags | Purpose | Password Strategy |
|-----------|------|-----------------|---------------|---------|-------------------|
| `test-visitor-01` | — | — | No session | Baseline unauthenticated access | N/A |
| `test-pending-student-01` | `student` | `pending` | — | Pending user read-only gating | Unique per account |
| `test-pending-alumni-01` | `alumni` | `pending` | — | Pending user read-only gating | Unique per account |
| `test-pending-employer-01` | `employer` | `pending` | — | Pending user read-only gating | Unique per account |
| `test-rejected-student-01` | `student` | `rejected` | — | Rejected user lockdown | Unique per account |
| `test-rejected-alumni-01` | `alumni` | `rejected` | — | Rejected user lockdown | Unique per account |
| `test-approved-student-01` | `student` | `approved` | — | Student full access | Unique per account |
| `test-approved-student-02` | `student` | `approved` | — | Second student for messaging/connections | Unique per account |
| `test-approved-alumni-01` | `alumni` | `approved` | — | Alumni full access + job posting | Unique per account |
| `test-approved-alumni-02` | `alumni` | `approved` | — | Second alumni for connections/directory | Unique per account |
| `test-approved-employer-01` | `employer` | `approved` | — | Employer full access | Unique per account |
| `test-approved-mentor-01` | `alumni` | `approved` | Mentor profile approved | Mentor persona | Unique per account |
| `test-admin-01` | `admin` | `approved` | — | Admin console testing | Unique per account |
| `test-superadmin-01` | `super_admin` | `approved` | — | Super admin exclusive testing | Unique per account |
| `test-superadmin-02` | `super_admin` | `approved` | — | Second super admin for revoke test | Unique per account |

---

## 8. Live RLS Test Data Requirements

All mock data must be synthetic and safe. No real PII, no real company names, no real client data.

| Data Type | Quantity | Purpose | Creator Account |
|-----------|----------|---------|-----------------|
| Profiles (users) | 15+ accounts (see Section 7) | All personas | Admin / Super Admin (manual or seed) |
| Jobs (pending) | 3-5 | Employer job posting + admin moderation | `test-approved-employer-01`, `test-approved-alumni-01` |
| Jobs (approved) | 5-10 | Job browsing, application flow | `test-approved-employer-01`, `test-approved-alumni-01` |
| Job applications | 5-10 | Application tracking, resume upload | `test-approved-student-01`, `test-approved-alumni-02` |
| Events (pending) | 2-3 | Admin event moderation | `test-approved-alumni-01` |
| Events (approved) | 3-5 | RSVP, feedback submission | `test-approved-alumni-01` |
| Event RSVPs | 10+ | Attendance verification | All approved accounts |
| Event feedback entries | 5-10 | Feedback report testing | All approved accounts |
| Groups (pending) | 2-3 | Admin group moderation | `test-approved-alumni-01` |
| Groups (approved) | 3-5 | Group membership, posts, resources | `test-approved-alumni-01` |
| Group members | 10+ | Group access control | All approved accounts |
| Group posts | 10+ | Post CRUD, moderation | Group members |
| Group comments | 10+ | Comment threading | Group members |
| Group resources (files) | 5-10 | Storage access control | Group members |
| Mentorship requests (pending) | 3-5 | Admin mentor approval | `test-approved-student-01` |
| Mentorship relationships (active) | 2-3 | Mentor/mentee session flow | `test-approved-mentor-01`, `test-approved-student-01` |
| Mentorship sessions | 5-10 | Calendar, history | Mentor/mentee pairs |
| Messages / conversations | 10+ | DM access control | All approved accounts |
| Notifications | 20+ | Notification page testing | System-generated |
| News articles (draft) | 2-3 | Admin news workflow | `test-admin-01` |
| News articles (published) | 3-5 | News feed testing | `test-admin-01` |
| Company profiles | 2-3 | Employer company page | `test-approved-employer-01` |
| Activity logs / admin_actions | 20+ | Audit trail verification | Admin actions |
| User feedback entries | 5-10 | Super admin feedback report | `test-approved-student-01`, `test-approved-alumni-01` |
| Email templates | 3-5 | Template management | `test-admin-01` |
| CSV test files | 2-3 | Import validation | Synthetic CSV data |

---

## 9. Verdict

**Status:** `STATIC_SECURITY_REGRESSION_PLAN_COMPLETE_LIVE_RLS_TESTS_NOT_RUN`

This document represents the complete security regression design. No live testing has been performed. All RLS, RPC, storage, and cross-role abuse tests are documented but marked as `NOT_TESTED_STATIC_ONLY`.

**Next step:** Obtain explicit approval for live UAT (see `LIVE_UAT_READINESS_AND_APPROVAL_GATE.md`).

---

*End of Cross-Role RLS / Security Regression Plan*
