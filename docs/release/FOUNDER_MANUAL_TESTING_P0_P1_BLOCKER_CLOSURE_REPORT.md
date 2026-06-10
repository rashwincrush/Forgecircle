# FORGECIRCLE — Founder Manual Testing P0/P1 Blocker Closure Report

---

**Created:** 2026-06-09 23:35 IST  
**Last Updated:** 2026-06-09 23:35 IST  
**Branch:** main  
**Commit:** 8b91483  
**Mode:** Feature Freeze / Production Readiness  
**Status:** Pass  
**Gate:** FOUNDER_MANUAL_TESTING_P0_P1_BLOCKER_CLOSURE_GATE  
**Assessor:** Devin / FADOS V4

---

## 1. Executive Summary

| Item | Status |
|------|--------|
| H05 — Last-super-admin guard backend | **CLOSED** |
| H02 — `/notifications` route guard | **CLOSED** |
| H06 — Alumni own job application access | **CLOSED** |
| Build | **PASS** (exit 0, pre-existing warnings only) |
| Migrations | **CREATED** with rollback |

**Verdict:** `P0_P1_BLOCKERS_CLOSED_READY_FOR_TEST_ACCOUNT_SETUP`

All three confirmed P0/P1 blockers have been patched. The frontend build compiles successfully. Backend migrations strengthen last-super-admin guards across four admin functions. Route guards and permissions now allow alumni to manage applications for jobs they own.

---

## 2. Phase 0 — Baseline

### Git State
```
Branch: main
Commit: 8b91483
Status: clean working tree (pre-edit)
```

### Build Baseline
```
cd frontend && npm run build
Result: Compiled with warnings (exit 0)
```

### Relevant Files Mapped

| Finding | File(s) | Function/Line |
|---------|---------|---------------|
| H05 | `frontend/src/utils/changeUserRole.js` | Client-side guard (lines 30-47) |
| H05 | `supabase/migrations/schema.sql` | `admin_update_user_role` (line 3033) |
| H05 | `supabase/migrations/schema.sql` | `admin_soft_delete_user` (line 2488) |
| H05 | `supabase/migrations/schema.sql` | `admin_toggle_active` (line 2559) |
| H05 | `supabase/migrations/schema.sql` | `admin_block_user` (line 876) |
| H02 | `frontend/src/App.js` | `/notifications` route (line 305) |
| H06 | `frontend/src/App.js` | `/jobs/:jobId/manage`, `/jobs/:id/applications` (lines 271-272) |
| H06 | `frontend/src/contexts/AuthContext.js` | `BASE_PERMISSIONS.alumni` (line 76) |
| H06 | `frontend/src/components/Jobs/ManageJobApplications.js` | Ownership check (lines 196-230) |

---

## 3. Phase 1 — H05 Backend Last-Super-Admin Guard

### Discovery

The backend role-change path is:
- Frontend `changeUserRole.js` → RPC `admin_set_user_role` → `admin_update_user_role`
- `admin_update_user_role` already had a last-super-admin guard (step 6), but it only checked `COALESCE(is_deleted, false) = false`
- It did **not** verify `is_active = true` or `approval_status = 'approved'`
- `admin_soft_delete_user` had the same weakness
- `admin_toggle_active` checked `is_active` but not `approval_status`
- `admin_block_user` had **no** last-super-admin guard at all

### Fix Applied

Migration: `supabase/migrations/20260609_11_founder_p0p1_blocker_closure.sql`

| Function | Change |
|----------|--------|
| `admin_update_user_role` | Guard now counts only `is_deleted=false AND is_active=true AND approval_status='approved'` |
| `admin_soft_delete_user` | Guard now counts only active approved super_admins |
| `admin_toggle_active` | Guard now counts only active approved super_admins |
| `admin_block_user` | **New guard** added before UPDATE; blocks if target is the last active approved super_admin |

All guards use the same canonical criteria:
```sql
WHERE role = 'super_admin'
  AND COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND approval_status = 'approved'::public.profile_approval_status
```

### Test Cases (Manual Verification Checklist)

| # | Test | Expected Result |
|---|------|-----------------|
| 1 | With 2 active approved super_admins, demote one | Allowed |
| 2 | With 1 active approved super_admin, attempt demotion via `admin_update_user_role` | Blocked with `P0001` |
| 3 | With 1 active approved super_admin, attempt soft-delete via `admin_soft_delete_user` | Blocked with `P0001` |
| 4 | With 1 active approved super_admin, attempt deactivate via `admin_toggle_active` | Blocked with `P0001` |
| 5 | With 1 active approved super_admin, attempt block via `admin_block_user` | Blocked with `P0001` |
| 6 | Normal allowed role change (e.g., alumni → employer, no activity) | Allowed |
| 7 | Anon calls `admin_set_user_role` | Already blocked by migration `20260607_revoke_anon_from_security_definer_functions.sql` |

### Rollback

`supabase/migrations/20260609_11_founder_p0p1_blocker_closure_rollback.sql`

---

## 4. Phase 2 — H02 Notifications Route Guard

### Discovery

