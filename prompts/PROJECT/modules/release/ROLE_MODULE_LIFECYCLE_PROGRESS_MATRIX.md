# ROLE MODULE LIFECYCLE PROGRESS MATRIX

**Date:** 2026-06-10  
**Branch:** `main`  
**HEAD Commit:** `db57db6`  
**Auditor:** Devin / FADOS V4 Council  
**Mode:** Evidence-Based Discovery  

---

## 1. Role Definitions & Evidence

**Canonical Role Source:** `frontend/src/utils/roles.js`

| Role | Value | Label | DB Source | Verified |
|------|-------|-------|-----------|----------|
| Alumni | `alumni` | Alumni | `profiles.role` | ✅ Yes |
| Student | `student` | Student | `profiles.role` | ✅ Yes |
| Employer | `employer` | Employer | `profiles.role` | ✅ Yes |
| Admin | `admin` | Admin | `profiles.role` | ✅ Yes |
| Super Admin | `super_admin` | Super Admin | `profiles.role` | ✅ Yes |
| **Mentor** | **MISSING** | Mentor | `mentor_profiles` table only | ❌ No standalone role |

**Status Fields (from `profiles` table):**
- `approval_status`: `pending` | `approved` | `rejected`
- `is_fully_approved`: boolean
- `is_active`: boolean (false = blocked/deleted)
- `blocked_at`: timestamp
- `blocked_reason`: text
- `is_deleted`: boolean (soft delete)

---

## 2. Role Lifecycle Matrix

### 2.1 Public / Anonymous Visitor

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Entry Point** | Landing page `/` via `HomePage.js` | ✅ Complete | — |
| **Registration** | `/register` → `EnhancedRegister.js` with role selection | ✅ Complete | — |
| **Login** | `/login` → `Login.js` | ✅ Complete | — |
| **Password Reset** | `/forgot-password` → `ForgotPassword.js` | ✅ Complete | — |
| **Static Pages** | Terms, Privacy, Help, Contact, About | ✅ Complete | — |
| **Public Directory Preview** | Redirects to `/login` | ❌ Missing | Optional but useful for SEO |
| **Public Job Feed** | Redirects to `/login` | ❌ Missing | Optional public preview |
| **Public Events** | Redirects to `/login` | ❌ Missing | Optional public preview |
| **Navigation** | None (no sidebar) | ✅ Correct | — |

**Verdict:** Complete for authenticated-only product. Public preview is a P2 optional enhancement.

---

### 2.2 Pending User (registered, awaiting approval)

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Auto-redirect after login** | `RequireCompleteProfile.jsx` → `/pending-approval` | ✅ Complete | — |
| **Pending Approval Page** | `PendingApprovalPage.js` (lines 1-227) | ✅ Complete | — |
| **View Own Profile** | Can view but limited edit | ⚠️ Partial | Cannot edit while pending (MEDIUM gap) |
| **Approval Notification** | `notifications` table + bell | ✅ Complete | — |
| **Dashboard Access** | Redirect to pending page | ✅ Complete | — |
| **Navigation Visible** | None (redirected before sidebar) | ✅ Correct | — |
| **Permissions Granted** | `access:dashboard`, `access:profile_settings`, `view:jobs`, `access:events`, `view:alumni_directory` | ✅ Complete | — |
| **Error/Empty State** | "Account Pending Approval" UI | ✅ Complete | — |
| **Audit Logging** | Profile status changes logged | ✅ Complete | — |
| **RLS Isolation** | Same as approved users (read-only) | ✅ Complete | — |

**Verdict:** Complete. Optional: allow profile editing while pending.

---

### 2.3 Rejected User

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Auto-redirect after login** | App.js lines 181-188: special route tree | ✅ Complete | — |
| **Rejection Page** | `RejectionPage.js` (lines 1-81) | ✅ Complete | — |
| **Rejection Reason Display** | Shows `profiles.rejection_reason` | ⚠️ Partial | Limited detail shown (LOW gap) |
| **Re-apply / Appeal** | No re-apply flow | ❌ Missing | MEDIUM gap |
| **Navigation** | Blocked all app access | ✅ Complete | — |
| **Permissions** | Empty set `[]` | ✅ Complete | — |
| **Error/Empty State** | "Profile Rejected" with sign out | ✅ Complete | — |
| **Audit Logging** | Rejection logged | ✅ Complete | — |

