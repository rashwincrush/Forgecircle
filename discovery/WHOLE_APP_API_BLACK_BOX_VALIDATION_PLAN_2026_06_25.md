# Whole-App API Black-Box Validation Plan

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  

---

## Policy

- **Black-box only:** Tests use the app-facing Supabase JS client (`@supabase/supabase-js`) with anon key and authenticated sessions.
- **No direct SQL or MCP assertions** for product behavior proof.
- **RPC + table APIs only** are exercised.
- **Credentials come from environment** (`REACT_APP_SUPABASE_URL`, `REACT_APP_SUPABASE_ANON_KEY`, `CANONICAL_TEST_PASSWORD`).
- **Canonical accounts** are used for all roles.
- **Global setup** seeds canonical accounts via `scripts/seed-local-canonical-accounts.js`.

## Roles Under Test

| Role | Canonical Account | What We Validate |
|------|-------------------|------------------|
| super_admin | `ashwinproject2024@gmail.com` | Admin RPCs, role checks, full access |
| admin | `rashwin.kumar0120@gmail.com` | Admin RPCs (except `/admin/support`), role checks |
| placement_officer | `placement.officer@forgecircle.in` | Placement RPCs and role checks |
| student | `forgeashtech@gmail.com` | Student-scoped access, negative tests |
| alumni | `forgeash320@gmail.com` | Alumni-scoped access |
| employer | `forgeash83@gmail.com` | Employer-scoped access, negative tests |
| alumniPending | `alumni.pending@forgecircle.in` | Pending-state limits |
| alumniRejected | `alumni.rejected@forgecircle.in` | Rejected-state blocks |

## Modules and RPCs to Validate

### 1. Auth / Session / Role Check

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `fc_is_admin` | admin, super_admin | true |
| `fc_is_super_admin` | super_admin | true |
| `fc_is_placement_officer` | placement_officer | true |
| `fc_is_placement_admin` | admin, super_admin | true |
| `fc_is_placement_staff` | admin, super_admin, placement_officer | true |
| `get_current_user_flags` | all authenticated | returns user flags |

### 2. Placement

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `get_placement_drive_summary` | placement_officer, admin, super_admin | allowed |
| `create_placement_offer` | placement_officer, admin, super_admin | allowed (may fail with bad data) |
| `update_application_pipeline_status` | placement_officer, admin, super_admin | allowed |
| `schedule_interview` | placement_officer, admin, super_admin | allowed |
| `record_interview_feedback` | placement_officer, admin, super_admin | allowed |
| `check_student_eligibility` | placement_officer, admin, super_admin | allowed |
| `manual_eligibility_override` | placement_officer, admin, super_admin | allowed |
| `get_drive_applicants` | placement_officer, admin, super_admin | allowed |
| `get_eligible_students_for_drive` | placement_officer, admin, super_admin | allowed |
| `respond_to_placement_offer` | student/alumni (recipient) | allowed for offer recipient |
| `withdraw_placement_offer` | placement_officer, admin, super_admin | allowed |
| `get_department_placement_report` | placement_officer, admin, super_admin | allowed |
| `get_batch_placement_report` | placement_officer, admin, super_admin | allowed |
| `get_company_hiring_report` | placement_officer, admin, super_admin | allowed |

### 3. Jobs

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `get_jobs_public_v5` | all (public) | allowed |
| `get_job_details` | all (public) | allowed |
| `get_my_expired_jobs` | employer | allowed |
| `get_expired_jobs_admin` | admin, super_admin | allowed |
| `get_offer_letter_for_applicant` | applicant/employer | allowed |
| `respond_to_offer` | applicant/employer | allowed |

### 4. Mentorship

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `mentorship_request_create` | student, alumni | allowed |
| `mentorship_request_respond_v2` | mentor | allowed |
| `mentorship_request_cancel` | requester | allowed |
| `mentorship_relationship_end` | either party | allowed |
| `mentorship_open_chat` | mentor/mentee | allowed |
| `schedule_mentorship_video_session` | mentor/mentee | allowed |
| `cancel_mentorship_session` | mentor/mentee | allowed |
| `mentorship_toggle_availability` | mentor | allowed |
| `admin_force_mentor_unavailable` | admin, super_admin | allowed |

### 5. Groups

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `create_group_and_add_admin` | alumni, admin, super_admin | allowed |
| `list_groups_for_current_user` | student, alumni, admin, super_admin | allowed |
| `join_group` | student, alumni, admin, super_admin | allowed |
| `leave_group_rpc` | member | allowed |
| `archive_group` | admin/owner | allowed |
| `invite_member_by_email` | admin/owner | allowed |
| `approve_group_member` | admin/owner | allowed |
| `reject_group_member` | admin/owner | allowed |
| `set_member_role_rpc` | admin/owner | allowed |
| `remove_member_rpc` | admin/owner | allowed |
| `delete_group_rpc` | admin/owner | allowed |

