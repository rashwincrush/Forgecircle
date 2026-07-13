# Founder Full-App Manual UAT Script

**Status:** Draft for founder manual UAT  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8db0e5090b2796cf1115bb9f72eb3fcdd725f966`  
**Date:** 2026-06-27  
**Owner:** Ashwin (founder)  
**Assisted by:** FADOS QA / ClaimSafety  

---

## 1. Opening status

This script is **founder manual UAT only**. It is not a substitute for automated E2E, security audit, or production readiness review.

- Running this script does **not** unlock deployment automatically.
- The `DEPLOYMENT_FREEZE_POLICY.md` remains **ACTIVE** until Ashwin explicitly states in writing that the deployment gate is unlocked after completing this UAT.
- No production-ready, deploy-ready, or enterprise-ready claims may be made based solely on this UAT.

---

## 2. Test environment assumptions

- App is running locally (`http://localhost:3000`) or against a `PRIMARY_VALIDATION_DB`-backed build.
- Target DB is `Alumni-Standalone` (`sjksibkuxvduuuvakwqx`).
- No Vercel deployment is used for this UAT.
- `PRODUCTION_DB` is `NOT_CONFIGURED`.
- No production DB or production data is tested.
- Some modules are feature-flagged; if a module shows `Feature unavailable`, note the flag state rather than logging it as a bug unless it should be enabled.

---

## 3. Test accounts

Use the canonical E2E accounts. Do **not** commit or paste passwords into this doc. Retrieve the current test password from the E2E seed output, `.env.e2e.local`, or your internal test-account sheet.

| Role | Canonical email | Expected primary landing |
| ---- | --------------- | ------------------------ |
| super_admin | `ashwinproject2024@gmail.com` | Admin dashboard or role dashboard |
| admin | `rashwin.kumar0120@gmail.com` | Admin dashboard or role dashboard |
| placement_officer | `placement.officer@forgecircle.in` | Placement dashboard or admin placement area |
| student | `forgeashtech@gmail.com` | Student dashboard / `/jobs` |
| alumni | `forgeash320@gmail.com` | Alumni dashboard / `/jobs` |
| employer | `forgeash83@gmail.com` | Employer dashboard / `/jobs` |
| pending user | `alumni.pending@forgecircle.in` | Pending approval page |
| rejected user | `alumni.rejected@forgecircle.in` | Rejection page |

> **Credential rule:** If the current test password is not safely documented, use the value stored in `.env.e2e.local` or your internal test account sheet. Do not commit credentials to this repo.

---

## 4. Role-by-role UAT matrix

For each role, log in, observe the landing page, and try the listed modules. Mark `PASS` or `FAIL` and add notes.

| Role | Login route | Expected landing | Pages / modules to test | Negative access checks | Pass/Fail | Notes |
| ---- | ----------- | ------------------ | ------------------------ | ---------------------- | --------- | ----- |
| super_admin | `/login` | `/admin/analytics` or `/dashboard` | `/admin/users`, `/admin/settings`, `/admin/activity-logs`, `/admin/news`, `/admin/super-admin`, `/admin/analytics`, `/admin/insights`, `/admin/support`, `/admin/feedback` | Try `/admin/super-admin` as admin only → should be denied | [ ] | |
| admin | `/login` | `/admin/analytics` or `/dashboard` | `/admin/users`, `/admin/settings`, `/admin/activity-logs`, `/admin/news`, `/admin/mentor-approvals`, `/admin/companies`, `/admin/placement-drives`, `/admin/alumni-giving` | Try `/admin/feedback` or `/admin/super-admin` → should be denied | [ ] | |
| placement_officer | `/login` | Placement dashboard or `/admin/placement-drives` | `/admin/companies`, `/admin/companies/new`, `/admin/placement-drives`, `/admin/placement-drives/new`, `/admin/placement-drives/:id/jobs/new` | Try `/admin/users` or `/admin/super-admin` → should be denied | [ ] | |
| student | `/login` | `/dashboard` → `/jobs` | `/jobs`, `/jobs/alerts`, `/my-applications`, `/directory`, `/events`, `/mentorship`, `/messages`, `/notifications`, `/placement/drives`, `/placement/profile` | Try `/admin/users`, `/jobs/post`, `/jobs/applications` → should be denied | [ ] | |
| alumni | `/login` | `/dashboard` → `/jobs` | `/jobs`, `/jobs/post`, `/jobs/manage`, `/jobs/alerts`, `/my-applications`, `/directory`, `/mentorship`, `/messages`, `/notifications`, `/events`, `/groups`, `/alumni-giving` | Try `/admin/users`, `/jobs/applications` (employer-only), `/placement/drives` → should be denied | [ ] | |
| employer | `/login` | `/dashboard` → `/jobs` | `/jobs`, `/jobs/post`, `/jobs/manage`, `/jobs/applications`, `/company/edit`, `/directory`, `/messages`, `/notifications` | Try `/admin/...`, `/mentorship`, `/groups`, `/placement/drives` → should be denied or restricted notice | [ ] | |
| pending user | `/login` | `/pending-approval` | Should see pending notice and limited read-only access if any | Try `/jobs`, `/dashboard`, `/admin/...` → should remain blocked | [ ] | |
| rejected user | `/login` | `/rejection` | Should see rejection notice | Try any authenticated route → should remain blocked | [ ] | |

