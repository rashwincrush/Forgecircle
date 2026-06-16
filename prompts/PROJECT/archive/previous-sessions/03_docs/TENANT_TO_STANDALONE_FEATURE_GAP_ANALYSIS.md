# Deep Analysis: Features in Alumni Tenant (Missing in Alumni Standalone)

> **Scope:** File-system & route-level comparison between `/Users/ashwin/Desktop/AI Projects/Alumni Tenant/` and the current workspace (`Alumni Standalone`).
> **Focus:** What exists in Tenant but is **not present** in Standalone.
> **Date:** 2026-06-08

---

## 1. Multi-Tenancy & Console Administration (The Largest Gap)

This entire architectural layer exists in Tenant and is completely absent from Standalone.

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Product Owner Portal** | `pages/ProductOwner/`, `components/Admin/AdminTenantsPage.jsx` | **MISSING** |
| **Console Admin Portal** | `pages/console-admin/` (11 pages) | **MISSING** |
| **Institute Owner Portal** | `pages/institute-owner/` (10 pages) | **MISSING** |
| **Tenant Super Admin Portal** | `pages/tenant-super-admin/` | **MISSING** |
| **Tenant Context** | `contexts/TenantContext.js` | **MISSING** |
| **Tenant Route Guard** | `components/Auth/TenantRouteGuard.jsx` | **MISSING** |
| **Institution Feature Flags Hook** | `hooks/useInstitutionFeatures.js` | **MISSING** |
| **TSA Onboarding System** | `pages/TsaOnboardingPage.jsx`, `pages/TsaOnboardingPortalAdmins.jsx`, `components/TsaOnboarding/` | **MISSING** |
| **TSA Telemetry Hook** | `hooks/useTsaTelemetry.js` | **MISSING** |
| **TSA Onboarding Context** | `hooks/useTsaOnboardingContext.js` | **MISSING** |
| **Console Admin Shell** | `layouts/ConsoleAdminShell.jsx` | **MISSING** |
| **Institute Owner Shell** | `layouts/InstituteOwnerShell.jsx` | **MISSING** |
| **Portal Admin Shell** | `layouts/PortalAdminShell.jsx` | **MISSING** |
| **Tenant Users Grid Hook** | `hooks/useTenantUsersGrid.js` | **MISSING** |
| **Admin Users Grid Hook** | `hooks/useAdminUsersGrid.js` | **MISSING** |
| **Tenant Owners Management** | `components/Admin/TenantManagePage.jsx` (189KB mega-component) | **MISSING** |
| **Tenant Console Page** | `components/Admin/TenantConsolePage.jsx` (42KB) | **MISSING** |
| **Tenant Setup Wizard** | `components/Admin/TenantSetupWizard.jsx` (56KB) | **MISSING** |
| **Tenant Create Page** | `components/Admin/TenantCreatePage.jsx` | **MISSING** |
| **Super Admin Onboarding** | `components/Admin/SuperAdminOnboarding.jsx` | **MISSING** |
| **Portal Admin Invitation** | `components/Admin/PortalAdminInvitation.jsx` | **MISSING** |
| **Route Permissions JSON** | `routes/route-permissions.json` (institution-aware paths) | **MISSING** |

**Sub-Modules:**
- Product Owner: dashboard, tenant create/manage, audits, settings, health
- Console Admin: login, dashboard, settings, audits, tenant manage/setup, tenant admins, tenant owners
- Institute Owner: login, dashboard, users, events moderation, jobs applications, mentor approvals, data-tools, onboarding, settings, resolver, legacy redirects

---

## 2. Feature Gating, Monetization & Kill Switches

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Kill Switch Page** | `pages/KillSwitchPage.jsx` | **MISSING** |
| **Plan Upgrade Page** | `pages/PlanUpgradePage.jsx` | **MISSING** |
| **Pricing Page** | `pages/PricingPage.js` | **MISSING** |
| **Feature Flags Hook** | `hooks/useInstitutionFeatures.js` | **MISSING** |
| **Feature Flags Utility** | `utils/featureFlags.js` | **MISSING** |
| **Pricing Features Doc** | `docs/pricing-features.md` | **MISSING** |

---

## 3. News & Content Management System

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **News Page** | `pages/NewsPage.jsx` | **MISSING** |
| **Admin News Page** | `pages/AdminNewsPage.jsx` | **MISSING** |
| **News API** | `api/news.js` | **MISSING** |

---

## 4. Enhanced Security, OTP & 2FA

