# UI-Only Master Route/Role/Module Matrix

**Date:** 2026-06-26  
**Source:** `discovery/COMPLETE_APPLICATION_FEATURE_INVENTORY_REPORT_2026_06_25.md` + `frontend/tests/e2e/**/*.spec.ts` + `discovery/FULL_E2E_HEALTH_SWEEP_FAILURE_TRIAGE_2026_06_26.csv`

## Summary

- Total routes mapped: 91
- Routes with E2E spec: 74
- Routes with known failures: 49
- Routes not proven: 9

## Matrix

| route | module | allowed_roles | feature_flag | e2e_spec | full_workflow | console/network | a11y | known_failures | priority | status |
|-------|--------|---------------|--------------|----------|---------------|-----------------|------|----------------|----------|--------|
| `/` | Core | All | — | yes | yes | yes | yes | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P0/P1 | PARTIAL |
| `/home` | Core | All | — | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/login` | Auth | All | — | yes | yes | yes | yes | check-alumni-login.spec.ts: Check if alumni account already  | P0/P1 | PARTIAL |
| `/register` | Auth | All | — | yes | partial | yes | partial | none | P0/P1 | PROVEN |
| `/forgot-password` | Auth | All | — | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/update-password` | Auth | All | — | no | no | no | no | none | P0/P1 | NOT_PROVEN |
| `/verify-email` | Auth | All | — | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/auth/callback` | Auth | All | — | no | no | no | no | none | P0/P1 | NOT_PROVEN |
| `/about` | Marketing | All | — | yes | partial | yes | partial | none | P3 | PROVEN |
| `/pricing` | Marketing | All | — | yes | partial | partial | partial | none | P3 | PROVEN |
| `/plan-upgrade` | Marketing | All | — | no | no | no | no | none | P3 | NOT_PROVEN |
| `/terms-of-service` | Legal | All | — | yes | partial | partial | partial | none | P3 | PROVEN |
| `/privacy-policy` | Legal | All | — | yes | partial | partial | partial | none | P3 | PROVEN |
| `/help` | Support | All | — | yes | yes | partial | partial | none | P2 | PROVEN |
| `/contact` | Support | All | — | yes | partial | partial | partial | none | P2 | PROVEN |
| `/dashboard` | Core | All | — | yes | yes | yes | yes | dashboard-role-state.spec.ts: Dashboard Role-State Matrix >> | P0/P1 | PARTIAL |
| `/profile` | Profile | All | access:profile_settings | yes | yes | yes | partial | none | P0/P1 | PROVEN |
| `/profile/security` | Profile | All | access:profile_settings | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/settings/notifications` | Profile | All | access:profile_settings | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/complete-profile` | Profile | All | — | no | no | no | no | none | P0/P1 | NOT_PROVEN |
| `/rejection` | Auth | Rejected | — | yes | partial | yes | partial | none | P0/P1 | PROVEN |
| `/pending-approval` | Auth | Pending | — | yes | partial | yes | partial | none | P0/P1 | PROVEN |
| `/access-denied` | Core | Auth | — | yes | yes | yes | partial | none | P0/P1 | PROVEN |
| `/events/*` | Events | All | access:events | yes | yes | partial | partial | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/events/my-registrations` | Events | All | access:events | no | no | no | no | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/events/edit/:id` | Events | admin, super_admin | events:create | yes | partial | partial | partial | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/events/create` | Events | admin, super_admin | events:create | yes | partial | partial | partial | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/events/new` | Events | admin, super_admin | events:create | no | no | no | no | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/events/:id/feedback` | Events | All | access:events | no | no | no | no | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/admin/events/moderation` | Events | admin, super_admin | access:all | yes | partial | partial | partial | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/admin/events/:id/feedback` | Events | admin, super_admin | access:all | no | no | no | no | events-role-guards.spec.ts: Events Role Guards >> anonymous  | P1/P2 | PARTIAL |
| `/jobs` | Jobs | All | view:jobs | yes | yes | yes | yes | none | P0/P1 | PROVEN |
| `/jobs/alerts` | Jobs | All | view:jobs | yes | yes | partial | yes | none | P0/P1 | PROVEN |
| `/jobs/post` | Jobs | employer, alumni, admin, super_admin, PO | post:jobs | yes | yes | yes | partial | none | P0/P1 | PROVEN |
| `/jobs/post/select` | Jobs | employer, alumni, admin, super_admin, PO | post:jobs | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/jobs/post/link` | Jobs | employer, alumni, admin, super_admin, PO | post:jobs | yes | yes | partial | partial | none | P0/P1 | PROVEN |
| `/jobs/manage` | Jobs | employer, alumni, admin, super_admin | post:jobs | yes | yes | partial | partial | none | P0/P1 | PROVEN |
| `/jobs/applications` | Jobs | employer | view:job_applications | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/jobs/:id` | Jobs | All | view:jobs | yes | yes | yes | yes | none | P0/P1 | PROVEN |
| `/jobs/:id/edit` | Jobs | employer, alumni, admin, super_admin | post:jobs | no | no | no | no | none | P0/P1 | NOT_PROVEN |
| `/jobs/edit/:id` | Jobs | employer, alumni, admin, super_admin | post:jobs | no | no | no | no | none | P0/P1 | NOT_PROVEN |
| `/jobs/:jobId/manage` | Jobs | employer | view:job_applications | yes | yes | partial | partial | none | P0/P1 | PROVEN |
| `/jobs/:id/applications` | Jobs | employer | view:job_applications | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/jobs/:jobId/applicants/:id` | Jobs | employer, admin, super_admin | view:job_applications | yes | partial | partial | partial | none | P0/P1 | PROVEN |
| `/my-applications` | Jobs | All | apply:jobs | yes | yes | partial | partial | none | P0/P1 | PROVEN |
| `/placement` | Placement | student, alumni | — | yes | yes | yes | partial | student-placement-portal.spec.ts: Student placement portal > | P0/P1 | PARTIAL |
| `/placement/drives` | Placement | student, alumni | access:profile_settings | yes | yes | yes | partial | student-placement-portal.spec.ts: Student placement portal > | P0/P1 | PARTIAL |
| `/placement/profile` | Placement | student, alumni | access:profile_settings | yes | yes | partial | partial | student-placement-portal.spec.ts: Student placement portal > | P0/P1 | PARTIAL |
| `/placement/status` | Placement | student, alumni | access:profile_settings | yes | yes | partial | partial | student-placement-portal.spec.ts: Student placement portal > | P0/P1 | PARTIAL |
| `/profile/:userId` | Directory | All | view:alumni_directory | yes | yes | yes | partial | directory-full-interaction.spec.ts: Directory Full Interacti | P1/P2 | PARTIAL |
| `/directory` | Directory | student, alumni, admin, super_admin | view:alumni_directory | yes | yes | yes | partial | directory-full-interaction.spec.ts: Directory Full Interacti | P1/P2 | PARTIAL |
| `/directory/:id` | Directory | All | view:alumni_directory | yes | yes | yes | partial | directory-full-interaction.spec.ts: Directory Full Interacti | P1/P2 | PARTIAL |
| `/mentorship` | Mentorship | student, alumni, admin, super_admin | request:mentorship | yes | yes | yes | yes | mentorship-lifecycle.spec.ts: A. Mentee happy path >> browse | P1/P2 | PARTIAL |
| `/mentorship/info` | Mentorship | student, alumni, admin, super_admin | request:mentorship | no | no | no | no | mentorship-lifecycle.spec.ts: A. Mentee happy path >> browse | P1/P2 | PARTIAL |
| `/mentorship/mentor/:id` | Mentorship | student, alumni, admin, super_admin | view:alumni_directory | no | no | no | no | mentorship-lifecycle.spec.ts: A. Mentee happy path >> browse | P1/P2 | PARTIAL |
| `/groups/*` | Groups | student, alumni, admin, super_admin | access:groups | yes | yes | yes | partial | groups-comprehensive.spec.ts: Groups Comprehensive E2E >> pr | P1/P2 | PARTIAL |
| `/groups/:id/manage` | Groups | alumni, admin, super_admin | access:groups | no | no | no | no | groups-comprehensive.spec.ts: Groups Comprehensive E2E >> pr | P1/P2 | PARTIAL |
| `/alumni-giving` | Giving | alumni, admin, super_admin | access:profile_settings | yes | yes | partial | partial | none | P2 | PROVEN |
| `/alumni-giving/:itemId` | Giving | alumni, admin, super_admin | access:profile_settings | no | no | no | no | none | P2 | NOT_PROVEN |
| `/alumni-giving/my-contributions` | Giving | alumni, admin, super_admin | access:profile_settings | yes | yes | partial | partial | none | P2 | PROVEN |
| `/alumni-giving/recurring` | Giving | alumni, admin, super_admin | access:profile_settings | no | no | no | no | none | P2 | NOT_PROVEN |
| `/alumni-giving/leaderboard` | Giving | alumni, admin, super_admin | access:profile_settings | no | no | no | no | none | P2 | NOT_PROVEN |
| `/messages` | Messaging | student, alumni, admin, super_admin | message:users | yes | yes | partial | yes | messaging/01-send-receive.spec.ts: 01. Messaging Send & Rece | P1/P2 | PARTIAL |
| `/notifications` | Notifications | All | access:profile_settings | yes | partial | partial | partial | none | P2 | PROVEN |
| `/admin/worklist` | Admin | admin, super_admin | access:all | yes | yes | yes | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/analytics` | Admin | admin, super_admin | access:all | yes | partial | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/users` | Admin | admin, super_admin | access:all | yes | yes | yes | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/activity-logs` | Admin | admin, super_admin | access:all | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/settings` | Admin | admin, super_admin | access:all | yes | yes | yes | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/csv` | Admin | admin, super_admin | access:all | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/data-tools` | Admin | admin, super_admin | access:all | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/mentor-approvals` | Admin | admin, super_admin | access:all | yes | partial | partial | yes | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/verify` | Admin | admin, super_admin | access:all | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/groups` | Admin | admin, super_admin | access:all | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/email-templates/*` | Admin | admin, super_admin | access:all | yes | partial | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/payments` | Admin | admin, super_admin | access:all | yes | yes | yes | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/campaigns` | Admin | admin, super_admin | access:all | yes | partial | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/alumni-giving` | Admin | admin, super_admin | access:all | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/messaging` | Admin | admin, super_admin | access:all | yes | yes | yes | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/insights` | Admin | admin, super_admin | access:all | yes | partial | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/feedback` | Admin | super_admin | view:feedback_reports | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/support` | Admin | super_admin | access:all | yes | yes | yes | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/support/:ticketId` | Admin | super_admin | access:all | no | no | no | no | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/super-admin` | Admin | super_admin | manage_settings | yes | yes | yes | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/news` | Admin | admin, super_admin | access:all | yes | yes | partial | partial | admin-narrative-card.spec.ts: Admin Narrative Card — stat ca | P1/P2 | PARTIAL |
| `/admin/companies/*` | Placement | admin, super_admin, PO | manage:company_crm | yes | yes | yes | partial | student-placement-portal.spec.ts: Student placement portal > | P0/P1 | PARTIAL |
| `/admin/placement-drives/*` | Placement | admin, super_admin, PO | manage:placement_drives | yes | yes | yes | partial | student-placement-portal.spec.ts: Student placement portal > | P0/P1 | PARTIAL |
| `/news` | News | All | access:news | yes | yes | partial | partial | news-lifecycle.spec.ts: Phase 7 — Staging Smoke >> S-01: Adm | P2 | PARTIAL |
| `/news/:slug` | News | All | access:news | yes | yes | partial | partial | news-lifecycle.spec.ts: Phase 7 — Staging Smoke >> S-01: Adm | P2 | PARTIAL |
| `/companies/:id` | Company | Public | — | yes | yes | yes | partial | none | P3 | PROVEN |
| `/company/edit` | Company | All | manage:company_profile | yes | partial | yes | partial | none | P3 | PROVEN |

## Module-to-Spec Mapping

- **Admin:** 03-admin-workflow.spec.ts, 06-admin-superadmin.spec.ts, 09-regression-legacy-admin-path.spec.ts, admin-dashboard-screenshots.spec.ts, admin-narrative-card.spec.ts, admin-settings-workflows.spec.ts, admin-support-mock-verify.spec.ts, create-event-admin.spec.ts, events-ui-tags-admin-panel.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Auth:** check-alumni-login.spec.ts, check-login.spec.ts, check-signup-random.spec.ts, register-alumni-ui.spec.ts, register-forgeash-alumni.spec.ts, register-student-forgeash.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Core:** whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Dashboard:** admin-dashboard-screenshots.spec.ts, dashboard-mobile-a11y.spec.ts, dashboard-role-state.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Directory:** directory-full-interaction.spec.ts, directory-role-guards.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Events:** events-actions-role-matrix.spec.ts, events-attendance-counts.spec.ts, events-multi-user-attendance.spec.ts, events-role-guards.spec.ts, events-rsvp-feedback.spec.ts, events-ui-tags-admin-panel.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Giving:** alumni-giving-lifecycle.spec.ts, alumni-giving-new-features.spec.ts, alumni-giving-role-guards.spec.ts, alumni-giving-smoke.spec.ts
- **Groups:** groups-comprehensive.spec.ts, groups-deep.spec.ts, groups-lifecycle.spec.ts, groups-posts-comments.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Jobs:** jobs-axe-accessibility.spec.ts, jobs-employer-actions.spec.ts, jobs-keyboard-navigation.spec.ts, jobs-lifecycle.spec.ts, jobs-manage-dummy-applications.spec.ts, jobs-offer-acceptance.spec.ts, jobs-responsive.spec.ts, jobs-role-guards.spec.ts, jobs-sql-injection-pen-test.spec.ts, seed-jobs-ui.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Mentorship:** 03-mentorship-chat.spec.ts, mentorship-lifecycle.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Messaging:** whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **News:** news-lifecycle.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Notifications:** 08-audit-notifications.spec.ts
- **Placement:** placement-api-black-box.spec.ts, placement-feature-flag.spec.ts, placement-lifecycle-closure.spec.ts, placement-officer-role-closure.spec.ts, placement-permission-negative.spec.ts, placement-ui-navigation-black-box.spec.ts, student-placement-portal.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
- **Profile:** profile-settings-workflows.spec.ts, whole-app-api-black-box-validation.spec.ts, whole-app-ui-flow-and-error-harvest.spec.ts, whole-app-ui-route-crawl.spec.ts
