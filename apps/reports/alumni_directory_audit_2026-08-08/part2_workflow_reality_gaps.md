# Alumni Directory & Profiles — Workflow Reality Gaps & Forensic Findings

**Audit date:** 2026-08-08  
**Lens:** `WorkflowRealityChecker`, `FlowCompletenessBlastRadiusOS`, `StakeholderJourneyMapper`  
**Companion:** `part1_logic_flow_map.md` and `part3_risk_handoff.md`.

---

## Executive Findings

| Priority | Count | Top themes |
|---|---|---|
| P0 | 4 | Bypassable public profile RPC; broken connection accept/decline; over-exposed views/RLS; un-gated connection requests. |
| P1 | 6 | Client-side filter/pagination mismatch; employer directory mismatch; broad `profiles`/`connections` RLS; missing directory profile moderation; two parallel mentor discovery systems. |
| P2 | 5 | Inconsistent connection UX, status terminology, Android parity, legacy role references, profile tab navigation. |

---

## P0 — Critical

### P0-1. `get_directory_public_profile_by_id` bypasses every visibility gate

**Evidence**

- Definition from live database:

```sql
CREATE OR REPLACE FUNCTION public.get_directory_public_profile_by_id(p_profile_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER
AS $$
DECLARE v_profile record;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT id, first_name, last_name, headline, bio, avatar_url, location,
         experience_years, current_role, institution, graduation_year
  INTO v_profile FROM profiles WHERE id = p_profile_id;
  ...
END;
$$;
```

**Gaps**

- No `tenant_id` check: an authenticated user from one tenant can query a profile in any tenant by UUID.
- No `approval_status` check: pending/rejected profiles are returned.
- No `is_active` / `is_deleted` / `show_in_directory` / `is_hidden` / `is_private` check.
- No `primary_role` check: employer profiles can be returned to alumni/students.
- No `profile_visibility` / privacy settings check.

**Impact**

Any authenticated user with a UUID can read profile bios, locations, job/institution metadata regardless of tenant, approval state, or privacy level.

**Repro**

1. Sign in as `userA` in `tenantA`.
2. POST `/rest/v1/rpc/get_directory_public_profile_by_id` with `p_profile_id = <unapproved-employer-in-tenantB>`.
3. Observe `success: true` and profile data.

---

### P0-2. `update_connection_status` references `addressee_id` that is never set

**Evidence**

- `request_connection` insert:

```sql
INSERT INTO connections (requester_id, recipient_id, status, tenant_id)
VALUES (auth.uid(), p_recipient, 'pending', v_tenant)
```

- `update_connection_status` update:

```sql
UPDATE connections
SET status = p_new_status, updated_at = now()
WHERE id = p_connection_id
  AND (requester_id = v_user_id OR addressee_id = v_user_id)
  AND tenant_id = v_tenant;
```

- `information_schema.columns` shows `addressee_id uuid` exists but is **not written by any of the `request_connection*` RPCs**. No trigger updates it.

**Gaps**

- A recipient (or employer/admin) attempting to accept/decline a connection will not match the `WHERE` clause because `requester_id != v_user_id` and `addressee_id IS NULL`.
- `update_connection_status` returns `void`, so the frontend receives no error and the UI state does not change.

**Impact**

Accept/decline connection requests via `update_connection_status` is functionally broken. The 19 existing `accepted` connections likely came from `connection_accept` or the legacy direct-table fallback, not from this RPC.

---

### P0-3. `directory_profiles_base` and other directory views are over-exposed

**Evidence**

- Live `pg_get_viewdef('public.directory_profiles_base')`:

```sql
SELECT ... FROM profiles
WHERE ((tenant_id = current_tenant_id()) AND (is_deleted = false));
```

- `pg_class.reloptions` is `NULL` for `directory_profiles_base`, `directory_profiles_public`, `alumni_directory_public`, and `v_directory_connection_states` — meaning `security_invoker` is **not set**.
- `information_schema.table_privileges` shows the `authenticated` role has `INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER` on these views.

**Gaps**

- Without `security_invoker`, the view executes as the view owner (`postgres`), not the caller, and bypasses RLS on the underlying table.
- `directory_profiles_base` does **not** filter on `approval_status`, `is_active`, `show_in_directory`, `is_hidden`, or `primary_role`.
- It exposes admin-only columns: `email` is not in the base view? Actually `directory_profiles_base` does not include `email` or `phone` according to the view definition, but it does expose `approval_status`, `is_active`, `is_deleted`, `show_in_directory`, `is_hidden`, `privacy_settings`, and employer profiles.

**Impact**

A non-admin authenticated user can query `directory_profiles_base` directly and see unapproved, hidden, inactive, and employer profiles in their current tenant (or whichever tenant `current_tenant_id()` resolves to). This is a significant data leak.

---