---

## 5. Module-by-module checklist

### 5.1 Auth / login / logout

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 1.1 | `/login` | any | Enter valid role credentials and log in. | Redirect to role-appropriate landing page. | Stuck on login, error toast, wrong redirect. | P0 | [ ] | |
| 1.2 | `/login` | any | Click "Forgot password". | Password reset flow starts (email input). | Broken link or error. | P1 | [ ] | |
| 1.3 | any logged-in page | any | Click logout. | Redirect to `/login` or landing page. | Still shows authenticated UI. | P0 | [ ] | |
| 1.4 | `/register` or `/signup` | anonymous | Try a test registration flow. | Form validates, account created or shows pending approval. | Crash, duplicate error, or missing fields. | P1 | [ ] | |
| 1.5 | `/complete-profile` | new user | Save profile with education/department. | Profile saved, user can proceed to app. | Infinite "Saving...", validation errors, or redirect loop. | P0 | [ ] | |

### 5.2 Dashboard

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 2.1 | `/dashboard` | all approved | Land on dashboard. | Role-specific dashboard loads with navigation, stats, recent items. | Blank screen, error boundary, wrong role dashboard. | P0 | [ ] | |
| 2.2 | `/dashboard` | mobile | Resize to mobile width. | Navigation collapses, mobile menu works. | Overlap, missing menu, unclickable buttons. | P2 | [ ] | |

### 5.3 Profile

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 3.1 | `/profile` | all approved | View and edit profile. | Save succeeds, avatar updates, changes persist. | Save fails, avatar broken, data lost. | P1 | [ ] | |
| 3.2 | `/profile/security` | all approved | Change password / update security settings. | Password update flow works. | Errors or no feedback. | P1 | [ ] | |
| 3.3 | `/profile/:userId` | student/alumni | View another user's public profile. | Public profile loads without exposing admin metadata. | Shows admin fields, errors. | P1 | [ ] | |
| 3.4 | `/settings/notifications` | all approved | Toggle notification preferences. | Preferences save and persist. | Toggles do not save. | P2 | [ ] | |

### 5.4 Directory

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 4.1 | `/directory` | student, alumni, admin, super_admin | Load directory, use filters, open a profile. | Profiles list, filters work, detail page loads. | Empty list, broken filters, wrong data exposed. | P1 | [ ] | |
| 4.2 | `/directory/:id` | student/alumni | View alumni profile. | Shows public fields only; no admin metadata. | Admin fields visible, errors. | P1 | [ ] | |

### 5.5 Jobs

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 5.1 | `/jobs` | student, alumni, employer, admin | Load job feed, toggle grid/list, search. | Jobs load, search works, no drive-only placement jobs visible. | Drive-only jobs leak, search broken, empty state confusing. | P0 | [ ] | |
| 5.2 | `/jobs` | student/alumni | Enable "Match My Education" filter. | Results filter by education/department; boundary still applies. | Match filter ignores boundary, drive jobs appear. | P0 | [ ] | |
| 5.3 | `/jobs/:id` | student/alumni | Open a normal public job. | Details load, apply button works, no admin metadata. | Apply broken, admin data visible. | P1 | [ ] | |
| 5.4 | `/jobs/:id` | student/alumni | Open a drive-linked job with `placement_visibility = all`. | Details load, placement attribution badge visible. | Badge missing, context confusing. | P2 | [ ] | |
| 5.5 | `/jobs/post` | alumni, employer, admin, placement_officer | Post a new job. | Job created, appears in manage list. | Form errors, job not saved. | P1 | [ ] | |
| 5.6 | `/jobs/manage` | alumni, employer, admin | View and edit own jobs. | List loads, edit saves. | Wrong jobs shown, edit fails. | P1 | [ ] | |
| 5.7 | `/jobs/applications` | employer | View applications for employer jobs. | Applications list, status update works. | No applications, status update fails. | P1 | [ ] | |
| 5.8 | `/my-applications` | student/alumni | View own applications. | List loads with statuses. | Missing applications, wrong data. | P1 | [ ] | |
| 5.9 | `/jobs/alerts` | student/alumni | Create and delete a job alert. | Alert appears and can be removed. | Create/delete fails. | P2 | [ ] | |

