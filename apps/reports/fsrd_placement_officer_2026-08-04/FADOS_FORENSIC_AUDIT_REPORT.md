# FADOS Forensic Audit Report — Placement Officer
## Eagle + Persona + Router Combination Audit

**Run ID:** 2026-08-04-placement-officer
**Date:** 2026-08-04
**Auditors:** Eagle #2 (Gap Hunter), Eagle #5 (Kill), Eagle #6 (Reverse), Eagle #8 (War Game), UXComplaintBox, SecurityAudit + ThreatModeler, FlowCompletenessBlastRadiusOS, QAEngineer + Eagle #11 Commander

---

## CRITICAL FINDINGS (New P0s Found by Forensic Audit)

### NEW P0-1: RLS Policy Mismatch — PO Cannot Write Any Data

**Severity:** P0 (CRITICAL — role is non-functional for writes)
**Found by:** SecurityAudit + ThreatModeler

**The Bug:**
All PO-related tables (companies, placement_drives, job_applications, offer_letters, events) have RLS policies that require `tenant.members.manage` for INSERT/UPDATE/DELETE. But PO has `company.crm.manage` and `placement_drives.manage` — NOT `tenant.members.manage`.

**Evidence (RLS policies):**
```sql
-- companies_default_insert
WITH CHECK: (is_service_role() OR has_tenant_permission(tenant_id, 'tenant.members.manage'))
-- companies_default_update
USING: (is_service_role() OR has_tenant_permission(tenant_id, 'tenant.members.manage'))
-- placement_drives_default_insert
WITH CHECK: (is_service_role() OR has_tenant_permission(tenant_id, 'tenant.members.manage'))
-- events_default_insert
WITH CHECK: (is_service_role() OR has_tenant_permission(tenant_id, 'tenant.members.manage'))
```

**PO's actual DB permissions:**
```
company.crm.manage, events.access, groups.access, jobs.post,
messaging.send, news.access, notifications.access,
placement_drives.manage, placement_reports.view, profile.settings.access
```

**Impact:** PO can VIEW data (SELECT works via tenant membership EXISTS check) but:
- Cannot CREATE companies (INSERT blocked by RLS)
- Cannot EDIT companies (UPDATE blocked by RLS)
- Cannot DELETE companies (DELETE blocked by RLS)
- Cannot CREATE placement drives (INSERT blocked)
- Cannot EDIT/DELETE drives (UPDATE/DELETE blocked)
- Cannot CREATE events (INSERT blocked)
- Cannot CREATE offer letters (INSERT blocked)
- Cannot manage job applications (UPDATE blocked)

**The frontend grants `manage:company_crm` and `manage:placement_drives` but the backend RLS requires `tenant.members.manage`. Frontend says "yes", backend says "no".**

**Fix:** Update RLS policies to also accept `company.crm.manage` for companies, `placement_drives.manage` for placement_drives, etc. OR grant PO `tenant.members.manage` (too broad). OR create placement-specific RLS policies.

---

### NEW P0-2: ProtectedRoute Missing PO Case in roleAwareComplete

**Severity:** P0 (PO stuck in onboarding redirect loop)
**Found by:** Eagle #6 Reverse + FlowCompletenessBlastRadiusOS

**The Bug:**
`ProtectedRoute.js` line 136-139 has `roleAwareComplete` that checks profile completeness per role. I fixed this in `ApprovalPendingScreen.jsx` (added `placement_officer` case) but **did NOT fix it in `ProtectedRoute.js`**.

**Evidence:**
```javascript
// ProtectedRoute.js:136-139 — MISSING placement_officer case
const roleAwareComplete =
  effectiveRole === 'employer' ? employerComplete :
  effectiveRole === 'student' ? studentComplete :
  alumniComplete;  // ← PO falls through to alumniComplete!
```

**Impact:** PO with only `first_name` and `last_name` (no `graduation_year` or `degree_program`) will be perpetually redirected to `/onboarding` because `alumniComplete` requires those fields. PO is stuck in an onboarding loop.

**Fix:** Add `placement_officer` case to `ProtectedRoute.js:136-139`:
```javascript
const roleAwareComplete =
  effectiveRole === 'employer' ? employerComplete :
  effectiveRole === 'student' ? studentComplete :
  effectiveRole === 'placement_officer' ? hasBasicProfile :
  alumniComplete;
```

---

### NEW P0-3: events:create Not in DB — Only in Frontend Preview

**Severity:** P0 (PO cannot create events despite frontend permission)
**Found by:** SecurityAudit + Eagle #6 Reverse

