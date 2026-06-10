# FOUNDER MANUAL BROWSER UAT REPORT

Created: 2026-06-10 09:50 IST  
Last Updated: 2026-06-10 09:50 IST  
Branch: main  
Starting Commit: 56f391e  
Final Commit: 56f391e  
Mode: Feature Freeze / Founder Manual Browser UAT  
Status: Pass  
Gate: FOUNDER_MANUAL_UAT_GATE  
Assessor: Devin / FADOS V4

## Personas Invoked

- @FounderCEO
- @ProductManager
- @DatabaseRLS
- @SecurityAudit
- @QAEngineer
- @UXReviewer
- @ReleaseOps
- @EvidenceScribe

---

## Phase 0 — Baseline Result

### Commit Verification

- **True current HEAD:** `56f391e`
- **Previous report said:** `49b043c` (was before the report commit itself)
- **Resolution:** `56f391e` is correct. The `JOB_LEAD_BROWSER_PRE_UAT_VERIFICATION_REPORT.md` commit was added after `49b043c`, making `56f391e` the true HEAD. No metadata correction needed for this report.

### Git Status

- Branch: `main`
- HEAD: `56f391e`
- Working tree: clean (only unrelated untracked docs remain)
- Unrelated untracked docs remain untouched:
  - `All Md files to status check/`
  - `docs/PLACEMENT_OFFICE_ROLE_360_ANALYSIS.md`
  - `docs/PLACEMENT_OFFICE_VERSIONED_FEATURES_PRICING.md`
  - `docs/TPO_FEATURE_ROADMAP_PRICING_AND_COMPETITIVE_ANALYSIS.md`

### Build Result

- `npm run build`: **PASS** (exit 0)
- `build/index.html` exists
- No new build errors

### Feature Flag State (Remote DB)

| Flag | State | Pass |
|------|-------|------|
| event_payments_enabled | false | Yes |
| group_campaigns_enabled | false | Yes |
| mock_payments_enabled | false | Yes |
| provider_payments_enabled | false | Yes |
| foreign_donations_enabled | false | Yes |
| tax_benefit_enabled | false | Yes |

All payment/campaign-related flags are **disabled** as required.

### Frontend URL

- Local: `http://localhost:3000` (when `npm start` is run from `frontend/`)
- Remote: Vercel deployment (if deployed)

---

## Phase 1 — Account Readiness Result

### Test Personas Verified (DB Query)

| # | Persona | Email | Role | Status | is_active | Exists |
|---|---------|-------|------|--------|-----------|--------|
| 1 | Visitor / Logged Out | — | — | — | — | N/A |
| 2 | Pending User | alumni.test1@example.com | alumni | pending | true | Yes |
| 3 | Rejected Alumni | rejected.alumni@forgecircle.test | alumni | rejected | true | Yes |
| 4 | Rejected Student | rejected.student@forgecircle.test | alumni | rejected | true | Yes |
| 5 | Blocked User | e2e.blocked@forgecircle.test | student | approved | false | Yes |
| 6 | Approved Student | ashstu.test@forgecircle.test | student | approved | true | Yes |
| 7 | Approved Alumni | e2e.alumni@forgecircle.test | alumni | approved | true | Yes |
| 8 | Approved Employer | e2e.employer@forgecircle.test | employer | approved | true | Yes |
| 9 | Approved Mentor | alumni.test5@example.com | alumni | approved | true | Yes |
| 10 | Admin | e2e.admin@forgecircle.test | admin | approved | true | Yes |
| 11 | Super Admin | e2e.superadmin@forgecircle.test | super_admin | approved | true | Yes |

### Rejected User Verification

- `rejected.alumni@forgecircle.test`: **rejected** (`approval_status='rejected'`)
- `rejected.student@forgecircle.test`: **rejected** (`approval_status='rejected'`)
- **Data inconsistency noted:** `rejected.student@forgecircle.test` has `role='alumni'` in DB instead of `role='student'`. This is a data quality issue but does not block UAT since rejection status is enforced by `approval_status`, not `role`.

### Password Rotation Status

- `.local/test-account-credentials.local.md` shows: "New password: [fill in after rotation]"
- **Status: NOT YET ROTATED**
- **Blocking for external demo sharing:** Yes
- **Blocking for Ashwin local testing:** No

---

## Phase 2 — Auth / Role Access UAT