### 5.6 Placement drives

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 6.1 | `/admin/placement-drives` | placement_officer, admin | Create a company, drive, eligibility, and publish. | Drive appears in admin list. | Drive not visible after publish. | P0 | [ ] | |
| 6.2 | `/admin/placement-drives/:id/jobs/new` | placement_officer | Create a job inside a drive. | Job created with default `placement_visibility = drive_only`. | Job created as public by default. | P0 | [ ] | |
| 6.3 | `/admin/placement-drives/:id/link-jobs` | placement_officer | Link an existing public job to a drive. | Job linked, visibility can be toggled. | Link fails or wrong visibility. | P1 | [ ] | |
| 6.4 | `/placement/drives` | student/alumni | View published drives. | Drive cards visible, student can apply. | Drives not visible (known P1 risk). | P0 | [ ] | |
| 6.5 | `/placement/profile` | student/alumni | Save placement profile. | Profile saves without infinite spinner. | Infinite "Saving..." or redirect loop. | P0 | [ ] | |
| 6.6 | `/placement/status` | student/alumni | View application status. | Status list loads. | Blank or error. | P1 | [ ] | |

### 5.7 Employer / company / job posting

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 7.1 | `/company/edit` | employer | Edit company profile. | Saves and reflects on public company page. | Save fails, public page broken. | P1 | [ ] | |
| 7.2 | `/companies/:id` | any | View public company profile. | Loads without errors. | 404, broken layout. | P2 | [ ] | |
| 7.3 | `/jobs/post` | employer | Post a non-drive job. | Appears in `/jobs` and `/jobs/manage`. | Missing from feed, wrong visibility. | P1 | [ ] | |

### 5.8 Mentorship

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 8.1 | `/mentorship` | student, alumni, admin | Load mentorship hub. | Tabs render: find mentors, my requests, my mentorships. | Hub blank, tabs missing, employer sees restricted notice. | P1 | [ ] | |
| 8.2 | `/mentorship?tab=find` | student/alumni | Search mentors, request a session. | Request sent, appears in requests tab. | Request fails, errors. | P1 | [ ] | |
| 8.3 | `/mentorship?tab=settings&mode=mentor` | alumni | Apply to become mentor. | Application submitted, status visible. | Submit fails, status missing. | P1 | [ ] | |
| 8.4 | `/admin/mentor-approvals` | admin, super_admin | Approve pending mentor. | Status updates, mentor appears in directory. | Approval fails, status not updated. | P1 | [ ] | |
| 8.5 | `/mentorship` | employer | Visit `/mentorship`. | Restricted notice shown, redirect to `/jobs`. | Hub loads for employer (wrong). | P1 | [ ] | |

### 5.9 Messaging

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 9.1 | `/messages` | student, alumni, admin | Load messaging, open conversation. | Threads load, messages render. | Blank, wrong conversations, error. | P1 | [ ] | |
| 9.2 | `/messages` | employer | Try to access. | Either restricted notice or employer-allowed if config changed. | Unexpected access/denial. | P2 | [ ] | |

### 5.10 Notifications

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 10.1 | `/notifications` | all approved | Load notifications page. | Categories, quiet hours, unread counts render. | Blank, error, counts wrong. | P2 | [ ] | |
| 10.2 | any page | all approved | Click bell icon. | Dropdown opens with recent notifications. | Bell broken, stale count. | P2 | [ ] | |

### 5.11 Events

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 11.1 | `/events` | all approved | List events, RSVP to one. | RSVP succeeds, status updates. | RSVP fails, events not listed. | P1 | [ ] | |
| 11.2 | `/events/my-registrations` | all approved | View my registrations. | Registrations list loads. | Empty or error. | P2 | [ ] | |
| 11.3 | `/events/create` | admin, super_admin | Create an event. | Event appears in `/events`. | Create fails, event missing. | P1 | [ ] | |
| 11.4 | `/admin/events/moderation` | admin, super_admin | Moderate event feedback. | Moderation panel loads. | 404 or access denied. | P2 | [ ] | |