**The Bug:**
I added `events:create` to PO in `authUtils.js` (PREVIEW_MOCK_PERMISSIONS), but the DB `role_permissions` table does NOT have an `events.create` permission for PO. The DB only has `events.access`.

**Evidence:**
```
DB PO permissions: events.access (NOT events.create)
Frontend preview: events:create (added by me)
```

**Impact:** In production, PO will not be able to create events. The frontend preview shows the permission, but the backend `has_tenant_permission()` will return false. The CreateEvent form will either fail on submit or the button will be visible but the API call will be rejected by RLS.

**Fix:** Add `events.create` (or `events.manage`) permission to PO in the DB `role_permissions` table. Also need to update RLS policies on `events` table to accept `events.create` for INSERT.

---

## HIGH FINDINGS (P1)

### P1-1: Dashboard Error State Has No Retry Logic
**Found by:** UXComplaintBox (UX-30) + Eagle #8 War Game
**Location:** PlacementDashboard-V3.jsx:43-66
**Issue:** Promise.race with 8s timeout, but no retry. Transient failures cause permanent zeros.
**Fix:** Add retry with exponential backoff. Show "Retrying..." indicator.

### P1-2: No Breadcrumbs on Any PO Detail Page
**Found by:** UXComplaintBox (UX-32)
**Location:** All placement admin pages
**Issue:** PO gets lost in deep navigation (Dashboard → Companies → Detail → Edit). No breadcrumb trail.
**Fix:** Add breadcrumb component to all detail pages.

### P1-3: Kanban Drag-and-Drop Has No Keyboard Alternative
**Found by:** UXComplaintBox (UX-26)
**Location:** AdminCompaniesPage.jsx:191-220
**Issue:** WCAG 2.1 Level A violation. Keyboard-only users cannot move companies between columns.
**Fix:** Add keyboard navigation (Tab to select, arrow keys to move, Space to drop).

### P1-4: Dashboard Grid Breaks on Tablets
**Found by:** UXComplaintBox (UX-04)
**Location:** PlacementDashboard-V3.jsx:127-135
**Issue:** Hardcoded `minmax(380px, 1fr)` causes horizontal scroll on tablets (768px). WCAG Reflow violation.
**Fix:** Use responsive breakpoints: `grid-cols-1 md:grid-cols-2`.

### P1-5: Fire-and-Forget Student Notification on Drive Publish
**Found by:** UXComplaintBox (UX-29) + Eagle #8 War Game
**Location:** AdminPlacementDriveDetailPage.jsx:151-169
**Issue:** `notifyStudentsDrivePublished` is fire-and-forget. If it fails, PO sees "Drive published" but students aren't notified. Silent failure.
**Fix:** Make notification synchronous or show explicit error if notification fails.

### P1-6: No Form Error Summaries
**Found by:** UXComplaintBox (UX-36)
**Location:** All placement admin forms
**Issue:** Validation errors are scattered across forms. No summary at top listing all errors.
**Fix:** Add error summary banner with links to each error field.

### P1-7: No Loading Skeletons on List Pages
**Found by:** UXComplaintBox (UX-40)
**Location:** AdminCompaniesPage, AdminPlacementDrivesPage
**Issue:** PO sees blank page or generic spinner during data fetch. No skeleton structure.
**Fix:** Add skeleton loaders matching content structure.

---

## MEDIUM FINDINGS (P2)

### P2-1: PostJob.js is 2,923 Lines — Unmaintainable Monolith
**Found by:** UXComplaintBox (UX-17)
**Issue:** 67 state variables, 15+ distinct interactions in one file.
**Fix:** Split into 10+ smaller components.

### P2-2: CreateEvent Form Has 21+ Fields — Form Fatigue
**Found by:** UXComplaintBox (UX-13)
**Issue:** Single form with 21+ fields. PO abandons event creation.
**Fix:** Split into multi-step wizard with smart defaults.

### P2-3: EditCompanyProfile Fetches 12 Columns but Form Shows 5
**Found by:** UXComplaintBox (UX-15)
**Location:** EditCompanyProfile.js:17-23, 41-44
**Issue:** API returns description, contact_email, founded_year, linkedin_url but form doesn't show them.
**Fix:** Add missing fields to form or stop fetching them.

### P2-4: Saved Views Feature Half-Implemented
**Found by:** UXComplaintBox (UX-24)
**Location:** AdminCompaniesPage.jsx:32-37, 76-88
**Issue:** Data structure supports custom views but no UI to create them.
**Fix:** Add "Save current view as..." button.

### P2-5: Recently Viewed Drives Don't Show Timestamp
**Found by:** UXComplaintBox (UX-21)
**Location:** AdminPlacementDrivesPage.jsx:173-193
**Issue:** localStorage stores `viewed_at` but UI only shows drive title.
**Fix:** Show relative timestamp: "Viewed 2h ago".

