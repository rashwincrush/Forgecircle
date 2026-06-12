# EVENTS MODULE DEEP FORENSIC ENTERPRISE DISCOVERY REPORT

**Repo:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Date:** 2026-06-12
**Branch:** `chore/local-founder-uat-clone-reset`
**Auditor:** FADOS V4 Council — @DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer + @LegacyRouteHunter + @TestArchitect + @UXDesigner + @AccessibilityAuditor + @PaymentsCompliance + @DataIntegrityAuditor
**Mode:** DEEP DISCOVERY ONLY — NO FILES EDITED

---

## 1. EXECUTIVE VERDICT

**Verdict: READY FOR FIX MODE**

The Events module is functionally complete for its defined existing scope, but it contains **security gaps, route duplication, legacy dead code, direct-write bypasses, and UI/UX polish issues** that must be resolved before it can be considered production-candidate ready.

### Evidence Summary
- **10 active routed components** and **10 active child components/hooks/APIs** form a coherent module.
- **6 legacy/deprecated files** remain in the tree; 5 are dead code with zero importers, 1 (`EventFeedbackDashboard.js`) is still imported and reachable via a weakly guarded nested route.
- **3 duplicate or conflicting routes** create guard-strength mismatches.
- **Direct writes** to `events`, `event_attendees`, `event_rsvps`, `event_feedback`, and `event_payment_settings` exist in the frontend; most self-writes are protected by RLS, but **moderation approve/reject and organizer delete bypass RPCs** and lack audit logging.
- **Payment system** is correctly manual/mock-only with feature flags and a working self-review guard.
- **Feedback system** has a canonical modern path (RPC-guarded, 7-day deadline, multi-dimensional ratings) and a legacy path (direct-write, weak/no deadline check).
- **RLS policies** for payment tables, storage, and attendee/RSVP tables are comprehensive. Core `events` table RLS exists but approval/rejection flows rely on client-side `reviewed_by` timestamps rather than server-side audit.
- **Accessibility** has P1/P2 gaps (missing `aria-labels` on icon buttons, no focus trap for modals, form errors not linked to fields).
- **Test coverage** is minimal for Events: only 2 Playwright E2E specs, no unit/regression tests for permission logic, feedback deadlines, or payment guards.

### P0 Blockers (Must Fix Before Production)
1. **Duplicate route** `/admin/events/:id/feedback` defined twice in `App.js` (lines 273 and 446).
2. **Legacy nested route** `/events/:id/feedback-dashboard` (`EventsPage.js:50-58`) has **no role check** — any authenticated user can reach it; guard is only inside the component (`EventFeedbackDashboard.js:78`).
3. `EventModerationPanel.jsx` has **no internal admin role check** — relies solely on route-level guard.
4. `moderationApi.js` performs **direct `.update()`** on `events` for approve/reject — no RPC, no `SECURITY DEFINER` audit trail, no state-machine validation.
5. `EventDetail.js:338` performs **direct `.delete()`** on `events` — no RPC, no organizer-delete audit trail.
6. `CreateEvent.js` and `EditEvent.js` perform **direct writes** to `events` and `event_payment_settings` instead of RPCs, bypassing server-side transition validation and atomic audit.

### P1 Issues (Fix Before Founder Manual Testing)
1. Six deprecated files should be removed: `Events.js`, `EventDetails.js`, `CreateEventForm.js`, `EditEventForm.js`, `EventFeedback.js`, `EventFeedbackDashboard.js`.
2. Duplicate create routes `/events/create` and `/events/new` should consolidate.
3. `EventDetail.js` contains **two redundant inline feedback submit functions** (`handleFeedbackSubmit` and `submitFeedback`, lines 540-673) that do direct writes to `event_feedback`; one is unused and both bypass the canonical `submit_event_feedback` RPC.
4. `requirements` and `amenities` are collected in `CreateEvent.js` form state but **not persisted** in the submit payload.
5. `EventFeedback.js` (legacy) does **not enforce the 7-day feedback window**.
6. `EventFeedbackForm.jsx` disables editing after submission; no update path exists.

### P2 Issues (Fix Before Production Candidate Review)
1. Accessibility: missing `aria-label` on MUI `IconButton` in `EventCard.js` and `EventRow.js`; no focus trap for image/delete/attendees modals; form errors not linked via `aria-describedby`.
2. Keyboard navigation for modals lacks focus restoration after close.
3. Empty states and loading skeletons are inconsistent between MUI (legacy dashboard) and Tailwind (modern screens).
4. No regression tests for event RSVP guards, payment self-review, feedback deadline enforcement, or role-based route access.
5. `EventFeedbackPage.jsx` deadline math uses local `Date` without explicit timezone; `eventDate` could be invalid if both `end_date` and `start_date` are null.

