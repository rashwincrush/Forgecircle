# UI-Only Accessibility & UX Friction Report

**Date:** 2026-06-26  
**Method:** Playwright + axe-core (jobs, mentorship, messaging) + `dashboard-mobile-a11y` + console warning harvest from role access crawl. No screenshots saved.

## Accessibility Test Results

| Module | Spec | Tests | Result | Violations |
|--------|------|-------|--------|------------|
| Jobs | `jobs-axe-accessibility.spec.ts` | 3 | 3 passed | 0 critical/serious/moderate/minor |
| Mentorship | `mentorship/11-axe-accessibility.spec.ts` | 3 | 3 passed | 0 violations across Browse Mentors, My Requests, My Mentorships, Mentor Dashboard, Requests To Me, Admin Mentor Approvals |
| Messaging | `messaging/11-axe-accessibility.spec.ts` | 3 | 3 passed | 0 violations |
| Messaging keyboard | `messaging/12-keyboard-navigation.spec.ts` | 3 | 1 passed, 2 skipped | Tab navigation works; message search feature is gated |
| Dashboard responsive | `dashboard-mobile-a11y.spec.ts` | 5 | 5 passed | Mobile/tablet rendering, ARIA landmarks, skip link, student dashboard load OK |

## Console/Runtime UX Friction

| Module | Route | Issue | Severity | Notes |
|--------|-------|-------|----------|-------|
| Many | Most routes | "Some page content is not contained by landmarks" | P2 | Repeated a11y warning from `axe-core`/React; indicates landmark structure needs review. |
| Dashboard | `/dashboard` | `dashboard_preferences` returns HTTP 406 | P1 | Known from prior sweep; admin/super_admin dashboards show broken widget placeholder. |
| Admin | `/admin/analytics` | `admin-narrative` Edge Function returns HTTP 500 | P1 | Known from prior sweep; analytics narrative card fails. |
| Notifications | `/notifications` | React error: "tried to subscribe multiple times" | P1 | Notifications page double-subscribes to real-time channel. |
| Profile/Messaging | Multiple | `AvatarService` fallback "Failed to fetch" | P2 | Avatar loading fails and falls back; no crash but noisy console. |
| Notifications | Multiple | "Error fetching unread count" | P2 | Bell unread count API fails; badge may be stale. |
| Supabase RPC | Multiple | Generic `TypeError: Failed to fetch` | P1/P2 | Intermittent Supabase fetch failures across routes. |
| Placement | `/placement/drives` | Published drive card not visible to student after profile save | P1 | `placement-lifecycle-closure` tests 2 and 3 failed. |
| Alumni Giving | `/alumni-giving` | Alumni Giving nav item not visible; page gated | P2 | Feature flag appears off for local alumni account. |
| Messaging | `/messages` | Message search feature gated; keyboard test skipped | P3 | UI gracefully handles missing feature. |
| Groups | `/groups` | No groups found; group detail tabs skipped | P2 | Need seed data or canonical fixtures to test. |

## UX Friction Observations

- **Stuck loading:** Placement student portal profile save button can stay in "Saving..." (known P1). Not reproduced in this run because the test failed earlier on drive visibility.
- **Empty states:** Groups, Alumni Giving, and Messaging search lack test data; empty-state UI renders but could not be validated for helpful guidance.
- **Redirect behavior:** Pending users correctly redirected to `/pending-approval`; rejected users to `/rejection`; blocked roles to `/dashboard` or `/access-denied`.
- **Feature unavailable pages:** Alumni and employer attempting tier-gated routes see blocked/FeatureUnavailable pages as expected.
- **Mobile/responsive:** Dashboard mobile a11y passed at 375px and 768px.

## P0/P1/P2/P3 from UI-only evidence

- **P0:** None newly observed.
- **P1:** Dashboard 406, admin-narrative 500, NotificationsPage double-subscribe, placement drive visibility failure.
- **P2:** Landmark warnings, avatar/unread fetch errors, missing test data for groups/giving, empty-state UX not proven.
- **P3:** Messaging search feature-gated, keyboard trap not evaluated.
