# Whole-App Static Inventory

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  

---

## Summary

| Category | Count |
|----------|-------|
| Total routes | 80+ |
| Sidebar nav items | 17 |
| Role-specific quick actions | 5+ |
| Route guards | 4 (ProtectedRoute, RequireCompleteProfile, RequireGroupAdmin, AdminGate) |
| Feature flags | 50+ |
| E2E test files | 80+ |
| API service files | 20+ |
| Unique RPCs | 100+ |
| Direct table queries | 150+ |
| Storage buckets | 10+ |

## 1. Routes by Module

See the full route table in the accompanying CSV:
[WHOLE_APP_STATIC_INVENTORY_2026_06_25.csv](file:///Users/ashwin/Desktop/AI%20Projects/Alumni-Standalone-CLEAN-RESCUE/discovery/WHOLE_APP_STATIC_INVENTORY_2026_06_25.csv)

### Key Modules and Routes

| Module | Public Routes | Authenticated Routes | Admin Routes |
|--------|---------------|----------------------|--------------|
| Auth | `/login`, `/register`, `/forgot-password`, `/verify-email`, `/auth/callback` | `/profile`, `/complete-profile`, `/update-password` | — |
| Directory | `/directory/:id` (read-only) | `/directory` | — |
| Events | `/events/*`, `/events/:id/feedback` | `/events/my-registrations` | `/admin/events/*`, `/events/create`, `/events/edit/:id` |
| Jobs | `/jobs/*`, `/jobs/:id`, `/my-applications` | `/jobs/post/*`, `/jobs/manage`, `/jobs/alerts` | `/admin/jobs/*` |
| Mentorship | `/mentorship/info`, `/mentorship/mentor/:id` | `/mentorship` (tabs) | `/admin/mentor-approvals` |
| Groups | `/groups/*` | `/groups/:id/manage` | `/admin/groups` |
| Alumni Giving | `/alumni-giving/*`, `/alumni-giving/my-contributions` | — | `/admin/alumni-giving/*`, `/admin/campaign-queue`, `/admin/contribution-queue` |
| Placement (student) | — | `/placement/drives`, `/placement/profile`, `/placement/status` | — |
| Placement (admin) | — | — | `/admin/companies/*`, `/admin/placement-drives/*`, `/admin/placement-referrals` |
| Admin Console | — | — | `/admin/users`, `/admin/settings`, `/admin/worklist`, `/admin/support`, `/admin/messaging`, `/admin/analytics`, `/admin/activity-logs`, `/admin/csv`, `/admin/data-tools`, `/admin/verify`, `/admin/health`, `/admin/super-admin`, `/admin/feedback`, `/admin/email-templates`, `/admin/payments` |
| News | `/news`, `/news/:slug` | — | `/admin/news` |
| Messages | `/messages` | — | — |
| Support | — | `/support` widget | `/admin/support` |
| Static | `/`, `/home`, `/about`, `/help`, `/contact`, `/pricing`, `/plan-upgrade`, `/terms-of-service`, `/privacy-policy` | — | — |

## 2. Navigation Items

### Sidebar (all authenticated users)

| Path | Label | Permission | Feature Flag |
|------|-------|------------|--------------|
| `/dashboard` | Dashboard | access:dashboard | — |
| `/directory` | Alumni Directory | view:alumni_directory | directory_enabled |
| `/events` | Events | access:events | events_enabled |
| `/alumni-giving` | Alumni Giving | access:profile_settings | alumni_giving_enabled |
| `/jobs` | Job Portal | view:jobs | jobs_enabled |
| `/mentorship` | Mentorship | request:mentorship | mentorship_enabled |
| `/groups` | Groups/Chapters | access:groups | groups_enabled |
| `/news` | News | access:news | news_enabled |
| `/messages` | Messages | message:users | messaging_enabled |
| `/admin/companies` | Companies | manage:company_crm | placements_enabled (placement staff) |
| `/admin/placement-drives` | Placement Drives | manage:placement_drives | placements_enabled (placement staff) |
| `/admin/worklist` | Worklist | access:all | admin_console_enabled |
| `/admin/settings` | Admin Settings | access:all | admin_console_enabled |
| `/admin/support` | Bugs & Issues | access:all | admin_console_enabled (super_admin only) |
| `/admin/messaging` | Messaging Moderation | access:all | admin_console_enabled |
| `/admin/alumni-giving` | Giving & Contributions | access:all | admin_console_enabled |
| `/profile` | Profile Settings | access:profile_settings | — |

### Header Quick Actions

| Role | Action | Route |
|------|--------|-------|
| Employer | Post Job | `/jobs/post` |

### Dashboard Quick Actions

| Action | Route | Roles |
|--------|-------|-------|
| Find Alumni | `/directory` | alumni, student |
| Events | `/events` | alumni, student, employer |
| Messages | `/messages` | alumni, student, employer |
| Post Job | `/jobs/create` | employer |
| Mentorship | `/mentorship` | alumni, student |

## 3. Role Guards

| Guard | Location | Behavior |
|-------|----------|----------|
| ProtectedRoute | `components/Auth/ProtectedRoute.js` | Auth + permission/role check; redirects to login/access-denied/dashboard |
| RequireCompleteProfile | `components/Auth/RequireCompleteProfile.jsx` | Auth + approval status + profile completion check |
| RequireGroupAdmin | `components/Auth/RequireGroupAdmin.jsx` | Group-specific admin/owner/moderator check |
| AdminGate | `components/Admin/AdminGate.js` | admin/super_admin only |
| EmployerGuard | `components/Auth/EmployerGuard.js` | Employer role + company/job ownership |

## 4. Feature Flags

### Module Flags

| Flag | Module | Notes |
|------|--------|-------|
| events_enabled | Events | |
| jobs_enabled | Jobs | |
| placements_enabled | Placement | |
| directory_enabled | Directory | |
| mentorship_enabled | Mentorship | |
| groups_enabled | Groups | |
| alumni_giving_enabled | Alumni Giving | |
| news_enabled | News | |
| messaging_enabled | Messaging | |
| admin_console_enabled | Admin Console | |
| analytics_enabled | Analytics | |

### Tier-Gated Flags (sample)

| Flag | Tiers | |
|------|-------|---|
| directory_advanced_filters_enabled | plus, enterprise, employer_pro | |
| mentorship_scheduling | plus, enterprise, employer_pro | |
| mentor_match_ai_enabled | enterprise | |
| event_payments_enabled | plus, enterprise, employer_pro | |
| group_campaigns_enabled | enterprise | |
| job_alerts_enabled | plus, enterprise, employer_pro | |
| ai_features_enabled | enterprise | |
| admin_console_enabled | enterprise | |
| analytics_enabled | enterprise | |
| data_export_enabled | enterprise | |

## 5. API/RPC Surface

See the full API catalog in the subagent output and the API test plan report.

High-level modules using RPCs:
- Auth: `get_current_user_flags`
- Admin: 15+ admin RPCs
- Alumni Giving: 20+ giving RPCs
- Campaigns: 4 RPCs
- Direct Messaging: 5 RPCs
- Email Templates: 8 RPCs
- Events: direct table queries + storage
- Groups: 15+ RPCs
- Jobs: `get_jobs_public_v5`, `get_job_details`, offer letter RPCs
- Mentorship: 15+ mentorship RPCs
- News: direct table queries
- Notifications: 3 RPCs
- Payments: 5 RPCs
- Placement: 15+ placement RPCs
- Support: 8 support RPCs

## 6. Components / Pages Inventory

| Module | Directory | Key Components |
|--------|-----------|------------------|
| Admin | `components/Admin/` | Dashboard, UserManagement, UserApprovalDashboard, RoleManagement, ContentApproval, Analytics, ActivityLogs, CSVImportExport, HealthDashboard, SecurityCheck, SuperAdminPanel, AdminSettings, AppSettings, PermissionsManagement, DataTools, DataVerificationDashboard, FeedbackReport, EventFeedbackReport, JobApplicationReview, JobVerification, PaymentVerificationQueue, CampaignContributionQueue, CampaignReviewQueue, AdminNarrativeCard, AdminNotificationAnalytics, AdminGate, AdminActions, EditUserModal, UserDetailsModal, RejectUserModal, ContentDetailsModal, email/, placement/, support/, users/ |
| Alumni Giving | `components/AlumniGiving/`, `pages/AlumniGiving*.js` | LinkedGivingWidget, AlumniGivingPage, AlumniGivingItemDetailPage, MyContributionsPage, AdminAlumniGivingPage, RecurringSchedulesPage, GivingLeaderboardPage |
| Auth | `components/Auth/` | Login, EnhancedRegister, ForgotPassword, UpdatePassword, Profile, ProfileCompletion, ProfileResume, ProfileGenieStep, Onboarding, OnboardingForm, OtpInput, LoginOtp, AuthListener, AuthCallback, ProtectedRoute, AccessDenied, PendingApprovalPage, RejectionPage, VerifyEmailPage, EmployerGuard, TwoFactorAuth |
| Companies | `components/Companies/` | PublicCompanyProfile, EditCompanyProfile, CompanyTeamManagement |
| Dashboard | `components/Dashboard/` | AlumniDashboard, AdminDashboard, PlacementDashboard, MyGroupsWidget, ActivitiesWidget, NewsWidget, WelcomeGuide, QuickActions, DashboardPreferences |
| Directory | `components/Directory/` | DirectoryPage, AlumniDirectory, AlumniProfile, AlumniProfileCard |
| Events | `components/Events/` | EventsList, EventDetail, EventCard, CreateEvent, EditEvent, EventFeedbackPage, MyRegistrationsList, EventModerationPanel, PriorityStrip |
| Groups | `components/Groups/`, `pages/Groups*.js` | GroupsList, GroupDetail, GroupManage, GroupsPage |
| Jobs | `components/Jobs/` | JobListingsPage, JobDetails, PostJob, PostJobSelection, PostJobWithLink, JobAlerts, ApplicationTracking, ManageJobApplications, EditJob, MyJobPostings, JobApplicationStatus, JobAdminPanel, BookmarkedJobs |
| Layout | `components/Layout/` | Navigation, Header |
| Mentorship | `components/Mentorship/`, `pages/mentorship/` | MentorshipLayout, MentorProfile, MentorSettings, MentorRegistrationForm, MenteeRegistrationForm, MentorshipRequestsDashboard, AdminMentorApprovals, SessionScheduler, CreateSessionModal, SessionsCalendar, MentorshipStatus, FindMentorsPage, MyMentorshipPage, MyRequestsPage, RequestsToMePage |
| Messages | `components/Messages/` | Messages, MessagingSystem, ChatWindow, ConversationList, MessageBubble, NewConversationModal, ConnectionManager, ConnectionList |
| News | `pages/News*.jsx` | NewsPage, NewsDetailPage, AdminNewsPage |
| Notifications | `components/Notifications/` | NotificationsPage, NotificationBell, Notifications |
| Placement | `components/Placement/`, `components/Admin/placement/` | StudentPlacementProfileSection, AdminCompaniesPage, AdminCompanyCreatePage, AdminCompanyDetailPage, AdminCompanyEditPage, AdminPlacementDrivesPage, AdminPlacementDriveCreatePage, AdminPlacementDriveDetailPage, AdminPlacementDriveEditPage, AdminPlacementDriveCreateJobPage, AdminPlacementDriveLinkJobsPage, AdminDriveEligibilityPage, AdminDriveApplicantsPage, AdminDriveInterviewsPage, AdminDriveOffersPage, AdminPlacementReportsPage, AdminReferralImpactPage |
| Support | `components/support/` | SupportWidget, SupportPanel, SupportTicketForm, SupportTicketDetail, SupportQuickActions |
| Shared | `components/shared/`, `components/common/` | Buttons, Chips, ListStates, Toast, FormField, ConfirmationDialog, FeatureUnavailable, FeatureGate, ErrorBoundary, ConnectionCTA, FeedbackWidget, NotificationCenter, SocialShareButtons, ShareButtons |

## 7. Form / Table / Modal / Empty-State Patterns

| Pattern | Shared Components | Module Examples |
|---------|-------------------|-----------------|
| Forms | FormField, FormSection, FormActions, FormProgress, FormHint | Profile, EnhancedRegister, PostJob, CreateEvent, MentorRegistrationForm, StudentPlacementProfileSection |
| Tables | N/A (ad-hoc tables) | UserManagement, JobListingsPage, ManageJobApplications, EventsList, GroupsList, AlumniDirectory |
| Modals | ConfirmationDialog, DeleteConfirmationDialog, LeaveConfirmationDialog | EditUserModal, UserDetailsModal, RejectUserModal, ContentDetailsModal, NewConversationModal, CreateSessionModal |
| Empty States | EmptyState, EmptySearchResults, EmptyConnections, EmptyMessages, EmptyEvents, EmptyGroups | AdminDashboard, AlumniDirectory, AdminMentorApprovals, GroupDetail |
| Loading | LoadingSpinner, SkeletonCard, LoadingOverlay | Used across all modules |
| Toasts | useToast, showToast, showSuccess, showError, showWarning, showInfo | Used across all modules |

## 8. Skipped / Missing Tests

| Module | Test File | Skip Reason |
|--------|-----------|-------------|
| Dashboard | `dashboard-mobile-a11y.spec.ts` | Skipped (mobile a11y not prioritized) |
| Jobs | `jobs-axe-accessibility.spec.ts` | Missing credentials |
| Jobs | `jobs-employer-actions.spec.ts` | Missing credentials |
| Jobs | `jobs-lifecycle.spec.ts` | Missing credentials / no seed jobs |
| Feature Flags | `feature-flag-backend-enforcement.spec.ts` | Migration not applied |
| AI | `ai-edge-smoke.spec.ts` | Disabled until DevOps confirms |
| Auth | `alumni-lifecycle.spec.ts` | Canonical accounts not seeded |
| Groups | `groups-comprehensive.spec.ts`, `groups-deep.spec.ts` | Server unreachable |
| Messaging | `messaging/01-send-receive.spec.ts`, `messaging/11-axe-accessibility.spec.ts` | Server unreachable |
| Mentorship | `mentorship/01-student-mentee.spec.ts` | Seeded data not present |
| Placement | `placement-api-black-box.spec.ts` | Missing env vars (now fixed in this branch) |
| Misc | `phase1-verification-screenshots.spec.ts` | Skipped |
| Notifications | `notification-overhaul.spec.ts` (edge function suite) | Auth required |

## 9. Static Inventory Risks

| Risk | Evidence | Severity |
|------|----------|----------|
| Route duplication | `/events/create` and `/events/new`; mentorship legacy redirects | P2 |
| No dedicated student/employer dashboard | Both share AlumniDashboard | P2 |
| `mentor` role in DB enum but not frontend constants | Inconsistent role model | P2 |
| Many E2E tests skipped due to env/credentials | ~20% of tests | P1 |
| No E2E for pricing/help/contact/about | Static pages untested | P3 |
| Heavy admin console not code-split | Bundle size 1.21 MB | P3 |
| Limited company module tests | No dedicated company E2E | P2 |
| Admin bypasses tier checks | `useFeatureFlag.js` | P2 (verify intent) |

---

**Evidence source:** Static code reverse-engineering (no MCP SQL used as product proof).