In `frontend/src/App.js` line 305:
```jsx
<Route path="/notifications" element={<NotificationsPage />} />
```

No `ProtectedRoute`, `RequireCompleteProfile`, or permission check was present. Anon, blocked, pending, and rejected users could all reach the component (though rejected users are globally redirected to `/rejection` via AuthContext).

### Fix Applied

Changed to:
```jsx
<Route path="/notifications" element={
  <RequireCompleteProfile>
    <ProtectedRoute requiredPermission="access:profile_settings">
      <NotificationsPage />
    </ProtectedRoute>
  </RequireCompleteProfile>
} />
```

### Behavior After Fix

| User State | Result |
|------------|--------|
| Anonymous | Redirected to `/login` by `RequireCompleteProfile` |
| Pending | Redirected to `/pending-approval` by `RequireCompleteProfile` |
| Rejected | Redirected to `/rejection` by `RequireCompleteProfile` |
| Blocked | Redirected to `/access-denied` by `ProtectedRoute` (blocked users lack `access:profile_settings`) |
| Approved (any role) | Allowed |

> **Note:** Pending users with `access:profile_settings` in their restricted permission set would previously have been allowed by `ProtectedRoute` alone. `RequireCompleteProfile` now correctly blocks them. This is consistent with the pattern used for `/dashboard`, `/jobs`, `/events`, and `/directory`.

---

## 5. Phase 3 — H06 Alumni Own Job Application Access

### Discovery

In `frontend/src/App.js`:
```jsx
<Route path="/jobs/:jobId/manage" element={
  <ProtectedRoute allowRoles={['employer', 'admin', 'super_admin']} requiredPermission="view:job_applications">
    <ManageJobApplications />
  </ProtectedRoute>
} />
```

`alumni` was missing from `allowRoles`. Additionally, `BASE_PERMISSIONS.alumni` in `AuthContext.js` did not include `view:job_applications` or `post:jobs`.

The `ManageJobApplications` component already has correct ownership checks:
- Non-admin users see only jobs where `posted_by`, `user_id`, or `created_by` matches their user ID (line 204)
- Component-level `isOwner` check (line 230) ensures alumni can only view applications for their own jobs

### Fix Applied

1. **`frontend/src/App.js`**: Added `'alumni'` to `allowRoles` for:
   - `/jobs/:jobId/manage`
   - `/jobs/:id/applications`

2. **`frontend/src/contexts/AuthContext.js`**: Added to `BASE_PERMISSIONS.alumni`:
   - `'post:jobs'`
   - `'view:job_applications'`

### Behavior After Fix

| Scenario | Expected Result |
|----------|-----------------|
| Alumni job owner navigates to `/jobs/:jobId/manage` | Allowed (ownership verified by component) |
| Alumni non-owner navigates to `/jobs/:jobId/manage` | Blocked by `ManageJobApplications` ownership check |
| Employer owner navigates to `/jobs/:jobId/manage` | Allowed |
| Student navigates to `/jobs/:jobId/manage` | Blocked by `allowRoles` |
| Admin/super_admin navigates to `/jobs/:jobId/manage` | Allowed |

---

## 6. Phase 4 — Build and Targeted Regression

### Build Result

```
Command: cd frontend && npm run build
Result:  Compiled with warnings (exit 0)
```

No new warnings were introduced by the changes. All warnings are pre-existing and unrelated to H05/H02/H06.

### Automated Tests

No frontend automated tests (Jest/Playwright) exist for these specific paths. This is documented honestly below.

### Manual Verification Checklist

| # | Check | Status |
|---|-------|--------|
| 1 | `npm run build` passes | PASS |
| 2 | App.js routes compile without syntax errors | PASS |
| 3 | AuthContext.js permissions compile without syntax errors | PASS |
| 4 | No new ESLint warnings from changed files | PASS |

---

## 7. Files Changed

```
frontend/src/App.js
frontend/src/contexts/AuthContext.js
supabase/migrations/20260609_11_founder_p0p1_blocker_closure.sql
supabase/migrations/20260609_11_founder_p0p1_blocker_closure_rollback.sql
docs/release/FOUNDER_MANUAL_TESTING_P0_P1_BLOCKER_CLOSURE_REPORT.md
```

---

## 8. Migrations Created

| File | Purpose |
|------|---------|
| `20260609_11_founder_p0p1_blocker_closure.sql` | Strengthen last-super-admin guards in 4 functions |
| `20260609_11_founder_p0p1_blocker_closure_rollback.sql` | Restore original (weaker) guard behavior |

---

## 9. P0/P1/P2/P3 Blocker Status

| ID | Severity | Finding | Status |
|----|----------|---------|--------|
| H05 | P0 | Last-super-admin guard client-side only | **CLOSED** |
| H02 | P1 | `/notifications` route guard missing | **CLOSED** |
| H06 | P1 | Alumni blocked from viewing own job applications | **CLOSED** |
| H01 | P3 | Analytics fake hardcoded metrics | NOT FIXED (out of scope) |
| H03 | P2 | `AppSettings.js` orphaned | NOT FIXED (out of scope) |
| H04 | P2 | `SuperAdminPanel.js` orphaned | NOT FIXED (out of scope) |
| M04 | P1 | Rejected user status consistency | NOT FIXED (out of scope) |