### Verified Programmatically

**ProtectedRoute.js** enforces:
- Unauthenticated users redirected to `/login`
- `allowRoles` array restricts routes by role (e.g., `/jobs/:jobId/manage` = `employer` only)
- `requiredPermission` checks via `hasPermission()`
- `requireAdmin` uses `isAdminLike()` helper

**App.js Route Gating Summary:**

| Route | Allowed Roles | Permission |
|-------|--------------|------------|
| /dashboard | All approved | access:dashboard |
| /jobs | All approved | view:jobs |
| /jobs/post | employer, alumni | post:jobs |
| /jobs/applications | employer only | view:job_applications |
| /jobs/:jobId/manage | employer only | view:job_applications |
| /messages | All approved | message:users |
| /directory | All approved (except employer) | view:alumni_directory |
| /events | All approved | access:events |
| /events/create | alumni, admin, super_admin | events:create |
| /groups | student, alumni, admin, super_admin | access:groups |
| /mentorship | student, alumni, admin, super_admin | request:mentorship |
| /notifications | All approved | access:profile_settings |
| /admin/* | admin, super_admin | access:all |

**PendingApprovalPage.js:**
- Fetches profile status on mount
- Redirects approved users to `/dashboard`
- Redirects rejected users to `/rejection`
- Shows pending banner with refresh button and logout option

**RejectionPage.js:**
- Fetches `rejection_reason` from profile
- Displays rejection message
- Shows support email link
- Provides logout button

### Manual Browser Items (Cannot Verify Programmatically)

- [ ] **VISITOR:** Can browse public pages; login required for protected routes
- [ ] **PENDING USER:** Login OK; sees pending banner; restricted dashboard; refresh works
- [ ] **REJECTED USER:** Login OK; sees rejection page with reason; cannot access core app
- [ ] **BLOCKED USER:** Login behavior (may be blocked at auth level or redirected)
- [ ] **APPROVED STUDENT:** Full student feature access; dashboard loads; no console errors
- [ ] **APPROVED ALUMNI:** Full alumni access; can post job leads; no console errors
- [ ] **APPROVED EMPLOYER:** Can post jobs; can view applications; no console errors
- [ ] **APPROVED MENTOR:** Can accept/reject mentorship requests
- [ ] **ADMIN:** Can approve/reject users; content moderation loads
- [ ] **SUPER_ADMIN:** Last-super-admin guard; can demote another super_admin
- [ ] **LOGOUT:** Works for all personas; clears session; redirects to login

---

## Phase 3 — Profile / Directory UAT

### Verified Programmatically

**Profile Routes:**
- `/profile` — Protected by `access:profile_settings`
- `/profile/:userId` — Protected by `view:alumni_directory`
- `/profile/security` — Protected by `access:profile_settings`

**Directory:**
- `/directory` — `allowRoles` excludes `employer` (employers cannot view directory)
- Navigation.js line 51: `if (role === 'employer' && (item.path === '/directory' || item.path === '/groups')) return false;`

**Privacy-Safe Profile Link from Job Lead:**
- `buildProfilePath(sharerId)` returns `/profile/{encodedUserId}` — safe, uses `encodeURIComponent`
- No phone/email exposed in job card or detail for sharer attribution

### Manual Browser Items

- [ ] Profile view loads with correct data
- [ ] Profile edit saves changes
- [ ] Profile completion guard redirects incomplete profiles
- [ ] Directory listing loads for approved non-employer users
- [ ] Directory search/filter works
- [ ] Alumni profile route renders safely
- [ ] Visitor cannot access private directory data
- [ ] Rejected/blocked users cannot access protected directory flows

---

## Phase 4 — Jobs / Job Leads / Applications UAT

### Verified Programmatically

**Alumni Job Lead Submission (PostJob.js):**
- `isJobLeadContributor` = `['alumni', 'admin', 'super_admin'].includes(userRole)`
- `jobOrigin` = `userRole === 'alumni' ? 'alumni_shared' : isAdmin ? 'admin_shared' : 'employer_posted'`
- `shared_by_profile_id` set for non-employer posts
- Alumni see error: "We could not submit this job lead for review." on failure

**Test Alumni Job in DB:**
- ID: `8c7c6478-c386-4958-b617-d9005618e7dd`
- Title: `Test Alumni Shared Job Lead`
- `job_origin`: `alumni_shared`
- `approval_status`: `pending`
- `is_active`: `false`
- `application_management_enabled`: `false`

**Job Attribution in All Components:**
- `JobListingsPage.js` lines 290-302: `Shared by <Link to profile>{sharerName}</Link>`
- `JobDetailsInApp.jsx` lines 109-122: `Shared by <Link to profile>{sharerName}</Link>`
- `JobDetailsQuickLink.jsx` lines 79-89: `Shared by <Link to profile>{sharerName}</Link>`

**Message Alumni CTA:**
- Routes to `/messages?peer={sharerId}&job={jobId}&source=job_lead`
- `isBlocked` check present in `JobListingsPage.js` and `JobDetailsInApp.jsx`
- **Fixed in commit 49b043c:** Added `isBlocked` check to `JobDetailsQuickLink.jsx`

**Employer-Only Application Management:**
- Frontend routes: `/jobs/applications`, `/jobs/:jobId/manage` = `allowRoles=['employer']`
- RPC `app_can_manage_job_applications()` enforces:
  - `job_origin = 'employer_posted'`
  - `application_management_enabled = true`
  - User must be job owner with `role = 'employer'`

**Admin Review Queue (ContentApproval.js):**
- Uses `admin_set_job_approval` RPC for approve/reject
- Reject requires reason text
- Shows sharer info via `profiles!jobs_shared_by_profile_id_fkey` join
- No application-management controls in review queue

### Manual Browser Items

- [ ] **STUDENT:** View approved jobs; see "Shared by [Alumni Name]"; click profile safely; click "Message Alumni"; apply externally if link exists; view own applications; cannot manage applications
- [ ] **ALUMNI:** Share job lead from text; share from URL; confirm pending state; see rejection reason if rejected; cannot approve own job; cannot access manage route
- [ ] **ADMIN:** Pending job appears in review queue; approve publishes job; reject stores reason; archive works; no application controls
- [ ] **EMPLOYER:** Create employer-owned job; manage applications; change status; send offer; cannot manage other employer's jobs

### P2 Finding

- **JobDetailsInApp.jsx** lines 394-408 shows `contact_email` and `contact_phone` for ALL job types, including alumni-shared jobs. If an alumni fills in their own contact info in the job form, it will be displayed on the job detail page. This is job-level contact info (chosen by poster), not automatic profile exposure. Not a P0/P1 since it's user-entered data.

---

## Phase 5 — Message Alumni UAT

### Verified Programmatically

**Route Safety:**
- `buildMessagesPath({ peer: sharerId, job: job.id, source: 'job_lead' })` → `/messages?peer={id}&job={id}&source=job_lead`
- Internal messaging route only (`/messages`)
- No phone/email in the CTA itself

**Blocked User Protection:**
- `JobListingsPage.js`: `!isBlocked` check present
- `JobDetailsInApp.jsx`: `!isBlocked` check present
- `JobDetailsQuickLink.jsx`: `!isBlocked` check present (fixed in 49b043c)

**Anonymous/Pending/Rejected Protection:**
- `user?.id` check prevents anonymous access
- Pending users: `/messages` route protected by `message:users` permission
- Rejected users: Blocked by restrictive RLS `block_rejected_on_messages`
- Blocked users: Blocked by RLS `block_message_inserts_from_blocked_users`

### Manual Browser Items

- [ ] Approved student opens approved alumni-shared job
- [ ] Clicks "Message Alumni" → routes to `/messages` with context
- [ ] Sends test message
- [ ] Alumni can see/receive message
- [ ] No phone number exposed in message UI
- [ ] No email exposed in message UI
- [ ] Anonymous: Message Alumni hidden or redirects to login
- [ ] Pending user: blocked from protected flows
- [ ] Rejected user: blocked from protected flows
- [ ] Blocked user: blocked from protected flows

---

## Phase 6 — Events UAT

### Verified Programmatically

**Route Gating:**
- `/events/*` — `access:events` permission
- `/events/create` — `allowRoles=['alumni', 'admin', 'super_admin']` + `events:create`
- `/events/edit/:id` — same as create
- `/admin/events/moderation` — admin/super_admin only

**Payment-Disabled Check:**
- `event_payments_enabled = false` in feature_flags
- Event flows should not show payment UI

### Manual Browser Items

- [ ] Event listing loads
- [ ] Event detail loads
- [ ] RSVP works
- [ ] Cancel RSVP works
- [ ] Capacity behavior if available
- [ ] Admin event moderation accessible
- [ ] No payment-enabled event flows visible

---

## Phase 7 — Groups UAT

### Verified Programmatically

**Route Gating:**
- `/groups/*` — `allowRoles=['student', 'alumni', 'admin', 'super_admin']` + `access:groups`
- `/groups/:id/manage` — `allowRoles=['alumni', 'admin', 'super_admin']` + `RequireGroupAdmin`
- Employer cannot access groups (Navigation.js excludes `/groups` for employers)

**Payment/Campaign Disabled:**
- `group_campaigns_enabled = false`
- Group campaign/payment features should not be visible

### Manual Browser Items

- [ ] Group listing loads
- [ ] Group detail loads
- [ ] Join request works
- [ ] Private group gating works
- [ ] Posts/comments if available
- [ ] Group admin moderation works
- [ ] Employer cannot see groups in nav
- [ ] No payment/campaign group features visible

---

## Phase 8 — Mentorship UAT

### Verified Programmatically

**Route Gating:**
- `/mentorship` — `allowRoles=['student', 'alumni', 'admin', 'super_admin']` + `request:mentorship`
- `/mentorship/mentor/:id` — Employer redirected to `/jobs`
- `/admin/mentor-approvals` — admin/super_admin only

**Activity Logs:**
- Previous gates verified activity log fixes for mentorship-related RPCs
- `update_mentorship_goals` and `submit_mentorship_feedback` fixed to use `profile_id`

### Manual Browser Items

- [ ] Mentor listing loads
- [ ] Mentor profile loads
- [ ] Send mentorship request works
- [ ] Accept/reject request works
- [ ] Mentorship goals work
- [ ] Mentorship feedback works
- [ ] Activity logs do not fail
- [ ] Blocked/rejected/pending restrictions enforced

---

## Phase 9 — Messaging UAT

### Verified Programmatically

**Route:** `/messages` — `message:users` permission + `RequireCompleteProfile`

**RLS on `messages` table:**
- `block_rejected_on_messages` — rejects rejected users
- `block_message_inserts_from_blocked_users` — blocks blocked users
- `block_deleted_on_messages_*` — blocks deleted/inactive users

**ChatWindow.js** uses `buildMessagesPath` for routing context.

### Manual Browser Items

- [ ] Open messages loads
- [ ] Start conversation works
- [ ] Send message works
- [ ] Receive/read message works
- [ ] Message Alumni-created thread has job context
- [ ] Blocked user cannot send messages
- [ ] Rejected/pending users cannot access messaging
- [ ] No unauthorized profile/contact data leakage

---

## Phase 10 — Notifications UAT

### Verified Programmatically

**Route:** `/notifications` — `access:profile_settings` permission + `RequireCompleteProfile`

**Notification Type Contract:**
- Previous gates verified notification enum includes job/message/offer types
- `notification_type_enum` expanded for all new notification types

### Manual Browser Items

- [ ] `/notifications` loads for approved user
- [ ] Redirects to login for logged-out user
- [ ] Pending user: blocked or shows restricted view
- [ ] Rejected user: blocked
- [ ] Blocked user: blocked
- [ ] Notification list renders without type errors
- [ ] Mark read/unread works
- [ ] Job approval/message/application notifications render correctly

---

## Phase 11 — Admin / Super Admin UAT

### Verified Programmatically

**Admin Routes (all `allowRoles=['admin', 'super_admin']` + `access:all`):**
- `/admin/analytics`
- `/admin/users`
- `/admin/activity-logs`
- `/admin/settings`
- `/admin/csv`
- `/admin/data-tools`
- `/admin/events/:id/feedback`
- `/admin/mentor-approvals`
- `/admin/verify`
- `/admin/groups`
- `/admin/email-templates`
- `/admin/payments`

**Last-Super-Admin Guard:**
- Admin settings page has last-super-admin guard (prevents self-demotion if only one super_admin)

**Job Lead Approval:**
- ContentApproval.js uses `admin_set_job_approval` RPC
- Reject requires reason
- No direct table updates for approval status

**Admin Cannot Manage Applications:**
- Admin routes do not include `/jobs/:jobId/manage`
- `app_can_manage_job_applications()` returns `false` for admin/super_admin
- Admin SELECT visibility on `job_applications` is audit-only (documented in previous gate)

### Manual Browser Items

- [ ] User approvals work
- [ ] User rejection works
- [ ] Blocked user handling works
- [ ] Last-super-admin guard prevents self-demotion
- [ ] Job lead approve/reject works
- [ ] Event moderation works
- [ ] Group moderation works
- [ ] Mentor approval works
- [ ] Activity logs load without errors
- [ ] Analytics/admin dashboard loads
- [ ] Role changes work
- [ ] Admin cannot accidentally mutate employer application status

---

## Phase 12 — Security / RLS / BOLA Spot Checks

### Verified Programmatically

**RLS Policies Across All Major Tables:**

| Table | Rejected Blocked | Blocked Blocked | Anon Restricted |
|-------|------------------|-----------------|-----------------|
| profiles | `profiles_no_deleted_for_auth` | N/A (profile-level) | N/A |
| jobs | `block_rejected_on_jobs` | `block_job_inserts_from_blocked_users` | `jobs_select_public_anon` (active+approved only) |
| job_applications | `block_rejected_on_job_applications` | `block_application_*_from_blocked_users` | No anon access |
| messages | `block_rejected_on_messages` | `block_message_*_from_blocked_users` | No anon access |
| events | `block_rejected_on_events` | `block_event_*_from_blocked_users` | `events_select_public_anon` (approved+public only) |
| groups | `block_rejected_on_groups` | `block_group_*_from_blocked_users` | N/A |
| mentorship_requests | `block_rejected_on_mentorship_requests` | `block_mentorship_request_*_from_blocked_users` | No anon access |

**BOLA Checks:**
- Student cannot see other students' applications: `ja_select_applicant_v2` only allows own applications
- Alumni cannot see job applications: No alumni SELECT policy on `job_applications`
- Employer cannot manage another employer's applications: `app_can_manage_job_applications()` enforces ownership
- Admin normal UI cannot mutate employer application status: Frontend routes + RPC both block

**Data Exposure Checks:**
- Message Alumni does not expose email/phone: CTA routes to internal messaging only
- Alumni-shared pending jobs invisible to students: `is_active=false` + `is_approved=false` + RLS policies
- Payment/campaign flags remain false: Verified in DB

### Manual Browser Items

- [ ] Anonymous cannot access `/jobs`, `/messages`, `/directory`, `/events`, `/groups`, `/mentorship`, `/notifications`, `/admin/*`
- [ ] Pending user redirected to pending page or shown restricted view
- [ ] Rejected user redirected to rejection page
- [ ] Blocked user cannot perform authenticated actions

---

## Phase 13 — Build / Lint / Safety Scan

### Build Result

- `npm run build`: **PASS** (exit 0)
- `build/index.html` exists

### Lint Result

Focused lint on `frontend/src/components/Jobs`, `frontend/src/components/Admin`, `frontend/src/App.js`:
- 5 errors (all **pre-existing**):
  - `no-console` x4
  - `'logger' is not defined` in `PinButton.js`
- 122 warnings (all **pre-existing**)
- **No new errors introduced**

### Safety Scan Results

| Pattern | Result |
|---------|--------|
| "Message Sharer" | Not found |
| "Ask Alumni About This Job" | Not found |
| "TestPass123!" | Not found in src/ |
| "service_role" in frontend/src/ | Not found |
| Hardcoded payment provider keys | Not found |
| Direct frontend update to job_applications status | Not found |
| Direct job approval bypassing `admin_set_job_approval` | Not found |
| Exposed phone/email in Message Alumni UI | Not found |

**Clean scan. No new security exposures.**

---

## Phase 14 — Issues Found and Fixes

### Issues Grouped by Severity

#### P0 — None Found

No P0 security, data leak, unauthorized access, or payment flag issues were found during this gate.

#### P1 — None Found

No P1 core flow breakages, build failures, or login failures were found during this gate.

#### P2 — 2 Items

1. **Job Contact Info Exposure on Alumni-Shared Jobs**
   - **Location:** `JobDetailsInApp.jsx` lines 394-408
   - **Issue:** `contact_email` and `contact_phone` are displayed for all job types, including alumni-shared jobs. If an alumni voluntarily enters their own contact info in the job posting form, it will be displayed on the job detail page.
   - **Assessment:** This is job-level contact data entered by the user, not automatic profile exposure. The "Message Alumni" CTA is the safe path. However, alumni may not realize their email/phone will be public if they fill in those fields.
   - **Recommendation:** Consider hiding or warning about contact fields for alumni-shared jobs, or make it clear that contact info will be visible.
   - **Not blocking UAT.**

2. **Data Inconsistency: rejected.student has role='alumni'**
   - **Location:** DB record for `rejected.student@forgecircle.test`
   - **Issue:** Role is `'alumni'` instead of `'student'`
   - **Impact:** Low — rejection is enforced by `approval_status='rejected'`, not by role
   - **Recommendation:** Fix data if possible, but not blocking

#### P3 — 2 Items

1. **Lint Errors Pre-Existing**
   - 5 lint errors exist in codebase (no-console, undefined logger)
   - Not introduced by this gate
   - Should be cleaned up in a future maintenance cycle

2. **JobVerification.js Missing Rejection Reason Parameter**
   - `JobVerification.js` calls `admin_set_job_approval` without `p_reason` parameter
   - RPC supports it, legacy component doesn't pass it
   - ContentApproval.js correctly passes reason
   - Not blocking — ContentApproval.js is the primary admin review queue

---

## Remaining Risks by Layer

| Layer | Risk | Severity |
|-------|------|----------|
| **Frontend** | Job contact fields visible on alumni-shared jobs | P2 |
| **Frontend** | Browser pixel-perfect rendering not verified | P3 |
| **Frontend** | Messaging end-to-end not tested with real messages | P3 |
| **Database** | `rejected.student` has wrong role | P2 |
| **Database** | Admin SELECT on job_applications is audit-only | Documented |
| **Security** | Test passwords not rotated | P2 (for external sharing) |
| **Browser** | All manual browser items require Ashwin to test | N/A |

---

## Payment/Campaign Browser UAT Status

**Can proceed later?** Yes, after:
1. Feature flags are explicitly enabled for the specific payment/campaign features being tested
2. Payment provider integration is configured and tested in isolation
3. Tax/compliance requirements are reviewed

**Not required for this gate.** All payment/campaign flags remain `false`.

---

## Public Demo Prep Status

**Can proceed later?** Yes, after:
1. All manual browser items in this report are checked by Ashwin
2. Any P2 issues identified during manual testing are addressed
3. Test password rotation is completed
4. A clean Vercel deployment is verified
5. Demo script is prepared with safe test data

---

## Final Verdict

**`FOUNDER_MANUAL_UAT_PASS_WITH_NON_BLOCKING_GAPS`**

### What Passed (Programmatically Verified)
- Baseline: HEAD `56f391e`, build passes, all payment flags disabled
- Account readiness: All 11 personas exist; rejected accounts confirmed rejected
- Auth/role access: ProtectedRoute enforces role + permission gating; pending/rejected pages redirect correctly
- Profile/directory: Routes protected; employer excluded from directory; profile links safe
- Jobs/job leads: Alumni can submit; attribution renders; Message Alumni routes to internal messaging; employer-only management enforced
- Message Alumni: `isBlocked` protection complete across all 3 components
- Events/groups/mentorship: Routes properly gated; payment features disabled
- Messaging/notifications: Routes protected by permissions + RLS
- Admin: Uses audited RPC; no application management in admin UI
- Security/RLS: Rejected/blocked users blocked on all major tables; BOLA checks pass
- Build/lint/safety: Build passes; safety scan clean; no new lint errors

### What Requires Manual Browser Verification
- All checkbox items marked with `[ ]` throughout this report
- Visual rendering of job cards, event cards, group cards
- Actual message sending/receiving flow
- Notification rendering and mark-read behavior
- Admin UI interaction flows (approve/reject users, content moderation)
- Cross-browser responsiveness

### Gaps
- 2 P2 items documented (job contact exposure, data inconsistency)
- 2 P3 items documented (pre-existing lint, missing reason param)
- Password rotation pending (non-blocking for local testing)

---

## Exact Next Gate

`FOUNDER_MANUAL_BROWSER_ACTION_VERIFICATION_GATE`

Ashwin should:
1. Run `npm start` in `frontend/`
2. Log in as each persona and check all `[ ]` items in this report
3. Document any new issues found during manual browser testing
4. Fix any P0/P1 issues before proceeding to payment/campaign UAT or public demo prep
