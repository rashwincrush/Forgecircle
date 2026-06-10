# FOUNDER MANUAL UAT READINESS GATE

**Date:** 2026-06-10  
**Branch:** `main`  
**HEAD Commit:** `db57db6`  
**Auditor:** Devin / FADOS V4 Council  
**Mode:** Evidence-Based Readiness Assessment  
**Purpose:** Exact script and checklist for the founder to perform final manual browser testing before controlled selling  

---

## 1. Executive Summary

This document provides the **exact manual UAT script** and **readiness checklist** for the founder to validate ForgeCircle before moving to controlled sales demos.

**Overall Readiness Verdict: READY FOR FOUNDER MANUAL UAT with documented gaps.**

The product has a complete core feature set with solid RLS, auth, and permission architecture. The primary gaps are:
- Missing module-level feature flags (does not block UAT, but blocks production gating)
- Low automated test coverage (does not block manual UAT)
- No public preview for unauthenticated visitors (does not block UAT)

---

## 2. Pre-UAT Setup Checklist

### 2.1 Environment

- [ ] Start local frontend: `cd frontend && npm start`
- [ ] Verify local URL: `http://localhost:3000`
- [ ] Ensure local Supabase is running (or remote staging DB is connected)
- [ ] Verify build passes: `npm run build` (exit 0)

### 2.2 Test Accounts (from `.local/test-account-credentials.local.md`)

| # | Persona | Email | Password Status |
|---|---------|-------|-----------------|
| 1 | Pending Alumni | `alumni.test1@example.com` | Verify before UAT |
| 2 | Rejected Alumni | `rejected.alumni@forgecircle.test` | Verify before UAT |
| 3 | Rejected Student | `rejected.student@forgecircle.test` | Verify before UAT |
| 4 | Blocked User | `e2e.blocked@forgecircle.test` | Verify before UAT |
| 5 | Approved Student | `ashstu.test@forgecircle.test` | Verify before UAT |
| 6 | Approved Alumni | `e2e.alumni@forgecircle.test` | Verify before UAT |
| 7 | Approved Employer | `e2e.employer@forgecircle.test` | Verify before UAT |
| 8 | Approved Mentor | `alumni.test5@example.com` | Verify before UAT |
| 9 | Admin | `e2e.admin@forgecircle.test` | Verify before UAT |
| 10 | Super Admin | `e2e.superadmin@forgecircle.test` | Verify before UAT |

**⚠️ CRITICAL:** Passwords have NOT been rotated. Verify current passwords before starting UAT.

### 2.3 Database Verification

Run these checks before UAT:

```sql
-- Verify all test accounts exist and have correct roles/status
SELECT email, role, approval_status, is_fully_approved, is_active, blocked_at
FROM public.profiles
WHERE email LIKE '%forgecircle.test%' OR email LIKE '%example.com%'
ORDER BY role, approval_status;

-- Verify feature flags are in expected state
SELECT key, enabled FROM public.feature_flags ORDER BY key;

-- Verify no test account is in unexpected state
SELECT COUNT(*) as problem_accounts
FROM public.profiles
WHERE (approval_status = 'approved' AND is_fully_approved = false)
   OR (approval_status = 'rejected' AND is_fully_approved = true);
```

### 2.4 Feature Flag State for UAT

For founder UAT, all core modules should be enabled. Payment/campaign flags should be toggled on ONLY for manual testing:

```sql
-- Enable core modules (add these flags if missing)
UPDATE public.feature_flags SET enabled = true WHERE key IN (
  'jobs_enabled',
  'events_enabled',
  'groups_enabled',
  'mentorship_enabled',
  'messaging_enabled',
  'notifications_enabled'
);

-- For payment/campaign manual test ONLY:
UPDATE public.feature_flags SET enabled = true WHERE key IN (
  'event_payments_enabled',
  'group_campaigns_enabled',
  'mock_payments_enabled'
);

-- MUST remain disabled:
UPDATE public.feature_flags SET enabled = false WHERE key IN (
  'provider_payments_enabled',
  'tax_benefit_enabled',
  'foreign_donations_enabled',
  'placement_module_enabled'
);
```

---

## 3. Founder Manual UAT Script

### Phase 1 — Public / Anonymous Visitor (No Login)

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 1.1 | Open `http://localhost:3000` | Landing page loads with logo, hero, CTA buttons | | |
| 1.2 | Click "Login" | Redirects to `/login` with email/password form | | |
| 1.3 | Click "Register" | Redirects to `/register` with multi-step form | | |
| 1.4 | Click "Terms of Service" | Static terms page loads | | |
| 1.5 | Click "Privacy Policy" | Static privacy page loads | | |
| 1.6 | Click "Help" | Help center page loads | | |
| 1.7 | Click "Contact" | Contact page loads | | |
| 1.8 | Try to access `/jobs` directly | Redirects to `/login` | | |
| 1.9 | Try to access `/directory` directly | Redirects to `/login` | | |
| 1.10 | Try to access `/events` directly | Redirects to `/login` | | |