Standalone has basic auth; Tenant has additional security layers.

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **OTP Login** | `components/Auth/LoginOtp.js`, `components/Auth/OtpInput.js` | Present in both |
| **Two-Factor Auth** | `components/Auth/TwoFactorAuth.js` | Present in both |
| **Security Questions Hook** | `hooks/useSecurityQuestion.js` | Present in both |
| **Profile Security Page** | `pages/Profile/Security.jsx` | Present in both |
| **Security Password Form** | `components/Profile/SecurityPasswordForm.jsx` | Present in both |
| **Security Question Form** | `components/Profile/SecurityQuestionForm.jsx` | Present in both |

> Note: Security features exist in both, but Tenant has a more deeply integrated security question flow in the auth context.

---

## 5. Internationalization (i18n / Localization)

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **i18n Infrastructure** | `i18n/index.js` | **MISSING** |
| **Arabic Locales** | `locales/ar/` | **MISSING** |
| **English Locales** | `locales/en/` | **MISSING** |
| **Portal Language Banner** | `components/common/PortalLanguageBanner.jsx` | **MISSING** |

---

## 6. Data Import, Export & Roster Management

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Alumni Roster Ingest** | `components/Admin/AlumniRosterIngest.jsx` | **MISSING** |
| **CSV Import/Export** | `components/Admin/CSVImportExport.js`, `CSVExport.js` | Present in both |
| **Data Tools** | `components/Admin/DataTools.jsx` | Present in both |
| **Data Verification Dashboard** | `components/Admin/DataVerificationDashboard.jsx` | Present in both |
| **Content Approval System** | `components/Admin/ContentApproval.js`, `ContentDetailsModal.js` | Present in both |
| **Activity Logs** | `components/Admin/ActivityLogs.js` | Present in both |
| **Analytics** | `components/Admin/Analytics.js` | Present in both |

---

## 7. Jobs Module — Additional Features

Both have core jobs, but Tenant has specific sub-features Standalone lacks.

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Job Alerts (dedicated)** | `components/Jobs/JobAlerts.js` | Present in both |
| **Application Tracking** | `components/Jobs/ApplicationTracking.js` | Present in both |
| **Job Admin Panel** | `components/Jobs/JobAdminPanel.js` | **MISSING** |
| **Bookmarked Jobs** | `components/Jobs/BookmarkedJobs.js` | Present in both |
| **Pin Button** | `components/Jobs/PinButton.js` | Present in both |
| **Offer Response** | `components/Jobs/OfferResponse.jsx` | **MISSING** |
| **Send Offer Modal** | `components/Jobs/SendOfferModal.jsx` | **MISSING** |
| **Resume Upload Form** | `components/Jobs/ResumeUploadForm.js` | Present in both |
| **Profile Resume** | `components/Auth/ProfileResume.js` | Present in both |
| **Extensive Job Error Mapping** | `utils/jobErrors.js` (15,825 bytes) | Smaller version (4,970 bytes) |
| **Job Lifecycle RPCs** | `supabase/migrations/20260413280000_job_lifecycle_rpcs.sql` | **MISSING** |
| **Offer Letter Flow Migration** | `supabase/migrations/20260413290000_offer_letter_flow.sql` | **MISSING** |

---

## 8. Events Module — Additional Features

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Event Calendar** | `components/Events/EventCalendar.js` | Present in both |
| **Priority Strip** | `components/Events/PriorityStrip.js` | Present in both |
| **My Registrations List** | `components/Events/MyRegistrationsList.js` | Present in both |
| **Event Moderation Panel** | `components/Events/EventModerationPanel.jsx` | Present in both |
| **Event Feedback Report** | `components/Admin/EventFeedbackReport.js` | Present in both |

---

## 9. Groups Module — Additional Features

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Group Polls Tab** | `components/Groups/GroupPollsTab.js` | **MISSING** |
| **Group Resources Tab** | `components/Groups/GroupResourcesTab.js` | **MISSING** |

---