**Verdict:** Functional. Gap: no re-apply/appeal flow.

---

### 2.4 Blocked User (is_active=false + blocked_at set)

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Login State** | Can log in but restricted | ✅ Complete | — |
| **Blocked Banner** | `BlockedUserBanner.js` (lines 1-48) | ✅ Complete | — |
| **Dashboard Access** | Only `access:dashboard` | ✅ Complete | — |
| **Navigation** | Dashboard only | ✅ Complete | — |
| **Read-Only Mode** | Cannot perform write ops | ✅ Complete | — |
| **Error/Empty State** | Banner + `/access-denied` for protected routes | ✅ Complete | — |
| **Audit Logging** | `blocked_user_actions_log` table | ✅ Complete | — |
| **RLS Isolation** | Same user, restricted permissions | ✅ Complete | — |

**Verdict:** Complete.

---

### 2.5 Student (approved)

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Dashboard** | `AlumniDashboard.js` | ✅ Complete | — |
| **Directory View** | `DirectoryPage.jsx` | ✅ Complete | — |
| **Connect/Request** | `ConnectionManager.js` + `hooks/useConnections.js` | ✅ Complete | — |
| **View Jobs** | `JobListingsPage.js` | ✅ Complete | — |
| **Apply to Jobs** | `ApplyDialog.jsx` + `JobApplicationStatus.js` | ✅ Complete | — |
| **Post Jobs** | Blocked by `ProtectedRoute` | ✅ Correct | — |
| **View Events** | `EventsPage.js` + RSVP | ✅ Complete | — |
| **Create Events** | Blocked by `ProtectedRoute` | ✅ Correct | — |
| **Join Groups** | `GroupsPage.js` + `GroupDetail.js` | ✅ Complete | — |
| **Create Groups** | Blocked by `canCreateGroup` in `acl.js` | ✅ Correct | — |
| **Mentorship Request** | `MentorshipLayout.jsx` + `RequestMentorshipButton.jsx` | ✅ Complete | — |
| **Become Mentor** | `MentorRegistrationForm.js` — accessible? | ⚠️ Unclear | Verify if students should mentor |
| **Messages** | `Messages.js` + `ChatWindow.js` | ✅ Complete | — |
| **Edit Profile** | `Profile.js` + `ProfileCompletion.jsx` | ✅ Complete | — |
| **Notifications** | Bell + `NotificationsPage.js` | ✅ Complete | — |
| **RLS Protection** | `profiles` RLS confirmed | ✅ Complete | — |
| **Error/Empty States** | Present across modules | ✅ Complete | — |

**Verdict:** Complete. Minor: verify if students should be allowed to become mentors.

---

### 2.6 Alumni (approved)

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Dashboard** | `AlumniDashboard.js` | ✅ Complete | — |
| **Directory** | Full access | ✅ Complete | — |
| **Share Profile** | `ShareProfileModal.jsx` | ✅ Complete | — |
| **View/Apply Jobs** | `JobListingsPage.js` + `ApplyDialog.jsx` | ✅ Complete | — |
| **Post Jobs** | `PostJob.js` + `PostJobSelection.js` | ✅ Complete | — |
| **Alumni Job Leads** | Share/post job leads flow implemented | ✅ Complete | — |
| **View Events** | `EventsPage.js` | ✅ Complete | — |
| **Create Events** | `CreateEvent.js` + `EditEvent.js` | ✅ Complete | — |
| **Join/Create Groups** | `GroupsPage.js` + `CreateGroup.js` | ✅ Complete | — |
| **Mentorship** | Request + become mentor | ✅ Complete | — |
| **Messages** | `Messages.js` | ✅ Complete | — |
| **Edit Profile** | `Profile.js` | ✅ Complete | — |
| **Admin Access** | Blocked by `AdminGate.js` + `ProtectedRoute` | ✅ Correct | — |
| **Notifications** | All types | ✅ Complete | — |
| **RLS Protection** | Confirmed | ✅ Complete | — |

