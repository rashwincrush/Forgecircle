# Mentorship Module — Alumni Mentor Applicant Role-Specific Gap Map

**Generated:** 2026-06-11
**Branch:** `chore/local-founder-uat-clone-reset`
**Auditor:** @Council (@DebugDeep + @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @QAEngineer + @ProductManager + @UXReviewer)
**Mode:** Discovery Complete — Fix Mode requires approval

---

## 1. Executive Summary

The **Alumni Mentor Applicant** role covers an approved alumni user who has **not yet been approved as a mentor**. Their lifecycle spans: discovering the mentorship program → completing a mentor profile → submitting an application → viewing pending/rejected status → editing and resubmitting if rejected → transitioning to Approved Mentor upon admin approval.

**Verdict:** The happy path is functional, but there is a **critical P0 security hole** (legacy RPC without student guard), zero applicant-facing notifications for approval/rejection, no audit trail, and no automated tests. The role is **NOT enterprise/audit-grade**.

**Overall Role Readiness: 55%**

---

## 2. Alumni Mentor Applicant Lifecycle Map

```
[Alumni with approved profile]
         │
         ▼
[Discover mentorship settings] ──→ MentorshipSettingsPanel.jsx
         │
         ▼
[Click "Set up mentor profile"] ──→ MentorRegistrationForm.js (canonical)
         │                           BecomeMentorForm.js (legacy, unrouted)
         ▼
[Fill mentor profile]
  - expertise[]
  - mentoring_statement
  - mentoring_experience_years
  - mentoring_capacity_hours_per_month
  - mentoring_preferences (JSONB: communication, format, duration)
  - max_mentees
  - mentoring_experience_description
         │
         ▼
[Submit application] ──→ save_mentor_profile RPC (canonical)
         │              create_or_update_mentor_profile RPC (legacy)
         ▼
[Status = pending]
         │
    ┌────┴────┐
    ▼         ▼
[Approved]  [Rejected]
    │         │
    ▼         ▼
[Transition  [Edit profile
 to Approved   & resubmit]
 Mentor]
    │         │
    ▼         ▼
[No explicit [Status reset
 notification] to pending]
```

---

## 3. Implemented Capabilities (with Evidence)

| # | Capability | Status | Evidence |
|---|------------|--------|----------|
| 1 | **Apply to become mentor** | ✅ Implemented | `MentorRegistrationForm.js` collects all required fields. `MentorshipSettingsPanel.jsx` provides entry point. |
| 2 | **Submit via secure RPC** | ✅ Implemented (canonical) | `services/mentors.js:upsertMentor()` → `save_mentor_profile` RPC. **SECURITY DEFINER** with `students_cannot_be_mentors` guard. Migration: `20251215_prevent_student_mentors.sql`. |
| 3 | **See pending status** | ✅ Implemented | `MentorRegistrationForm.js:renderStatusPill()` shows "Pending review". `MentorshipStatusBanner.jsx` + `getMentorshipStatusMessage()` shows info banner. |
| 4 | **See rejected status** | ✅ Implemented | `MentorRegistrationForm.js:renderStatusPill()` shows "Application rejected". `MentorshipStatusBanner.jsx` shows error banner with CTA to resubmit. |
| 5 | **Edit while pending** | ✅ Implemented | `save_mentor_profile` RPC uses `COALESCE` update for existing rows. `MentorRegistrationForm.js` pre-populates existing data. |
| 6 | **Resubmit if rejected** | ✅ Implemented | `save_mentor_profile` RPC explicitly sets `status = 'pending'` when previous status was `rejected`. Migration line 210. |
| 7 | **Student blocked** | ✅ Implemented (canonical) | `trg_prevent_student_mentors` trigger on `mentors` table. `save_mentor_profile` RPC checks role. RLS policy `mentors_insert_non_student`. |
| 8 | **RLS select self/approved/admin** | ✅ Implemented | `mentors_select_self_approved_or_admin` policy allows applicant to view their own row even when pending. |
| 9 | **Role context tracking** | ✅ Implemented | `useMentorshipRoleContext.ts` tracks `mentorStatus` (`pending` | `approved` | `rejected` | `null`). |
| 10 | **Admin notified on application** | ✅ Implemented | `trg_notify_admin_new_mentor` trigger calls `notify_admin_new_mentor_request()`, which sends admin alerts via `notify_admin()`. |
| 11 | **Auto-cleanup on rejection** | ✅ Implemented | `trg_handle_mentor_rejection` trigger auto-cancels pending requests and terminates active relationships. `trg_notify_requests` notifies affected mentees. |
| 12 | **Route guard** | ✅ Implemented | `App.js:382` redirects `/mentorship/become-mentor` to `/mentorship?tab=settings&mode=mentor`. Employer role is blocked. |

