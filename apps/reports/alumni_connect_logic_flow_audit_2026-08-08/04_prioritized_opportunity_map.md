# 04 — Prioritized Opportunity Map

## How to Read This Map

- **P0** = fix immediately; the feature is broken for all users.
- **P1** = security/visibility leak or data-model inconsistency that can be exploited or cause drift.
- **P2** = the user-requested feature gaps (student visibility, approval gating, add-on packaging).
- **P3** = UX/refinement and latent improvements.

---

## P0 — Broken Core Write Paths

### P0.1 Fix `profiles.role` references in Events RPCs
- Affected: `public.create_event_safe`, `public.update_event_safe`.
- Switch auth check from `SELECT role FROM profiles` to `app_role_of(auth.uid())` or `has_tenant_permission(current_tenant_id(), 'events.create')`.
- Verify `EditEvent.js` also works after the fix.

### P0.2 Fix `profiles.role` references in Groups RPCs
- Affected: `public.create_group_and_add_admin`, `public.approve_group`, `public.reject_group`.
- Use `app_role_of()` and `can_manage_group()` / `has_tenant_permission('groups.manage')`.
- In `create_group_and_add_admin`, change the admin notification query from `WHERE role IN (...)` to `WHERE primary_role IN ('admin','super_admin')` or use a permissions-based lookup.

### P0.3 Validate the fix does not break `public_legacy` schema
- `public_legacy` has duplicate copies of the same RPCs. Decide if they are still needed; if so, apply the same role-reference fixes or drop them to avoid drift.

---

## P1 — Authorization & Visibility Leaks

### P1.1 Harden RLS `SELECT` policies
- `events_default_select`, `groups_default_select`, `jobs_default_select`, `profiles_default_select` currently return all rows for any active tenant member.
- Add visibility logic:
  - `events`: `is_published = true AND is_public = true AND approval_status = 'approved'` (or organizer/admin).
  - `groups`: `is_approved = true AND visibility = 'public'` (or member/admin).
  - `jobs`: `is_active = true AND is_approved = true AND status = 'active'` (or owner/admin).
  - `profiles`: respect `show_in_directory`, `approval_status = 'approved'`, `is_active = true`, `is_deleted = false`.

### P1.2 Fix listing views
- `v_events_with_end_at`: add `WHERE is_published = true AND is_public = true AND approval_status = 'approved'` (or user is organizer/admin).
- `v_jobs_feed`: add approval/status filter.
- `v_profiles_directory_card`: require `approval_status = 'approved'`.

### P1.3 Remove or consolidate redundant state fields
- `events` has `is_approved`, `approval_status`, `status`, `is_rejected`, `is_public`, `is_published`. Pick a single canonical state machine.
- `jobs` has `status`, `approval_status`, `is_approved`, `is_rejected`. Same consolidation needed.
- `groups` has `is_approved`, `approval_status`, `is_rejected`, `status`. Consolidate.

### P1.4 Reconcile `feature_role_permissions` for Alumni Connect
- From the previous conversation: 15 `placement_officer` rows remain for `alumni_connect` features. Either remove them or verify `can_access_feature` package exclusion is sufficient and add a migration to clean the stale rows.

---

## P2 — User-Requested Feature Gaps

### P2.1 Add `open_for_students` / `target_audience` model
- Add columns:
  - `events.open_for_students boolean default false`
  - `groups.open_for_students boolean default false`
  - `jobs.open_for_students boolean default false`
- Alternatively, add a single `target_audience` enum/text array column (`alumni`, `students`, `employers`) for future flexibility.
- Add form toggles in `CreateEvent.js`, `CreateGroup.js`, `PostJob.js`.
- Add validation in `create_event_safe`, `update_event_safe`, `create_group_and_add_admin`, `create_job_validated`.
- Add listing filters so students only see rows where `open_for_students = true` and `approval_status = 'approved'`.

### P2.2 Add explicit admin approval before public visibility
- Ensure `approval_status = 'pending'` for all non-admin creations.
- Add `reject_event` RPC (currently missing).
- Ensure listing views/RLS hide non-approved content.
- Add admin approval UI for events, groups, jobs if not present.

### P2.3 Package reporting as an Alumni Connect add-on
- Add `content_reports_enabled` to the `alumni_connect` package manifest and `feature_catalog`.
- Map `feature_role_permissions` for report create/admin resolve per role.
- Add installable add-on metadata (`is_addon: true`, `category: moderation`, etc.).
- Expose `ReportModal` for events and jobs if desired, or keep it to DM/group/profile and document the limitation.

---

## P3 — Refinement & Latent Features

### P3.1 Connect report resolution to actual enforcement
- Update `admin_resolve_report` to set `profiles.warned_until` for `warning` and `profiles.is_active = false` for `blocked`.
- Or create a `user_moderation_state` table (report_id, action, expires_at) and update `is_user_blocked`/`is_user_warned` to read from it.
- Add appeal flow if required.

### P3.2 Persist `requires_approval` for events
- `CreateEvent.js` has the checkbox; `create_event_safe` and `update_event_safe` ignore it.
- Add `requires_approval` to the RPC parameter list and update logic.
- Use it in RSVP flow: if `requires_approval = true`, insert attendee with `pending` status and notify organizer.

### P3.3 Group visibility/moderator UI
- Expose `visibility` (public/private/hidden) and `is_admin_only_posts` in `CreateGroup.js`.
- Add group moderator management page to assign `owner`/`admin`/`moderator` roles.
- Use `can_manage_group` in `group_posts`/`group_comments` RLS.

### P3.4 Job student-availability UX
- Expose `placement_visibility` or a new `open_for_students` field in `PostJob.js`.
- Filter `v_jobs_feed` by student role.
- If placement drives are involved, reconcile `placement_drive_id`, `placement_visibility`, and `placement_status`.

### P3.5 Alumni Directory
- Use `public_profiles_view` consistently and fix `v_profiles_directory_card`.
- Add `approve_profile` / `reject_profile` RPCs.
- Respect `privacy_settings` jsonb when rendering contact/social info.

### P3.6 Add E2E test coverage
- The previous conversation identified a missing test for `placement_officer` in an `alumni_connect` tenant landing on an empty dashboard.
- Add tests for:
  - Non-admin event/group/job creation and approval flow.
  - Student visibility filtering for events, groups, jobs.
  - Reporting DM/group_post and admin resolution.

---

## Suggested Implementation Order

1. **P0 fixes** (events/groups RPC role references) — unblocks all creation/approval.
2. **P1.1 / P1.2** (RLS and views) — prevent data leaks before public launch.
3. **P2.1 / P2.2** (student visibility + approval) — deliver the requested features.
4. **P2.3** (reporting add-on packaging) — make reporting installable.
5. **P3** (enforcement, refinement, tests) — polish and harden.

---

## Files to Reference

- Audit report: `apps/reports/alumni_connect_logic_flow_audit_2026-08-08/`
- Migration workflow: `AGENTS.md` Migration Workflow and DB health check instructions
- Previous role matrix: `apps/reports/role_feature_matrix_2026-07-31/05_alumni_connect_role_matrix.md`
- Placement officer exclusion migration: `supabase/migrations/20260808_000001_package_role_exclusion_placement_officer.sql`