**Verdict:** Complete.

---

### 2.7 Employer (approved)

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Dashboard** | `AlumniDashboard.js` (same component) | ⚠️ Partial | No employer-specific dashboard |
| **Job Portal Redirect** | App.js redirects employer to `/jobs` on login | ✅ Complete | — |
| **Post Job** | `PostJob.js` + `EditJob.js` | ✅ Complete | — |
| **Manage Applications** | `ManageJobApplications.js` + `ApplicationTracking.js` | ✅ Complete | — |
| **Send Offer** | `OfferLetterModal.jsx` | ❌ Missing | No offer letter UI in CLEAN_RESCUE (HIGH gap per earlier audit) |
| **Directory Access** | Redirected to `/jobs` | ⚠️ By Design | Verify if intentional |
| **Events Access** | Redirected to `/events` | ⚠️ By Design | Verify if intentional |
| **Groups Access** | Redirected to `/events` | ⚠️ By Design | Verify if intentional |
| **Mentorship Access** | Redirected to `/jobs` | ⚠️ By Design | Verify if intentional |
| **Company Profile** | `PublicCompanyProfile.js` + `EditCompanyProfile.js` | ✅ Complete | — |
| **Messages** | Allowed | ✅ Complete | — |
| **Navigation** | Dashboard, Jobs, Events, News, Messages (Directory/Groups hidden) | ✅ Complete | — |
| **RLS Protection** | Confirmed | ✅ Complete | — |

**Verdict:** Functional. Gaps: no employer-specific dashboard, offer letter flow missing, restricted from directory/groups/mentorship (by design? needs founder confirmation).

---

### 2.8 Mentor (sub-status of alumni)

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Role Definition** | NOT in `profiles.role` | ❌ Missing | `mentor` is not a standalone role |
| **Mentor Profile** | `mentor_profiles` table | ✅ Complete | — |
| **Mentor Directory** | `MentorDirectory.js` | ✅ Complete | — |
| **Mentee Requests** | `MentorshipRequestsDashboard.js` | ✅ Complete | — |
| **Schedule Sessions** | `ScheduleSession.jsx` | ✅ Complete | — |
| **Mentor Settings** | `MentorSettings.js` | ✅ Complete | — |
| **Admin Approval** | `AdminMentorApprovals.js` | ✅ Complete | — |
| **Notifications** | `is_bell_worthy` handles mentor notifications | ✅ Complete | — |

**Verdict:** Functional as sub-status. Gap: `mentor` is not a distinct `profiles.role` value. This affects RBAC clarity.

---

### 2.9 Admin

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **Dashboard** | `AdminDashboard.js` | ✅ Complete | — |
| **User Management** | `AdminUsersPage.jsx` + `UserTable.jsx` + `UserFiltersBar.jsx` | ✅ Complete | — |
| **Approval/Rejection** | `UserApprovalDashboard.js` + `EditUserModal.js` + `RejectUserModal.js` | ✅ Complete | — |
| **Analytics** | `Analytics.js` | ✅ Complete | — |
| **Data Tools** | `CSVImportExport.js` + `DataTools.jsx` + `DataVerificationDashboard.jsx` | ✅ Complete | — |
| **Settings** | `AdminSettings.js` + `AppSettings.js` | ✅ Complete | — |
| **Activity Logs** | `ActivityLogs.js` | ✅ Complete | — |
| **Email Templates** | `EmailTemplateManager.jsx` + `EmailTemplateEditor.jsx` + `EmailTemplatePreview.jsx` | ✅ Complete | — |
| **Event Moderation** | `EventModerationPanel.jsx` + `EventFeedbackReport.js` | ✅ Complete | — |
| **Job Verification** | `JobAdminPanel.js` + `JobVerification.js` + `JobApplicationReview.js` | ✅ Complete | — |
| **Mentor Approvals** | `AdminMentorApprovals.js` | ✅ Complete | — |
| **Group Management** | `AdminGroupsPage.jsx` | ✅ Complete | — |
| **Payment Verification** | `PaymentVerificationQueue.jsx` | ✅ Complete | — |
| **Campaign Review** | `CampaignReviewQueue.jsx` | ✅ Complete | — |
| **Feedback Reports** | `FeedbackReport` — super_admin only | ✅ Correct | — |
| **RLS/Security** | `access:all` permission | ✅ Complete | — |