## 10. Mentorship Module — Additional Features

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Mentor Capacity Pill** | `components/Mentorship/MentorCapacityPill.jsx` | Present in both |
| **Mentor Matching** | `components/Mentorship/MentorMatching.js` | Present in both |
| **Mentorship Chat** | `components/Mentorship/MentorshipChat.js` | Present in both |
| **Mentorship Directory** | `components/Mentorship/MentorshipDirectory.js` | Present in both |
| **Sessions Calendar** | `components/Mentorship/SessionsCalendar.js` | Present in both |
| **Request Mentorship Button** | `components/Mentorship/RequestMentorshipButton.jsx` | Present in both |
| **Become Mentor Form** | `components/Mentorship/BecomeMentorForm.js` | Present in both |
| **Mentee Registration Form** | `components/Mentorship/MenteeRegistrationForm.js` | Present in both |
| **Mentor Registration Form** | `components/Mentorship/MentorRegistrationForm.js` | Present in both |

> Note: Standalone actually has *more* mentorship features (MentorshipCalendar, MentorMatchCard, ScheduleSession, ScheduleVideoSessionModal, SessionDetails) that Tenant lacks.

---

## 11. Messaging / DMs — Additional Features

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Connection Manager** | `components/Messages/ConnectionManager.js` | Present in both |
| **Message Wrapper** | `components/Messages/MessageWrapper.js` | Present in both |
| **Messages Part Files** | `components/Messages/Messages-part1/2/3.js` | Present in both |

---

## 12. Directory & Profile — Additional Features

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Share Profile Modal** | `components/Directory/ShareProfileModal.jsx` | Present in both |
| **Locked Contact Info** | `components/Directory/LockedContactInfo.jsx` | Present in both |
| **Contact Info** | `components/Directory/ContactInfo.jsx` | Present in both |
| **Chip Bar** | `components/Directory/ChipBar.jsx` | Present in both |
| **Directory Grid** | `components/Directory/DirectoryGrid.jsx` | Present in both |
| **Directory Display Utility** | `utils/directoryDisplay.js` | **MISSING** |
| **Map Profile To Card** | `utils/mapProfileToCard.ts` | Present in both |

---

## 13. Academics & Education Catalog

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Academics Catalog Hook** | `hooks/useAcademicsCatalog.js/.ts` | Present in both |
| **Degree Programs Hook** | `hooks/useDegreePrograms.js` | Present in both |
| **Profile Degrees Hook** | `hooks/useProfileDegrees.js` | Present in both |
| **Departments Hook** | `hooks/useDepartments.js` | Present in both |
| **Degree Select** | `components/academics/DegreeSelect.jsx/.tsx` | Present in both |
| **Department Select** | `components/academics/DepartmentSelect.jsx/.tsx` | Present in both |
| **Degree Combo Box** | `components/forms/DegreeComboBox.jsx` | Present in both |
| **Department Input** | `components/forms/DepartmentInput.jsx` | Present in both |

---

## 14. Analytics, Health & Monitoring

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Health Dashboard** | `pages/ProductOwner/HealthDashboard.jsx` | **MISSING** |
| **Data Verification Dashboard** | `components/Admin/DataVerificationDashboard.jsx` | Present in both |
| **Analytics** | `components/Admin/Analytics.js` | Present in both |
| **Activity Logs** | `components/Admin/ActivityLogs.js` | Present in both |
| **Feedback Report** | `components/Admin/FeedbackReport.js` | Present in both |
| **Job Verification** | `components/Admin/JobVerification.js` | **MISSING** |
| **Security Check** | `components/Admin/SecurityCheck.jsx` | Present in both |
| **App Settings** | `components/Admin/AppSettings.js` | Present in both |
| **Permissions Management** | `components/Admin/PermissionsManagement.js` | Present in both |
| **Role Management** | `components/Admin/RoleManagement.js` | Present in both |
| **Reject User Modal** | `components/Admin/RejectUserModal.js` | Present in both |
| **Edit User Modal** | `components/Admin/EditUserModal.js` | Present in both |
| **User Details Modal** | `components/Admin/UserDetailsModal.js` | Present in both |

---

## 15. UI/UX Infrastructure & Primitives

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Breadcrumbs** | `components/ui/Breadcrumbs.jsx` | **MISSING** |
| **Drawer** | `components/ui/Drawer.jsx` | **MISSING** |
| **Masked Token** | `components/ui/MaskedToken.jsx` | **MISSING** |
| **Skeleton Loader** | `components/ui/SkeletonLoader.jsx` | **MISSING** |
| **Error Boundary** | `components/shared/ErrorBoundary.jsx` | **MISSING** |
| **Welcome Guide** | `components/Dashboard/WelcomeGuide.jsx` | Present in both |

> Note: Standalone also has `components/ui/` with avatar, badge, button, card, checkbox, input, label, select, skeleton — but Tenant has the additional Breadcrumbs, Drawer, MaskedToken, SkeletonLoader, and ErrorBoundary.