**Phase 1 Verdict:** ___________

---

### Phase 2 — Auth Lifecycle (Registration → Approval → Rejection → Blocking)

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 2.1 | Register as new student | Registration succeeds, redirect to `/pending-approval` | | |
| 2.2 | Check email for verification | Verification email sent (or mock shown) | | |
| 2.3 | Log in as pending user | Redirects to `/pending-approval` with status message | | |
| 2.4 | Verify pending page shows: "Account Pending Approval" | Message visible with logout option | | |
| 2.5 | Try to access `/jobs` as pending user | Redirects to `/pending-approval` | | |
| 2.6 | As admin, approve the pending user | User status changes to approved | | |
| 2.7 | Pending user (without reload) sees dashboard | Realtime update redirects to `/dashboard` | | |
| 2.8 | Log in as rejected user (`rejected.alumni@forgecircle.test`) | Redirects to `/rejection` with rejection reason | | |
| 2.9 | Try to access any protected route as rejected | Redirects to `/rejection` | | |
| 2.10 | Log in as blocked user (`e2e.blocked@forgecircle.test`) | Redirects to `/dashboard` with red blocked banner | | |
| 2.11 | Verify blocked banner shows: "Your account has been restricted" | Banner visible with reason and contact link | | |
| 2.12 | Try to access `/jobs` as blocked user | Redirects to `/access-denied` | | |
| 2.13 | Log out from any account | Redirects to landing page, session cleared | | |

**Phase 2 Verdict:** ___________

---

### Phase 3 — Student Role

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 3.1 | Log in as approved student | Redirects to `/dashboard` | | |
| 3.2 | Verify navigation shows: Dashboard, Directory, Events, Jobs, Mentorship, Groups, News, Messages | All items visible except Admin | | |
| 3.3 | Click "Alumni Directory" | Directory loads with search/filter, profile cards | | |
| 3.4 | Click a profile card | Public profile loads with contact info | | |
| 3.5 | Send connection request | Request sent, toast confirmation | | |
| 3.6 | Click "Job Portal" | Job listings load with filters, cards | | |
| 3.7 | Click a job card | Job detail loads with "Apply" button | | |
| 3.8 | Click "Apply" | Apply dialog opens with resume/message | | |
| 3.9 | Submit application | Application submitted, success toast | | |
| 3.10 | Click "Events" | Events page loads with calendar/list view | | |
| 3.11 | Click an event → RSVP | RSVP succeeds, confirmation toast | | |
| 3.12 | Click "Groups/Chapters" | Groups list loads | | |
| 3.13 | Join a group | Join succeeds, member count updates | | |
| 3.14 | Click "Mentorship" | Mentorship hub loads with tabs | | |
| 3.15 | Find mentors → Send request | Request sent, pending status shown | | |
| 3.16 | Click "Messages" | Messaging system loads with conversation list | | |
| 3.17 | Send a message to alumni | Message sent, appears in chat | | |
| 3.18 | Click "Profile Settings" | Profile edit page loads | | |
| 3.19 | Update profile → Save | Changes saved, toast confirmation | | |
| 3.20 | Verify student CANNOT see: Post Job, Create Event, Create Group, Admin Settings | These items hidden or access denied | | |

**Phase 3 Verdict:** ___________

---

### Phase 4 — Alumni Role (Including Job Leads)

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 4.1 | Log in as approved alumni | Redirects to `/dashboard` | | |
| 4.2 | Verify navigation shows all items | Same as student + all alumni permissions | | |
| 4.3 | Click "Job Portal" → "Post Job" | Post job form loads | | |
| 4.4 | Fill job details, select "Share as Alumni Lead" | Job created with `posted_by` = alumni | | |
| 4.5 | Verify job card shows "Shared by [Alumni Name]" | Label visible on job card/listing | | |
| 4.6 | Click alumni name on job card | Profile loads (subject to privacy rules) | | |
| 4.7 | As student, view the alumni-shared job | "Shared by [Name]" visible, can apply | | |
| 4.8 | As student, click "Contact Alumni" (if exists) | Should route to internal messaging only | | |
| 4.9 | Verify NO external email/phone exposed | Contact info locked, messaging enforced | | |
| 4.10 | As admin, view `/admin` → Job Verification | Alumni-shared job appears in moderation queue | | |
| 4.11 | Admin approves the job lead | Status changes to approved, notifications sent | | |
| 4.12 | Alumni receives approval notification | Notification bell shows new item | | |
| 4.13 | Click "Create Event" | Event creation form loads | | |
| 4.14 | Create event with payment mode = mock, amount = 500 | Event saved, payment settings visible | | |
| 4.15 | Click "Create Group" | Group creation form loads | | |
| 4.16 | Create group → Verify group appears in list | Group created, member count = 1 | | |
| 4.17 | Click "Mentorship" → "Become a Mentor" | Mentor registration form loads | | |
| 4.18 | Submit mentor application | Application submitted, pending approval | | |