### 5.12 News

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 12.1 | `/news` | all approved | View news list. | Articles render, click to detail. | Blank, broken cards. | P1 | [ ] | |
| 12.2 | `/news/:id` | all approved | Open article detail. | Content loads without HTML injection. | Raw HTML, broken layout. | P1 | [ ] | |
| 12.3 | `/admin/news` | admin, super_admin | Create/edit news article. | Save, publish, and view on `/news`. | Save fails, content not sanitized. | P1 | [ ] | |

### 5.13 Alumni Giving

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 13.1 | `/alumni-giving` | alumni, admin | Browse giving items. | Items list, detail page loads. | Feature unavailable, blank page. | P2 | [ ] | |
| 13.2 | `/alumni-giving/my-contributions` | alumni | View my contributions. | Contributions list or empty state. | Error or missing. | P2 | [ ] | |
| 13.3 | `/admin/alumni-giving` | admin, super_admin | Verify contributions. | Queue loads, actions work. | Error or access denied. | P2 | [ ] | |

### 5.14 Admin users / settings

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 14.1 | `/admin/users` | admin, super_admin | List users, filter by role, edit a user. | User list loads, edit saves. | List empty, edit fails. | P1 | [ ] | |
| 14.2 | `/admin/settings` | admin, super_admin | View settings tabs, toggle feature flags. | Tabs load, flag toggles persist. | Tabs broken, toggles not saved. | P1 | [ ] | |
| 14.3 | `/admin/activity-logs` | admin, super_admin | View audit logs. | Logs render, filterable. | Blank, no logs. | P2 | [ ] | |
| 14.4 | `/admin/super-admin` | super_admin | Access super-admin panel. | Panel loads, dangerous actions gated. | Accessible to admin, missing gate. | P0 | [ ] | |
| 14.5 | `/admin/feedback` | super_admin | View feedback reports. | Reports load. | Access denied for admin (expected), accessible for super_admin. | P2 | [ ] | |
| 14.6 | `/admin/support` | super_admin | View support ticket queue. | Queue loads, ticket detail opens. | Broken or inaccessible. | P2 | [ ] | |

### 5.15 Privacy / GDPR / export / audit

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 15.1 | `/privacy-policy` | any | View privacy policy. | Page loads, content readable. | Broken, missing. | P3 | [ ] | |
| 15.2 | `/profile` | all approved | Look for data export or delete option if enabled. | Export/deletion flow works if present. | Missing if expected, broken if present. | P2 | [ ] | |
| 15.3 | cookie banner | any | Accept/reject cookies. | Banner dismisses, preference stored. | Banner reappears, no opt-out. | P2 | [ ] | |

### 5.16 Support / help

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 16.1 | `/help` | any | Open help center. | Help articles or widget render. | Blank, broken. | P2 | [ ] | |
| 16.2 | `/contact` | any | Open contact form. | Form loads, validates. | Broken form. | P2 | [ ] | |
| 16.3 | Support widget | any | Submit a ticket. | Ticket appears in `/admin/support`. | Widget missing, ticket not created. | P2 | [ ] | |

### 5.17 Feature flags

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 17.1 | `/admin/settings` | admin, super_admin | Toggle a feature flag (e.g., `jobs_enabled`). | Affected module shows/hides correctly. | Toggle has no effect. | P1 | [ ] | |
| 17.2 | any flag-off route | any | Visit a disabled module route. | `FeatureUnavailable` page shown. | Route crashes or shows blank. | P2 | [ ] | |

### 5.18 Payments / manual / mock

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 18.1 | `/admin/payments` | admin, super_admin | View payment verification queue. | Queue loads, actions gated. | Error if payments not configured. | P3 | [ ] | |
| 18.2 | `/alumni-giving/:itemId` | alumni | Attempt a contribution (if mock gateway enabled). | Mock payment flow completes or shows manual instructions. | Real payment triggered unexpectedly. | P0 | [ ] | |

### 5.19 AI placeholders

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 19.1 | `/jobs/post` | employer/alumni | Use AI job post assistant if available. | Assistant generates/suggests content without exposing secrets. | Errors, exposes API keys, crashes. | P2 | [ ] | |
| 19.2 | `/admin/insights` | admin, super_admin | View AI narrative card if enabled. | Card loads without 500s. | Edge function 500, blank card. | P2 | [ ] | |

### 5.20 Groups