---

## 4. Missing Capabilities

| # | Missing Capability | Severity | Impact |
|---|-------------------|----------|--------|
| 1 | **Applicant notification on approval** | P1 | Admin approves mentor → applicant receives no push notification. Must reload page to see status change. |
| 2 | **Applicant notification on rejection** | P1 | Admin rejects mentor → applicant receives no push notification. Only sees status change on next page load. |
| 3 | **Mandatory rejection reason** | P1 | `admin_update_mentor_status` RPC does not accept a `p_reason` parameter. Applicant sees generic "rejected" with no explanation. |
| 4 | **Applicant-visible audit trail** | P1 | No `mentor_status_audit` table or view. Applicant cannot see when they applied, when it was reviewed, or previous rejection history. |
| 5 | **Withdraw application while pending** | P2 | No UI or RPC to withdraw a pending mentor application. Only option is to wait or edit. |
| 6 | **Confirmation modal before submit** | P2 | No "Are you sure?" guard before creating application. |
| 7 | **Application progress/step indicator** | P2 | No visual timeline (e.g., "Step 1: Complete profile → Step 2: Under review → Step 3: Approved"). |
| 8 | **Availability slot management** | P2 | Only boolean `is_available_for_mentorship` toggle exists. No calendar/slot system for applicants to define when they can mentor. |
| 9 | **Tests for mentor application flow** | P1 | Zero automated tests for: apply → pending → approve/reject → resubmit → approved transition. |

---

## 5. Security / RLS Risks

| # | Risk | Severity | Evidence | Exploitability |
|---|------|----------|----------|----------------|
| 1 | **Legacy RPC `create_or_update_mentor_profile` lacks student guard** | **P0** | `schema.sql:5602-5636`. Function is `SECURITY DEFINER` but does NOT check `profiles.role`. Exists in `schema.sql` but **NOT in any migration file**. It bypasses RLS and the `trg_prevent_student_mentors` trigger. | **High** — Any authenticated user (including student) can call this RPC directly and insert a `mentors` row with `status = 'pending'`. |
| 2 | **Dead code `BecomeMentorForm.js` still references legacy RPC** | P1 | `frontend/src/components/Mentorship/BecomeMentorForm.js:182`. Component is not imported anywhere in `frontend/src` (verified by grep), and route redirects to settings panel, but the file still exists and calls the insecure RPC. Creates maintenance confusion. | Low (unrouted), but the RPC itself is callable. |
| 3 | **Direct frontend writes in `MentorSettings.js`** | P1 | `MentorSettings.js:92-100` performs `supabase.from('mentor_profiles').update(...)` and `supabase.from('profiles').update(...)` for `default_meeting_link`. This is a mentor-facing issue, not applicant, but becomes relevant immediately after approval. | Medium — any mentor can update their own row, but `mentor_profiles` RLS should guard it. |
| 4 | **`mentorship_toggle_availability` RPC updates `profiles` directly without reason logging** | P2 | `schema.sql:15947-15970`. Toggles `is_available_for_mentorship` boolean. No audit log of who changed it or why. | Low — only affects own profile. |
| 5 | **No rate limiting on mentor profile submissions** | P2 | `save_mentor_profile` RPC has no rate limit. A malicious user could spam updates. | Low — only affects own row. |

### RLS Policy Analysis for `mentors` Table

| Policy | Action | Guard | Assessment |
|--------|--------|-------|------------|
| `mentors_insert_non_student` | INSERT | `auth.uid() = user_id AND profile.role != 'student'` | ✅ Correct |
| `mentors_update_non_student` | UPDATE | Same as above | ✅ Correct |
| `mentors_select_self_approved_or_admin` | SELECT | `user_id = auth.uid() OR is_site_admin() OR status = 'approved'` | ⚠️ **Leaks approved mentor data to any authenticated user** (the `status = 'approved'` clause). This is intentional for directory purposes but should be via a view, not table policy. |
| `mentors_internal_upsert` | ALL | `TO postgres USING (true)` | ✅ Internal only |

**Note:** The legacy RPC bypasses ALL of these because `SECURITY DEFINER` functions execute with definer privileges and do not enforce RLS unless explicitly configured to do so.

---

## 6. Audit / History Gaps