### P0-4. `request_connection` does not validate the connection is allowed

**Evidence**

```sql
CREATE OR REPLACE FUNCTION public.request_connection(p_recipient uuid)
...
BEGIN
  if auth.uid() is null then raise exception 'unauthorized'; end if;
  if p_recipient is null or p_recipient = auth.uid() then raise exception 'Invalid or self connection'; end if;
  if not exists (select 1 from profiles p where p.id = p_recipient and p.tenant_id = v_tenant and coalesce(p.is_deleted, false) = false) then
    raise exception 'Recipient not found';
  end if;
  ...
  -- employer-specific job-application check only
  ...
  insert into connections ...;
END;
```

**Gaps**

- Does not check caller's `approval_status`, `is_active`, `is_blocked`, or `is_deleted`.
- Does not check recipient's `approval_status`, `is_active`, `show_in_directory`, `is_hidden`, `is_private`, or `profile_visibility`.
- Does not check recipient `primary_role` (e.g., an alumni can request connection to an employer; a student can request a connection to an unapproved pending profile).
- Does not check if the users are in the same tenant beyond `p.tenant_id = v_tenant`.

**Impact**

Unapproved, blocked, hidden, and employer profiles can be targeted by connection requests. The frontend `ConnectionCTA.jsx` gates on `isFullyApproved` and `isBlocked`, but the backend RPC does not, so a crafted API call bypasses these gates.

---

## P1 — High

### P1-1. Client-side filters break pagination and total counts

**Evidence**

- `apps/web/src/hooks/useDirectorySecure.js:93-97` derives `totalCount` from the RPC result: `arr[0]?.total_count`.
- `DirectoryPage.jsx:529-536` uses `hasNextPage = base.length >= itemsPerPage` and `totalPages = totalCount / itemsPerPage`.
- `DirectoryPage.jsx:401-526` then applies all filters client-side, reducing the list but **not** updating `totalCount` or `hasNextPage`.

**Gaps**

- Filtered result count can be much smaller than `totalCount`, making pagination arrows and page numbers misleading.
- Selecting "Mentors only" may result in an empty page even though the count still shows the unfiltered total.
- Facet values in `DirectoryFilterPanel.jsx:22-52` are capped (top 8 batch years, top 6 departments, top 6 degrees), so facet choices may not reflect the full dataset.

**Impact**

Users experience broken pagination, inaccurate counts, and missing filters.

---

### P1-2. Live RLS on `profiles` and `connections` is tenant-wide, not row-specific

**Evidence**

- Live `pg_policies` for `profiles`:

```sql
qual: (is_service_role()
       OR (id = (SELECT auth.uid() AS uid))
       OR (EXISTS (SELECT 1 FROM tenant_memberships tm
                   WHERE tm.tenant_id = profiles.tenant_id
                     AND tm.user_id = (SELECT auth.uid() AS uid)
                     AND tm.is_active = true)))
```

- Live `pg_policies` for `connections` uses the same pattern: any active tenant member can read any connection row in that tenant.

**Gaps**

- Any tenant member can `SELECT * FROM profiles` and see all profiles in the tenant, including private columns like `phone`, `email`, `approval_status`, etc. (RLS does not mask columns).
- Any tenant member can see every connection in the tenant, leaking social graph data.
- The intended row-level policies (`requester_id = auth.uid() OR recipient_id = auth.uid()` for connections, and `show_in_directory + approved + not employer` for profiles) are described in migration files but **not present in the live database**.

**Impact**

Direct table access exposes PII and relationship data across the tenant.

---

### P1-3. Employer directory access is inconsistent

**Evidence**

- Frontend: `AlumniRoutes.jsx:38` allows employers with `directory.alumni.view` permission to navigate to `/directory`.
- Backend: `get_directory_profiles_secure` returns empty for `v_role = 'employer'`.
- `DirectoryPage.jsx:538-545` renders an employer-specific empty state.

**Gaps**

- The route is not wrapped in `EmployerRestrictedRoute` (unlike mentorship).
- The "access denied" message is not displayed immediately; the employer first sees an empty directory.
- There is no employer-specific candidate-browsing directory, so employers must discover alumni only through job applications.

**Impact**

Employer UX is confusing, and the intended employer workflow (job applications → candidate view) is not supported by a directory browse flow.

---

### P1-4. Two parallel mentor discovery systems

**Evidence**

- Directory: `PenpotDirectoryCard.jsx:101` shows a "Mentor" badge when `is_mentor = true`; filter `mentorsOnly` uses `approvedMentorIds` from the `mentors` table.
- Mentorship hub: `FindMentorsPanel.jsx` uses a separate `getMentorsForCurrentMentee` API and `mentor_profiles`/`mentors` tables, with capacity and availability checks.

**Gaps**

