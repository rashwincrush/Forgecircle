# 03 — Alumni Directory and Reporting / Complaint Box

## 3.1 Alumni Directory & Profile Approval

### Data Model

**Table:** `public.profiles`

Key approval/directory columns:
- `approval_status` (enum, default `'pending'`)
- `is_approved` (boolean, default `false`)
- `alumni_verification_status` (text, default `'pending'`)
- `show_in_directory` (boolean, default `true`)
- `privacy_level` (text, default `'public'`)
- `rejection_reason`, `rejected_by`, `rejection_date`
- `is_deleted`, `is_active`, `is_data_purged`
- `primary_role` (text) — canonical role

There is **no `role` column**; it was dropped during V1 canonicalization.

### Profile Approval Flow

- `fc_is_fully_approved(p_user_id)` returns:
  ```sql
  SELECT p.approval_status = 'approved' OR COALESCE(p.is_approved, false) = true
  FROM profiles p WHERE p.id = p_user_id
  ```
- Many features (reporting, group creation, event creation) gate on `fc_is_fully_approved`.
- `DynamicProfileForm.jsx` and related components allow users to fill education, work experience, skills, etc.
- The profile approval is presumably done by an admin, but no `approve_profile` RPC was found. Approval may be done by direct `profiles` update.

### Directory Listing Views

**`public.public_profiles_view`**
```sql
SELECT id, full_name, avatar_url, current_location, company_name, graduation_year
FROM profiles
WHERE is_deleted = false
  AND show_in_directory = true
  AND COALESCE(approval_status::text, 'pending') = 'approved'
```
- Correctly requires `approval_status = 'approved'`.

**`public.v_profiles_directory_card`**
```sql
SELECT id, full_name, graduation_year, current_job_title, current_company,
       profession, location, department, skills,
       (approval_status = 'approved') AS is_approved
FROM profiles
WHERE tenant_id = current_tenant_id()
  AND is_deleted = false
  AND show_in_directory = true
```
- **Does NOT require `approval_status = 'approved'`** in the `WHERE` clause.
- If `DirectoryCard.jsx` / `DirectoryGrid.jsx` uses this view, unapproved profiles can appear in the directory card UI.
- Note: it exposes `skills` (jsonb) without checking privacy settings.

### RLS on `profiles`

```sql
SELECT: (is_service_role() OR id = auth.uid() OR EXISTS (... tenant_memberships ...))
```
- It does **not** enforce `show_in_directory`, `approval_status`, or `privacy_level`.

### Gaps vs. User Requirement

| User requirement | Current state | Gap |
|------------------|---------------|-----|
| Alumni profile must be approved before visible in directory | `approval_status` exists, and `public_profiles_view` enforces it, but `v_profiles_directory_card` does not | Unify directory queries to require `approval_status = 'approved'`; fix `v_profiles_directory_card` |
| Profile rejection with reason | `rejection_reason`, `rejected_by`, `rejection_date` exist, but no dedicated RPC or admin UI path was found | Add `approve_profile` / `reject_profile` RPC and admin panel |
| Privacy / directory opt-out | `show_in_directory` and `privacy_level` exist | Ensure `show_in_directory = false` and `privacy_level = 'private'` are respected in all directory views and RLS |

---

## 3.2 Reporting / Complaint Box

### Data Model

**Table:** `public.reports`

| Column | Notes |
|--------|-------|
| `reporter_id` | Who reported |
| `target_user_id` | Reported user |
| `dm_message_id` | For DM reports |
| `group_post_id` | For group post reports |
| `source` | `'dm'` / `'group_post'` / `'profile'` |
| `group_id` | For group context |
| `reason`, `details` | Report content |
| `screenshot_path` | Optional evidence |
| `status` | `'open'` / `'reviewing'` / `'actioned'` / `'dismissed'` |
| `resolution` | `'warning'` / `'blocked'` / `'dismissed'` |
| `resolved_by`, `resolution_notes`, `resolved_at` | Resolution metadata |

**No columns** for `event_id` or `job_id` reporting.

### User-Facing Flow

**`public.create_report(...)`**
- Feature gate: `is_feature_enabled('content_reports_enabled')`.
- Requires authenticated, fully approved, not blocked, not warned user.
- Enforces rate limit: `check_ip_rate_limit('create_report_' || user, 5, 60)`.
- Validates:
  - `dm` reports require `dm_message_id` and that the reporter is a participant in the DM thread.
  - `group_post` reports require `group_post_id`, `group_id`, and that the reporter is a member of the group.
  - `profile` reports require target user to exist.
