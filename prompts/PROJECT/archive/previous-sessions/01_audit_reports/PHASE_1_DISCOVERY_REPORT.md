# PHASE 1 — DISCOVERY REPORT
**FORGECIRCLE FULL RUNTIME ROLE-LIFECYCLE CERTIFICATION**

**Date:** January 15, 2025  
**Auditor:** Full Role-Lifecycle Runtime Certification Engine  
**Status:** DISCOVERY COMPLETE

---

## 1. ACTUAL ROLES IN CODEBASE

### Primary Roles (from lib/roles.js)
| Role | Label | Database Enum | Status |
|------|-------|---------------|--------|
| `alumni` | Alumni | `alumni` | ✅ ACTIVE |
| `student` | Student | `student` | ✅ ACTIVE |
| `employer` | Employer | `employer` | ✅ ACTIVE |
| `admin` | Admin | `admin` | ✅ ACTIVE |
| `super_admin` | Super Admin | `super_admin` | ✅ ACTIVE |

### Role-Related Flags (from profiles table)
| Flag | Type | Purpose |
|------|------|---------|
| `is_mentor` | boolean | User is a mentor |
| `is_employer` | boolean | User is an employer |
| `is_admin` | boolean | User is an admin |
| `is_approved` | boolean | Profile is approved |
| `approval_status` | enum | `pending` | `approved` | `rejected` |

### Role Combinations
| Base Role | Can Also Be | Notes |
|-----------|------------|-------|
| alumni | mentor | Alumni can register as mentors |
| student | mentor | Students can register as mentors |
| employer | - | Employer is standalone role |
| admin | - | Admin is standalone (can be super_admin) |
| super_admin | - | Super admin is elevated admin |

---

## 2. APPROVAL/STATUS FIELDS

### Database Fields (profiles table)
| Field | Type | Values | Purpose |
|-------|------|--------|---------|
| `approval_status` | enum | `pending`, `approved`, `rejected` | Profile approval state |
| `is_approved` | boolean | true/false | Computed from approval_status |
| `alumni_verification_status` | enum | Legacy field, superseded by approval_status | Historical |
| `is_mentor` | boolean | true/false | Mentor registration flag |
| `is_employer` | boolean | true/false | Employer registration flag |
| `is_admin` | boolean | true/false | Admin flag |

### Frontend Approval States (useApproval hook)
| State | Source | Meaning |
|-------|--------|---------|
| `isApproved` | approval_status === 'approved' OR isAdminLike | User can access approved features |
| `isRejected` | approval_status === 'rejected' | User is rejected, blocked |
| `isPending` | !isApproved && !isRejected | User is pending approval |
| `isApprovedMentor` | isMentor && isFullyApproved | Can mentor others |
| `isApprovedMentee` | isMentee && isFullyApproved | Can request mentorship |
| `isApprovedEmployer` | isEmployer && isFullyApproved | Can post jobs |
| `isFullyApproved` | isApproved && isProfileComplete | Full access granted |

---

## 3. ROUTE GUARDS

### Guard Components
| Guard | File | Purpose |
|-------|------|---------|
| `ProtectedRoute` | components/Auth/ProtectedRoute.js | Requires authentication + permission/role |
| `ApprovedGuard` | components/guards/ApprovedGuard.jsx | Requires approval status |
| `RequireCompleteProfile` | components/Auth/RequireCompleteProfile.jsx | Requires profile completion |
| `AdminGate` | components/Admin/AdminGate.js | Requires admin-like role |
| `EmployerGuard` | components/Auth/EmployerGuard.js | Requires employer role |
| `RequireGroupAdmin` | routes/RequireGroupAdmin | Requires group admin |

### Permission System (hasPermission)
| Permission | Grants Access To |
|------------|------------------|
| `access:dashboard` | Dashboard |
| `access:profile_settings` | Profile settings |
| `access:events` | Events pages |
| `events:create` | Create/edit events |
| `view:jobs` | Job listings |
| `post:jobs` | Post jobs |
| `apply:jobs` | Apply to jobs |
| `view:job_applications` | View job applications |
| `view:alumni_directory` | Directory |
| `request:mentorship` | Mentorship features |
| `message:users` | Messaging |
| `access:groups` | Groups |
| `access:all` | All admin features |
| `view:feedback_reports` | Feedback reports |