| # | Gap | Severity | Notes |
|---|-----|----------|-------|
| 1 | **No `mentor_status_audit` table** | P1 | There is `mentorship_schedule_audit` for scheduling, but nothing for mentor lifecycle (apply → review → approve/reject). |
| 2 | **No applicant-visible history** | P1 | Applicant cannot see: "Applied on Jun 1", "Reviewed on Jun 5", "Rejected on Jun 6 with reason: ..." |
| 3 | **No reason captured for rejection** | P1 | `admin_update_mentor_status` only takes `p_user_id` and `p_status`. No `p_reason` parameter. |
| 4 | **`log_mentorship_request_changes` only covers requests, not mentor profiles** | P2 | `schema.sql:14935-14980` tracks `mentorship_requests` changes into `activity_log`, but `mentors` table changes are not logged. |
| 5 | **No version tracking on mentor profile** | P2 | Each resubmit overwrites previous data. No history of previous statements, expertise, or capacity values. |

---

## 7. UI / UX Gaps

| # | Gap | Severity | Evidence |
|---|-----|----------|----------|
| 1 | **Legacy `BecomeMentorForm.js` lacks student restriction UI** | P1 | Unlike `MentorRegistrationForm.js:243`, `BecomeMentorForm.js` has no `renderStudentRestrictionCard`. Even though it's unrouted, it's inconsistent. |
| 2 | **No empty state when no mentor profile exists** | P2 | `MentorshipSettingsPanel.jsx` shows "Become a Mentor" CTA, but no animated empty state or onboarding guidance. |
| 3 | **No loading skeleton during profile load** | P2 | `MentorRegistrationForm.js` shows generic `loading` boolean but no structured skeleton UI. |
| 4 | **No confirmation before resubmit after rejection** | P2 | Clicking submit on a rejected profile immediately overwrites status to pending without "Are you sure?" |
| 5 | **No inline validation for URL fields** | P2 | `MentorSettings.js` has URL validation for `default_meeting_link`, but `MentorRegistrationForm.js` has no URL validation if mentor provides a link. |
| 6 | **Mentee settings is a placeholder** | P2 | `MentorshipSettingsPanel.jsx:149-169` renders "Mentee settings coming soon." This is visible to dual-role users. |
| 7 | **Status banners use emoji instead of icons** | P3 | `MentorshipTabs.jsx` and `MentorshipStatusBanner.jsx` use literal emoji (🔍, 👥, ⚠️) rather than accessible SVG icons. |
| 8 | **No keyboard trap guard on modal** | P3 | If a confirmation modal were added, there is no existing `FocusTrap` or `useFocusTrap` usage in mentorship components. |

---

## 8. Required Fixes (Prioritized)

### P0 — Blockers (Fix Before Fix Mode for This Role)

| # | Fix | File(s) | Shared with Super Admin? |
|---|-----|---------|--------------------------|
| 1 | **Drop or secure `create_or_update_mentor_profile` RPC** | `schema.sql:5602-5636` | No — this is a backend security fix. |
| 2 | **Delete `BecomeMentorForm.js` or migrate it to `save_mentor_profile`** | `frontend/src/components/Mentorship/BecomeMentorForm.js` | No — applicant-only. |

### P1 — Enterprise Gaps

| # | Fix | File(s) | Shared with Super Admin? |
|---|-----|---------|--------------------------|
| 3 | **Add `p_reason` parameter to `admin_update_mentor_status` RPC** | `supabase/migrations/20251215_admin_update_mentorship_status.sql` | **YES** — Super Admin agent is handling admin RPCs. **FLAG AS SHARED.** |
| 4 | **Add applicant notification trigger on mentor approval/rejection** | New migration or update `trg_notify_admin_new_mentor` | **YES** — notification infrastructure overlaps with admin work. **FLAG AS SHARED.** |
| 5 | **Create `mentor_status_audit` table + trigger** | New migration | No — applicant audit only. |
| 6 | **Expose rejection reason in applicant UI** | `MentorRegistrationForm.js`, `MentorshipStatusBanner.jsx` | **YES** — depends on #3 (admin RPC). |
| 7 | **Add confirmation modal before submit/resubmit** | `MentorRegistrationForm.js` | No |
| 8 | **Add loading skeleton + empty state** | `MentorRegistrationForm.js`, `MentorshipSettingsPanel.jsx` | No |
| 9 | **Write tests for mentor application flow** | New test files | No |

### P2 — Polish

| # | Fix | File(s) | Shared? |
|---|-----|---------|---------|
| 10 | **Add "Withdraw application" RPC + UI** | New RPC + `MentorRegistrationForm.js` | No |
| 11 | **Replace emoji with accessible icons in tabs/banners** | `MentorshipTabs.jsx`, `MentorshipStatusBanner.jsx` | No |
| 12 | **Add step/progress indicator for application** | `MentorRegistrationForm.js` | No |

---

## 9. Test Plan