**Phase 4 Verdict:** ___________

---

### Phase 5 — Employer Role

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 5.1 | Log in as approved employer | Redirects to `/jobs` (employer redirect) | | |
| 5.2 | Verify navigation shows: Dashboard, Jobs, Events, News, Messages | Directory and Groups hidden | | |
| 5.3 | Verify trying to access `/directory` redirects to `/jobs` | Redirect works | | |
| 5.4 | Verify trying to access `/groups` redirects to `/events` | Redirect works | | |
| 5.5 | Click "Post Job" | Post job form loads | | |
| 5.6 | Create job posting | Job created, appears in listings | | |
| 5.7 | Click "Manage Applications" | Application tracking loads | | |
| 5.8 | As student, apply to employer's job | Application appears in employer's tracking | | |
| 5.9 | Employer views application details | Applicant profile, resume, status visible | | |
| 5.10 | Employer changes status: submitted → shortlisted → interviewing | Status updates, applicant notified | | |
| 5.11 | Employer clicks "Company Profile" | Company profile edit loads | | |
| 5.12 | Update company info → Save | Changes saved | | |
| 5.13 | Verify employer CANNOT: Apply to jobs, Create Events, Join Groups, Access Mentorship | All blocked or hidden | | |

**Phase 5 Verdict:** ___________

---

### Phase 6 — Admin / Super Admin Role

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 6.1 | Log in as admin | Redirects to `AdminDashboard` | | |
| 6.2 | Verify navigation shows "Admin Settings" | Admin Settings visible in sidebar | | |
| 6.3 | Click "Admin Settings" → "Users" | User management table loads | | |
| 6.4 | Search/filter users | Filters work, results update | | |
| 6.5 | Approve a pending user | User approved, notification sent | | |
| 6.6 | Reject a pending user with reason | User rejected, redirect to `/rejection` | | |
| 6.7 | Block an active user with reason | User blocked, banner shown on next login | | |
| 6.8 | Click "Activity Logs" | Audit trail loads with filters | | |
| 6.9 | Click "Analytics" | Charts and stats load | | |
| 6.10 | Click "Event Moderation" | Event moderation panel loads | | |
| 6.11 | Click "Job Verification" | Job review queue loads | | |
| 6.12 | Click "Mentor Approvals" | Mentor approval queue loads | | |
| 6.13 | Click "Payment Verification Queue" | Event payment records load | | |
| 6.14 | Click "Campaign Review Queue" | Campaign review queue loads | | |
| 6.15 | As super_admin, click "Feedback Reports" | Feedback report loads (super_admin only) | | |
| 6.16 | Verify admin CANNOT access `/admin/feedback` | Access denied (admin only, not super_admin? verify) | | |

**Phase 6 Verdict:** ___________

---

### Phase 7 — Event Payments (Mock Mode)

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 7.1 | Verify `event_payments_enabled = true` and `mock_payments_enabled = true` | Flags enabled in DB | | |
| 7.2 | As alumni, create event with mock payment, amount = 500 | Event created, payment settings saved | | |
| 7.3 | As student, view event detail | Mock Payment button visible | | |
| 7.4 | Student clicks Mock Payment | Payment record created, status = submitted | | |
| 7.5 | As admin, open `/admin/payments` | Student's payment visible in queue | | |
| 7.6 | Admin verifies payment with notes | Status = admin_verified | | |
| 7.7 | Admin confirms payment | Status = confirmed | | |
| 7.8 | Student refreshes event page | Shows "Registration Confirmed" | | |
| 7.9 | Disable `event_payments_enabled` → refresh event page | Payment UI hidden | | |
| 7.10 | Re-enable `event_payments_enabled` | Payment UI returns | | |

**Phase 7 Verdict:** ___________

---