---

## 4. ROUTE INVENTORY

### Public Routes (No Auth Required)
| Route | Component | Access |
|-------|-----------|--------|
| `/` | HomePage | Public |
| `/home` | HomePage | Public |
| `/login` | Login | Public |
| `/register` | EnhancedRegister | Public |
| `/forgot-password` | ForgotPassword | Public |
| `/verify-email` | VerifyEmailPage | Public |
| `/terms-of-service` | TermsOfService | Public |
| `/privacy-policy` | PrivacyPolicy | Public |
| `/help` | HelpCenter | Public |
| `/contact` | ContactUs | Public |
| `/about` | AboutPage | Public |
| `/auth/callback` | AuthCallback | Public (OAuth callback) |
| `/update-password` | UpdatePassword | Public (for password reset) |

### Authenticated Routes (Require Login)
| Route | Component | Guard | Permission |
|-------|-----------|-------|------------|
| `/dashboard` | Role-specific dashboard | ProtectedRoute + RequireCompleteProfile | `access:dashboard` |
| `/profile` | Profile | ProtectedRoute + RequireCompleteProfile | `access:profile_settings` |
| `/profile/security` | Security | ProtectedRoute | `access:profile_settings` |
| `/settings/notifications` | NotificationSettings | ProtectedRoute | `access:profile_settings` |
| `/complete-profile` | ProfileCompletion | Public (auth redirect) | - |
| `/directory` | DirectoryPage | ProtectedRoute + RequireCompleteProfile | `view:alumni_directory` |
| `/directory/:id` | AlumniProfile | ProtectedRoute + RequireCompleteProfile | `view:alumni_directory` |
| `/profile/:userId` | UserProfilePage | ProtectedRoute + RequireCompleteProfile | `view:alumni_directory` |
| `/jobs` | JobListingsPage | ProtectedRoute + RequireCompleteProfile | `view:jobs` |
| `/jobs/:id` | JobDetails | ProtectedRoute | `view:jobs` |
| `/jobs/post` | PostJob | ApprovedGuard + ProtectedRoute | `post:jobs` + approved-employer |
| `/jobs/post/select` | PostJobSelection | ApprovedGuard + ProtectedRoute | `post:jobs` + approved-employer |
| `/jobs/post/link` | PostJobWithLink | ApprovedGuard + ProtectedRoute | `post:jobs` + approved-employer |
| `/jobs/applications` | ApplicationTracking | ProtectedRoute | `apply:jobs` |
| `/jobs/:id/applications` | ManageJobApplications | ProtectedRoute | `view:job_applications` |
| `/my-applications` | JobApplicationStatus | ProtectedRoute | `apply:jobs` |
| `/jobs/alerts` | JobAlerts | ProtectedRoute | `view:jobs` |
| `/events` | EventsPage | ProtectedRoute + RequireCompleteProfile | `access:events` |
| `/events/create` | CreateEvent | ProtectedRoute | `events:create` |
| `/events/edit/:id` | EditEvent | ProtectedRoute | `events:create` |
| `/events/my-registrations` | MyRegistrationsList | ProtectedRoute + RequireCompleteProfile | `access:events` |
| `/events/:id/feedback` | EventFeedbackPage | ProtectedRoute | `access:events` |
| `/groups` | GroupsPage | ProtectedRoute | `access:groups` |
| `/groups/:id/manage` | GroupManage | ProtectedRoute + RequireGroupAdmin | `access:groups` |
| `/messages` | Messages | ProtectedRoute + RequireCompleteProfile | `message:users` |
| `/notifications` | NotificationsPage | ProtectedRoute | - |
| `/mentorship` | MentorshipLayout | ProtectedRoute | `request:mentorship` |
| `/mentorship/info` | MentorshipInfo | ProtectedRoute | `request:mentorship` |
| `/mentorship/mentor/:id` | MentorProfile | ProtectedRoute | `view:alumni_directory` |
| `/companies/:id` | PublicCompanyProfile | Public | - |
| `/company/edit` | EditCompanyProfile | ProtectedRoute | `manage:company_profile` |

