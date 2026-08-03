# FSRD Discovery Report — Placement Officer Stages 9-11

**Run ID:** 2026-08-04-placement-officer
**Auditor:** Subagent 3 (read-only)
**Date:** 2026-08-04

---

## Summary

| Severity | Count |
|---|---|
| P0 | 3 (design decisions) |
| P1 | 4 |
| P2 | 12 |
| P3 | 8 |

---

## P0 Issues (Design Decisions Required)

### P0-1: NIRF/NAAC Reports — Permission Mismatch (DUPLICATE of Stages 1-4 P0-2)
- **File:** `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` line 36
- **Symptom:** PO has `view:placement_reports` but dashboard also requires `admin.console.access`.
- **Fix:** Remove `admin.console.access` requirement. PO should see NIRF/NAAC with just `view:placement_reports`.

### P0-2: Mentorship Effectiveness Report — PO Lacks `mentorship.manage`
- **File:** `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` line 34
- **Symptom:** `canViewMentorshipReports = hasPermission('mentorship.manage')` — PO lacks this permission.
- **Design Decision:** Should PO see mentorship effectiveness reports? This is relevant to placement outcomes (mentorship → placement correlation). **Recommendation:** Add `mentorship.view_reports` permission for PO, OR change the gate to `hasPermission('view:placement_reports')` since mentorship effectiveness is a placement-adjacent report.
- **Current behavior:** Correctly hidden from PO. Not a bug if PO should not see mentorship data.

### P0-3: Alumni Engagement/Cohort Tracking — PO Lacks `directory.alumni.view`
- **File:** `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` line 35
- **Symptom:** `canViewAlumniEngagement = hasPermission('directory.alumni.view')` — PO lacks this permission.
- **Design Decision:** Should PO see alumni engagement/cohort tracking? This is relevant to placement outcomes (alumni engagement → referral impact). **Recommendation:** PO already has `view:alumni_directory` in the Android Permissions.kt. The web app's authUtils.js should match. Add `view:alumni_directory` to PO permissions in authUtils.js.
- **Current behavior:** Correctly hidden from PO. Not a bug if PO should not see alumni directory data.

---

## P1 Issues

### P1-1: OutcomeEvidenceCenterPage.jsx — No Explicit PO Permission Gating
- **File:** `apps/web/src/components/Admin/OutcomeEvidenceCenterPage.jsx` line 14
- **Fix:** Add `hasPermission('view:placement_reports')` check.

### P1-2: NIRFPlacementReport.jsx — No Component-Level Permission Check
- **File:** `apps/web/src/components/Dashboard/NIRFPlacementReport.jsx`
- **Fix:** Add permission check at component level.

### P1-3: NAACAlumniOutcomeReport.jsx — No Component-Level Permission Check
- **File:** `apps/web/src/components/Dashboard/NAACAlumniOutcomeReport.jsx`
- **Fix:** Add permission check at component level.

### P1-4: EventsList.js / CreateEvent.js — PO Lacks `events:create`
- **File:** `apps/web/src/components/Events/EventsList.js` line 154, `apps/web/src/components/Events/CreateEvent.js` line 108
- **Symptom:** PO has `access:events` but not `events:create`. Create button hidden for PO.
- **Design Decision:** Should PO create events? PO manages placement drives (which include event scheduling). **Recommendation:** Add `events:create` to PO permissions in authUtils.js to match Android Permissions.kt which includes event management for placement staff.
- **Current behavior:** PO can view events but not create them. May be by design.

---

## P2 Issues (ARIA + Empty States)

1. AdminReferralImpactPage — Missing ARIA labels on filters, no empty state for filtered results
2. AdminPlacementAuditTrailPage — Missing ARIA labels on filter select, loading spinner lacks aria-live
3. OutcomeEvidenceCenterPage — Date filter inputs lack ARIA labels
4. AccreditationReportsPage — Report type selector buttons lack ARIA radio roles, Suspense fallback lacks aria-live
5. NIRFPlacementReport — Export button lacks ARIA label when disabled
6. NAACAlumniOutcomeReport — Export button lacks ARIA label when disabled
7. CohortTrackingDashboard — Table lacks caption
8. MessagingSystem — Tab switching lacks ARIA tab pattern (already fixed in Employer run)
9. EventsList — View mode toggle lacks ARIA button group
10. CreateEvent — Form inputs lack ARIA error associations
11. NotificationSettings — Tab switching lacks ARIA tab pattern
12. Profile.js — Form fields lack comprehensive ARIA labels

---

## P3 Issues

1. AdminReferralImpactPage — No date range filter
2. AdminPlacementAuditTrailPage — No date range filter, no inline error UI
3. OutcomeEvidenceCenterPage — No empty state when all metrics are zero
4. MentorshipEffectivenessReport — No export functionality
5. AlumniEngagementScore — No export functionality
6. NIRFPlacementReport — Empty state lacks actionable guidance
7. EventsList — No inline error UI
8. NotificationSettings — No error state handling for save failures

---

## Strengths (12 found)

1. AdminReferralImpactPage — PlacementFeatureGate wrapper, useDataActionGuard for export
2. AdminPlacementAuditTrailPage — Clean ACTION_LABELS mapping, good empty/loading states
3. OutcomeEvidenceCenterPage — Excellent date range filter with quick filters, useDataActionGuard
4. PlacementOutcomesTab — Comprehensive CSV export with metadata
5. AccreditationReportsPage — React.lazy/Suspense for code splitting
6. NIRF/NAACReports — Recharts visualization, consistent export pattern
7. MessagingSystem — AbortController timeout, debounced refresh, realtime subscriptions
8. EventsList — ErrorBoundary, calendar normalization with timezone handling
9. CreateEvent — Image validation with magic byte check, form validation, organizer prefill
10. NotificationSettings — Category-based structure, quiet hours, restore defaults
11. HelpCenter — Role-aware contextual help links, Radix Popover for accessibility
12. Sidebar Navigation — PO-specific sidebar filtering (home, placement, communities)

---

## Permission Alignment Note

The Android app's `Permissions.kt` grants PO `view:alumni_directory` but the web app's `authUtils.js` does NOT include this permission. This is a cross-platform inconsistency. The web app should match the Android app's permission set for PO.
