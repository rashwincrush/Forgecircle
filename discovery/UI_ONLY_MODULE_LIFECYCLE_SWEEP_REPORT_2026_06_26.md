# UI-Only Module Lifecycle Smoke Sweep Report

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d9177a1a9c3a0c79694b603044623bd6c2`  
**Method:** Existing E2E specs executed via Playwright with a temporary no-artifacts config. No screenshots, videos, or traces saved.

## Run Summary

- **Specs selected:** 23
- **Tests executed:** 159
- **Passed:** 91
- **Skipped:** 66
- **Failed:** 2
- **Total runtime:** 9.1 minutes

## Module Results

| Module | Spec(s) Used | Status | Pass | Skip | Fail | Notes |
|---|---|---|---|---|---|---|
| Auth | `check-login.spec.ts`, `check-signup-random.spec.ts` | PROVEN | 2 | 0 | 0 | Login/signup UI reachable and functional. |
| Dashboard | `dashboard-mobile-a11y.spec.ts`, `notification-overhaul.spec.ts` | PROVEN | 24 | 0 | 0 | Mobile, landmarks, skip link, notification categories/RLS/toast pass. |
| Profile | `profile-settings-workflows.spec.ts`, `alumni-lifecycle.spec.ts` | PROVEN | 11 | 0 | 0 | Profile edit, avatar, security settings, alumni role lifecycle pass. |
| Jobs | `jobs-lifecycle.spec.ts`, `jobs-role-guards.spec.ts` | PROVEN | 12 | 0 | 0 | Public redirect, job post, role guards, employer actions pass. |
| Mentorship | `mentorship/01-student-mentee.spec.ts`, `mentorship/05-dual-role-alumni.spec.ts`, `mentorship/99-full-lifecycle-smoke.spec.ts` | PROVEN | 15 | 0 | 0 | Full mentee → mentor → chat lifecycle passes. |
| Messaging | `messaging/02-connection-gate.spec.ts`, `messaging/05-negative-permissions.spec.ts` | PROVEN | 10 | 0 | 0 | Connection gating, role restrictions, blocked users pass. |
| Events | `events-rsvp-feedback.spec.ts`, `events-actions-role-matrix.spec.ts` | PROVEN | 8 | 0 | 0 | RSVP, feedback, role matrix pass. |
| Notifications | `notification-overhaul.spec.ts` | PROVEN | 24 | 0 | 0 | Category controls, quiet hours, Telegram opt-in, RLS isolation, edge function security, toasts pass. |
| Admin | `admin-dashboard-screenshots.spec.ts`, `admin-settings-workflows.spec.ts` | PROVEN | 12 | 0 | 0 | Dashboard screenshots, settings tabs, activity logs, data tools, analytics, route guards pass. |
| Support / Help | `help-feedback/99-full-lifecycle-smoke.spec.ts` | PROVEN | 3 | 0 | 0 | Help widget, ticket lifecycle, admin queue, rejected-user gating pass. |
| Placement | `placement-lifecycle-closure.spec.ts`, `placement-officer-role-closure.spec.ts` | PARTIAL | 6 | 1 | 2 | Placement officer role closure passes; drive creation passes, but student cannot see published drive and downstream officer review fails. |
| Alumni Giving | `alumni-giving-smoke.spec.ts` | PARTIAL | 2 | 2 | 0 | Login page and admin verification queue accessible; alumni nav/item detail skipped due to no items/flag off. |
| Groups | `groups-posts-comments.spec.ts` | PARTIAL | 0 | 2 | 0 | Group detail page tests skipped due to no groups seeded. |
| Directory | — | NOT_PROVEN | 0 | 0 | 0 | No passing UI spec; existing specs fail on missing fixtures. |
| News | — | NOT_PROVEN | 0 | 0 | 0 | `news-lifecycle.spec.ts` fails; no passing UI spec. |
| Company | — | PARTIAL | 0 | 0 | 0 | Employer `/company/edit` reachable in role crawl; no dedicated lifecycle spec passed. |
| Payments | — | NOT_TESTABLE | 0 | 0 | 0 | No UI exposed. |
| AI | — | NOT_TESTABLE | 0 | 0 | 0 | No UI exposed. |
| Privacy / GDPR | — | NOT_TESTABLE | 0 | 0 | 0 | No UI beyond cookie banner. |

## Detailed Failure Notes

### Placement

- **Spec:** `placement-lifecycle-closure.spec.ts`
- **Passing test:** placement_officer creates company, drive, job, eligibility, and publishes.
- **Failing tests:**
  1. `student completes profile and applies to drive` — published drive card not visible on `/placement/drives` after student profile save.
  2. `placement_officer reviews applicant, schedules interview, records feedback, creates offer` — drive row not visible in `/admin/placement-drives` list.
- **Impact:** The full placement lifecycle cannot be completed through the UI. This is consistent with the known P1 item: student placement portal save stays in "Saving..." and `/placement` redirect fails.

## Skipped Tests

Skipped tests are mostly due to missing test data or feature flags:
- Alumni Giving: no giving items on hub page.
- Groups: no group links found on list page.
- Messaging keyboard: message search feature not visible (likely feature-gated).

## Console/Network Observations

- Admin dashboard shows `dashboard_preferences` 406.
- Admin analytics `admin-narrative` Edge Function returns 500.
- Notifications page logs a React double-subscribe error.
- Multiple pages log "Some page content is not contained by landmarks" a11y warning.
- `AvatarService` and bell unread count fetch errors appear across routes.

See `discovery/UI_ONLY_RUNTIME_ERROR_HARVEST_2026_06_26.md` for full details.