### Admin Routes (Require Admin)
| Route | Component | Guard | Permission |
|-------|-----------|-------|------------|
| `/admin/analytics` | Analytics | ProtectedRoute + AdminGate | `access:all` |
| `/admin/users` | AdminUsersPage | ProtectedRoute | `access:all` |
| `/admin/activity-logs` | ActivityLogs | ProtectedRoute | `access:all` |
| `/admin/settings` | AdminSettings | ProtectedRoute | `access:all` |
| `/admin/csv` | CSVImportExport | ProtectedRoute | `access:all` |
| `/admin/data-tools` | DataTools | ProtectedRoute | `access:all` |
| `/admin/events/:id/feedback` | EventFeedbackReport | ProtectedRoute | `access:all` |
| `/admin/events/moderation` | EventModerationPanel | ProtectedRoute | `access:all` |
| `/admin/mentor-approvals` | AdminMentorApprovals | ProtectedRoute | `access:all` |
| `/admin/verify` | DataVerificationDashboard | ProtectedRoute | `access:all` |
| `/admin/groups` | AdminGroupsPage | ProtectedRoute | `access:all` |
| `/admin/email-templates` | EmailTemplateManager | ProtectedRoute | `access:all` |
| `/admin/email-templates/new` | EmailTemplateEditor | ProtectedRoute | `access:all` |
| `/admin/email-templates/:id` | EmailTemplateEditor | ProtectedRoute | `access:all` |
| `/admin/feedback` | FeedbackReport | ProtectedRoute | `view:feedback_reports` |
| `/admin/insights` | AdminNarrativeCard | ProtectedRoute + AdminGate | `access:all` |

### Special Routes
| Route | Component | Purpose |
|-------|-----------|---------|
| `/rejection` | RejectionPage | Rejected user landing |
| `/pending-approval` | PendingApprovalPage | Pending user landing |
| `/access-denied` | AccessDenied | Access denied page |

---

## 5. MODULE INVENTORY

### Auth Module
| Submodule | Features | Status |
|----------|----------|--------|
| Registration | Role selection, email/password, profile fields | ✅ CODED |
| Login | Email/password, OAuth (Google/LinkedIn) | ✅ CODED |
| Profile Completion | Role-specific fields, avatar upload | ✅ CODED |
| Password Reset | Forgot password, update password | ✅ CODED |
| Email Verification | Auto-confirm enabled (trigger in schema) | ✅ CODED |
| Pending Page | Shows pending status | ✅ CODED |
| Rejection Page | Shows rejection status | ✅ CODED |

### Profile Module
| Submodule | Features | Status |
|----------|----------|--------|
| Profile View | View own profile | ✅ CODED |
| Profile Edit | Edit profile fields | ✅ CODED |
| Avatar Upload | Upload avatar image | ✅ CODED |
| Profile Completion | Required fields for role | ✅ CODED |
| Security Settings | Password change, security options | ✅ CODED |
| Notification Settings | Notification preferences | ✅ CODED |

### Directory Module
| Submodule | Features | Status |
|----------|----------|--------|
| Directory Browse | Search, filter, list profiles | ✅ CODED |
| Profile Detail | View individual profile | ✅ CODED |
| Connection Request | Request connection | ✅ CODED |
| Role Filters | Filter by role (student/alumni) | ✅ CODED |

### Jobs Module
| Submodule | Features | Status |
|----------|----------|--------|
| Job Listings | Browse jobs, search, filter | ✅ CODED |
| Job Details | View job details | ✅ CODED |
| Post Job | Create job posting | ✅ CODED |
| Edit Job | Edit own job | ✅ CODED |
| Apply to Job | Submit application | ✅ CODED |
| Application Tracking | Track applications | ✅ CODED |
| Manage Applications | View applicants (employer) | ✅ CODED |
| Job Alerts | Set up job alerts | ✅ CODED |
| Bookmarked Jobs | Save jobs | ✅ CODED |
| Resume Upload | Upload resume | ✅ CODED |

### Events Module
| Submodule | Features | Status |
|----------|----------|--------|
| Events Browse | Browse events, filter | ✅ CODED |
| Event Details | View event details | ✅ CODED |
| Create Event | Create event | ✅ CODED |
| Edit Event | Edit own event | ✅ CODED |
| RSVP | Register for event | ✅ CODED |
| My Registrations | View registrations | ✅ CODED |
| Event Feedback | Submit feedback | ✅ CODED |
| Event Moderation | Admin moderation | ✅ CODED |

