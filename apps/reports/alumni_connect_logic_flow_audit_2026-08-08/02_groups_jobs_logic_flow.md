# 02 — Groups and Jobs Logic Flow

## 2.1 Groups

### Data Model

**Table:** `public.groups`

| Key columns | Default | Purpose |
|-------------|---------|---------|
| `is_private` | `false` | Legacy private flag |
| `visibility` | `'public'::group_visibility_enum` | Public / private / hidden |
| `is_approved` | `false` | Approved boolean |
| `approval_status` | `'pending'::approval_status` | Admin moderation status |
| `is_rejected` | `false` | Rejected flag |
| `rejection_reason` | `null` | Reason |
| `alumni_only` | `false` | Restrict to alumni |
| `is_admin_only_posts` | `false` | Only admins can post |
| `is_archived` | `false` | Archive flag |
| `status` | `'active'::group_status_enum` | Status |

**No column** for `open_for_students` or `target_audience`.

**Table:** `public.group_members`

| Key columns | Default | Purpose |
|-------------|---------|---------|
| `user_id` / `group_id` | — | Membership |
| `role` | `'member'::text` | owner / admin / moderator / member |
| `status` | `'approved'::text` | membership status |
| `joined_at` | `now()` | Join timestamp |

### Creation Flow

**Front-end:** `apps/web/src/components/Groups/CreateGroup.js`
- Uses `create_group_and_add_admin` RPC.
- No `visibility`, `is_private`, `alumni_only`, or `open_for_students` fields exposed.

**Back-end:** `public.create_group_and_add_admin(...)`
- Uses `app_role_of(v_user_id)` for permission: allows `alumni`, `admin`, `super_admin`.
- Rate-limited via `increment_group_rate_limit`.
- Requires `fc_is_fully_approved(v_user_id)`.
- Inserts `groups` with hardcoded defaults:
  ```sql
  is_private = false,
  is_approved = false,
  approval_status = 'pending',
  is_rejected = false,
  alumni_only = false
  ```
- Adds creator as `group_members` with `role = 'admin'`, `status = 'approved'`.
- **P0 defect:** the admin notification loop does:
  ```sql
  FOR v_admin IN SELECT id FROM profiles WHERE role IN ('admin','super_admin') ...
  ```
  `profiles.role` does not exist, so the whole transaction aborts. Group creation is broken.

### Approval / Rejection

**`public.approve_group(p_group_id uuid)`**
- Uses `SELECT role FROM profiles` (P0 defect).
- Sets `is_approved = true`, `approval_status = 'approved'`, sends notification to creator.
- **Broken.**

**`public.reject_group(p_group_id uuid, p_reason text)`**
- Uses `SELECT role FROM profiles` (P0 defect).
- Sets `is_approved = false`, `is_rejected = true`, `approval_status = 'rejected'`, `rejection_reason`.
- **Broken.**

### Listing & Visibility

**View:** `v_groups_for_list`
```sql
WHERE is_archived = false
  AND (
    (is_approved = true AND visibility = 'public') 
    OR is_member_of_group(id, auth.uid()) 
    OR is_platform_admin(auth.uid())
  )
```
- This correctly hides non-approved public groups from non-members.
- It does **not** filter `alumni_only` or student audience.

**View:** `v_my_groups`
```sql
WHERE gm.user_id = auth.uid() 
  AND gm.status = 'active' 
  AND g.is_archived = false
```
- It does not require the group to be approved; a creator can see their pending group.

### Moderators & Posts

- `group_members.role` supports `owner`, `admin`, `moderator`, `member`.
- `group_posts.status` defaults to `'approved'`; no pre-moderation by default.
- `group_moderation_state` table exists but only has `id`, `is_approved`, `is_rejected`, `approval_status`, `state` and is mostly empty/unused for groups.
- `groups.is_admin_only_posts` can restrict posting to admins, but no UI evidence found in `CreateGroup.js`.

### Group Chat

- Tables `messages` and `dm_messages` exist.
- `dm_messages` is for direct messages, `messages` appears to be a generic message table.
- `group_posts` and `group_comments` provide group wall/feed style communication.
- RLS on `group_posts`, `group_comments`, `messages`, `dm_messages` is generic tenant membership; no group-membership check for `group_posts`/`group_comments`.

### Gaps vs. User Requirement

| User requirement | Current state | Gap |
|------------------|---------------|-----|
| Creator can set public / private | `visibility` enum exists but UI hardcodes `public` | Expose `visibility` in `CreateGroup.js`; persist user choice |
| Creator can set "open for students" | No field or UI | Add `groups.open_for_students` or `target_audience` |
| Admin approval before group is visible | Approval state exists but `approve_group`/`reject_group` are broken | Fix role references; ensure `v_groups_for_list` enforces `is_approved = true` |
| Group moderators | `role` column supports it, but no UI to assign | Add moderator management UI and `can_manage_group` checks in posting/commenting |
| Student access to groups | Not modeled | Add student audience gating to listing views and RLS |