---

## 16. Utilities & Hooks (Tenant-Only)

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Network Status Hook** | `hooks/useNetworkStatus.js` | **MISSING** |
| **Focus Trap Hook** | `hooks/useFocusTrap.js` | **MISSING** |
| **Page Data Hook** | `hooks/usePageData.js` | **MISSING** |
| **Expired Jobs Hook** | `hooks/useExpiredJobs.js` | **MISSING** |
| **DM Realtime Hook** | `hooks/useDmRealtime.js` | Present in both |
| **Jobs Realtime Hook** | `hooks/useJobsRealtime.js` | **MISSING** |
| **Sanitize Utility** | `utils/sanitize.js` | **MISSING** |
| **Fetch with Retry** | `utils/fetchWithRetry.js` | **MISSING** |
| **TSA Onboarding Access** | `utils/tsaOnboardingAccess.js` | **MISSING** |
| **Validators TypeScript** | `utils/validators.ts` | **MISSING** |
| **Notification Realtime TS** | `utils/notificationRealtime.ts` | Present in both |
| **Membership Presence** | `utils/membershipPresence.js` | Present in both |
| **Deadlines TS** | `utils/deadlines.ts` | Present in both |
| **Timezone Utility** | `utils/timezone.js` | Present in both |
| **Batch Year Utility** | `utils/batchYear.js` | Present in both |
| **Activity Logger** | `utils/activityLogger.js` | Present in both |
| **Local Drafts** | `utils/localDrafts.js` | Present in both |
| **Change User Role** | `utils/changeUserRole.js` | Present in both |
| **Payload Builder** | `utils/payload.ts` | Present in both |
| **Social Links Validation** | `utils/socialLinks.validation.js` | **MISSING** |
| **ACL TypeScript** | `utils/acl.ts` (10,902 bytes) | Smaller version (10,422 bytes) |
| **Permissions Utility** | `utils/permissions.js` | Present in both |
| **Roles Utility** | `utils/roles.js` | Present in both |

---

## 17. Backend (FastAPI / Python)

| Feature | Tenant Location | Standalone Status |
|---------|----------------|-------------------|
| **Python Backend** | `backend/main.py`, `backend/routers/` | **MISSING** (Standalone has no backend dir) |

> Tenant has a minimal FastAPI backend (main.py ~358 bytes, routers/ empty). Standalone is frontend-only against Supabase.

---

## 18. Supabase Edge Functions (Tenant-Only)

| Function | Tenant Location | Standalone Status |
|----------|----------------|-------------------|
| **Alumni Ingest CSV** | `supabase/functions/alumni-ingest-csv/` | **MISSING** |
| **Create & Assign Institute Owner** | `supabase/functions/create-and-assign-institute-owner/` | **MISSING** |

---

## 19. Supabase Migrations (Tenant-Only)

These migrations exist in Tenant but have no equivalent in Standalone:

| Migration | Description |
|-----------|-------------|
| `20251228_feature_flags.sql` | Feature flag system |
| `20251229_console_tenant_admins.sql` | Console & tenant admin tables |
| `20251230_console_audit_and_access_guard.sql` | Console audit & access guards |
| `20260102_feature_flags_hardening.sql` | Feature flags hardening |
| `20260102_tenant_owners_mgmt.sql` | Tenant owner management (40KB) |
| `20260103_owner_contact_details.sql` | Owner contact details (22KB) |
| `20260105_audit_logging_enhancement.sql` | Audit logging enhancement |
| `20260105_automated_testing_suite.sql` | Automated testing suite |
| `20260105_cross_tenant_features.sql` | Cross-tenant features (19KB) |
| `20260105_health_check_monitoring.sql` | Health check monitoring |
| `20260105_monitoring_dashboard.sql` | Monitoring dashboard |
| `20260105_rate_limiting_system.sql` | Rate limiting system |
| `20260105_tenant_data_export.sql` | Tenant data export (15KB) |
| `20260408000000_enterprise_rbac_system.sql` | Enterprise RBAC (27KB) |
| `20260413270000_alumni_ingest_rollback.sql` | Alumni ingest rollback (11KB) |
| `20260413280000_job_lifecycle_rpcs.sql` | Job lifecycle RPCs |
| `20260413290000_offer_letter_flow.sql` | Offer letter flow (13KB) |
| `202604141000_group_archive_with_cleanup.sql` | Group archive & cleanup |
| `202604141600_notification_batching_system.sql` | Notification batching (16KB) |