---

## 2. FILES INSPECTED

### Active & Routed (10)

| # | File | Route | Role Access |
|---|------|-------|-------------|
| 1 | `frontend/src/pages/EventsPage.js` | `/events/*` | `RequireCompleteProfile` + `ProtectedRoute` `access:events` |
| 2 | `frontend/src/components/Events/EventsList.js` | `/events/` (nested) | `access:events` |
| 3 | `frontend/src/components/Events/EventDetail.js` | `/events/:id` (nested) | `access:events` |
| 4 | `frontend/src/components/Events/CreateEvent.js` | `/events/create`, `/events/new` | `admin`/`super_admin` + `events:create` |
| 5 | `frontend/src/components/Events/EditEvent.js` | `/events/edit/:id`, `/events/:id/edit` | `admin`/`super_admin` + `events:create` |
| 6 | `frontend/src/components/Events/EventFeedbackPage.jsx` | `/events/:id/feedback` | `access:events` |
| 7 | `frontend/src/components/Events/MyRegistrationsList.js` | `/events/my-registrations` | `access:events` + `RequireCompleteProfile` |
| 8 | `frontend/src/components/Admin/EventFeedbackReport.js` | `/admin/events/:id/feedback` | `admin`/`super_admin` + `access:all` |
| 9 | `frontend/src/components/Events/EventModerationPanel.jsx` | `/admin/events/moderation` | `admin`/`super_admin` + `access:all` |
| 10 | `frontend/src/components/Admin/PaymentVerificationQueue.jsx` | `/admin/payments` | `admin`/`super_admin` + `access:all` |

### Active Child Components / Hooks / APIs (10)

| # | File | Imported By |
|---|------|-------------|
| 1 | `frontend/src/components/Events/EventCard.js` | `EventsList.js` |
| 2 | `frontend/src/components/Events/EventRow.js` | `EventsList.js` |
| 3 | `frontend/src/components/Events/EventCalendar.js` | `EventsList.js` (lazy) |
| 4 | `frontend/src/components/Events/PriorityStrip.js` | `EventsList.js` |
| 5 | `frontend/src/components/Events/EventFeedbackForm.jsx` | `EventFeedbackPage.jsx` |
| 6 | `frontend/src/hooks/useEventData.js` | `EventDetail.js`, `EventFeedbackPage.jsx`, `MyRegistrationsList.js` |
| 7 | `frontend/src/hooks/useEventFeedback.js` | `EventFeedbackForm.jsx` |
| 8 | `frontend/src/hooks/usePayments.js` | `CreateEvent.js`, `EditEvent.js`, `EventDetail.js`, `PaymentVerificationQueue.jsx`, `MyRegistrationsList.js` |
| 9 | `frontend/src/api/payments.js` | `usePayments.js` |
| 10 | `frontend/src/components/common/ImageWithFallback.jsx` | `EventDetail.js`, `EventCard.js`, `EventRow.js`, `PriorityStrip.js`, `MyRegistrationsList.js` |

### Legacy / Deprecated / Dead Code (6)

| # | File | Status | Importers | Risk |
|---|------|--------|-----------|------|
| 1 | `frontend/src/components/Events/Events.js` | Deprecated header comment | **Zero** | P2 — dead code |
| 2 | `frontend/src/components/Events/EventDetails.js` | Deprecated header comment | **Zero** | P2 — dead code |
| 3 | `frontend/src/components/Events/CreateEventForm.js` | Deprecated header comment | **Zero** | P2 — dead code |
| 4 | `frontend/src/components/Events/EditEventForm.js` | Deprecated header comment | **Zero** | P2 — dead code |
| 5 | `frontend/src/components/Events/EventFeedback.js` | Legacy direct-write feedback form | **Zero** (orphaned) | P1 — bypasses RPC |
| 6 | `frontend/src/components/Events/EventFeedbackDashboard.js` | Imported by `EventsPage.js:9` | `EventsPage.js` | **P0** — weak route guard |

### Test Files (2)

