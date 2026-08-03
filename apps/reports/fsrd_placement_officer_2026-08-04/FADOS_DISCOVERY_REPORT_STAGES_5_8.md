# FSRD Discovery Report — Placement Officer Stages 5-8

**Run ID:** 2026-08-04-placement-officer
**Auditor:** Subagent 2 (read-only)
**Date:** 2026-08-04

---

## Summary

| Severity | Count |
|---|---|
| P0 | 0 |
| P1 | 2 |
| P2 | 18 |
| P3 | 21 |

---

## Key Patterns

### Pattern 1: Missing AbortController (12 instances, P2)
All API calls in useEffect and async handlers across stages 5-8 lack AbortController for timeout/cancellation. Files affected:
- AdminCompaniesPage.jsx, AdminCompanyDetailPage.jsx, AdminCompanyEditPage.jsx, AdminCompanyCreatePage.jsx
- AdminPlacementDrivesPage.jsx, AdminPlacementDriveCreatePage.jsx, AdminPlacementDriveDetailPage.jsx, AdminPlacementDriveEditPage.jsx
- AdminPlacementDriveCreateJobPage.jsx, AdminPlacementDriveLinkJobsPage.jsx
- AdminJobApplicationEditPage.jsx, AdminDriveApplicantsPage.jsx, AdminDriveInterviewsPage.jsx, AdminDriveOffersPage.jsx, AdminDriveEligibilityPage.jsx
- PlacementFunnelChart.jsx, DepartmentPlacementReport.jsx, JobPostingFunnel.jsx, AdminPlacementReportsPage.jsx

### Pattern 2: Missing ARIA on Tabs/Modals/Forms (15 instances, P3)
Tab buttons lack `aria-controls`, tab panels lack `role="tabpanel"`, modals lack `role="dialog"`, form inputs lack `aria-describedby`/`aria-invalid`.

### Pattern 3: Fire-and-Forget Notifications (4 instances, P2)
Notification calls (notifyStudentsDrivePublished, notifyPlacementStatusChange, notifyInterviewScheduled, notifyOfferCreated) lack try-catch error handling.

---

## P1 Issues

### P1-1: AdminPlacementReportsPage.jsx — YoY Comparison Not Implemented
- **File:** `apps/web/src/components/Admin/placement/AdminPlacementReportsPage.jsx` lines 130-132
- **Dimension:** 7 (Dashboard Intelligence)
- **Symptom:** `handleCompareYears` is a stub that just shows a message.
- **Fix:** Implement actual YoY comparison logic with data fetching.

### P1-2: AdminJobApplicationEditPage.jsx — Missing Interview/Offer/Feedback Features
- **File:** `apps/web/src/components/Admin/placement/AdminJobApplicationEditPage.jsx`
- **Dimension:** 1 (Flow Completeness)
- **Symptom:** Only supports status update. Missing interview scheduling, offer creation, feedback recording.
- **Note:** These features exist in the drive tab components (AdminDriveApplicantsPage, AdminDriveInterviewsPage, AdminDriveOffersPage). The standalone application edit page is minimal by design — the full workflow is in the drive detail tabs.
- **Fix:** Consider redirecting to the drive detail applicants tab instead of a standalone edit page, OR add the missing features.

---

## Strengths (22 found)

1. AdminCompaniesPage — Kanban view with drag-drop, saved views, dual view modes
2. AdminCompanyDetailPage — Comprehensive tabbed workspace, inline notes, audit trail
3. AdminCompanyEditPage — Form validation via validateCompanyCrm
4. AdminCompanyCreatePage — Form validation with inline errors
5. AdminPlacementDrivesPage — Recently viewed drives, KPI cards, archive/unarchive
6. AdminPlacementDriveCreatePage — Clone functionality, form validation
7. AdminPlacementDriveDetailPage — Comprehensive 6-tab workspace, drive lifecycle, student notification
8. AdminPlacementDriveEditPage — Form validation, datetime conversion helper
9. AdminPlacementDriveCreateJobPage — Minimal job creation, auto-link to drive
10. AdminPlacementDriveLinkJobsPage — Clear empty state, shows only linkable jobs
11. AdminJobApplicationEditPage — Loading states with skeleton, not found state
12. AdminDriveApplicantsPage — Pagination, bulk eligibility override, interview scheduling, feedback recording
13. AdminDriveInterviewsPage — List/Calendar toggle, week navigation, conflict detection, multi-round support
14. AdminDriveOffersPage — Offer creation with file upload, offer letter viewing, withdrawal, notification indicators
15. AdminDriveEligibilityPage — Eligibility rule CRUD, eligible student preview, override history
16. PlacementFunnelChart — Real-time funnel data, CSV export, filters, conversion rates
17. DepartmentPlacementReport — Department-wise breakdown, color-coded rate badges, bar chart
18. JobPostingFunnel — Job selector, conversion rates, avg days to offer
19. AdminPlacementReportsPage — 7-tab reports, CSV export with permission gating, funnel visualization
20. shared/EmptyState — Reusable with role="status", aria-hidden on icon
21. shared/StatusBadge — Comprehensive status mapping, consistent colors
22. shared/FormField — Reusable form components, min-h-[44px] touch targets

---

## Note on Permission Boundaries

The subagent flagged 12 P1 "permission boundary" issues. However, ALL routes in PlacementRoutes.jsx are already gated by `ProtectedRoute` with `requiredPermission` (e.g., `manage:company_crm`, `manage:placement_drives`, `view:placement_reports`). The route-level protection is the authoritative gate. Component-level permission checks would be defense-in-depth but are NOT P1 issues — the routes are already protected. These are reclassified as P3 (defense-in-depth recommendations).