---

## 2.2 Jobs

### Data Model

**Table:** `public.jobs`

| Key columns | Default | Purpose |
|-------------|---------|---------|
| `status` | `'draft'::text` | Workflow status |
| `approval_status` | `'pending'::approval_status` | Admin moderation |
| `is_approved` | `false` | Approved boolean |
| `is_rejected` | `false` | Rejected boolean |
| `job_origin` | `'employer_posted'::text` | `employer_posted` / `alumni_shared` / `admin_shared` |
| `placement_visibility` | `'all'::text` | Placement scope |
| `application_management_enabled` | `true` | In-app applications |

**No column** for `open_for_students` or `target_audience`.

### Creation Flow

**Front-end:** `apps/web/src/components/Jobs/PostJob.js`
- No `open_for_students` or student-audience field.
- Uses `create_job_validated` RPC or direct insert depending on path.

**Back-end:** `public.create_job_validated(p_job_data jsonb)`
- Calls `require_tenant_feature('jobs_enabled')`.
- Uses permission checks:
  - `v_is_admin := fc_is_admin()`
  - `v_is_alumni := has_any_tenant_permission_for_user(v_user_id, 'jobs.post') AND NOT has_any_tenant_permission_for_user(v_user_id, 'jobs.manage')`
  - `v_can_post := v_is_admin OR has_any_tenant_permission_for_user(v_user_id, 'jobs.manage') OR has_any_tenant_permission_for_user(v_user_id, 'jobs.post')`
- For employers (non-admin, non-alumni) it also checks `employer_jobs_enabled`.
- Validates title, company, salary, URL, etc.
- Sets origin and approval status:
  - Admin: `approval_status = 'approved'`, `status = 'active'`, `job_origin = 'admin_shared'`, `application_management_enabled = false`
  - Alumni: `approval_status = 'pending'`, `status = 'draft'`, `job_origin = 'alumni_shared'`, `application_management_enabled = false`
  - Employer: `approval_status = 'pending'`, `status = 'draft'`, `job_origin = 'employer_posted'`, `application_management_enabled` from payload
- Inserts into `jobs`.
- **This is the only one of the four create RPCs that does NOT reference `profiles.role` and appears functional.**

### Approval Flow

**`public.approve_job(p_job_id uuid, p_approved boolean)`**
- Uses `current_role_text()` (correct).
- Sets `is_approved`, `approval_status`, `is_rejected`, `reviewed_by`, `reviewed_at`.
- Can both approve and reject via `p_approved`.
- Does not set `status` to `active` on approve; it leaves `status` as `draft`. The front-end status display uses `is_approved` and `is_active`, not `status`.

### Listing & Visibility

**View:** `v_jobs_feed`
```sql
SELECT ... FROM jobs j LEFT JOIN companies c ON c.id = j.company_id
```
- **No `WHERE` clause** filtering `is_approved`, `status`, `is_active`, `job_origin`, or any audience.
- Combined with the generic `jobs_default_select` RLS policy (any active tenant member can select all jobs), unapproved/draft/rejected jobs are exposed to every member.

**Front-end:** `JobListingsPage.js`
- Has status/approval filters in the UI, but these are client-side.
- `getJobStatusMeta` determines display label from `is_approved`, `is_rejected`, `is_active`.

### Student Availability

- `placement_visibility` defaults to `'all'` and is not exposed in `PostJob.js`.
- No `open_for_students` field; no way for a job poster to say the job is available to students.
- `ApplyDialog.jsx` has a client-side check for "Only alumni and students" in error handling, but no positive gating.

### Gaps vs. User Requirement

| User requirement | Current state | Gap |
|------------------|---------------|-----|
| Poster can say job is "available for students" | No field or UI | Add `jobs.open_for_students` (or use `placement_visibility`) and expose in `PostJob.js` |
| Students see only approved, relevant jobs | `v_jobs_feed` and RLS return everything | Add DB filters for `is_approved = true` and student audience; fix RLS |
| Admin approval before job goes live | `approval_status` exists and `approve_job` works, but `v_jobs_feed` does not filter it | Enforce approval in view and RLS; set `status = 'active'` on approve |
| Application flow | `job_applications` table exists; in-app and quick-link paths exist | Verify `application_management_enabled` gate and employer notifications |

### Latent / Related Findings

- `jobs` has `status` (text), `approval_status` (enum), `is_approved` (boolean), `is_rejected` (boolean). Multiple overlapping state fields.
- `placement_visibility` and `placement_status` suggest placement-drive integration, but they are not used for simple student visibility.
