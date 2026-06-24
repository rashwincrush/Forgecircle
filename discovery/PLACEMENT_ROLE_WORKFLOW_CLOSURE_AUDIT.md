# Placement Role-Workflow Closure Audit

**Date:** 2026-06-24
**Branch audited:** `rc-placement-ui-dependency-closure-2026-06-24` @ `b6c2812`
**Base commit:** `8c5f2d66f00f8a75efa0d52892ad7d2a0642b3a6`
**Mode:** Discovery only — no code edits, no migrations, no pushes, no secrets exposed
**Personas:** RoleWorkflowClosure + PlacementOfficerOps + ProductManager + FeatureLifecycleAuditor + RolePermissionAuditor + DatabaseRLS + SecurityAudit + QAEngineer + ClaimSafety

---

## Executive Summary

Placement Lite is implemented as an **admin-only back-office tool**, not as a complete multi-role product workflow. There is no `placement_officer` / TPO role in the database enum, frontend role constants, route guards, navigation, registration, or tests. The entire placement UI is gated behind `admin` / `super_admin` route guards. Student-facing placement components exist as files but are **not routed** in `App.js`. Employer participation in drives is not wired. The only placement E2E test checks feature-flag visibility on a single admin route.

**Verdict:** `PLACEMENT_ROLE_WORKFLOW_CLOSURE_DISCOVERY_COMPLETE` — Placement Officer / TPO is **MISSING** as a product workflow. See §10 for the recommended Fix Mode plan.

---

## 1. Role Existence

### 1.1 Database enum

**File:** `supabase/migrations/20241207_000000_baseline_schema.sql:201-208`
```sql
CREATE TYPE "public"."app_role_enum" AS ENUM (
    'alumni',
    'employer',
    'admin',
    'super_admin',
    'student',
    'mentor'
);
```
**Finding:** `placement_officer` / `tpo` is **NOT** in the DB enum. The enum has 6 values: alumni, employer, admin, super_admin, student, mentor.

### 1.2 Profiles constraint

**File:** `supabase/migrations/20241207_000000_baseline_schema.sql:2774-2776`
```sql
CONSTRAINT "profiles_role_check" CHECK (("role" = ANY (ARRAY['student', 'alumni', 'employer', 'admin', 'super_admin', 'mentor'])))
CONSTRAINT "valid_role" CHECK (("role" = ANY (ARRAY['student', 'alumni', 'employer', 'admin', 'super_admin'])))
```
**Finding:** `placement_officer` is **NOT** allowed by the profiles CHECK constraint. Inserting a profile with `role='placement_officer'` would fail.

### 1.3 Frontend role constants

**File:** `frontend/src/utils/roles.js:4-22`
```js
/** @typedef {'alumni'|'student'|'employer'|'admin'|'super_admin'} AppRole */
export const ROLE_OPTIONS = [
  { label: 'Alumni', value: 'alumni' },
  { label: 'Student', value: 'student' },
  { label: 'Employer', value: 'employer' },
  { label: 'Admin', value: 'admin' },
  { label: 'Super Admin', value: 'super_admin' },
];
export const isRole = (v) =>
  typeof v === 'string' &&
  ['alumni', 'student', 'employer', 'admin', 'super_admin'].includes(v);
```
**Finding:** `placement_officer` is **NOT** in frontend role constants. `isRole('placement_officer')` returns `false`, which means any RPC call validated by `isRole` would reject it.

### 1.4 AuthContext / BASE_PERMISSIONS

**File:** `frontend/src/contexts/AuthContext.js:74-129`
```js
const BASE_PERMISSIONS = {
  alumni: [...],
  employer: [...],
  admin: ['access:all', 'access:events', 'events:create'],
  super_admin: ['access:all', 'access:events', 'events:create', 'view:feedback_reports'],
  student: [...],
};
```
**Finding:** There is **no** `placement_officer` key in `BASE_PERMISSIONS`. `derivePermissions('placement_officer', ...)` would return `[]` (empty permissions) via the fallback `const base = BASE_PERMISSIONS[role] || [];`.