### Phase 8 — Group Campaigns (Mock Mode)

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 8.1 | Verify `group_campaigns_enabled = true` | Flag enabled in DB | | |
| 8.2 | As alumni, go to Group → Campaigns tab → Create Campaign | Campaign creation form opens | | |
| 8.3 | Fill campaign details, goal = 10000, submit | Campaign created with status = draft | | |
| 8.4 | As admin, open `/admin/campaigns` | Campaign appears in review queue | | |
| 8.5 | Admin approves campaign | Status = active | | |
| 8.6 | As student, view active campaign | Contribution form visible | | |
| 8.7 | Student contributes ₹1000 (anonymous) | Contribution submitted, status = submitted | | |
| 8.8 | As group admin/admin, view campaign detail | Contribution visible in admin list | | |
| 8.9 | Admin verifies contribution | Status = verified | | |
| 8.10 | Admin confirms contribution | Status = confirmed, stats updated | | |
| 8.11 | Disable `group_campaigns_enabled` → refresh group page | Campaign UI hidden | | |
| 8.12 | Re-enable `group_campaigns_enabled` | Campaign UI returns | | |

**Phase 8 Verdict:** ___________

---

### Phase 9 — Security & Edge Cases

| # | Test Step | Expected Result | Pass/Fail | Notes |
|---|-----------|---------------|-----------|-------|
| 9.1 | As student, try to access `/admin/users` | Redirects to `/access-denied` | | |
| 9.2 | As employer, try to access `/jobs/post` without company | Access denied or warning shown | | |
| 9.3 | As alumni, try to edit another user's job | Access denied | | |
| 9.4 | As pending user, try to access `/messages` | Redirects to `/pending-approval` | | |
| 9.5 | As blocked user, try to post a job | Redirects to `/access-denied` | | |
| 9.6 | Log in with wrong password | Error message shown, no crash | | |
| 9.7 | Try SQL injection in search field | Sanitized, no error | | |
| 9.8 | Try XSS in profile fields | Sanitized, no script execution | | |
| 9.9 | Refresh page while logged in | Session persists, no redirect to login | | |
| 9.10 | Use browser back button after logout | Shows login page (not cached dashboard) | | |

**Phase 9 Verdict:** ___________

---

## 4. UAT Completion Checklist

| # | Item | Status |
|-----|------|--------|
| 1 | All 10 test account personas verified | |
| 2 | All 9 UAT phases completed | |
| 3 | All P0 features functional (auth, jobs, events, groups, mentorship, messaging, admin) | |
| 4 | Alumni job leads show "Shared by [Name]" | |
| 5 | Student-to-alumni contact routes through internal messaging only | |
| 6 | Admin approval/moderation works for jobs, events, mentors | |
| 7 | Employer job application management is protected | |
| 8 | Event payment mock flow works end-to-end | |
| 9 | Group campaign mock flow works end-to-end | |
| 10 | Feature flags correctly gate UI visibility | |
| 11 | RLS prevents unauthorized cross-user data access | |
| 12 | Audit logs capture sensitive actions | |
| 13 | Blocked user banner shows with reason | |
| 14 | Rejected user sees rejection reason | |
| 15 | Pending user cannot access protected features | |
| 16 | Build passes with no errors | |
| 17 | No console errors during manual testing | |
| 18 | Mobile responsive check (optional but recommended) | |

---

## 5. Post-UAT Decision Gate

After completing the above checklist, choose ONE verdict:

- [ ] **PASS — READY FOR CONTROLLED SALES DEMO**
  - All P0 features work
  - No critical bugs found
  - Founder is comfortable demonstrating
  - Test account passwords rotated

- [ ] **CONDITIONAL PASS — FIX GAPS THEN DEMO**
  - Minor bugs found (document in tracker)
  - Missing feature flags do not block demo
  - Founder can work around known issues

- [ ] **FAIL — BLOCKED FOR DEMO**
  - Critical bugs found
  - Core flows broken
  - Security issues discovered

---

## 6. Known Issues to Accept or Fix Before Demo

| # | Issue | Severity | Accept for Demo? | Fix Before Demo? |
|---|-------|----------|-------------------|------------------|
| 1 | Missing module feature flags | P0 | Can accept (modules work, just not gate-able) | Recommended |
| 2 | No public preview for unauthenticated visitors | P2 | Accept | Optional |
| 3 | Employer has no dedicated dashboard | P2 | Accept | Optional |
| 4 | 60+ ESLint warnings | P2 | Accept | Optional |
| 5 | Low automated test coverage | P1 | Accept for demo (manual testing covers) | Backlog |
| 6 | No re-apply flow for rejected users | P2 | Accept | Optional |
| 7 | Pending users cannot edit profile | P2 | Accept | Optional |
| 8 | Test account passwords not rotated | P2 | **MUST FIX** before external demo | Yes |
| 9 | Data quality: rejected student has role=alumni | P2 | Accept | Optional |

---

*Generated by FADOS V4 Council | Evidence Before Confidence*