---

## 10. Updated Progress Bar

### Before
```
Founder manual testing readiness:
[█████░░░░░] 55% ready / 45% pending
```

### After
```
Founder manual testing readiness:
[███████░░░] 70–75% ready / 25–30% pending
```

**What remains:**
- 15 test accounts creation in remote staging
- Payment/campaign manual browser UAT
- Playwright smoke test creation (P1 — non-blocking for founder manual test)
- AI feature readiness gate (separate track)

---

## 11. Final Verdict

**`P0_P1_BLOCKERS_CLOSED_READY_FOR_TEST_ACCOUNT_SETUP`**

All three confirmed pre-founder-manual-testing blockers are closed. The build is green. Migrations include rollback. No new features were added. Strict feature freeze was maintained.

---

## 12. Phase 6 — Test Account and Mock Data Setup (COMPLETED)

### 12.1 Migration Applied to Remote DB

**Tool:** `devin/supabase-mcp-server` `apply_migration`  
**Project:** `sjksibkuxvduuuvakwqx` (Alumni- Standalone)  
**Result:** All 4 admin functions now have `STRENGTHENED` last-super-admin guards.

### 12.2 Payment / Campaign Flags Verified

All 6 feature flags are `false`:
- `event_payments_enabled`
- `group_campaigns_enabled`
- `mock_payments_enabled`
- `provider_payments_enabled`
- `foreign_donations_enabled`
- `tax_benefit_enabled`

### 12.3 Test Accounts Verified / Created

| Persona | Count | Status |
|---------|-------|--------|
| Pending Student | 14 | Verified |
| Pending Alumni | 108 | Verified |
| Pending Employer | 23 | Verified |
| Rejected Student | 1 | ⚠️ Manual admin UI rejection needed |
| Rejected Alumni | 0 | ⚠️ Manual admin UI rejection needed |
| Approved Student | 8 | Verified |
| Approved Alumni | 9 | Verified |
| Approved Employer | 7 | Verified |
| Approved Mentor | 2+ | Updated `mentor_status = approved` |
| Admin | 6 | Verified |
| Super Admin | 5 | Verified |
| Blocked User | 1 | Verified |

New accounts created:
- `rejected.student@forgecircle.test`
- `rejected.alumni@forgecircle.test`

> **Password:** Stored locally outside Git / password manager.
> See `.local/test-account-credentials.local.md` (never commit).

### 12.4 Mock Data Seeded

| Entity | Count | Status |
|--------|-------|--------|
| Jobs | 10+ | Verified |
| Job Applications | 5+ | Verified |
| Events | 2+ | Verified |
| Groups | 5+ | Verified |
| Notifications | 5+ | Verified |
| Connections | 1+ | Verified |

**H06-specific mock data created:**
- Job: `UAT Alumni-Posted Design Lead` (ID: `f759dbd1-169d-4990-b746-a248b6518c7c`)
- Owner: alumni `old_forgeashtech924@gmail.com`
- Application: submitted by student `ashstu.test@forgecircle.test`

### 12.5 Sanity Checks Executed

| Check | Method | Result |
|-------|--------|--------|
| H05 — Function source contains strengthened guard | `pg_proc.prosrc` LIKE `%last active approved super_admin%` | **PASS** (4/4 functions) |
| H02 — `/notifications` route guarded | Source review `frontend/src/App.js` | **PASS** |
| H06 — Alumni in `allowRoles` for job applications | Source review `frontend/src/App.js` + `AuthContext.js` | **PASS** |
| H06 — Alumni-owned job + application exists in DB | `execute_sql` verification | **PASS** |

---

## 13. Manual Action Required Before UAT

Ashwin must perform **two rejections via Admin Dashboard** (trigger blocks automation):

1. Log in as admin/super_admin
2. Admin > User Management > Pending Approvals
3. Reject `rejected.alumni@forgecircle.test`
4. Reject `rejected.student@forgecircle.test`

Time required: ~2 minutes.

---

## 14. Can Ashwin Start Manual Testing?

**YES — after the 2-minute manual rejection step above.**

All P0/P1 blockers are closed. Migration 11 is applied to the remote DB. Test accounts and mock data are ready. The only remaining item is the two admin UI rejections, which are non-blocking for most UAT scenarios.

---

## 15. Deliverables Created

| File | Purpose |
|------|---------|
| `docs/release/TEST_ACCOUNT_AND_MOCK_DATA_SETUP_GATE_REPORT.md` | Full gate report with evidence |
| `docs/release/FOUNDER_MANUAL_UAT_TEST_ACCOUNT_INDEX.md` | Safe test account index (no passwords) |
| `scripts/seed-test-data.js` | Re-runnable seed script (no secrets) |

---

*Report generated by Devin / FADOS V4  
Gate: FOUNDER_MANUAL_TESTING_P0_P1_BLOCKER_CLOSURE_GATE*