---

## 20. Documentation (Tenant-Only)

| Document | Tenant Location | Standalone Status |
|----------|----------------|-------------------|
| **Console Revamp Summary** | `docs/console-revamp-summary.md` | **MISSING** |
| **Console UX Architecture** | `docs/console-ux-architecture.md` | **MISSING** |
| **Tenant Owners Guide** | `docs/tenant-owners.md` | **MISSING** |
| **Setup Owners Flow Diagram** | `docs/setup_owners_flow_diagram.md` | **MISSING** |
| **Setup Owners UX Improvements** | `docs/setup_owners_ux_improvements.md` | **MISSING** |
| **RBAC Architecture** | `docs/rbac-architecture.md` | **MISSING** |
| **Implementation Guide** | `docs/IMPLEMENTATION_GUIDE.md` | **MISSING** |
| **Known Issues** | `docs/KNOWN_ISSUES.md` | **MISSING** |
| **UX Improvements Summary** | `docs/UX_IMPROVEMENTS_SUMMARY.md` | **MISSING** |
| **Pricing Features** | `docs/pricing-features.md` | **MISSING** |
| **Feature Inventory** | `docs/inventory/` (8 markdown files) | **MISSING** |
| **Audit Reports** | `docs/audit/` (5 files) | **MISSING** |
| **Compliance Evidence** | `docs/compliance_evidence/` (regional) | **MISSING** |

---

## Summary: Top-Level Module Gaps

If you were to port Tenant features into Standalone, these are the **major modules** you'd need to add (in priority order):

1. **Multi-Tenancy Console** — Product Owner, Console Admin, Institute Owner, Tenant Super Admin portals with shells, contexts, and route guards.
2. **Tenant Management** — Create, configure, manage, and onboard tenants (the 189KB `TenantManagePage` alone is a massive feature).
3. **TSA Onboarding System** — Telemetry-driven onboarding flow for new institutions.
4. **Feature Gating & Monetization** — Kill switches, plan upgrades, pricing page, per-institution feature flags.
5. **News System** — News feed and admin news management.
6. **Internationalization (i18n)** — Full Arabic/English locale infrastructure.
7. **Group Polls & Resources** — Missing sub-modules in the Groups feature.
8. **Offer Letter Flow** — Complete offer lifecycle (Send Offer Modal, Offer Response).
9. **Health & Monitoring Dashboards** — Product Owner health dashboard, monitoring SQL.
10. **Advanced RBAC & Audit** — Enterprise RBAC, cross-tenant features, audit logging enhancements.
11. **Alumni CSV Ingest** — Bulk roster upload via edge function.
12. **Notification Batching** — Batched notification delivery system.
13. **Rate Limiting** — Built-in rate limiting at DB level.
14. **UI Primitives** — Breadcrumbs, Drawer, MaskedToken, SkeletonLoader, ErrorBoundary.
15. **Security Utilities** — Sanitize, fetchWithRetry, validators, social links validation.

---

## Inverse: What Standalone Has That Tenant Lacks

For completeness (not requested but useful context):

- **AI Services:** `aiJobService.js`, `groqService.js`, AI edge functions (`ai-job-post-assistant`, `check-job-fit`, `find-mentor-match`, `generate-profile`, `tone-rewrite`)
- **Email Automation:** `emailService.js`, `email-webhook`, `email-worker`, `send-weekly-digest`, `send-event-reminders`, `send-job-notification`, `configure-smtp`
- **Advanced Mentorship Scheduling:** Google Meet/Calendar integration, `MentorshipCalendar`, `ScheduleVideoSessionModal`, `SessionDetails`
- **Offer Letter Management:** `OfferLetterActions`, `OfferLetterView`, `ApplicationWithdraw`, withdrawal/expiration migrations
- **E2E Testing Infrastructure:** Playwright test suite, 428 test cases, fixtures, utilities
- **Landing Page:** Next.js landing page (`landing-page/`)
- **Sentry Integration:** Error tracking (`utils/sentry.js`)
- **Email Templates:** Admin email template manager/editor
- **Admin Narrative Card:** AI-generated admin insights
- **WhatsApp Contact:** `WhatsAppContact.jsx`
- **Tone Assistant:** `ToneAssistant.jsx`
- **Profile Genie:** `ProfileGenieStep.jsx`
- **Company Team Management:** `CompanyTeamManagement.js`