### 1.5 ProtectedRoute / route guards

**File:** `frontend/src/components/Auth/ProtectedRoute.js:41-43`
```js
if (allowRoles && Array.isArray(allowRoles) && allowRoles.length > 0) {
  const allowed = allowRoles.some(r => r.toLowerCase() === normalizedRole);
```
**File:** `frontend/src/App.js:519-536` — all placement routes use `allowRoles={['admin', 'super_admin']}`.
**Finding:** `placement_officer` is **NOT** in any `allowRoles` array. A user with `role='placement_officer'` would be blocked from every placement route by ProtectedRoute.

### 1.6 RLS helper functions

**File:** `supabase/migrations/20241207_000000_baseline_schema.sql:62051-62103`
All placement RLS policies check:
```sql
p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])
```
**Finding:** `placement_officer` is **NOT** in any placement RLS policy. Even if the enum allowed it, RLS would block all CRUD on `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides`, and `student_placement_profiles`.

### 1.7 RPC guards

**File:** `supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql`
All placement RPCs (`schedule_interview`, `record_interview_feedback`, `create_placement_offer`, `withdraw_placement_offer`, `update_application_pipeline_status`, `get_drive_applicants`, `get_eligible_students_for_drive`) check:
```sql
v_role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
```
**Finding:** `placement_officer` is **NOT** in any placement RPC guard. A placement_officer user would receive `'Insufficient privileges'` from every placement RPC.

### 1.8 Tests / seed / demo accounts

**File:** `frontend/tests/e2e/_canonical-accounts.ts:15-25`
```ts
export const CANONICAL_ACCOUNTS = {
  superAdmin, alumni, employer, student, alumniTwo, studentTwo,
  alumniAdmin, alumniPending, alumniRejected,
};
```
**Finding:** There is **no** `placementOfficer` / `tpo` canonical test account. No seed script creates one. No test references the role.

### 1.9 The dead `placement_officer` reference

**File:** `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql:510`
```sql
IF v_role NOT IN ('admin', 'super_admin', 'placement_officer') THEN
  RETURN jsonb_build_object('success', false, 'error', 'Insufficient privileges');
END IF;
```
**Finding:** This is a **dead forward-reference**. Because `app_role_enum` does not include `placement_officer`, no profile can ever have that role, so `get_user_role_safe()` will never return `'placement_officer'`. The guard is effectively `admin` / `super_admin` only. This is the **only** occurrence of `placement_officer` in the entire SQL codebase.

---

## 2. Registration / Invite

### 2.1 Public registration

**File:** `frontend/src/components/Auth/EnhancedRegister.js:160-162`
```js
const roles = [
  { name: 'alumni', description: 'Alumni' },
  { name: 'student', description: 'Student' },
  { name: 'employer', description: 'Employer' },
];
```
**Finding:** Public registration offers only `alumni`, `student`, `employer`. There is **no** placement_officer registration option. **MISSING.**

### 2.2 Admin-created staff invite

**Finding:** No admin UI for creating staff accounts with `placement_officer` role was found. The `AdminUsersPage` exists at `/admin/users` but there is no evidence it supports creating accounts with custom roles beyond the standard enum. **MISSING.**

### 2.3 Invite email / activation flow

**Finding:** No placement-officer-specific invite email template or activation flow found. **MISSING.**

### 2.4 First-login onboarding

**Finding:** No placement-officer-specific onboarding found. **MISSING.**

---

## 3. Login / Dashboard

### 3.1 Login route

**File:** `frontend/src/components/Auth/Login.js`
All roles use the same `/login` route. There is no separate TPO login.

### 3.2 Post-login redirect