### Groups Module
| Submodule | Features | Status |
|----------|----------|--------|
| Groups Browse | Browse groups | ✅ CODED |
| Group Detail | View group | ✅ CODED |
| Create Group | Create group | ✅ CODED |
| Manage Group | Manage group (admin) | ✅ CODED |
| Join Group | Join group | ✅ CODED |

### Mentorship Module
| Submodule | Features | Status |
|----------|----------|--------|
| Find Mentors | Browse mentors | ✅ CODED |
| Mentor Profile | View mentor profile | ✅ CODED |
| Request Mentorship | Request mentor | ✅ CODED |
| My Requests | View sent requests | ✅ CODED |
| Requests to Me | View received requests | ✅ CODED |
| My Mentorship | Active mentorship | ✅ CODED |
| Become Mentor | Register as mentor | ✅ CODED |
| Become Mentee | Register as mentee | ✅ CODED |
| Mentor Settings | Mentor settings | ✅ CODED |
| Admin Approvals | Admin mentor approvals | ✅ CODED |

### Messaging Module
| Submodule | Features | Status |
|----------|----------|--------|
| Conversation List | View conversations | ✅ CODED |
| Chat Window | Send/receive messages | ✅ CODED |
| Thread Management | Manage message threads | ✅ CODED |

### Notifications Module
| Submodule | Features | Status |
|----------|----------|--------|
| Notification List | View notifications | ✅ CODED |
| Notification Center | Real-time notifications | ✅ CODED |
| Notification Settings | Configure notifications | ✅ CODED |

### Admin Module
| Submodule | Features | Status |
|----------|----------|--------|
| Admin Dashboard | Overview metrics | ✅ CODED |
| User Management | View, edit, approve/reject users | ✅ CODED |
| Content Approval | Approve/reject jobs/events | ✅ CODED |
| Analytics | Platform analytics | ✅ CODED |
| Activity Logs | View activity logs | ✅ CODED |
| Admin Settings | Admin settings | ✅ CODED |
| CSV Import/Export | Bulk data operations | ✅ CODED |
| Data Tools | Data verification tools | ✅ CODED |
| Event Moderation | Moderate events | ✅ CODED |
| Mentor Approvals | Approve mentors | ✅ CODED |
| Groups Management | Manage groups | ✅ CODED |
| Email Templates | Manage email templates | ✅ CODED |
| Feedback Reports | View feedback | ✅ CODED |
| Admin Insights | Institutional insights | ✅ CODED |

### Super Admin Module
| Submodule | Features | Status |
|----------|----------|--------|
| Super Admin Panel | Manage admins, role elevation | ✅ CODED |
| Governance Actions | Platform governance | ✅ CODED |

### Company Module
| Submodule | Features | Status |
|----------|----------|--------|
| Company Profile | View company profile | ✅ CODED |
| Public Company Profile | Public company view | ✅ CODED |
| Edit Company Profile | Edit company profile | ✅ CODED |
| Company Team Management | Manage company team | ✅ CODED |

---

## 6. ROLE-TO-ROUTE MATRIX

| Route | Guest | Pending | Rejected | Student | Alumni | Employer | Mentor | Admin | Super Admin |
|-------|-------|---------|----------|---------|--------|----------|-------|-------|-------------|
| `/` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/login` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/register` | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/dashboard` | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/profile` | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/directory` | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| `/jobs` | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/jobs/post` | ❌ | ❌ | ❌ | ❌ | ❌ | ⚠️* | ❌ | ✅ | ✅ |
| `/events` | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/events/create` | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ✅ | ✅ | ✅ |
| `/groups` | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| `/messages` | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/mentorship` | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| `/admin/*` | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| `/admin/analytics` | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| `/admin/users` | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |

*Requires approved employer status

---

## 7. ROLE-TO-MODULE MATRIX

