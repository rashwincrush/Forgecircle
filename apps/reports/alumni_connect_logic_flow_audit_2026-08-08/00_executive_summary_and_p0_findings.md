# Alumni Connect Logic-Flow Forensic Audit — Executive Summary

**Date:** 2026-08-08  
**Scope:** Alumni Directory, Events, Groups, Jobs, Reporting/Moderation  
**Method:** Direct DB inspection (`information_schema`, `pg_proc`, `pg_policies`, `pg_views`), code review of key components/RPCs, and RLS analysis. No subagents were used for this phase because the session subagent limit was reached.

---

## 1. Bottom Line

Several of the flows the user asked about are **partially implemented but are currently non-functional or have serious authorization/visibility leaks**. The most urgent issues are not missing features; they are broken canonicalization regressions where backend RPCs reference a `profiles.role` column that was dropped during the V1 role canonicalization, causing runtime errors for core write paths.

The second class of issues is the **absence of a student-visibility model**: there is no `open_for_students`, `allow_students`, or equivalent audience field on events, groups, or jobs. The visibility controls that do exist (`events.is_public`, `groups.visibility`, `jobs.placement_visibility`) do not distinguish students from alumni/employers and are not enforced in RLS, making them bypassable.

## 2. P0 Findings (BROKEN — fix before any feature work)

### P0.1 `create_event_safe` and `update_event_safe` reference non-existent `profiles.role`
- `public.create_event_safe` and `public.update_event_safe` execute:
  ```sql
  SELECT role INTO v_caller_role
  FROM profiles
  WHERE id = v_caller_id AND tenant_id = current_tenant_id();
  ```
- `public.profiles` has no `role` column (only `primary_role`, `approval_status`, `is_approved`, etc.).
- **Impact:** Any call to create or edit an event will error at runtime. The event creation form (`CreateEvent.js`, `EditEvent.js`) calls these RPCs, so the Events feature is non-functional for all roles.

### P0.2 `create_group_and_add_admin` references non-existent `profiles.role`
- The group-creation RPC uses `app_role_of(v_user_id)` for permission, which is correct, but then runs:
  ```sql
  FOR v_admin IN SELECT id FROM profiles WHERE role IN ('admin','super_admin') ...
  ```
- Because the `SELECT` references `profiles.role`, the transaction aborts after the `groups` row is inserted.
- **Impact:** New group creation is broken.

### P0.3 `approve_group` and `reject_group` reference non-existent `profiles.role`
- Both admin actions read `SELECT role FROM profiles ...`.
- **Impact:** Group moderation/approval is broken.

### P0.4 Job creation is the only safe write path in this set
- `create_job_validated` uses `app_role_of` / `has_any_tenant_permission_for_user` and does not reference `profiles.role`.
- It is functional, but it has no student-visibility field and its feed view does not enforce approval filtering at the DB layer (see P1.4).

## 3. P1 Findings (Authorization / Visibility Leaks)

### P1.1 RLS on `events`, `groups`, `jobs`, `profiles` does not enforce approval/visibility state
- Generic policies of the form:
  ```sql
  SELECT: (is_service_role() OR EXISTS (SELECT 1 FROM tenant_memberships ...))
  ```
- **Result:** Any active tenant member can `SELECT` every row, including `pending`, `rejected`, and `is_public = false` events/groups/jobs. Front-end filters are advisory only.

### P1.2 Event listing view `v_events_with_end_at` has no visibility filter
- It returns every `events` row. Combined with the permissive RLS, unapproved or non-public events are exposed.

### P1.3 Job feed view `v_jobs_feed` has no approval/status filter
- It returns all jobs, including `draft`, `pending`, and `rejected`.
- `JobListingsPage.js` does client-side filtering, but the RLS/view do not protect the underlying data.

### P1.4 Directory card view `v_profiles_directory_card` does not require `approval_status = 'approved'`
- It filters `is_deleted = false AND show_in_directory = true` only.
- `public_profiles_view` does filter by `approval_status = 'approved'`, but the directory card view leaks unapproved profiles if it is used by the card grid.

## 4. P2 Feature Gaps (User-requested student-visibility / add-on model)