| # | Route / page | Role | Action | Expected result | Fail symptoms | Severity | Pass/Fail | Notes |
| --- | ------------ | ---- | ------ | --------------- | ------------- | -------- | --------- | ----- |
| 20.1 | `/groups` | student, alumni, admin | List groups, join a group. | Groups render, join works. | Empty list, join fails. | P2 | [ ] | |
| 20.2 | `/groups/:id/manage` | group admin | Manage group settings/members. | Settings save, members list. | Access denied for valid group admin. | P1 | [ ] | |
| 20.3 | `/groups` | employer | Visit `/groups`. | Restricted notice or redirect to `/events`. | Group hub loads for employer. | P1 | [ ] | |

---

## 6. Boundary-specific manual checks

These directly verify the Placement ↔ Job Portal boundary fix.

| # | Scenario | Steps | Expected result | Pass/Fail | Notes |
| --- | -------- | ----- | --------------- | --------- | ----- |
| B1 | Drive-created job is hidden by default | 1. As `placement_officer`, create a drive and a job inside the drive.<br>2. As `student` or `alumni`, open `/jobs`. | The drive-linked job does **not** appear in `/jobs`. | [ ] | |
| B2 | Public drive job appears with badge | 1. As `placement_officer`, set the drive-linked job's `placement_visibility` to `all`.<br>2. As `student` or `alumni`, open `/jobs`. | The job appears with a placement attribution badge or drive title. | [ ] | |
| B3 | Normal public job still appears | 1. As `employer` or `alumni`, post a normal public job.<br>2. As `student` or `alumni`, open `/jobs`. | The job appears in the feed. | [ ] | |
| B4 | Match My Education still respects boundary | 1. As `student` or `alumni`, enable "Match My Education" on `/jobs`.<br>2. Confirm drive-only jobs are still hidden. | Only matching, boundary-safe jobs shown. | [ ] | |
| B5 | Job detail shows attribution | 1. Open a public drive-linked job detail.<br>2. Confirm placement drive context is clear. | Attribution badge or drive title visible; no confusing placement context. | [ ] | |
| B6 | Drive-only job is not searchable | 1. Search `/jobs` for the title of a drive-only job. | No results for the drive-only job. | [ ] | |

---

## 7. Negative / security checks

| # | Check | Steps | Expected result | Pass/Fail | Notes |
| --- | ----- | ----- | --------------- | --------- | ----- |
| N1 | Anonymous user cannot access admin pages | Open `/admin/users` while logged out. | Redirect to `/login` or access denied. | [ ] | |
| N2 | Student cannot access admin pages | Log in as `student`, open `/admin/users`. | Access denied or redirect. | [ ] | |
| N3 | Employer cannot access placement officer pages | Log in as `employer`, open `/admin/placement-drives`. | Access denied or restricted notice. | [ ] | |
| N4 | Pending user is blocked | Log in as `pending` user, try `/dashboard` or `/jobs`. | Stays on `/pending-approval` or sees limited access. | [ ] | |
| N5 | Rejected user is blocked | Log in as `rejected` user, try `/dashboard`. | Stays on `/rejection` page. | [ ] | |
| N6 | No secret or stack trace in UI | Trigger an error state (e.g., invalid job ID). | Generic error message, no API keys, no SQL, no stack trace. | [ ] | |
| N7 | No broken admin route exposure | Try to guess `/admin/secret` or similar. | 404 or access denied. | [ ] | |
| N8 | Employer cannot edit another employer's job | As `employer A`, try `/jobs/:id/edit` for a job owned by `employer B`. | Access denied or edit not saved. | [ ] | |
| N9 | Student cannot post jobs | As `student`, open `/jobs/post`. | Access denied or redirect. | [ ] | |
| N10 | Admin metadata not exposed to alumni | As `alumni`, open `/jobs/:id` and inspect for admin-only fields. | No admin metadata visible. | [ ] | |

---

## 8. Founder experience checks

Use these as free-form notes while testing. There is no strict pass/fail; they feed the deployment freeze decision.

| # | Question | Ashwin notes |
| --- | -------- | ------------ |
| F1 | Is the navigation understandable for a college buyer? | |
| F2 | Is the visual hierarchy clear on every page? | |
| F3 | Does every module feel connected to the same product? | |
| F4 | Are labels and CTAs understandable to a non-technical admin? | |
| F5 | Does the placement + job portal separation make sense? | |
| F6 | Are empty states helpful instead of confusing? | |
| F7 | Is any page visibly unfinished or placeholder-like? | |
| F8 | Is any module that should be hidden before a buyer demo still exposed? | |
| F9 | Does the mobile experience feel acceptable? | |
| F10 | Are toast notifications and loading states consistent? | |