| # | File | Type |
|---|------|------|
| 1 | `frontend/tests/e2e/create-event-admin.spec.ts` | Playwright E2E |
| 2 | `frontend/tests/e2e/create-event-mock.spec.ts` | Playwright E2E |

---

## 3. ROUTE MAP

### Canonical Routes

| Path | Component | Guard |
|------|-----------|-------|
| `/events` | `EventsPage` → `EventsList` | `RequireCompleteProfile` + `ProtectedRoute` `access:events` |
| `/events/:id` | `EventsPage` → `EventDetail` | `RequireCompleteProfile` + `ProtectedRoute` `access:events` |
| `/events/new` | `EventsPage` → `CreateEvent` | `ProtectedRoute` `allowRoles=[admin,super_admin]` + `events:create` |
| `/events/:id/edit` | `EventsPage` → `EditEvent` | `ProtectedRoute` `allowRoles=[admin,super_admin]` + `events:create` |
| `/events/:id/feedback` | `EventFeedbackPage` | `ProtectedRoute` `access:events` |
| `/events/my-registrations` | `MyRegistrationsList` | `RequireCompleteProfile` + `ProtectedRoute` `access:events` |
| `/admin/events/moderation` | `EventModerationPanel` | `ProtectedRoute` `access:all` |
| `/admin/events/:id/feedback` | `EventFeedbackReport` | `ProtectedRoute` `access:all` |
| `/admin/payments` | `PaymentVerificationQueue` | `ProtectedRoute` `allowRoles=[admin,super_admin]` + `access:all` |

### Duplicate Routes

| Duplicate Path | Locations | Components | Verdict |
|----------------|-----------|------------|---------|
| `/events/create` | `App.js:270` | `CreateEvent` | **Redirect to `/events/new`** |
| `/events/new` | `App.js:271`, `EventsPage.js:19` | `CreateEvent` | Keep canonical |
| `/events/edit/:id` | `App.js:269` | `EditEvent` | Keep (top-level) |
| `/events/:id/edit` | `EventsPage.js:30` | `EditEvent` | Keep (nested) — both guarded identically |
| `/admin/events/:id/feedback` | `App.js:273` AND `App.js:446` | `EventFeedbackReport` | **P0 — remove line 446** |

### Legacy / Risky Routes

| Path | Location | Component | Guard Strength | Risk |
|------|----------|-----------|----------------|------|
| `/events/:id/feedback-dashboard` | `EventsPage.js:50-58` | `EventFeedbackDashboard` | Only `user` existence; no `RequireCompleteProfile`, no role check | **P0** — component-level redirect only |

### Recommended Canonical Route Decisions

1. **Create:** `/events/new` is canonical. Remove `/events/create` from `App.js` or add `<Navigate replace>`.
2. **Edit:** Keep both `/events/edit/:id` (top-level) and `/events/:id/edit` (nested) since both have identical strong guards. Optionally redirect one to the other.
3. **Admin Feedback:** Keep `/admin/events/:id/feedback` (line 273). **Remove duplicate at line 446**.
4. **Legacy Feedback Dashboard:** Remove the nested route `/events/:id/feedback-dashboard` from `EventsPage.js`. Redirect organizers to `/admin/events/:id/feedback` and non-organizers to `/events/:id/feedback`.

---

## 4. PERSONA PERMISSION MATRIX

### Base Permissions (from `AuthContext.js` lines 74-192)

| Persona | `access:events` | `events:create` | `access:all` | Notes |
|---------|-----------------|-----------------|--------------|-------|
| `super_admin` approved | ✅ | ✅ | ✅ | Full permissions |
| `admin` approved | ✅ | ✅ | ✅ | Full permissions |
| `alumni` approved | ✅ | ❌ | ❌ | Can RSVP, volunteer, submit feedback |
| `student` approved | ✅ | ❌ | ❌ | Can RSVP, volunteer, submit feedback |
| `employer` approved | ✅ | ❌ | ❌ | Can RSVP, volunteer, submit feedback |
| `student` pending | ✅ | ❌ | ❌ | `derivePermissions` grants `access:events` to pending students (line 154) |
| `alumni` pending | ✅ | ❌ | ❌ | Same pending logic |
| `employer` pending | ✅ | ❌ | ❌ | Same pending logic |
| `rejected` user | ❌ | ❌ | ❌ | Empty permission set (line 143) |
| `blocked` / read-only | ❌ | ❌ | ❌ | Only `access:dashboard` (line 188) |
| `unauthenticated` | ❌ | ❌ | ❌ | Redirected to `/login` |

