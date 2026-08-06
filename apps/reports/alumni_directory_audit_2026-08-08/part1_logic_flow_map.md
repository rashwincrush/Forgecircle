# Alumni Directory & Profiles — Logic Flow & Surface Map

**Audit date:** 2026-08-08  
**Scope:** Web app directory, profile pages, connection/mentorship flows, backend RPCs/views/RLS, and role-specific behavior for alumni, students, employers, and admins.  
**Companion reports:** `part2_workflow_reality_gaps.md` and `part3_risk_handoff.md`.

---

## 1. Route / Permission Surface

| Route | Component | Permission gate (frontend) | Backend gate |
|---|---|---|---|
| `/directory` | `DirectoryPage` | `directory.alumni.view` | `get_directory_profiles_secure` / `get_directory_profiles` (feature flag `directory_enabled`) |
| `/directory/:id` | `AlumniProfile` | `directory.alumni.view` | `get_directory_public_profile_by_id` / `get_applicant_profile_for_job` |
| `/mentorship` | `MentorshipLayout` | `request:mentorship` | `mentorship_enabled` feature flag; `EmployerRestrictedRoute` |
| `/mentorship/mentor/:id` | `MentorProfile` | `directory.alumni.view` | `get_mentor_contact`, `mentors` table |
| `/profile` | `Profile` | `access:profile_settings` | `get_my_profile_full` |
| `/profile/:id` | `AlumniProfile` | `directory.alumni.view` | `get_directory_public_profile_by_id` |

**Key route notes**

- `apps/web/src/routes/AlumniRoutes.jsx:33-42` wraps `/directory` behind `directory_enabled` feature flag and `ProtectedRoute` with `directory.alumni.view`.
- `AlumniRoutes.jsx:65-69` wraps mentorship behind `EmployerRestrictedRoute` and `request:mentorship`.
- Employers hitting `/directory` are not redirected by the route itself; the backend RPC returns an empty set and the frontend shows an access-denied message (`DirectoryPage.jsx:538-545`).

---

## 2. Frontend Component Flow

### 2.1 Directory page data flow

```
DirectoryPage.jsx
  ├─ useDirectorySecure(...)          → supabase.rpc('get_directory_profiles_secure', ...)
  │                                     primary 5-arg RPC, legacy 3-arg fallback
  ├─ useConnectionsRealtime()         → v_directory_connection_states
  ├─ useRoleCounts(...)               → get_directory_role_counts / get_all_profiles_count_by_role_admin
  ├─ DirectoryFilterPanel.jsx         → client-side filters derived from loaded page
  ├─ DirectoryGrid.jsx                → grid/list switcher
  │   ├─ PenpotDirectoryCard.jsx      → primary card
  │   └─ DirectoryListRow.jsx         → compact list row
  └─ DirectoryMetricCards.jsx         → counts of visible/connected/mentors/pending
```

### 2.2 Profile page data flow

```
AlumniProfile.js
  ├─ jobId present?
  │   yes → getApplicantProfileForJob(jobId, id) RPC
  │   no  → getDirectoryPublicProfileById(id) RPC
  ├─ getProfileDegreesEducation(id)   → v_profile_degrees_education
  ├─ useProfileContact(id)            → get_profile_contact_details
  ├─ useConnectionRel(...)            → v_directory_connection_states
  ├─ ConnectionCTA / ActionRow        → request/accept/decline/remove
  └─ MentorContactPanel (if mentor)
```

### 2.3 Card-to-profile field mapping

`PenpotDirectoryCard.jsx` and `DirectoryListRow.jsx` display the same profile fields:

| UI element | Profile field(s) used |
|---|---|
| Name | `full_name` (title-cased) |
| Verified badge | `is_verified` |
| Batch label | `graduation_year` → `batch_year` → `batch` → `expected_graduation_year` |
| Degree chip | `degree_program` → `degree` |
| Department chip | `department` → `degree_department` |
| Position | `current_job_title` → `current_title` → `job_title` |
| Company | `company_name` → `current_company` → `company` |
| Location | `location` → `location_city, location_country` |
| Skills | `skills` (array / JSON string, max 5) |
| Mentor badge | `is_mentor` |
| Bookmark | `useBookmark(profile.id, meId)` |
| Connection state | `rel.status` + `rel.pending_side` from `v_directory_connection_states` |

### 2.4 Filter surface

`DirectoryFilterPanel.jsx` (client-side only):
- Mentors only
- Batch Year (top 8)
- Location (top 8)
- Department (top 6)
- Degree (top 6)
- Connection state: any / connected / open to connect / incoming request / request sent

`DirectoryPage.jsx:401-526` applies these filters in `useMemo` on the loaded page. The RPC only supports free-text search and sort (`name`, `graduation_year`, `company`).