### 6. Alumni Giving / Campaigns

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `list_active_alumni_giving_items_with_stats` | alumni, admin, super_admin | allowed |
| `submit_alumni_giving_contribution` | alumni, admin, super_admin | allowed |
| `get_alumni_giving_admin_queue` | admin, super_admin | allowed |
| `verify_alumni_giving_contribution` | admin, super_admin | allowed |
| `confirm_alumni_giving_contribution` | admin, super_admin | allowed |
| `create_alumni_giving_item` | admin, super_admin | allowed |
| `review_campaign` | admin, super_admin | allowed |
| `submit_campaign_contribution` | alumni, admin, super_admin | allowed |

### 7. Support / Help & Feedback

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `create_support_ticket` | all authenticated | allowed |
| `list_my_support_tickets` | all authenticated | allowed |
| `admin_list_support_tickets` | admin, super_admin | allowed |
| `admin_update_support_ticket_status` | admin, super_admin | allowed |
| `admin_assign_support_ticket` | admin, super_admin | allowed |

### 8. Admin / User Management

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `admin_list_profiles_for_approval` | admin, super_admin | allowed |
| `admin_count_profiles_for_approval` | admin, super_admin | allowed |
| `admin_update_profile_approval` | admin, super_admin | allowed |
| `admin_list_users_with_last_login` | admin, super_admin | allowed |
| `admin_toggle_active` | admin, super_admin | allowed |
| `admin_soft_delete_user` | admin, super_admin | allowed |
| `admin_purge_user_data` | admin, super_admin | allowed |
| `admin_delete_user_rpc` | admin, super_admin | allowed |

### 9. Notifications

| RPC | Allowed Roles | Expected Result |
|-----|---------------|-----------------|
| `mark_notification_read` | all authenticated | allowed |
| `mark_all_notifications_read` | all authenticated | allowed |
| `get_admin_dashboard_metrics` | admin, super_admin | allowed |
| `get_admin_registration_chart` | admin, super_admin | allowed |

## Negative Test Matrix

| RPC | Attempted By | Expected Error |
|-----|--------------|----------------|
| `fc_is_admin` | student, alumni, employer | false (no error) |
| `fc_is_super_admin` | admin, student, alumni, employer | false (no error) |
| `fc_is_placement_staff` | student, alumni, employer | false (no error) |
| `get_placement_drive_summary` | student, alumni, employer | auth/permission error |
| `create_placement_offer` | student, alumni, employer | auth/permission error |
| `admin_list_profiles_for_approval` | student, alumni, employer | auth/permission error |
| `admin_update_support_ticket_status` | student, alumni, employer | auth/permission error |
| `mentorship_request_create` | employer | blocked by role (no permission) |
| `create_group_and_add_admin` | employer | blocked by role |
| `list_active_alumni_giving_items_with_stats` | student, employer | blocked by role |
| `submit_alumni_giving_contribution` | student, employer | blocked by role |

## Feature Flag Tests

| Flag | Method | Expected |
|------|--------|----------|
| `placements_enabled` | `feature_flags` table read | true |
| `jobs_enabled` | `feature_flags` table read | true |
| `events_enabled` | `feature_flags` table read | true |
| `mentorship_enabled` | `feature_flags` table read | true |
| `groups_enabled` | `feature_flags` table read | true |
| `directory_enabled` | `feature_flags` table read | true |
| `news_enabled` | `feature_flags` table read | true |
| `messaging_enabled` | `feature_flags` table read | true |
| `admin_console_enabled` | `feature_flags` table read | depends on tenant plan |
| `alumni_giving_enabled` | `feature_flags` table read | depends on tenant plan |

## Out-of-Scope (for this phase)

- Edge functions (`generate-2fa-secret`, `find-mentor-match`, `tone-rewrite`, `check-job-fit`, `smart-digest-summary`, `send-templated-email`) — these require additional deployment/provider keys and are tracked separately.
- File upload/download paths (avatars, resumes, offer-letters) — UI/UX audit tracks these.
- Full data mutations with cleanup (creating then deleting records) — limited to avoid data pollution.

## Test File

- `frontend/tests/e2e/whole-app-api-black-box-validation.spec.ts`

## Execution

```bash
cd frontend
npx playwright test tests/e2e/whole-app-api-black-box-validation.spec.ts
```

---

**Evidence source:** App-facing Supabase RPCs and table reads. No MCP SQL used as product proof.