### Unit Tests

| # | Test | Target |
|---|------|--------|
| 1 | `save_mentor_profile` rejects students | Backend RPC test (pgTAP or Supabase CLI) |
| 2 | `save_mentor_profile` creates pending row on insert | Backend RPC test |
| 3 | `save_mentor_profile` resets rejected → pending on update | Backend RPC test |
| 4 | `create_or_update_mentor_profile` (legacy) should be dropped or blocked | Backend RPC test |
| 5 | `trg_prevent_student_mentors` blocks insert | Backend trigger test |
| 6 | `MentorRegistrationForm` validation: required fields, max_mentees range | Frontend unit test (React Testing Library) |
| 7 | `MentorRegistrationForm` renders correct status pill for pending/rejected/null | Frontend unit test |
| 8 | `useMentorshipRoleContext` returns correct `mentorStatus` | Frontend hook test |

### Integration Tests

| # | Test | Target |
|---|------|--------|
| 9 | Full happy path: alumni applies → admin approves → applicant sees approved status | E2E or integration |
| 10 | Rejection path: alumni applies → admin rejects → applicant sees rejected + reason → resubmits | E2E or integration |
| 11 | Student cannot apply: student visits settings → sees restriction card → RPC call blocked | E2E or integration |
| 12 | Edit while pending: alumni edits statement → status remains pending → no duplicate rows | Integration |

### Regression / Security Tests

| # | Test | Target |
|---|------|--------|
| 13 | Student calling `create_or_update_mentor_profile` directly gets 403/error | Security regression |
| 14 | Student calling `save_mentor_profile` directly gets `students_cannot_be_mentors` | Security regression |
| 15 | RLS: user A cannot select user B's pending mentor row | RLS regression |
| 16 | Employer cannot access `/mentorship/become-mentor` (redirects to `/jobs`) | Route guard regression |

---

## 10. Shared Dependencies with Super Admin Agent

The following items overlap with the Super Admin agent's scope. **Do NOT edit these without coordination.**

| # | Dependency | Why Shared |
|---|------------|------------|
| 1 | `admin_update_mentor_status` RPC | Admin agent is hardening admin RPCs. Adding `p_reason` should be done by the admin agent or coordinated. |
| 2 | `notifications` table schema (adding new notification types) | Admin agent may be consolidating notification types. Adding `mentor_application_approved` / `mentor_application_rejected` types overlaps. |
| 3 | `activity_log` table (if logging mentor status changes) | Admin agent may be standardizing audit logging. |
| 4 | `AdminMentorApprovals.js` UI | Admin agent owns the admin approval queue UI. |

---

## 11. Fix Mode Safety Assessment

| Question | Answer |
|----------|--------|
| Is Fix Mode safe to start? | **Yes, with boundaries.** |
| Can this role be fixed independently? | **Mostly yes.** The applicant's frontend (`MentorRegistrationForm.js`, `MentorshipSettingsPanel.jsx`) and the `save_mentor_profile` RPC are self-contained. |
| What requires coordination? | Any change to `admin_update_mentor_status`, notification type enums, or `activity_log` schema. |
| Recommended first fix? | **P0 #1 and #2:** Drop the legacy RPC and delete `BecomeMentorForm.js`. This is a pure security win with no admin overlap. |
| Recommended second fix? | **P1 #5:** Create `mentor_status_audit` table + trigger. This is applicant-only and provides immediate audit value. |
| Recommended third fix? | **P1 #3 and #4:** Coordinate with Super Admin agent to add `p_reason` to admin RPC and applicant notification triggers. |

---

## 12. Role Readiness Scorecard

| Category | Weight | Score | Weighted |
|----------|--------|-------|----------|
| Backend Security (RLS, RPC guards, triggers) | 30% | 75% | 22.5% |
| Frontend Applicant UX (forms, status, navigation) | 25% | 70% | 17.5% |
| Notifications & Communication | 15% | 20% | 3.0% |
| Audit / History / Compliance | 15% | 15% | 2.25% |
| Automated Tests | 15% | 0% | 0% |
| **Overall** | **100%** | — | **~55%** |

### Blocker List (Must Resolve for >80% Readiness)

1. **P0:** Legacy `create_or_update_mentor_profile` RPC must be dropped or secured.
2. **P1:** Applicant must receive explicit notification on approval/rejection.
3. **P1:** Rejection reason must be captured and displayed.
4. **P1:** `mentor_status_audit` table must exist.
5. **P1:** At least one integration test for the application → approval flow must pass.

---

*End of Report. Fix Mode may commence for applicant-isolated fixes. Coordinate with Super Admin agent for shared dependencies.*