**Verdict:** Complete.

---

### 2.10 Super Admin

| Lifecycle Step | Evidence | Status | Gap |
|---------------|----------|--------|-----|
| **All Admin Features** | Inherits admin permissions | ✅ Complete | — |
| **Feedback Reports** | `FeedbackReport` — `super_admin` only | ✅ Complete | — |
| **Email Worker** | `email-worker` edge function | ✅ Complete | — |
| **System Settings** | Full access | ✅ Complete | — |
| **RLS Bypass** | Can access all data | ✅ Complete | — |

**Verdict:** Complete.

---

## 3. Module Lifecycle Matrix

| Module | Student | Alumni | Employer | Admin | Super Admin | Feature Flag | Flag Exists |
|--------|---------|--------|----------|-------|-------------|--------------|-------------|
| **Auth** | ✅ | ✅ | ✅ | ✅ | ✅ | `auth_enabled` | ❌ MISSING |
| **Directory** | ✅ | ✅ | ❌ | ✅ | ✅ | `directory_enabled` | ❌ MISSING |
| **Profile** | ✅ | ✅ | ✅ | ✅ | ✅ | `profiles_enabled` | ❌ MISSING |
| **Jobs — View** | ✅ | ✅ | ✅ | ✅ | ✅ | `jobs_enabled` | ❌ MISSING |
| **Jobs — Post** | ❌ | ✅ | ✅ | ✅ | ✅ | `alumni_job_leads_enabled` | ❌ MISSING |
| **Jobs — Employer Mgmt** | ❌ | ❌ | ✅ | ✅ | ✅ | `employer_jobs_enabled` | ❌ MISSING |
| **Jobs — Apply** | ✅ | ✅ | ❌ | ✅ | ✅ | `job_applications_enabled` | ❌ MISSING |
| **Job Alerts** | ✅ | ✅ | ✅ | ✅ | ✅ | `job_alerts_enabled` | ❌ MISSING |
| **Events — View** | ✅ | ✅ | ✅ | ✅ | ✅ | `events_enabled` | ❌ MISSING |
| **Events — Create** | ❌ | ✅ | ❌ | ✅ | ✅ | `events_enabled` | ❌ MISSING |
| **Event RSVP** | ✅ | ✅ | ✅ | ✅ | ✅ | `event_rsvps_enabled` | ❌ MISSING |
| **Event Payments** | ✅ | ✅ | ✅ | ✅ | ✅ | `event_payments_enabled` | ✅ EXISTS |
| **Groups — View/Join** | ✅ | ✅ | ❌ | ✅ | ✅ | `groups_enabled` | ❌ MISSING |
| **Groups — Create/Manage** | ❌ | ✅ | ❌ | ✅ | ✅ | `groups_enabled` | ❌ MISSING |
| **Group Campaigns** | ✅ | ✅ | ❌ | ✅ | ✅ | `group_campaigns_enabled` | ✅ EXISTS |
| **Mentorship** | ✅ | ✅ | ❌ | ✅ | ✅ | `mentorship_enabled` | ❌ MISSING |
| **Messaging** | ✅ | ✅ | ✅ | ✅ | ✅ | `messaging_enabled` | ❌ MISSING |
| **Notifications** | ✅ | ✅ | ✅ | ✅ | ✅ | `notifications_enabled` | ❌ MISSING |
| **Admin Console** | ❌ | ❌ | ❌ | ✅ | ✅ | `admin_console_enabled` | ❌ MISSING |
| **Analytics** | ❌ | ❌ | ❌ | ✅ | ✅ | `analytics_enabled` | ❌ MISSING |
| **News** | ✅ | ✅ | ✅ | ✅ | ✅ | (no flag) | N/A |
| **AI Features** | ✅ | ✅ | ✅ | ✅ | ✅ | `ai_features_enabled` | ❌ MISSING |
| **Placement** | ❌ | ❌ | ❌ | ❌ | ❌ | `placement_module_enabled` | ❌ MISSING |