### P2.1 No "open for students" field on Events
- `events` table has `is_public` (boolean), `requires_approval` (boolean), `approval_status` (enum), but no `open_for_students`, `target_audience`, or `allowed_roles`.
- `CreateEvent.js` hardcodes `is_public: true` and does not persist the `requiresApproval` checkbox (`requires_approval` is left at DB default `true`).
- The form has a `requiresApproval` UI toggle that is effectively dead.

### P2.2 No "open for students" field on Groups
- `groups` table has `is_private`, `visibility`, `alumni_only`, `approval_status`, but no student-specific audience field.
- `CreateGroup.js` does not expose `visibility`, `is_private`, or `alumni_only` in the UI.
- `create_group_and_add_admin` hardcodes `alumni_only = false`.

### P2.3 No "open for students" field on Jobs
- `jobs` table has `placement_visibility` (default `'all'`) and `status`/`approval_status`, but no `open_for_students` or `target_audience`.
- `PostJob.js` does not expose such a field.

### P2.4 Reporting exists but is not a packaged "add-on"
- `reports` table, `create_report` RPC, `ReportModal.js`, and admin list/resolve are all implemented and feature-flagged (`content_reports_enabled`).
- However, `admin_resolve_report` records a `warning`/`blocked`/`dismissed` resolution but does **not** update `profiles.warned_until`, `profiles.is_active`, or `profiles.is_deleted`. Enforcement is decoupled or missing.
- Reporting covers `dm`, `group_post`, and `profile`, but not events or jobs.

## 5. What is Working

- **Profile data model / approval fields:** `profiles` has `approval_status`, `is_approved`, `rejected_by`, `rejection_date`, `rejection_reason`, `show_in_directory`, `privacy_level`.
- **Report creation & admin list/resolve RPCs:** functional, gated by feature flag.
- **Job creation `create_job_validated`:** functional and follows the permission model.
- **Group roles / moderation model:** `group_members` has `role` (`owner`/`admin`/`moderator`/`member`) and `status`, but the approval/creation RPCs that use them are broken.
- **Payment settings bridge:** events can be marked paid, `event_payment_settings` + `event_payment_records` support manual UTR-proof payments.

## 6. Recommended Immediate Actions

1. **Fix broken `profiles.role` references** in `create_event_safe`, `update_event_safe`, `approve_group`, `reject_group`, `create_group_and_add_admin` by switching to `app_role_of()` or `current_role_text()` and canonical permission checks (`has_tenant_permission`).
2. **Add RLS `USING` clauses** on `events`, `groups`, `jobs` that enforce:
   - tenant membership,
   - approval status (`approved` for non-admins),
   - visibility flags (`is_public = true` or `is_member_of_...` for groups, etc.).
3. **Add `open_for_students` (or `target_audience`) columns** to `events`, `groups`, and `jobs`, and wire them into creation forms, RPCs, and listing queries.
4. **Fix `v_events_with_end_at`, `v_jobs_feed`, and `v_profiles_directory_card`** to filter for approved/public/audience-appropriate rows.
5. **Connect `admin_resolve_report`** to actual moderation actions (`warned_until`, `is_active`, or a dedicated `user_moderation_state` table).
6. **Package reporting as an Alumni Connect add-on** by adding it to the `alumni_connect` feature catalog/package manifest with `feature_flags` and `feature_role_permissions` (and `excludedRoles` like placement_officer if appropriate).

## 7. Files Examined

- Frontend: `CreateEvent.js`, `EditEvent.js`, `EventsList.js`, `CreateGroup.js`, `PostJob.js`, `JobListingsPage.js`, `ReportModal.js`, `api/reports.js`, `DirectoryPage.jsx`
- RPCs: `create_event_safe`, `update_event_safe`, `approve_event`, `approve_group`, `reject_group`, `create_group_and_add_admin`, `create_job_validated`, `create_report`, `admin_list_reports`, `admin_resolve_report`
- Views: `v_events_with_end_at`, `v_jobs_feed`, `v_groups_for_list`, `v_profiles_directory_card`, `public_profiles_view`
- Tables: `events`, `groups`, `jobs`, `profiles`, `reports`, `event_payment_settings`, `event_payment_records`
- RLS: `pg_policies` for the above tables