### Action-Level Permission Matrix

| Action | UI Permission | Route Permission | Backend / RLS | Verdict |
|--------|---------------|------------------|---------------|---------|
| Access `/events` | `hasPermission('access:events')` | `ProtectedRoute` `requiredPermission="access:events"` | `events` SELECT filtered by `is_published=true` + `approval_status='approved'` for non-admins (`EventsList.js:102-104`) | **ALIGNED** |
| See draft events | Hidden unless `isAdmin` (`EventsList.js:61`) | `isAdmin` prop passed from `EventsPage` | Backend filters bypassed for admin | **ALIGNED** |
| See pending events | Hidden unless `isAdmin` | Same | Same | **ALIGNED** |
| See rejected events | Hidden unless `isAdmin` | Same | Same | **ALIGNED** |
| See unpublished events | Hidden unless `isAdmin` | Same | Same | **ALIGNED** |
| Create events | Button hidden unless `hasPermission('events:create')` (`CreateEvent.js:118`) | `allowRoles=[admin,super_admin]` + `events:create` | RLS enforces `organizer_id = auth.uid()` | **ALIGNED** |
| Edit events | Button hidden unless `hasPermission('events:create')` (`EditEvent.js:71`) | Same | Same | **ALIGNED** |
| Delete events | Button hidden unless `isOrganizerOrAdmin` (`EventDetail.js:99`) | Route is `access:events` | `events` DELETE via RLS | **ALIGNED** |
| Moderate events | Admin-only UI | `access:all` | Direct write via `moderationApi.js` (no RPC) | **MISMATCH** — direct write, no RPC |
| RSVP / Attend | Button shown if not attendee (`EventDetail.js:891`) | `access:events` | `event_attendees` upsert; RLS enforces `user_id = auth.uid()` | **ALIGNED** |
| Cancel RSVP | Button shown if attendee (`EventDetail.js:881`) | `access:events` | `event_attendees` delete; RLS enforces `user_id = auth.uid()` | **ALIGNED** |
| Volunteer | Checkbox shown if `allowVolunteering` (`EventDetail.js:901`) | `access:events` | `event_rsvps` upsert; RLS enforces `user_id = auth.uid()` | **ALIGNED** |
| Submit payment proof | Form shown if `isPaidEvent` (`EventDetail.js:80`) | `access:events` | `submit_event_payment` RPC | **ALIGNED** |
| Use mock payment | Button shown if `mockPaymentsEnabled` (`EventDetail.js:78`) | `access:events` | Same RPC | **ALIGNED** |
| Submit feedback | CTA shown if `canShowFeedback` (`EventDetail.js:98`) | `access:events` | `submit_event_feedback` RPC; RLS enforces `user_id = auth.uid()` | **ALIGNED** |
| View feedback report | Admin-only UI | `access:all` | Direct SELECT on `event_feedback` | **MISMATCH** — component lacks internal role check |
| View attendees | Button shown if `isOrganizerOrAdmin` | `access:events` | Direct SELECT on `event_attendees` | **ALIGNED** |
| Download volunteer CSV | Button shown if `isOrganizerOrAdmin` | `access:events` | `admin_get_event_volunteers` RPC | **ALIGNED** |
| Access admin payment queue | Admin-only UI | `allowRoles=[admin,super_admin]` + `access:all` | `event_payment_records` SELECT via RLS | **ALIGNED** |
| Access legacy feedback dashboard | Not in navigation | `/events/:id/feedback-dashboard` only checks `user` | `EventFeedbackDashboard.js:78` checks `organizer_id` | **BLOCKER** — weak route guard |
| Mutate via direct URL | N/A | Route guards block | RLS blocks | **ALIGNED** |

### Critical Mismatches

1. **Moderation uses direct write.** `moderationApi.js` (lines 6-17, 19-31) calls `.update()` directly on `events`. There is no RPC, no `SECURITY DEFINER` audit function, and no validation that the caller is an admin beyond the route guard.
2. **EventFeedbackDashboard.js reachable with weak guard.** The nested route in `EventsPage.js` only checks `user`, not `isAdmin` or `RequireCompleteProfile`. The component then checks `organizer_id` and redirects, but this is UI-level, not route-level.
3. **EventFeedbackReport.js has no internal guard.** It relies entirely on the `ProtectedRoute` at line 273/446. If the route duplicate is cleaned up incorrectly, the component has no fallback.

---

*END OF PART 1*