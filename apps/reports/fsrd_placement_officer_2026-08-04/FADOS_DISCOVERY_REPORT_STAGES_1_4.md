# FSRD Discovery Report — Placement Officer Stages 1-4

**Run ID:** 2026-08-04-placement-officer
**Auditor:** Subagent 1 (read-only)
**Date:** 2026-08-04

---

## Summary

| Severity | Count |
|---|---|
| P0 | 2 |
| P1 | 3 |
| P2 | 5 |
| P3 | 1 |

---

## P0 Issues

### P0-1: PlacementDashboard-V3.jsx — Data Path Bug
- **File:** `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` line 84
- **Dimension:** 7 (Dashboard Intelligence)
- **Symptom:** Dashboard reads `summary?.counts || {}` but the `get_dashboard_summary_for_user` RPC returns counts at the TOP LEVEL of the JSON object (e.g., `summary.total_companies`, `summary.active_drives`), NOT nested under a `counts` key.
- **Impact:** All 3 stat cards (Companies, Active Drives, Outcomes) show 0 even when data exists.
- **Fix:** Change `const counts = summary?.counts || {};` to `const counts = summary || {};`

### P0-2: NIRF/NAAC Permission Mismatch
- **File:** `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` line 36
- **Dimension:** 12 (Permission Boundaries)
- **Symptom:** `canViewNirfNaac = hasPermission('placement_reports.view') && hasPermission('admin.console.access')` — PO has `view:placement_reports` but NOT `admin.console.access`.
- **Impact:** PO can never see NIRF/NAAC accreditation reports despite having the placement reports permission.
- **Fix:** Remove the `admin.console.access` requirement: `const canViewNirfNaac = hasPermission('placement_reports.view');`

---

## P1 Issues

### P1-1: ApprovalPendingScreen.jsx — Uses Dropped `profile.role` Column
- **File:** `apps/web/src/components/Auth/ApprovalPendingScreen.jsx` line 53
- **Dimension:** 1 (Flow Completeness)
- **Symptom:** `const role = profile?.role;` — the `role` column was dropped from profiles during SSOT migration. The profile object from `get_my_profile_full()` has no `role` field.
- **Impact:** `roleAwareComplete` always falls through to `alumniComplete` for ALL roles (including PO), potentially routing users incorrectly after approval.
- **Fix:** Use `profile?.primary_role || profile?.account_type` instead of `profile?.role`.

### P1-2: Dashboard RPC Missing PO role_data Branch
- **File:** `get_dashboard_summary_for_user` RPC (DB)
- **Dimension:** 7 (Dashboard Intelligence)
- **Symptom:** The RPC's `role_data` CASE only has branches for `employer` and `student/alumni`. PO falls through to `ELSE jsonb_build_object()` — empty role_data.
- **Impact:** Even after fixing the data path bug (P0-1), PO-specific role data is empty.
- **Fix:** Add a PO branch to the RPC with placement-specific counts.

### P1-3: Stat Cards Not Clickable
- **File:** `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` lines 100-124
- **Dimension:** 7 (Dashboard Intelligence)
- **Symptom:** Stat cards (Companies, Active Drives, Outcomes) are static `<div>` elements with no navigation.
- **Impact:** Users can't click through to manage companies, drives, or outcomes.
- **Fix:** Wrap stat cards in `<Link>` components pointing to `/admin/companies`, `/admin/placement-drives`, `/admin/placement-reports`.

---

## P2 Issues

### P2-1: EnhancedRegister.js — Form Validation Lacks ARIA Error Attributes
- **File:** `apps/web/src/components/Auth/EnhancedRegister.js` lines 485-599
- **Fix:** Add `aria-invalid` and `aria-describedby` to form inputs.

### P2-2: ApprovalPendingScreen.jsx — No Poll Countdown
- **File:** `apps/web/src/components/Auth/ApprovalPendingScreen.jsx` lines 16-22
- **Fix:** Add countdown timer showing next poll in X seconds.

### P2-3: InstitutionSetupPage.jsx — Progress Bar Lacks ARIA
- **File:** `apps/web/src/pages/InstitutionSetupPage.jsx` line 209
- **Fix:** Add `role="progressbar"` and `aria-valuenow`.

### P2-4: InstitutionSetupPage.jsx — Plain Text Loading
- **File:** `apps/web/src/pages/InstitutionSetupPage.jsx` lines 196-202
- **Fix:** Replace "Loading…" with spinner/skeleton.

### P2-5: Dashboard Stat Cards Not Clickable (also P1-3 above from UX perspective)
- Already captured as P1-3.

---

## P3 Issues

### P3-1: EnhancedRegister.js — No Keyboard Navigation Documentation
- **File:** `apps/web/src/components/Auth/EnhancedRegister.js` lines 413-422
- **Fix:** Add visible hint for keyboard navigation.

---

## Strengths

1. AbortController timeouts in signup (30s) and onboarding (45s)
2. ARIA live regions for error notifications in ApprovalPendingScreen
3. ARIA progressbar with full attributes in OnboardingWizard
4. Permission-gated components in dashboard using hasPermission() hook
5. Empty states with CTAs in dashboard placement pipeline
6. RPC timeout (8s) with Promise.race in dashboard
7. Skeleton loading states in dashboard
8. Poll failure handling with error accumulation
9. RoleDashboardGuard for route protection
10. PO available as invite role in InstitutionSetupPage (correct entry point — PO is invite-only, NOT self-service)

---

## Design Note

PO is NOT a self-service role. It is invite-only via InstitutionSetupPage or admin assignment. The signup form correctly excludes PO from role selection. This is by design.