### P2-6: Approval Pending Auto-Refresh Has No Visible Countdown
**Found by:** UXComplaintBox (UX-11)
**Location:** ApprovalPendingScreen.jsx:16-22, 143-144
**Issue:** Auto-refreshes every 30s but no countdown, no progress indicator. PO thinks page is broken.
**Fix:** Add visible countdown timer: "Next check in 29s...".

### P2-7: Hardcoded Colors Instead of CSS Variables
**Found by:** UXComplaintBox (UX-20, UX-28)
**Location:** AdminPlacementDrivesPage.jsx:157-170, AdminPlacementDriveDetailPage.jsx:246-262
**Issue:** Hardcoded Tailwind colors (`bg-emerald-50`, `border-ocean-500`) instead of design system CSS variables.
**Fix:** Replace with CSS variables.

### P2-8: Missing AbortController on Dashboard Fetches
**Found by:** Eagle #2 Gap Hunter
**Location:** PlacementDashboard-V3.jsx:43-66, 68-82
**Issue:** No AbortController on fetchSummary or fetchDefaultJob. If user navigates away, requests continue.
**Fix:** Add AbortController and pass signal to fetch calls.

---

## LOW FINDINGS (P3)

### P3-1: "CRM" Badge on Stat Card is Meaningless
**Found by:** UXComplaintBox (UX-03)
**Fix:** Remove or replace with meaningful metric.

### P3-2: Redundant "Placement Pipeline" Card
**Found by:** UXComplaintBox (UX-05)
**Issue:** Bottom card duplicates info already in stat cards.
**Fix:** Remove redundant card.

### P3-3: Sidebar "Placement" Parent Not Clickable
**Found by:** UXComplaintBox (UX-07)
**Issue:** Parent label has no path. Clicking does nothing.
**Fix:** Make parent clickable or show all items as direct links.

### P3-4: Generic Error Messages Without Diagnostic Info
**Found by:** UXComplaintBox (UX-02, UX-12)
**Fix:** Include error type in message.

### P3-5: Technical Error Messages Shown to Users
**Found by:** UXComplaintBox (UX-35)
**Issue:** "File validation failed: file content does not match type" is gibberish to users.
**Fix:** Replace with user-friendly guidance.

### P3-6: No Draft Auto-Save Indicator on PostJob
**Found by:** UXComplaintBox (UX-33)
**Fix:** Show "Draft saved" toast and "Last saved" timestamp.

---

## EAGLE #5 KILL CANDIDATES

| ID | Target | Location | Verdict |
|---|---|---|---|
| KIL-1 | "Placement Pipeline" bottom card | PlacementDashboard-V3.jsx:175-203 | KILL IT — redundant with stat cards |
| KIL-2 | "CRM" badge on Companies card | PlacementDashboard-V3.jsx:105 | KILL IT — meaningless decoration |
| KIL-3 | `access:groups` permission for PO | authUtils.js:202 | KEEP BUT SIMPLIFY — PO may use groups for student cohorts |
| KIL-4 | `access:news` permission for PO | DB: news.access | KEEP AS-IS — PO may need to post placement news |
| KIL-5 | Mentorship widgets on PO dashboard | PlacementDashboard-V3.jsx:156-160 | KEEP AS-IS — already gated by permission, hidden for PO |
| KIL-6 | Alumni engagement widgets | PlacementDashboard-V3.jsx:143-153 | KEEP AS-IS — already gated, hidden for PO |

---

## EAGLE #8 WAR GAME — TOP 5 BREAKS

| ID | Angle | Scenario | Severity |
|---|---|---|---|
| WAR-1 | Adversarial | PO manipulates URL to /admin/users — blocked by ProtectedRoute (admin.console.access required) | SAFE |
| WAR-2 | Adversarial | PO manipulates URL to /directory — blocked by ProtectedRoute (view:alumni_directory required) | SAFE |
| WAR-3 | Performance | PO with 1000+ companies — no pagination on kanban, will crash browser | P1 |
| WAR-4 | Data Integrity | Two POs edit same drive simultaneously — no optimistic locking | P2 |
| WAR-5 | Integration | Dashboard RPC times out — no retry, permanent zeros | P1 |

---

## FLOW COMPLETENESS AUDIT

