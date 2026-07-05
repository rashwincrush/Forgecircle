# Full E2E Health Sweep Test Inventory

**Date:** 2026-06-26  
**Total specs:** 91  

## Summary by Module

- general: 63
- help-feedback: 4
- mentorship: 13
- messaging: 11

## Known Passing Specs

- `placement-api-black-box.spec.ts`
- `placement-ui-navigation-black-box.spec.ts`
- `whole-app-api-black-box-validation.spec.ts`
- `whole-app-ui-flow-and-error-harvest.spec.ts`
- `whole-app-ui-route-crawl.spec.ts`

## Known Failing Specs

- `mentorship-lifecycle.spec.ts`

## Specs with Hardcoded Test Passwords

- `admin-narrative-card.spec.ts`
- `check-alumni-login.spec.ts`
- `check-signup-random.spec.ts`
- `create-event-mock.spec.ts`
- `groups-comprehensive.spec.ts`
- `groups-deep.spec.ts`
- `groups-lifecycle.spec.ts`
- `groups-posts-comments.spec.ts`
- `news-lifecycle.spec.ts`
- `register-alumni-ui.spec.ts`
- `register-forgeash-alumni.spec.ts`
- `register-student-forgeash.spec.ts`

## Full Table

| file_path | module | role_or_persona | known_passing | known_failing | requires_mcp | hardcoded_password | modifies_data | needs_cleanup | risk_level |
|-----------|--------|-----------------|---------------|---------------|--------------|--------------------|---------------|---------------|------------|
| `admin-dashboard-screenshots.spec.ts` | general | admin, dashboard | no | no | yes | no | yes | yes | medium |
| `admin-narrative-card.spec.ts` | general | admin | no | no | yes | yes | yes | yes | medium |
| `admin-settings-workflows.spec.ts` | general | admin | no | no | yes | no | yes | yes | medium |
| `admin-support-mock-verify.spec.ts` | general | admin, support | no | no | yes | no | no | no | medium |
| `ai-edge-smoke.spec.ts` | general | general | no | no | yes | no | yes | yes | medium |
| `alumni-giving-lifecycle.spec.ts` | general | alumni, alumni-giving | no | no | yes | no | yes | yes | medium |
| `alumni-giving-new-features.spec.ts` | general | alumni, alumni-giving | no | no | yes | no | yes | yes | medium |
| `alumni-giving-role-guards.spec.ts` | general | alumni, alumni-giving | no | no | yes | no | yes | yes | medium |
| `alumni-giving-smoke.spec.ts` | general | alumni, alumni-giving | no | no | yes | no | yes | yes | medium |
| `alumni-lifecycle.spec.ts` | general | alumni | no | no | yes | no | yes | yes | medium |
| `check-alumni-login.spec.ts` | general | alumni, login | no | no | yes | yes | maybe | maybe | medium |
| `check-login.spec.ts` | general | login | no | no | yes | no | maybe | maybe | medium |
| `check-signup-random.spec.ts` | general | signup | no | no | yes | yes | maybe | maybe | medium |
| `create-event-admin.spec.ts` | general | admin | no | no | yes | no | yes | yes | medium |
| `create-event-mock.spec.ts` | general | general | no | no | yes | yes | no | no | medium |
| `dashboard-mobile-a11y.spec.ts` | general | dashboard | no | no | yes | no | maybe | maybe | medium |
| `dashboard-role-state.spec.ts` | general | dashboard | no | no | yes | no | maybe | maybe | medium |
| `directory-full-interaction.spec.ts` | general | directory | no | no | yes | no | yes | yes | medium |
| `directory-role-guards.spec.ts` | general | directory | no | no | yes | no | yes | yes | medium |
| `events-actions-role-matrix.spec.ts` | general | events | no | no | yes | no | yes | yes | medium |
| `events-attendance-counts.spec.ts` | general | events | no | no | yes | no | yes | yes | medium |
| `events-multi-user-attendance.spec.ts` | general | events | no | no | yes | no | yes | yes | medium |
| `events-role-guards.spec.ts` | general | events | no | no | yes | no | yes | yes | medium |
| `events-rsvp-feedback.spec.ts` | general | events, feedback | no | no | yes | no | yes | yes | medium |
| `events-ui-tags-admin-panel.spec.ts` | general | admin, events | no | no | yes | no | yes | yes | medium |
| `feature-flag-backend-enforcement.spec.ts` | general | general | no | no | yes | no | maybe | maybe | medium |
| `feature-flag-tier-gating.spec.ts` | general | general | no | no | yes | no | maybe | maybe | medium |
| `groups-comprehensive.spec.ts` | general | group | no | no | yes | yes | yes | yes | medium |
| `groups-deep.spec.ts` | general | group | no | no | yes | yes | yes | yes | medium |
| `groups-lifecycle.spec.ts` | general | group | no | no | yes | yes | yes | yes | medium |
| `groups-posts-comments.spec.ts` | general | group | no | no | yes | yes | yes | yes | medium |
| `01-role-visibility.spec.ts` | help-feedback | general | no | no | yes | no | maybe | maybe | medium |
| `02-ticket-lifecycle.spec.ts` | help-feedback | general | no | no | yes | no | yes | yes | medium |
| `03-admin-workflow.spec.ts` | help-feedback | admin | no | no | yes | no | yes | yes | medium |
| `99-full-lifecycle-smoke.spec.ts` | help-feedback | general | no | no | yes | no | yes | yes | medium |
| `jobs-axe-accessibility.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `jobs-employer-actions.spec.ts` | general | employer, jobs | no | no | yes | no | yes | yes | medium |
| `jobs-keyboard-navigation.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `jobs-lifecycle.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `jobs-manage-dummy-applications.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `jobs-offer-acceptance.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `jobs-responsive.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `jobs-role-guards.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `jobs-sql-injection-pen-test.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `01-student-mentee.spec.ts` | mentorship | student, mentee, student | no | no | yes | no | maybe | maybe | medium |
| `02-alumni-mentee.spec.ts` | mentorship | alumni, mentee | no | no | yes | no | maybe | maybe | medium |
| `03-mentor-applicant.spec.ts` | mentorship | mentor | no | no | yes | no | maybe | maybe | medium |
| `04-approved-mentor.spec.ts` | mentorship | mentor | no | no | yes | no | maybe | maybe | medium |
| `05-dual-role-alumni.spec.ts` | mentorship | alumni | no | no | yes | no | maybe | maybe | medium |
| `06-admin-superadmin.spec.ts` | mentorship | admin, superadmin | no | no | yes | no | maybe | maybe | medium |
| `07-negative-permissions.spec.ts` | mentorship | general | no | no | yes | no | maybe | maybe | medium |
| `08-audit-notifications.spec.ts` | mentorship | general | no | no | yes | no | yes | yes | medium |
| `09-regression-legacy-admin-path.spec.ts` | mentorship | admin | no | no | yes | no | maybe | maybe | medium |
| `10-db-rls-policies.spec.ts` | mentorship | general | no | no | yes | no | maybe | maybe | medium |
| `11-axe-accessibility.spec.ts` | mentorship | general | no | no | yes | no | maybe | maybe | medium |
| `12-visual-regression.spec.ts` | mentorship | general | no | no | yes | no | maybe | maybe | medium |
| `99-full-lifecycle-smoke.spec.ts` | mentorship | general | no | no | yes | no | yes | yes | medium |
| `mentorship-lifecycle.spec.ts` | general | mentor, mentorship | no | yes | yes | no | yes | yes | high |
| `01-send-receive.spec.ts` | messaging | general | no | no | yes | no | maybe | maybe | medium |
| `02-connection-gate.spec.ts` | messaging | general | no | no | yes | no | maybe | maybe | medium |
| `03-mentorship-chat.spec.ts` | messaging | mentor, mentorship | no | no | yes | no | maybe | maybe | medium |
| `04-attachment-security.spec.ts` | messaging | general | no | no | yes | no | maybe | maybe | medium |
| `05-negative-permissions.spec.ts` | messaging | general | no | no | yes | no | maybe | maybe | medium |
| `06-connection-lifecycle.spec.ts` | messaging | general | no | no | yes | no | yes | yes | medium |
| `06-mobile-responsive.spec.ts` | messaging | general | no | no | yes | no | maybe | maybe | medium |
| `07-moderation-lifecycle.spec.ts` | messaging | general | no | no | yes | no | yes | yes | medium |
| `08-message-report-lifecycle.spec.ts` | messaging | general | no | no | yes | no | yes | yes | medium |
| `11-axe-accessibility.spec.ts` | messaging | general | no | no | yes | no | maybe | maybe | medium |
| `12-keyboard-navigation.spec.ts` | messaging | general | no | no | yes | no | maybe | maybe | medium |
| `news-lifecycle.spec.ts` | general | news | no | no | yes | yes | yes | yes | medium |
| `notification-overhaul.spec.ts` | general | general | no | no | yes | no | yes | yes | medium |
| `phase1-verification-screenshots.spec.ts` | general | general | no | no | yes | no | yes | yes | medium |
| `placement-api-black-box.spec.ts` | general | placement | yes | no | yes | no | yes | yes | low |
| `placement-feature-flag.spec.ts` | general | placement | no | no | yes | no | maybe | maybe | medium |
| `placement-lifecycle-closure.spec.ts` | general | placement | no | no | yes | no | yes | yes | medium |
| `placement-officer-role-closure.spec.ts` | general | placement | no | no | yes | no | maybe | maybe | medium |
| `placement-permission-negative.spec.ts` | general | placement | no | no | yes | no | maybe | maybe | medium |
| `placement-ui-navigation-black-box.spec.ts` | general | placement | yes | no | yes | no | maybe | maybe | low |
| `profile-settings-workflows.spec.ts` | general | profile | no | no | yes | no | yes | yes | medium |
| `register-alumni-ui.spec.ts` | general | alumni, register | no | no | yes | yes | yes | yes | medium |
| `register-forgeash-alumni.spec.ts` | general | alumni, register | no | no | yes | yes | yes | yes | medium |
| `register-student-forgeash.spec.ts` | general | student, student, register | no | no | yes | yes | yes | yes | medium |
| `seed-jobs-ui.spec.ts` | general | jobs | no | no | yes | no | yes | yes | medium |
| `sidebar-collapse-verify.spec.ts` | general | general | no | no | yes | no | maybe | maybe | medium |
| `sidebar-fixed-shell-verify.spec.ts` | general | general | no | no | yes | no | maybe | maybe | medium |
| `sidebar-linear-clean-verify.spec.ts` | general | general | no | no | yes | no | maybe | maybe | medium |
| `student-placement-portal.spec.ts` | general | student, placement, student | no | no | yes | no | maybe | maybe | medium |
| `visual-audit-full-coverage.spec.ts` | general | general | no | no | yes | no | yes | yes | medium |
| `whole-app-api-black-box-validation.spec.ts` | general | general | yes | no | yes | no | yes | yes | low |
| `whole-app-ui-flow-and-error-harvest.spec.ts` | general | general | yes | no | yes | no | yes | yes | low |
| `whole-app-ui-route-crawl.spec.ts` | general | general | yes | no | yes | no | yes | yes | low |
