# Autopilot Module Status Scan

**Date:** 2026-07-20
**DB:** postgresql://postgres:postgres@127.0.0.1:54322/postgres
**Features dir:** apps/web/src/features

| Module | Status | Route File | Tables (missing) | RPCs (missing) | Backend % |
|---|---|---|---|---|---|
| admin_console | partial | ❌ | 10/10 (-) | 14/14 (-) | 100% |
| alumni_giving | partial | ❌ | 6/6 (-) | 8/8 (-) | 100% |
| companies | partial | ❌ | 1/1 (-) | 0/1 (ensure_employer_company) | 50% |
| directory | partial | ❌ | 3/3 (-) | 0/5 (search_alumni, get_profile_by_id, toggle_profile_bookmark, get_profile_bookmarks, is_profile_bookmarked) | 38% |
| events | partial | apps/web/src/routes/EventsRoutes.jsx | 7/7 (-) | 1/10 (update_event_safe, delete_event_safe, get_event_attendance_counts, admin_approve_event, admin_reject_event, admin_get_event_feedback_csv, admin_delete_event, confirm_event_payment, can_submit_event_feedback) | 47% |
| groups | partial | apps/web/src/routes/GroupsRoutes.jsx | 12/14 (group_post_reports, group_audit_log) | 1/13 (list_groups_for_current_user, join_group, leave_group, invite_member_by_email, approve_group_member, reject_group_member, set_member_role, remove_member, approve_group, reject_group, archive_group, delete_group_secure) | 48% |
| jobs | partial | apps/web/src/routes/JobsRoutes.jsx | 3/3 (-) | 1/3 (get_jobs, apply_to_job) | 67% |
| mentorship | partial | ❌ | 3/3 (-) | 3/3 (-) | 100% |
| messaging | implemented | apps/web/src/routes/MessagingRoutes.jsx | 5/5 (-) | 5/5 (-) | 100% |
| news | partial | ❌ | 4/4 (-) | 7/7 (-) | 100% |
| notifications | partial | ❌ | 4/4 (-) | 6/6 (-) | 100% |
| outcome_evidence | partial | ❌ | 8/8 (-) | 2/2 (-) | 100% |
| placement | implemented | apps/web/src/routes/PlacementRoutes.jsx | 8/8 (-) | 13/13 (-) | 100% |
| privacy_center | partial | ❌ | 10/10 (-) | 8/8 (-) | 100% |
| profile | partial | apps/web/src/routes/ProfileRoutes.jsx | 6/8 (profile_approval_log, mentor_profiles) | 5/5 (-) | 85% |
| support | implemented | apps/web/src/routes/SupportRoutes.jsx | 6/6 (-) | 9/9 (-) | 100% |