| Flow | Completeness | Issue |
|---|---|---|
| Login → Dashboard | PARTIAL | ProtectedRoute missing PO case (P0-2) |
| Create Company | BROKEN | RLS blocks INSERT (P0-1) |
| Create Drive | BROKEN | RLS blocks INSERT (P0-1) |
| Manage Applicants | BROKEN | RLS blocks UPDATE (P0-1) |
| Create Offer | BROKEN | RLS blocks INSERT (P0-1) |
| View Reports | COMPLETE | Works after P0-2 fix |
| Create Event | BROKEN | RLS blocks INSERT + no DB permission (P0-1, P0-3) |
| Message Users | COMPLETE | messaging.send granted |
| Export Data | PARTIAL | Export exists on some pages, not all |
| Profile Settings | COMPLETE | profile.settings.access granted |

---

## BLAST RADIUS OF P0/P1 FIXES

| Fix | Blast Radius | Risk |
|---|---|---|
| P0-1 (summary?.counts → summary) | LOW | Only affects PlacementDashboard, no downstream consumers |
| P0-2 (remove admin.console.access for NIRF) | MEDIUM | Other roles with placement_reports.view can now see NIRF — verify this is intended |
| P1-1 (profile.role → primary_role) | LOW | Only affects ApprovalPendingScreen, no other files use profile.role |
| P1-2 (PO branch in RPC) | LOW | Only affects PO role_data, other roles unchanged |
| P1-3 (stat cards clickable) | MEDIUM | Link targets must exist and be PO-accessible — verified |
| P1-4 (events:create in frontend) | HIGH | Frontend grants permission but DB doesn't have it — creates false positive (P0-3) |

---

## TEST COVERAGE GAPS

| Gap | Priority | Type |
|---|---|---|
| No test for P0-1 RLS mismatch | P0 | Integration |
| No test for P0-2 ProtectedRoute PO case | P0 | Unit |
| No test for P0-3 events:create DB permission | P0 | Integration |
| No test for dashboard RPC PO role_data | P1 | Integration |
| No test for PO permission boundaries | P1 | E2E |
| No test for PO CRUD on companies | P1 | E2E |
| No test for PO CRUD on drives | P1 | E2E |
| No test for PO offer letter creation | P1 | E2E |
| No test for PO event creation | P1 | E2E |
| No test for PO export functionality | P2 | E2E |

**Current PO test coverage: ~15%** (only placement-officer-inspector.spec.ts exists)

---

## SECURITY AUDIT SUMMARY

| Check | Status | Notes |
|---|---|---|
| PO cannot access admin routes | SAFE | ProtectedRoute blocks with admin.console.access |
| PO cannot access alumni directory | SAFE | ProtectedRoute blocks with view:alumni_directory |
| PO cannot cross tenant boundaries | SAFE | RLS SELECT uses tenant membership EXISTS |
| PO can write to placement tables | **BROKEN** | RLS requires tenant.members.manage, PO lacks it (P0-1) |
| PO can create events | **BROKEN** | No DB permission + RLS blocks (P0-3) |
| File upload validation | SAFE | Magic byte check on event images |
| Input sanitization | SAFE | XSS sanitization on PostJob fields |
| Audit trail | PARTIAL | Drive status changes logged, but not all PO actions |

---

## SUMMARY

### New P0s Found: 3
1. **RLS mismatch** — PO cannot write any data (companies, drives, events, offers, applications)
2. **ProtectedRoute missing PO case** — PO stuck in onboarding loop
3. **events:create not in DB** — Frontend grants it, backend doesn't

### New P1s Found: 7
- No retry logic on dashboard, no breadcrumbs, kanban not keyboard accessible, grid breaks on tablet, fire-and-forget notifications, no form error summaries, no loading skeletons

### New P2s Found: 8
- PostJob monolith, CreateEvent form fatigue, company profile missing fields, saved views half-implemented, no timestamps on recently viewed, no auto-refresh countdown, hardcoded colors, missing AbortController

### New P3s Found: 6
- Meaningless badges, redundant cards, non-clickable sidebar parent, generic errors, technical error messages, no draft save indicator

### Kill Candidates: 6 (2 KILL, 4 KEEP)

### Flow Completeness: 3 COMPLETE, 5 BROKEN, 2 PARTIAL

### Test Coverage: ~15% (critical gaps in P0 areas)

### Security: 4 SAFE, 2 BROKEN, 1 PARTIAL

---

## REVISED VERDICT

**Previous verdict: GO** — This was WRONG.

**Revised verdict: NO-GO** — The forensic audit found 3 new P0 issues that make the PO role non-functional:
1. PO cannot create/edit/delete ANY data (RLS mismatch)
2. PO gets stuck in onboarding loop (ProtectedRoute missing PO case)
3. PO cannot create events (DB permission missing)

**These must be fixed before GO.**

---

*Generated: 2026-08-04 | Forensic Audit | Eagle + Persona + Router Combination*