- A profile with `is_mentor = true` in `profiles` may not exist in the `mentors` table as `approved`.
- The directory mentor filter and mentorship hub can return different sets.
- Mentorship request flow is disconnected from connection flow: a user can be connected to a mentor but not in an approved mentorship relationship, and vice versa.

**Impact**

Inconsistent discovery, duplicate data sources, and user confusion about which mentors are actually available.

---

### P1-5. No dedicated directory profile moderation queue

**Evidence**

- `AdminUsersPage.jsx` handles user approval/rejection/blocking.
- `ContentApproval.js` moderates jobs, events, groups, and generic content.
- **No component** was found for reviewing directory-specific profile content (inappropriate bio, fake achievements, suspicious employer badges).

**Gaps**

- Admins cannot quickly review reported or flagged directory profiles.
- No admin workflow to edit a single profile field without going through full user management.
- No "report profile" button in the directory or profile UI.

**Impact**

Inappropriate content can remain in the directory until a full user-level admin action is taken.

---

### P1-6. `get_directory_public_profile_by_id` returns a different shape than `get_directory_profiles_secure`

**Evidence**

- `get_directory_profiles_secure` returns columns including `first_name`, `last_name`, `full_name`, `graduation_year`, `degree_program`, `department`, `current_job_title`, `company_name`, `location`, `role`, `avatar_url`.
- `get_directory_public_profile_by_id` returns `first_name`, `last_name`, `headline`, `bio`, `avatar_url`, `location`, `experience_years`, `current_role`, `institution`, `graduation_year`.

**Gaps**

- The public profile page (`AlumniProfile`) renders sections expecting `experience`, `education`, `achievements`, `skills`, etc. The RPC does not return most of those fields.
- The page falls back to `getProfileDegreesEducation`, `getProfileExperienceFallback`, and other helpers, creating multiple round trips and partial data.

**Impact**

Slow, inconsistent profile load and a risk of empty sections even when data exists in `profiles`.

---

## P2 — Medium

### P2-1. Inconsistent connection request UX

**Evidence**

- `ConnectionCTA.jsx:66-71` opens a context modal (NET-01) allowing an optional message before sending.
- `ActionRow.jsx` (used in directory cards) calls `idempotentConnect` directly without the modal.

**Gap**

Users get a richer connection flow from one surface and a stripped-down flow from another for the same action.

---

### P2-2. Connection status terminology is inconsistent

**Evidence**

- `connections` status check allows `'pending','accepted','declined','cancelled','removed','blocked'`.
- `api/connections.js:186-197` sets status to `'removed'` when the user clicks **Cancel**.
- UI labels use "Cancel" but the database records `removed`.

**Gap**

Status text and UI copy do not match, complicating analytics and debugging.

---

### P2-3. Legacy role references still exist

**Evidence**

- `DirectoryPage.jsx:154-176` checks `raw.role`, `raw.user_role`, `raw.app_role`, and `raw.is_employer`.
- `get_user_role()` and `app_is_admin()` are used inside `get_directory_profiles_secure` instead of canonical membership tables.
- Subagent found a `profiles_select_placement_officer` policy referencing the legacy `profiles.role` column.

**Gap**

Canonical schema moved role authority to `tenant_memberships` and `platform_memberships`, but directory code still relies on denormalized and sometimes non-existent columns.

---

### P2-4. Profile tab navigation may be incomplete

**Evidence**

- `AlumniProfile.js:63` sets section refs.
- `ProfileTabNav.jsx` exists but the scroll-spy logic and tab-to-section mapping were not fully verified.

**Gap**

The assumed tabbed navigation may not scroll to the correct section or highlight the active tab reliably.

---

### P2-5. Android directory has limited parity

**Evidence**

- `ForgeCircle-Android/feature/directory/DirectoryScreen.kt` supports search and profile cards.
- Advanced filters, mentorship integration, and connection states were not found in the explored Android code.

**Gap**

Mobile users have a reduced directory experience compared to web.

---

## Workflow Reality Summary

| Stakeholder | Assumed workflow | Actual reality | Biggest gap |
|---|---|---|---|
| **Alumni/Student** | Browse → filter → view profile → connect → see contact | Browse works, but connection accept/decline is broken at the RPC layer; filters are client-side and pagination is misleading. | P0-2 + P1-1 |
| **Employer** | Browse directory → find candidates → connect | `/directory` returns empty; discovery only through job applications. | P1-3 |
| **Admin** | Moderate directory content and user access | No directory-specific moderation queue; admin sees same UI with extra badges. | P1-5 |
| **Mentee** | Find mentors in directory and request mentorship | Two separate mentor lists (directory vs mentorship hub); may see different mentors. | P1-4 |
| **Anyone authenticated** | Private profiles and unapproved users are hidden | `get_directory_public_profile_by_id` and over-exposed views leak data. | P0-1 + P0-3 |