**File:** `frontend/src/App.js:175-176, 204-209`
```js
navigate('/dashboard', { replace: true });
// ...
if (userRole === 'admin' || userRole === 'super_admin') {
  return <AdminDashboard user={profile || user} />;
}
return <AlumniDashboard user={profile || user} />;
```
**Finding:** All users redirect to `/dashboard`. Admin/super_admin see `AdminDashboard`; everyone else sees `AlumniDashboard`. A hypothetical `placement_officer` would fall through to `AlumniDashboard` (the default), which is the wrong dashboard.

### 3.3 Navigation

**File:** `frontend/src/components/Layout/Navigation.js:73-92`
The sidebar has **no** placement-related menu items. Placement admin routes (`/admin/placement-drives`, `/admin/companies`, etc.) are only accessible via direct URL. **MISSING.**

### 3.4 AdminDashboard placement links

**File:** `frontend/src/components/Dashboard/AdminDashboard.js`
Grep for `placement|Placement|drive|Drive|company|Company` returned **no matches**. The admin dashboard has no placement quick-links or widgets. **MISSING.**

### 3.5 Risk of generic admin login

If a placement_officer were added to the enum but used the generic admin login, they would either:
- Be blocked by ProtectedRoute (because `allowRoles` doesn't include them), or
- Be blocked by RLS (because policies check `admin` / `super_admin` only), or
- Be blocked by RPC guards (same check).

This creates a **broken user experience** where the user can log in but cannot access any placement page.

---

## 4. Current Placement Roles — Proven Workflow

### 4.1 super_admin

| Capability | Evidence | Status |
|-----------|----------|--------|
| Access all placement admin routes | `App.js:519-536` `allowRoles={['admin', 'super_admin']}` | PROVEN (route) |
| RLS CRUD on placement tables | `baseline_schema.sql:62051-62103` | PROVEN (policy) |
| RPC calls (schedule, offer, etc.) | `p0f2_expansion.sql` guards | PROVEN (RPC) |
| Feature flag bypass | N/A — super_admin always passes | PROVEN |
| Navigation to placement | **MISSING** — no sidebar items | PARTIAL |

### 4.2 admin

| Capability | Evidence | Status |
|-----------|----------|--------|
| Access all placement admin routes | `App.js:519-536` | PROVEN (route) |
| RLS CRUD on placement tables | `baseline_schema.sql:62051-62103` | PROVEN (policy) |
| RPC calls | `p0f2_expansion.sql` guards | PROVEN (RPC) |
| Navigation to placement | **MISSING** — no sidebar items | PARTIAL |

### 4.3 placement_officer / TPO

| Capability | Evidence | Status |
|-----------|----------|--------|
| Role exists in DB enum | **NOT in enum** | MISSING |
| Role exists in frontend | **NOT in roles.js** | MISSING |
| Route access | **NOT in allowRoles** | MISSING |
| RLS access | **NOT in policies** | MISSING |
| RPC access | **NOT in guards** | MISSING |
| Registration | **NOT available** | MISSING |
| Dashboard | **NOT implemented** | MISSING |
| Navigation | **NOT implemented** | MISSING |
| Tests | **NOT present** | MISSING |

**Verdict:** `placement_officer` / TPO is **entirely MISSING** as a product workflow.

### 4.4 student

| Capability | Evidence | Status |
|-----------|----------|--------|
| Complete placement profile | `StudentPlacementProfileSection.jsx` exists, `placementApi.js:149-170` | PARTIAL (component exists, **not routed**) |
| View eligible drives | `checkStudentEligibility` RPC exists, `placementApi.js:284-292` | PARTIAL (API exists, **no UI route**) |
| Apply to drive | `job_applications` table has `placement_drive_id` FK | PARTIAL (schema exists, **no placement-specific apply UI**) |
| Track application | `fetchMyPlacementApplications` in `placementApi.js:297-305` | PARTIAL (API exists, **no UI route**) |
| See interview schedule | `fetchMyInterviews` in `placementApi.js:307-314` | PARTIAL (API exists, **no UI route**) |
| Accept/reject offer | `respondToPlacementOffer` in `placementApi.js:395-401`, RPC at `baseline_schema.sql:31565` | PARTIAL (RPC + API exist, **no UI route**) |

**Finding:** Student placement components (`StudentPlacementProfileSection`, `StudentPlacementStatusSection`) exist as files but are **NOT imported or routed** in `App.js`. They are orphaned. Students have no UI path to any placement feature.

### 4.5 alumni

Same as student — `check_student_eligibility` accepts both `student` and `alumni` roles (`baseline_schema.sql:7156`). But the same UI routing gap applies. **PARTIAL.**

### 4.6 employer

| Capability | Evidence | Status |
|-----------|----------|--------|
| Register / be approved | `EnhancedRegister.js:162` employer option, `ApprovedGuard.jsx` | PROVEN (generic) |
| Create/manage company profile | `/company/edit` route, `EditCompanyProfile` | PROVEN (generic) |
| Post jobs | `/jobs/post` route | PROVEN (generic) |
| Participate in placement drives | **No UI** for employer to link jobs to drives | MISSING |
| See only own applicants | `ja_select_company_owner_v2` RLS policy | PROVEN (RLS) |
| Update applicant statuses | `ja_update_job_owner_v2` RLS policy | PROVEN (RLS) |

**Finding:** Employers can post jobs and manage applications generically, but there is **no employer-facing placement drive UI**. Drive linking is admin-only via `AdminPlacementDriveLinkJobsPage`.

---

## 5. Permission Matrix for Placement Officer

### 5.1 Allowed (intended)

| Capability | Current Status |
|-----------|----------------|
| Companies (CRUD) | **MISSING** — no RLS, no route, no RPC for placement_officer |
| Placement drives (CRUD) | **MISSING** |
| Eligibility rules (CRUD) | **MISSING** |
| Applicants (view, shortlist) | **MISSING** |
| Interviews (schedule, feedback) | **MISSING** |
| Offers (create, withdraw) | **MISSING** |
| Placement reports | **MISSING** |
| Placement notifications | **MISSING** |

### 5.2 Denied (intended)

| Capability | Current Status |
|-----------|----------------|
| Exports | Blocked (no role in enum) — **accidentally correct** |
| Role changes | Blocked (no role in enum) — **accidentally correct** |
| Feature flags | Blocked — **accidentally correct** |
| Integrations | Blocked — **accidentally correct** |
| Payments/billing | Blocked — **accidentally correct** |
| Security pages | Blocked — **accidentally correct** |
| Impersonation | Blocked — **accidentally correct** |
| Full audit logs | Blocked — **accidentally correct** |
| Unrelated private data | Blocked — **accidentally correct** |

**Note:** All "denied" capabilities are blocked only because the role doesn't exist. If the role were added without scoping, the `access:all` wildcard pattern would accidentally grant everything.

---

## 6. Student Workflow

| Step | RPC / Table | Frontend Route | UI Component | Test | Status |
|------|-------------|----------------|--------------|------|--------|
| Complete placement profile | `student_placement_profiles` table, `upsertStudentPlacementProfile` API | **NONE** | `StudentPlacementProfileSection.jsx` (orphaned) | **NONE** | MISSING |
| View eligible drives | `check_student_eligibility` RPC | **NONE** | **NONE** | **NONE** | MISSING |
| Apply to drive | `job_applications` insert (generic) | **NONE** (placement-specific) | **NONE** | **NONE** | MISSING |
| Track application | `fetchMyPlacementApplications` API | **NONE** | `StudentPlacementStatusSection.jsx` (orphaned) | **NONE** | MISSING |
| See interview schedule | `fetchMyInterviews` API | **NONE** | `StudentPlacementStatusSection.jsx` (orphaned) | **NONE** | MISSING |
| Accept/reject offer | `respond_to_placement_offer` RPC | **NONE** | **NONE** | **NONE** | MISSING |

**Verdict:** Student placement workflow is **MISSING** end-to-end. Components and APIs exist but are not wired into routes.

---

## 7. Employer Workflow

| Step | Evidence | Status |
|------|----------|--------|
| Register / be approved | `EnhancedRegister.js`, `ApprovedGuard.jsx` | PROVEN (generic) |
| Create/manage company profile | `/company/edit`, `EditCompanyProfile` | PROVEN (generic) |
| Post jobs | `/jobs/post`, `PostJob.js` | PROVEN (generic) |
| Participate in drives | **No employer drive UI** | MISSING |
| See only own applicants | `ja_select_company_owner_v2` RLS | PROVEN (RLS) |
| Update applicant statuses | `ja_update_job_owner_v2` RLS | PROVEN (RLS) |

**Verdict:** Employer workflow is **PARTIAL** — generic job/applicant management works, but drive participation is **MISSING**.

---

## 8. RLS / RPC Enforcement Map

### 8.1 Placement tables and policies

| Table | RLS Policy | Role Check | placement_officer? |
|-------|-----------|------------|---------------------|
| `placement_drives` | `placement_drives_admin_all` | `admin, super_admin` | NO |
| `placement_drives` | `placement_drives_owner_update` | `created_by = auth.uid()` (draft only) | N/A |
| `placement_drives` | `placement_drives_select_active` | all authenticated (open/closed only) | N/A |
| `placement_eligibility_rules` | `placement_eligibility_rules_admin_all` | `admin, super_admin` | NO |
| `placement_eligibility_overrides` | `placement_eligibility_overrides_admin_all` | `admin, super_admin` | NO |
| `student_placement_profiles` | `student_placement_profiles_admin_all` | `admin, super_admin` | NO |
| `student_placement_profiles` | `student_placement_profiles_employer_select` | employer (own applicants only) | N/A |
| `student_placement_profiles` | `student_placement_profiles_owner_all` | `profile_id = auth.uid()` | N/A |
| `companies` | `companies_admin_crm_select/update` | `admin, super_admin` | NO |
| `companies` | `companies_insert_own/update_own/select_own` | `created_by = auth.uid()` | N/A |

### 8.2 Placement RPCs

| RPC | Guard | placement_officer? |
|-----|-------|---------------------|
| `schedule_interview` | `admin, super_admin` | NO |
| `record_interview_feedback` | `admin, super_admin` | NO |
| `create_placement_offer` | `admin, super_admin` | NO |
| `withdraw_placement_offer` | `admin, super_admin` | NO |
| `respond_to_placement_offer` | `applicant_id = auth.uid()` (owner) | N/A (student) |
| `update_application_pipeline_status` | `admin, super_admin` | NO |
| `get_drive_applicants` | `admin, super_admin` | NO |
| `get_eligible_students_for_drive` | `admin, super_admin` | NO |
| `check_student_eligibility` | `student, alumni` (owner) | N/A (student) |
| `get_placement_drive_summary` | `admin, super_admin` | NO |
| `request_export` (GDPR) | `admin, super_admin, placement_officer` | **DEAD REFERENCE** (enum has no such value) |

### 8.3 Frontend guards

| Route | Guard | placement_officer? |
|-------|-------|---------------------|
| `/admin/companies*` | `allowRoles={['admin', 'super_admin']}` + `manage:company_crm` | NO |
| `/admin/placement-drives*` | `allowRoles={['admin', 'super_admin']}` + `manage:placement_drives` | NO |
| `/admin/placement-referrals` | `allowRoles={['admin', 'super_admin']}` + `manage:placement_drives` | NO |

**Note:** `manage:placement_drives` and `manage:company_crm` are NOT in `BASE_PERMISSIONS`. Admin/super_admin bypass via `access:all` wildcard (`AuthContext.js:876,881,904`).

---

## 9. E2E Proof

### 9.1 Existing tests

| Test file | What it covers | Status |
|-----------|----------------|--------|
| `tests/e2e/placement-feature-flag.spec.ts` | Admin sees Placement Drives page when flag is on | PARTIAL (1 test, login timeout in production) |

### 9.2 Missing tests (minimum expected journeys)

| Journey | Test Status |
|---------|-------------|
| Super Admin invites Placement Officer | **MISSING** (no invite flow exists) |
| Placement Officer logs in | **MISSING** (no role exists) |
| Placement Officer cannot access forbidden admin routes | **MISSING** |
| Placement Officer creates company | **MISSING** |
| Placement Officer creates placement drive | **MISSING** |
| Student completes placement profile | **MISSING** (component not routed) |
| Student sees eligible drive | **MISSING** (no UI route) |
| Student applies to drive | **MISSING** (no placement-specific apply UI) |
| Placement Officer shortlists | **MISSING** |
| Placement Officer schedules interview | **MISSING** |
| Placement Officer creates offer | **MISSING** |
| Student accepts/rejects offer | **MISSING** (no UI route) |
| Super Admin sees report/audit | **MISSING** |

**Verdict:** 1 of 13 minimum expected journeys has a test (and it is currently failing due to login timeout). 12 are **MISSING**.

---

## 10. ClaimSafety

### 10.1 PROVEN

- Placement admin routes exist and are guarded by `admin` / `super_admin` only.
- Placement DB tables, RLS policies, and RPCs exist and enforce `admin` / `super_admin` for all write operations.
- Student-facing RPCs (`check_student_eligibility`, `respond_to_placement_offer`) enforce ownership correctly.
- Employer generic job/applicant workflow works with RLS.
- `placements_enabled` feature flag gates all placement admin routes via `FeatureGate`.
- Production build compiles with placement UI dependency closure.

### 10.2 PARTIAL

- Student placement components exist as files but are not routed.
- Student placement APIs exist in `placementApi.js` but have no UI entry point.
- Employer can post jobs and manage applicants generically but cannot participate in drives.
- Admin/super_admin can access placement pages via direct URL but have no navigation links or dashboard widgets.

### 10.3 MISSING

- `placement_officer` / TPO role in DB enum, frontend constants, route guards, RLS, RPCs, navigation, registration, dashboard, and tests.
- Public or admin-created Placement Officer registration / invite flow.
- Placement Officer login, dashboard, and navigation.
- Student placement UI routes (profile, eligible drives, apply, track, interviews, offer response).
- Employer placement drive participation UI.
- 12 of 13 minimum expected E2E journeys.
- Placement menu items in sidebar/navigation.
- Placement quick-links in AdminDashboard.

### 10.4 BLOCKERS

- The `placement_officer` reference in `20260623_gdpr_dpdp_privacy_foundation.sql:510` is a dead forward-reference. Adding the role to the enum without updating RLS, RPCs, routes, and permissions would not grant any access — the user would be blocked everywhere.
- The `access:all` wildcard pattern in `AuthContext.js` means any role with `access:all` bypasses all permission checks. A new placement_officer role must NOT receive `access:all` — it must receive scoped permissions only.
- The profiles CHECK constraint (`valid_role`) must be altered to add `placement_officer` before any profile can use it.

### 10.5 DO NOT CLAIM

- Placement Officer / TPO is implemented.
- Placement Lite is a complete multi-role workflow.
- Student placement workflow is functional.
- Employer placement drive participation is functional.
- Placement role lifecycle is closed.
- Placement permission matrix is enforced.
- Placement is enterprise-ready or production-ready.

### 10.6 Recommended Fix Mode Plan (P0–P3)

**P0 — Critical (role foundation)**

1. Add `placement_officer` to `app_role_enum` via `ALTER TYPE`.
2. Update `profiles_role_check` and `valid_role` CHECK constraints to include `placement_officer`.
3. Add `placement_officer` to all placement RLS policies (`placement_drives_admin_all`, `placement_eligibility_rules_admin_all`, `placement_eligibility_overrides_admin_all`, `student_placement_profiles_admin_all`, `companies_admin_crm_*`).
4. Add `placement_officer` to all placement RPC guards (`schedule_interview`, `record_interview_feedback`, `create_placement_offer`, `withdraw_placement_offer`, `update_application_pipeline_status`, `get_drive_applicants`, `get_eligible_students_for_drive`, `get_placement_drive_summary`).
5. Add `placement_officer` to `frontend/src/utils/roles.js` (ROLE_OPTIONS, ROLE_LABELS, isRole).
6. Add `placement_officer` to `BASE_PERMISSIONS` in `AuthContext.js` with scoped permissions (NOT `access:all`).
7. Add `placement_officer` to `allowRoles` arrays for placement routes in `App.js`.

**P1 — High (UI wiring)**

8. Add placement menu items to `Navigation.js` (visible to admin, super_admin, placement_officer).
9. Add placement quick-links to `AdminDashboard.js`.
10. Route `StudentPlacementProfileSection` and `StudentPlacementStatusSection` in `App.js` at `/placement/profile` and `/placement/status` (student/alumni only).
11. Add student-facing placement pages: eligible drives list, apply-to-drive, my applications, my interviews, my offers.
12. Add employer-facing drive participation UI (view linked drives, opt-in).

**P2 — Medium (lifecycle)**

13. Add admin-created staff invite flow for placement_officer accounts.
14. Add placement_officer onboarding (first-login redirect, profile setup).
15. Add placement notification templates (drive published, interview scheduled, offer sent).
16. Add `placement_officer` canonical test account to `_canonical-accounts.ts`.

**P3 — Low (E2E proof)**

17. Write E2E tests for all 13 minimum expected journeys.
18. Add negative tests (placement_officer cannot access `/admin/users`, `/admin/payments`, `/admin/settings`, etc.).
19. Add RLS policy tests for placement_officer CRUD on placement tables.
20. Add RPC guard tests for placement_officer on placement RPCs.

---

## 11. File Evidence Index

| Area | File | Lines |
|------|------|-------|
| DB enum | `supabase/migrations/20241207_000000_baseline_schema.sql` | 201-208 |
| DB constraint | `supabase/migrations/20241207_000000_baseline_schema.sql` | 2774-2776 |
| Dead placement_officer ref | `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql` | 510 |
| RLS policies | `supabase/migrations/20241207_000000_baseline_schema.sql` | 62051-62707 |
| RPC guards | `supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` | 54-755 |
| Student eligibility RPC | `supabase/migrations/20241207_000000_baseline_schema.sql` | 7136-7175 |
| Offer response RPC | `supabase/migrations/20241207_000000_baseline_schema.sql` | 31565-31624 |
| Frontend roles | `frontend/src/utils/roles.js` | 4-42 |
| BASE_PERMISSIONS | `frontend/src/contexts/AuthContext.js` | 74-129 |
| ProtectedRoute | `frontend/src/components/Auth/ProtectedRoute.js` | 41-43 |
| Placement routes | `frontend/src/App.js` | 519-536 |
| Post-login redirect | `frontend/src/App.js` | 175-176, 204-209 |
| Navigation (no placement) | `frontend/src/components/Layout/Navigation.js` | 73-92 |
| AdminDashboard (no placement) | `frontend/src/components/Dashboard/AdminDashboard.js` | 1-658 |
| Registration roles | `frontend/src/components/Auth/EnhancedRegister.js` | 160-162 |
| Orphaned student components | `frontend/src/components/Placement/StudentPlacementProfileSection.jsx` | 1-240 |
| Orphaned student components | `frontend/src/components/Placement/StudentPlacementStatusSection.jsx` | 1-178 |
| Placement API (student fns) | `frontend/src/api/placementApi.js` | 149-401 |
| Canonical accounts (no PO) | `frontend/tests/e2e/_canonical-accounts.ts` | 15-25 |
| Only placement test | `frontend/tests/e2e/placement-feature-flag.spec.ts` | 1-23 |

---

PLACEMENT_ROLE_WORKFLOW_CLOSURE_DISCOVERY_COMPLETE