---

## 3. Backend Surface

### 3.1 Core tables

| Table | Key columns | Purpose |
|---|---|---|
| `profiles` | `id`, `tenant_id`, `email`, `phone`, `full_name`, `primary_role`, `approval_status`, `is_active`, `is_deleted`, `show_in_directory`, `is_hidden`, `is_private`, `searchable_in_directory`, `profile_visibility`, `is_mentor`, `is_available_for_mentorship`, `privacy_settings`, `tenant_id` | User identity and directory visibility master. |
| `tenant_memberships` | `tenant_id`, `user_id`, `tenant_role`, `is_active` | Canonical tenant role/permission authority. |
| `platform_memberships` | `user_id`, `platform_role`, `is_active` | Canonical platform role/permission authority. |
| `connections` | `requester_id`, `recipient_id`, `status`, `addressee_id`, `tenant_id` | Connection request/accept/decline/remove edges. |
| `mentors` / `mentor_profiles` | `user_id`, `mentor_status`, `areas_of_expertise` | Approved mentor directory. |
| `mentorship_requests` / `mentorship_relationships` | `mentor_id`, `mentee_id`, `status` | Mentorship request lifecycle. |
| `bookmarks` | `user_id`, `profile_id`, `tenant_id` | Saved profiles. |
| `profile_views` | `viewer_id`, `viewed_id`, `source`, `tenant_id` | Profile view analytics. |
| `directory_audit_logs` | `actor_id`, `action`, `target_profile_id`, `meta` | Directory action audit. |

### 3.2 Views

| View | Definition summary | Risk flag |
|---|---|---|
| `directory_profiles_base` | `SELECT ... FROM profiles WHERE tenant_id = current_tenant_id() AND is_deleted = false` | **Does not filter approval, active, hidden, show_in_directory.** No `security_invoker` set; `authenticated` role has full DML grant. |
| `directory_profiles_public` | `SELECT ... FROM profiles WHERE approved + active + show_in_directory + not employer` | Still no `security_invoker`; relies on caller privileges, not RLS. |
| `alumni_directory_public` | Similar public filter; adds `role_priority`. | Same. |
| `v_directory_connection_states` | `connections` rows where `requester_id = auth.uid()` or `recipient_id = auth.uid()`. | No `security_invoker`. |
| `v_profile_degrees_education` | Aggregated degrees JSON per profile. | No `security_invoker`. |
| `mentors_directory` | Mentor profiles with expertise. | No `security_invoker`. |

### 3.3 RPCs

| RPC | Purpose | Key security/role logic |
|---|---|---|
| `get_directory_profiles_secure` | Primary directory listing | `SECURITY DEFINER`; feature flag `directory_enabled`; employer returns empty; admin uses `directory_profiles_base`; non-admin uses `directory_profiles_public`. |
| `get_directory_public_profile_by_id` | Single public profile | `SECURITY DEFINER`; **only checks `auth.uid()`; no tenant, approval, role, privacy, or `show_in_directory` checks.** |
| `get_profile_contact_details` | Contact reveal | Checks self/admin or `are_users_connected` and `privacy_settings` for email/phone. |
| `request_connection` | Send connection request | Tenant scope, employer restriction, self-block; **does not check approval, blocked, active, or `show_in_directory` of either party.** |
| `update_connection_status` | Accept/decline/remove | `WHERE id = p_connection_id AND (requester_id = v_user_id OR addressee_id = v_user_id)`; `addressee_id` is never set by `request_connection`. |
| `request_connection_for_job` | Employer → applicant | Job ownership check. |
| `request_connection_for_event` | Attendee → organizer | Event visibility / ownership check. |
| `get_mentor_contact` | Mentor meeting link | Requires accepted mentorship request or active relationship. |
| `log_directory_action` / `log_profile_view` | Audit | Best-effort, errors swallowed in frontend. |
| `get_directory_plan_features` | Feature flags for directory | `require_feature_flag('directory_enabled')`. |

### 3.4 RLS policies (live database)

| Table | Policy | `USING` clause |
|---|---|---|
| `profiles` | `profiles_default_select` | `is_service_role() OR id = (SELECT auth.uid() AS uid) OR active tenant_membership(tenant_id)` |
| `profiles` | `profiles_default_update` | `is_service_role() OR has_tenant_permission(...)` |
| `connections` | `connections_default_select` | `is_service_role() OR active tenant_membership(tenant_id)` |
| `mentors` | `mentors_default_select` | `is_service_role() OR active tenant_membership(tenant_id)` |
| `mentorship_relationships` | `mentorship_relationships_default_select` | `is_service_role() OR active tenant_membership(tenant_id)` |
| `mentorship_requests` | `mentorship_requests_default_select` | `is_service_role() OR active tenant_membership(tenant_id)` |
| `profile_views` | `profile_views_default_select` | `is_service_role() OR active tenant_membership(tenant_id)` |