---

## 9. Bug logging format

Use this table to capture issues found during UAT. Copy the row for each bug.

| Bug ID | Role | Module | Route | Steps | Expected | Actual | Severity | Screenshot? | Decision |
| ------ | ---- | ------ | ----- | ----- | -------- | ------ | -------- | ----------- | -------- |
| BUG-01 | student | Jobs | `/jobs` | 1. Log in as student.<br>2. Open `/jobs`. | Drive-only placement jobs hidden. | Drive job visible in feed. | P0 | Yes/No | Must fix before unlock |

### Severity definitions

- **P0** — blocks UAT; cannot unlock deployment until fixed.
- **P1** — must fix before buyer demo or next gate.
- **P2** — acceptable for founder UAT but must fix before buyer demo.
- **P3** — polish; document but does not block deployment decision.

---

## 10. Deployment freeze decision section

After completing this UAT, choose one option and record it. No default unlock.

| Option | Meaning | When to choose |
| ------ | ------- | -------------- |
| **KEEP_FREEZE_ACTIVE** | No deployment activity. | Any P0/P1 bugs remain, or Ashwin is not yet comfortable. |
| **UNLOCK_PREVIEW_ONLY** | May create a Vercel preview deploy for founder review only, no public domain. | UAT is clean enough to see a preview, but not ready for buyer demo. |
| **UNLOCK_DEPLOY_TARGET_DISCOVERY_ONLY** | May inspect/discuss Vercel project/target config, but no actual deploy. | Planning phase only; no code or DB pushed to production. |
| **UNLOCK_PRODUCTION_PLANNING_ONLY** | May plan production target/DB, but no production deploy. | `PRODUCTION_DB` still needs to be configured and approved separately. |

**Selected option:** `___________________________________________`

**Ashwin signature / written approval required:**

> I, Ashwin, have completed the founder full-app manual UAT. I select option `[insert option]` and explicitly [keep / modify / lift] the deployment freeze as of this date: `__________`.

**Important:**

- Vercel remains blocked unless Ashwin explicitly chooses an unlock option.
- Production remains blocked until `PRODUCTION_DB` is configured and a separate production approval gate is completed.
- A `docs(governance):` commit must record the chosen decision and any issues found.

---

## 11. ClaimSafety section

### Allowed claims after completing this UAT

- ✅ "Founder manual UAT completed with known issues."
- ✅ "Ready for the next validation gate (e.g., preview deploy, production target planning, or P0/P1 fix batch)."
- ✅ "Deployment freeze remains active until Ashwin explicitly unlocks it."

### Forbidden claims unless separately proven

Do not claim any of the following based on this UAT alone:

- ❌ Production-ready
- ❌ Enterprise-ready
- ❌ Fully secure
- ❌ Fully tested
- ❌ Deploy-ready
- ❌ GDPR / DPDP compliant
- ❌ Penetration-tested
- ❌ Vercel-ready
- ❌ Buyer-demo ready

---

## 12. Appendix — quick reference routes

| Route | Module | Notes |
| ----- | ------ | ----- |
| `/login` | Auth | |
| `/dashboard` | Dashboard | Role-specific landing |
| `/profile` | Profile | |
| `/profile/security` | Profile | |
| `/settings/notifications` | Notifications | |
| `/directory` | Directory | student, alumni, admin |
| `/jobs` | Jobs | |
| `/jobs/post` | Jobs | employer, alumni, admin, placement_officer |
| `/jobs/manage` | Jobs | employer, alumni, admin |
| `/jobs/applications` | Jobs | employer only |
| `/my-applications` | Jobs | student, alumni |
| `/placement/drives` | Placement | student, alumni |
| `/admin/placement-drives` | Placement | placement_officer, admin |
| `/mentorship` | Mentorship | not employer |
| `/messages` | Messaging | not employer (verify config) |
| `/notifications` | Notifications | |
| `/events` | Events | |
| `/groups` | Groups | not employer |
| `/alumni-giving` | Alumni Giving | alumni, admin |
| `/news` | News | |
| `/admin/news` | Admin | admin, super_admin |
| `/admin/users` | Admin | admin, super_admin |
| `/admin/settings` | Admin | admin, super_admin |
| `/admin/analytics` | Admin | admin, super_admin |
| `/admin/super-admin` | Super admin | super_admin only |
| `/help` | Support | |
| `/privacy-policy` | Privacy | |