- Prevents duplicate open reports for the same content/reporter.
- Inserts into `reports`.
- Notifies admins (`primary_role IN ('admin','platform_admin')`) and group moderators (`group_members.role IN ('owner','admin','moderator')`) via `notifications`.

**Front-end:** `ReportModal.js`
- Supports `dm`, `group_post`, `profile`.
- Feature-flagged by `content_reports_enabled`.
- Validates `isFullyApproved && !isBlocked && !isWarned`.
- Calls `api/reports.js::createReport`.

### Admin-Facing Flow

**`public.admin_list_reports(...)`**
- Feature gate: `content_reports_enabled`.
- Returns reports with optional filters (`status`, `source`, `group_id`, `target_user_id`).
- Authorization: platform admin OR `can_manage_group(group_id, admin_id)`.
- Paginated with `LIMIT LEAST(p_limit, 200)`.

**`public.admin_resolve_report(p_report_id, p_resolution, p_notes)`**
- Feature gate: `content_reports_enabled`.
- Validates resolution in `('warning','blocked','dismissed')`.
- Authorization: platform admin OR group manager.
- Updates `reports`:
  ```sql
  status = CASE WHEN p_resolution = 'dismissed' THEN 'dismissed' ELSE 'actioned' END,
  resolution = p_resolution,
  resolved_by = v_admin_id,
  resolution_notes = p_notes,
  resolved_at = NOW()
  ```
- Logs `admin_actions`.

### Enforcement Gap

- **`admin_resolve_report` does NOT apply any moderation action to the target user.**
- It records `resolution = 'warning'` or `'blocked'`, but:
  - `is_user_warned(uid)` checks `profiles.warned_until` — this is never updated by `admin_resolve_report`.
  - `is_user_blocked(uid)` checks `profiles.is_active`, `is_deleted`, `is_data_purged` — these are never updated by `admin_resolve_report`.
- **Result:** A report can be "resolved as blocked" without the user actually being blocked. The resolution is a label; enforcement is manual or missing.

### What is Missing for a Full Complaint Box

| User requirement | Current state | Gap |
|------------------|---------------|-----|
| Report a chat / message | `dm` and `group_post` sources implemented | Working |
| Report an event or job | Not supported | Add `event_id`/`job_id` to `reports` or create separate moderation queues |
| Report a group or general complaint | Only `profile` / `dm` / `group_post` | Add `source = 'general'` or a `support_tickets` flow |
| Admin warning / block actually enforces | Resolution is recorded but not applied | Wire `admin_resolve_report` to set `warned_until` or `is_active=false`; or create a `user_moderation_state` table |
| Reporting as an Alumni Connect add-on | Feature flag `content_reports_enabled` exists | Register it in package/feature catalog and role permissions; expose to admins as an installable add-on |

---

## 3.3 Underlying Moderation / Blocking Functions

**`public.is_user_blocked(uid)`**
```sql
SELECT (NOT COALESCE(is_active, true)) OR COALESCE(is_deleted, false) OR COALESCE(is_data_purged, false)
FROM profiles
WHERE id = uid AND tenant_id = current_tenant_id()
```
- Depends on profile flags, not on report resolutions.

**`public.is_user_warned(uid)`**
```sql
SELECT COALESCE((SELECT warned_until IS NOT NULL AND warned_until > NOW() FROM profiles WHERE id = uid), false)
```
- Depends on `profiles.warned_until`.

**`public.app_role_of(p_user_id)`**
```sql
SELECT COALESCE(
  (SELECT p.primary_role FROM profiles WHERE id = p_user_id),
  (SELECT pm.platform_role FROM platform_memberships ...),
  (SELECT tm.tenant_role FROM tenant_memberships ...),
  'alumni'
)
```
- This is the canonical role resolver and should be used everywhere instead of `profiles.role`.

### Latent Findings

- `reports.status` has values `open`/`reviewing`/`actioned`/`dismissed`, but `admin_resolve_report` sets `status` to either `dismissed` or `actioned`; it never sets `reviewing`.
- `support_tickets` and `support_ticket_messages` tables exist for a separate support/helpdesk flow, but they were not integrated into the reporting UI.