**Key observation:** the live `profiles` SELECT policy is **permissive** (any active member of the tenant can read any profile row). The more restrictive `profiles_select_directory` policy described in `applied_migrations_log.sql` is **not present in the live database**.

### 3.5 Feature / entitlement gating

| Layer | Mechanism | Notes |
|---|---|---|
| Feature catalog | `feature_catalog` + `package_features` + `tenant_entitlements` | Canonical entitlement model. |
| Feature flags | `feature_flags` (global) and `tenant_feature_flags` (per-tenant override) | Used as kill switches (`directory_enabled`, `mentorship_enabled`, etc.). |
| Frontend gating | `useFeatureFlagChecker()` + `ProtectedRoute requiredPermission` | Route/feature availability. |
| Backend gating | `require_feature_flag(...)` in SECURITY DEFINER RPCs | Master switch. |

`can_access_feature(p_tenant_id, p_feature_key, p_action)` in `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:1314-1370` is the canonical helper, but most directory RPCs still call `require_feature_flag('directory_enabled')` directly rather than the entitlement-aware helper.

### 3.6 Auth helpers

- `get_app_context()` — canonical context: platform/tenant roles, permissions, entitlements.
- `has_platform_permission(p_permission)` / `has_tenant_permission(p_tenant_id, p_permission)`.
- `is_admin_like(p_user_id)` — platform admin, tenant admin, or content moderator.
- `get_user_role()` / `app_is_admin()` — legacy role helpers still used by directory RPCs.

---

## 4. Role / Screen Matrix

| Capability | Alumni | Student | Employer | Admin | Notes |
|---|---|---|---|---|---|
| View `/directory` | yes | yes | empty set / denied | yes | Backend hard-codes `IF v_role = 'employer' THEN RETURN;` |
| View full profile | yes | yes | via job context | yes | `get_directory_public_profile_by_id` has no role filter |
| Send connection | yes (if fully approved) | yes (if fully approved) | job-only | yes | `request_connection` lacks caller/recipient status checks |
| View contact | if connected | if connected | n/a | yes | `get_profile_contact_details` enforces connection/privacy |
| Bookmark | yes | yes | no | yes | `useBookmark` hook |
| See employer cards | no | no | n/a | yes | Client-side filter in `DirectoryPage.jsx:417-422` |
| Admin badges | no | no | n/a | yes | `approval_status`, `is_active`, employer badge |
| Mentorship | yes | yes | blocked | yes | Separate `mentors` table/mentorship hub |

---

## 5. Full-Stack Pipeline (Profile → Alumni Card → Directory List)

```
profile editing
  ├─ /profile  → Profile / Onboarding / ResumeProfileSettings
  │   → supabase.from('profiles').upsert(...)  (RLS: user or tenant.members.manage)
  │
  └─ directory ingestion
      ├─ views: directory_profiles_public / directory_profiles_base / alumni_directory_public
      ├─ RPC: get_directory_profiles_secure(...)
      │      ├─ admin branch → directory_profiles_base
      │      └─ non-admin branch → directory_profiles_public
      └─ frontend: useDirectorySecure → DirectoryPage → DirectoryGrid → PenpotDirectoryCard
                   → click → /directory/:id → AlumniProfile
```

The **alumni card** is assembled from at least four field aliases for the same concept (`graduation_year`, `batch_year`, `batch`, `expected_graduation_year`; `degree_program`/`degree`; `department`/`degree_department`; `company_name`/`current_company`/`company`; `current_job_title`/`current_title`/`job_title`). This fallback chain creates ambiguity about which source of truth is authoritative.

---

## 6. Notable Code References

- `apps/web/src/components/Directory/DirectoryPage.jsx:26-180` — page state, role detection, filter state.
- `apps/web/src/components/Directory/DirectoryPage.jsx:401-526` — `applyFilter` client-side filter logic.
- `apps/web/src/components/Directory/PenpotDirectoryCard.jsx:29-120` — card field rendering.
- `apps/web/src/components/Directory/AlumniProfile.js:76-111` — profile fetch (job context vs public).
- `apps/web/src/services/directoryApi.js:12-90` — secure RPC wrapper and contact/profile view RPCs.
- `apps/web/src/hooks/useDirectorySecure.js:10-120` — data hook with 5-arg/3-arg fallback.
- `apps/web/src/components/shared/ConnectionCTA.jsx:38-190` — connection actions and approval gate.