---

## 4. Critical Role/Module Gaps

| # | Gap | Severity | Impact | Fix Required |
|---|-----|----------|--------|--------------|
| 1 | **No `mentor` standalone role** | P1 | RBAC confusion | Add `mentor` to `ROLE_OPTIONS` or document as sub-status |
| 2 | **No module feature flags** | P0 | Cannot disable modules safely | Add 20+ missing flags to DB and enforce in UI/backend |
| 3 | **Employer offer letter flow missing** | P1 | Employer job lifecycle incomplete | Harvest from tenant or build |
| 4 | **No employer-specific dashboard** | P2 | UX gap for employer role | Consider employer dashboard variant |
| 5 | **Student mentorship eligibility unclear** | P2 | Product decision needed | Clarify if students can become mentors |
| 6 | **Pending users cannot edit profile** | P2 | UX friction | Allow profile editing while pending |
| 7 | **Rejected users cannot re-apply** | P2 | UX friction | Add re-apply/appeal button |

---

## 5. RLS/Security Proof by Role

| Role | Can Read Own Data | Can Write Own Data | Can Read Others' Data | Can Write Others' Data | Admin Override | Evidence |
|------|-------------------|--------------------|----------------------|----------------------|----------------|----------|
| Public | N/A | N/A | N/A | N/A | N/A | No access |
| Pending | ✅ | ⚠️ Limited | ⚠️ Limited | ❌ | ❌ | `profiles` RLS |
| Rejected | ❌ | ❌ | ❌ | ❌ | ❌ | Empty permissions |
| Blocked | ✅ | ❌ | ❌ | ❌ | ❌ | Read-only permissions |
| Student | ✅ | ✅ | ✅ (public) | ❌ | ❌ | 69+ RLS policies |
| Alumni | ✅ | ✅ | ✅ (public) | ❌ | ❌ | 69+ RLS policies |
| Employer | ✅ | ✅ | ✅ (jobs/directory limited) | ❌ | ❌ | 69+ RLS policies |
| Mentor | ✅ | ✅ | ✅ (mentor directory) | ❌ | ❌ | `mentor_profiles` RLS |
| Admin | ✅ | ✅ | ✅ (moderation) | ✅ (moderation) | ✅ | `is_platform_admin` |
| Super Admin | ✅ | ✅ | ✅ (all) | ✅ (all) | ✅ | `is_platform_admin` |

---

## 6. Audit Logging by Role Action

| Action | Table/Log | Evidence | Status |
|--------|-----------|----------|--------|
| User login | `sessions_history` | Migration `20251212000000_spec_af_implementation.sql` | ✅ |
| User approval/rejection | `activity_logs` | `UserApprovalDashboard.js` | ✅ |
| User block/unblock | `blocked_user_actions_log` | Migration `20251213_blocking_enforcement.sql` | ✅ |
| Profile edits | `user_activity_logs` | `frontend/src/utils/activityLogger.js` | ✅ |
| Job post/create | `activity_events` | Admin moderation panel | ✅ |
| Event create/edit | `activity_events` | Event moderation panel | ✅ |
| Payment submission | `activity_events` + `event_payment_records` | Payment RPCs | ✅ |
| Campaign contribution | `activity_events` + `campaign_contributions` | Campaign RPCs | ✅ |
| Admin impersonation | `admin_impersonation_sessions` | Migration `20250424_fix_admin_impersonation.sql` | ✅ |
| High-value payment alert | `activity_events` | `log_high_value_payment_alert()` | ✅ |

---

*Generated by FADOS V4 Council | Evidence Before Confidence*