| Module | Guest | Pending | Rejected | Student | Alumni | Employer | Mentor | Admin | Super Admin |
|--------|-------|---------|----------|---------|--------|----------|-------|-------|-------------|
| Auth (login/register) | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Profile Completion | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Directory | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Jobs (browse) | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Jobs (post) | ❌ | ❌ | ❌ | ❌ | ❌ | ⚠️* | ❌ | ✅ | ✅ |
| Events (browse) | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Events (create) | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Groups | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Messaging | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Mentorship | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Notifications | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Admin Module | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| Super Admin | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |

*Requires approved employer status

---

## 8. ROLE-TO-FEATURE MATRIX

| Feature | Guest | Pending | Rejected | Student | Alumni | Employer | Mentor | Admin | Super Admin |
|---------|-------|---------|----------|---------|--------|----------|-------|-------|-------------|
| View landing page | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Register | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Login | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Complete profile | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Browse directory | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Browse jobs | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Apply to jobs | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Post jobs | ❌ | ❌ | ❌ | ❌ | ❌ | ⚠️* | ❌ | ✅ | ✅ |
| Browse events | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| RSVP to events | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Create events | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Browse groups | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Join groups | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Create groups | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Send messages | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Request mentorship | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| Become mentor | ❌ | ❌ | ❌ | ✅ | ✅ | ❌ | ✅ | ✅ | ✅ |
| View notifications | ❌ | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| Approve users | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |
| Manage admins | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |
| View analytics | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ✅ |

*Requires approved employer status

---

## 9. APPROVAL LIFECYCLE

### User Lifecycle States
```
Guest → Register → Pending → [Admin Approval] → Approved → Complete Profile → Full Access
                ↓
              Rejected → [Cannot proceed]
```

### Approval Requirements by Role
| Role | Requires Approval | Profile Required | Full Access When |
|------|-------------------|------------------|------------------|
| Student | ✅ Yes | degree_program, department_id, expected_graduation_year | Approved + Complete |
| Alumni | ✅ Yes | degree_program, department_id, graduation_year | Approved + Complete |
| Employer | ✅ Yes | company_name/company_id | Approved + Complete |
| Mentor | ✅ Yes | Mentor profile fields | Approved + Complete |
| Admin | ❌ No (pre-seeded) | - | Immediate |
| Super Admin | ❌ No (pre-seeded) | - | Immediate |

---

## 10. COMPANIES RLS MIGRATION STATUS

| Item | Status | Evidence |
|------|--------|----------|
| **Migration Created** | ✅ YES | `20250115_fix_companies_rls_security.sql` exists |
| **Migration Applied** | ❓ UNKNOWN | Not verified in database |
| **Risk Level** | MEDIUM if not applied | Companies table may have open access |

**Decision:** Do NOT test employer posting until migration status verified.

---

## 11. CREDENTIALS STATUS

| Credential | Available | Source | Status |
|------------|-----------|--------|--------|
| **Super Admin** | ✅ YES | ashwinproject2024@gmail.com / Ashwin@12345 | AVAILABLE |
| **Alumni** | ✅ YES | forgeash320@gmail.com / Ashwin@12345 | AVAILABLE |
| **Employer** | ✅ YES | forgeash83@gmail.com / Ashwin@12345 | AVAILABLE |
| **Student** | ✅ YES | forgeashtech@gmail.com / Ashwin@12345 | AVAILABLE |
| **Alumni Two** | ✅ YES | forgeashtech924@gmail.com / Ashwin@12345 | AVAILABLE |
| **Student Two** | ✅ YES | forgeashtechnologies@gmail.com / Ashwin@12345 | AVAILABLE |
| **Alumni Three (Admin)** | ✅ YES | rashwin.kumar0120@gmail.com / Ashwin@12345 | AVAILABLE |

**Status:** All credentials provided. Can test all roles.

---

## 12. NEXT STEPS

Proceeding to **STAGE 1 — SELF-SERVICE TESTING**:

1. Guest access testing
2. Registration flow testing
3. Pending user flow testing
4. Profile completion discovery
5. Public/protected route blocking
6. Browse-only modules
7. UI state checks
8. Console error checks
9. Mobile smoke checks

**Admin-dependent workflows will be marked as NEEDS_CREDENTIALS.**
**Employer posting will be BLOCKED until companies RLS migration verified.**

---

**Discovery Complete.** Proceeding to Stage 1.
