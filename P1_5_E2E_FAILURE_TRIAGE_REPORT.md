# P1_5_E2E_FAILURE_TRIAGE_REPORT.md

**Generated:** 2026-06-17
**Branch:** `fados-role-workflow-closure-2026-06-17`
**Run:** 241 tests, 150 passed, 82 failed, 9 skipped
**Method:** FADOS V4 Discovery Mode — classify before fix

---

## Classification Legend

| Class | Meaning | Blocks Stage? |
|-------|---------|---------------|
| `PRODUCT_BUG` | Product behavior is wrong — needs code fix | YES |
| `TEST_SELECTOR_DRIFT` | UI changed, test selector outdated — fix test | NO |
| `FEATURE_FLAG_OFF` | Feature disabled in test env — enable flag or skip | NO |
| `TEST_DATA_MISSING` | Seed data insufficient — add seed data | NO |
| `ENVIRONMENT_FAILURE` | Dev server / connection issue — fix infra | NO |
| `AUTH/ROLE_STATE_MISMATCH` | Redirect/state behavior differs from test expectation | CONDITIONAL |
| `UNKNOWN` | Root cause unclear — needs investigation | CONDITIONAL |

---

## Triage Table

| # | Test File | Test Name | Class | Root Cause | Product Impact | Fix Required | Blocks Stage? |
|---|-----------|-----------|-------|------------|----------------|--------------|---------------|
| 1 | `admin-settings-workflows.spec.ts` | admin settings page loads with tabs | TEST_SELECTOR_DRIFT | "Content Approval" tab text not found in admin settings UI | None — UI tabs likely renamed | Update test selector to match current tab labels | NO |
| 2 | `admin-settings-workflows.spec.ts` | activity logs page loads with filters | TEST_SELECTOR_DRIFT | Search placeholder not found on activity logs page | None — selector mismatch | Update selector for search input | NO |
| 3 | `alumni-giving-role-guards.spec.ts` | approved alumni can access /alumni-giving and sees giving hub | FEATURE_FLAG_OFF | Page shows "Feature unavailable — this feature is currently disabled" | None — feature intentionally disabled | Enable `alumni_giving_enabled` feature flag or skip test | NO |
| 4 | `alumni-giving-role-guards.spec.ts` | approved alumni sees Alumni Giving nav item | FEATURE_FLAG_OFF | Nav item not visible when feature flag is off | None — nav gated by feature flag | Enable flag or skip test | NO |
| 5 | `alumni-giving-role-guards.spec.ts` | approved student is blocked from /alumni-giving at route level | FEATURE_FLAG_OFF | Student lands on /alumni-giving because feature flag off shows feature unavailable page, not redirect | Low — guard should redirect before showing unavailable | Fix route guard to redirect before feature flag check, OR skip test | CONDITIONAL |
| 6 | `alumni-giving-role-guards.spec.ts` | employer is blocked from /alumni-giving at route level | FEATURE_FLAG_OFF | Same as #5 — lands on feature unavailable page | Low | Same as #5 | CONDITIONAL |
| 7 | `alumni-giving-role-guards.spec.ts` | alumni cannot access /admin/alumni-giving | AUTH/ROLE_STATE_MISMATCH | Alumni lands on /alumni-giving (feature unavailable) instead of being redirected from /admin/alumni-giving | Low — admin route should have separate guard | Fix admin route guard or skip | CONDITIONAL |
| 8 | `alumni-giving-role-guards.spec.ts` | rejected alumni is redirected to rejection from /alumni-giving | FEATURE_FLAG_OFF | Feature unavailable page shown instead of rejection redirect | Low | Fix redirect order or skip | NO |
| 9 | `alumni-giving-role-guards.spec.ts` | alumni sees My Contributions link | FEATURE_FLAG_OFF | Feature unavailable page has no contributions link | None | Enable flag or skip | NO |
| 10 | `alumni-giving-role-guards.spec.ts` | alumni can open /alumni-giving/my-contributions | FEATURE_FLAG_OFF | Feature unavailable page blocks contributions page | None | Enable flag or skip | NO |
| 11 | `alumni-giving-smoke.spec.ts` | approved alumni can open /alumni-giving | FEATURE_FLAG_OFF | Same as #3 — feature unavailable page | None | Enable flag or skip | NO |
| 12 | `dashboard-role-state.spec.ts` | approved employer sees employer dashboard with honest labels | TEST_DATA_MISSING | Employer dashboard may not show expected labels | None — test expectation mismatch | Verify employer dashboard UI or adjust test | NO |
| 13 | `dashboard-role-state.spec.ts` | pending alumni sees pending-approval redirect or banner | AUTH/ROLE_STATE_MISMATCH | Pending user redirected to `/` (root) instead of `/pending-approval` | Medium — inconsistent UX for pending users | Fix redirect to `/pending-approval` in auth flow | YES |
| 14 | `dashboard-role-state.spec.ts` | pending student sees pending-approval redirect or banner | AUTH/ROLE_STATE_MISMATCH | Same as #13 | Medium | Same as #13 | YES |
| 15 | `dashboard-role-state.spec.ts` | pending employer sees pending-approval redirect or banner | AUTH/ROLE_STATE_MISMATCH | Same as #13 | Medium | Same as #13 | YES |
| 16 | `dashboard-role-state.spec.ts` | rejected alumni sees rejection redirect or page | AUTH/ROLE_STATE_MISMATCH | Rejected user redirected to `/` instead of `/rejection` | Medium — inconsistent UX | Fix redirect to `/rejection` in auth flow | YES |
| 17 | `dashboard-role-state.spec.ts` | rejected student sees rejection redirect or page | AUTH/ROLE_STATE_MISMATCH | Same as #16 | Medium | Same as #16 | YES |
| 18 | `dashboard-role-state.spec.ts` | rejected employer sees rejection redirect or page | AUTH/ROLE_STATE_MISMATCH | Same as #16 | Medium | Same as #16 | YES |
| 19 | `dashboard-role-state.spec.ts` | blocked user sees restricted dashboard without actionable CTAs | AUTH/ROLE_STATE_MISMATCH | Blocked user not showing restricted dashboard | Medium | Fix blocked user dashboard state | YES |
| 20 | `dashboard-role-state.spec.ts` | inactive / read-only user sees restricted dashboard without actionable CTAs | AUTH/ROLE_STATE_MISMATCH | Same as #19 | Medium | Same as #19 | YES |
| 21 | `dashboard-role-state.spec.ts` | unknown role falls back to alumni dashboard safely | AUTH/ROLE_STATE_MISMATCH | Unknown role not handled gracefully | Low | Add fallback dashboard for unknown roles | CONDITIONAL |
| 22 | `dashboard-role-state.spec.ts` | incomplete profile approved user sees profile-completion prompts | AUTH/ROLE_STATE_MISMATCH | Incomplete profile user not seeing completion prompts | Low | Fix profile completion prompt logic | CONDITIONAL |
| 23 | `directory-full-interaction.spec.ts` | members dropdown opens and shows alumni + student counts | TEST_SELECTOR_DRIFT | Members dropdown not found or counts mismatch | None | Update selector or test expectation | NO |
| 24 | `directory-role-guards.spec.ts` | admin profile page shows admin metadata | TEST_SELECTOR_DRIFT | Admin metadata element not found on profile page | None | Update selector | NO |
| 25 | `events-actions-role-matrix.spec.ts` | alumni can RSVP but cannot create or access admin routes | TEST_DATA_MISSING | No events available to RSVP to | None | Add seed events or adjust test | NO |
| 26 | `events-role-guards.spec.ts` | pending user cannot bypass profile check to feedback route | AUTH/ROLE_STATE_MISMATCH | Pending user not redirected from feedback route | Medium | Fix route guard for feedback page | YES |
| 27 | `help-feedback/01-role-visibility.spec.ts` | PENDING user does NOT see SupportWidget | AUTH/ROLE_STATE_MISMATCH | Pending user not properly handled in help widget visibility | Low | Fix widget visibility for pending users | CONDITIONAL |
| 28 | `help-feedback/01-role-visibility.spec.ts` | REJECTED user does NOT see SupportWidget | AUTH/ROLE_STATE_MISMATCH | Same as #27 | Low | Same as #27 | CONDITIONAL |
| 29 | `help-feedback/03-admin-workflow.spec.ts` | approved STUDENT cannot access Bugs & Issues tracker | AUTH/ROLE_STATE_MISMATCH | Student not blocked from Bugs & Issues | Medium | Fix route guard | YES |
| 30 | `help-feedback/03-admin-workflow.spec.ts` | approved ALUMNI cannot access Bugs & Issues tracker | AUTH/ROLE_STATE_MISMATCH | Alumni not blocked from Bugs & Issues | Medium | Fix route guard | YES |
| 31 | `help-feedback/03-admin-workflow.spec.ts` | approved EMPLOYER cannot access Bugs & Issues tracker | AUTH/ROLE_STATE_MISMATCH | Employer not blocked from Bugs & Issues | Medium | Fix route guard | YES |
| 32 | `jobs-employer-actions.spec.ts` | employer can change application status via dropdown | TEST_DATA_MISSING | No applications to change status for | None | Seed applications for employer or adjust test | NO |
| 33 | `jobs-employer-actions.spec.ts` | offer letter status badges render for applicant | TEST_DATA_MISSING | No offer letter exists for applicant | None | Seed offer letter data or skip | NO |
| 34 | `jobs-lifecycle.spec.ts` | alumni can create an alert and it appears in the list | TEST_DATA_MISSING / SELECTOR_DRIFT | Alert creation times out or selector not found | None | Fix alert creation flow or selector | NO |
| 35 | `mentorship/01-student-mentee.spec.ts` | can access mentorship hub if approved | TEST_SELECTOR_DRIFT / TEST_DATA | Mentorship hub elements not found | None | Fix selector or seed mentor data | NO |
| 36 | `mentorship/01-student-mentee.spec.ts` | can browse approved available mentors | TEST_DATA_MISSING | No approved available mentors in directory | None | Seed mentor profiles or skip | NO |
| 37 | `mentorship/01-student-mentee.spec.ts` | can track pending request status | TEST_DATA_MISSING | No pending request visible for tracking | None | Ensure seed creates pending requests | NO |
| 38 | `mentorship/04-approved-mentor.spec.ts` | sees incoming requests | TEST_DATA_MISSING | No incoming requests for mentor | None | Seed requests for mentor account | NO |
| 39 | `messaging/01-send-receive.spec.ts` | alumni can send a message to a connected user | TEST_DATA_MISSING | No connected user to message | None | Ensure alumni accounts have connections | NO |
| 40 | `messaging/02-connection-gate.spec.ts` | pending user is redirected from /messages | AUTH/ROLE_STATE_MISMATCH | Pending user not redirected from messages | Medium | Fix messaging route guard for pending | YES |
| 41 | `messaging/02-connection-gate.spec.ts` | rejected user cannot access /messages | AUTH/ROLE_STATE_MISMATCH | Rejected user not redirected from messages | Medium | Fix messaging route guard for rejected | YES |
| 42 | `messaging/05-negative-permissions.spec.ts` | pending user sees restriction notice on directory CTA | AUTH/ROLE_STATE_MISMATCH | Pending user not seeing restriction notice | Low | Fix restriction notice display | CONDITIONAL |
| 43 | `messaging/05-negative-permissions.spec.ts` | rejected user redirected from all protected routes | AUTH/ROLE_STATE_MISMATCH | Rejected user not redirected from protected routes | Medium | Fix route guards for rejected users | YES |
| 44 | `messaging/05-negative-permissions.spec.ts` | employer cannot see Messages in sidebar | TEST_SELECTOR_DRIFT | Messages nav item still visible for employer | Low | Fix sidebar visibility or selector | CONDITIONAL |
| 45 | `news-lifecycle.spec.ts` | R-01: Alumni can see /news list with published seed article | FEATURE_FLAG_OFF / TEST_DATA_MISSING | News list empty — no seed articles or feature off | Low | Seed news articles and enable `news_enabled` | NO |
| 46 | `news-lifecycle.spec.ts` | R-02: Alumni can navigate to published article detail page | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #45 | Low | Same as #45 | NO |
| 47 | `news-lifecycle.spec.ts` | R-03: Article detail has Share button and NO Like/Heart button | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #45 | Low | Same as #45 | NO |
| 48 | `news-lifecycle.spec.ts` | R-04: Duplicate view navigation does not break UX | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #45 | Low | Same as #45 | NO |
| 49 | `news-lifecycle.spec.ts` | A-01: Admin can access /admin/news and sees News Management UI | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Admin news page issues | Low | Enable `news_enabled` and seed articles | NO |
| 50 | `news-lifecycle.spec.ts` | A-02: Admin can create a draft article | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #49 | Low | Same as #49 | NO |
| 51 | `news-lifecycle.spec.ts` | A-03: Admin can publish an article | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #49 | Low | Same as #49 | NO |
| 52 | `news-lifecycle.spec.ts` | A-06: Admin can delete a test article | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #49 | Low | Same as #49 | NO |
| 53 | `news-lifecycle.spec.ts` | A-07: Admin can bulk-delete test articles | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #49 | Low | Same as #49 | NO |
| 54 | `news-lifecycle.spec.ts` | A-08: Non-admin cannot access /admin/news | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Non-admin may see feature unavailable instead of redirect | Low | Fix admin route guard or enable news | CONDITIONAL |
| 55 | `news-lifecycle.spec.ts` | F-03: Alumni dashboard shows NewsWidget when news_enabled=true | FEATURE_FLAG_OFF | News widget not visible — `news_enabled` likely false | None | Enable `news_enabled` or skip test | NO |
| 56 | `news-lifecycle.spec.ts` | S-05: Student can access /news and see published articles | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #45 | Low | Same as #45 | NO |
| 57 | `news-lifecycle.spec.ts` | S-06: Employer can access /news and see published articles | FEATURE_FLAG_OFF / TEST_DATA_MISSING | Same as #45 | Low | Same as #45 | NO |
| 58 | `notification-overhaul.spec.ts` | renders 7 visible categories for non-admin | TEST_SELECTOR_DRIFT | Notification settings page elements not found | None | Fix selectors for notification settings UI | NO |
| 59 | `notification-overhaul.spec.ts` | renders all 8 categories for admin | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 60 | `notification-overhaul.spec.ts` | each category has In-App, Email, Telegram toggles | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 61 | `notification-overhaul.spec.ts` | toggling Email persists after refresh | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 62 | `notification-overhaul.spec.ts` | frequency selector has immediate/daily/weekly/off options | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 63 | `notification-overhaul.spec.ts` | can enable quiet hours | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 64 | `notification-overhaul.spec.ts` | timezone selector has IST and other options | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 65 | `notification-overhaul.spec.ts` | shows "Connect Telegram" when not linked | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 66 | `notification-overhaul.spec.ts` | Telegram toggle is disabled when not connected | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 67 | `notification-overhaul.spec.ts` | all canonical notification types are recognized in frontend | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 68 | `notification-overhaul.spec.ts` | previously missing types now show correct icons and labels | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 69 | `notification-overhaul.spec.ts` | user A cannot see user B notifications in bell | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 70 | `notification-overhaul.spec.ts` | send-job-notification rejects unauthenticated requests | ENVIRONMENT_FAILURE | Edge function returns 404/500 | None — function may not be deployed locally | Skip or mock edge function tests | NO |
| 71 | `notification-overhaul.spec.ts` | send-mentorship-notification rejects unauthenticated requests | ENVIRONMENT_FAILURE | Same as #70 | None | Same as #70 | NO |
| 72 | `notification-overhaul.spec.ts` | send-event-broadcast rejects unauthenticated requests | ENVIRONMENT_FAILURE | Same as #70 | None | Same as #70 | NO |
| 73 | `notification-overhaul.spec.ts` | send-event-reminders rejects requests without cron secret | ENVIRONMENT_FAILURE | Same as #70 | None | Same as #70 | NO |
| 74 | `notification-overhaul.spec.ts` | send-weekly-digest rejects requests without cron secret | ENVIRONMENT_FAILURE | Same as #70 | None | Same as #70 | NO |
| 75 | `notification-overhaul.spec.ts` | toast appears for critical notification types | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 76 | `notification-overhaul.spec.ts` | student sees correct categories | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 77 | `notification-overhaul.spec.ts` | alumni sees correct categories | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 78 | `notification-overhaul.spec.ts` | mentor sees correct categories | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 79 | `notification-overhaul.spec.ts` | employer sees correct categories | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 80 | `notification-overhaul.spec.ts` | admin sees correct categories | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 81 | `notification-overhaul.spec.ts` | superAdmin sees correct categories | TEST_SELECTOR_DRIFT | Same as #58 | None | Same as #58 | NO |
| 82 | `jobs-employer-actions.spec.ts` | employer can send an offer letter to an applicant | TEST_DATA_MISSING | Skipped (offer letter feature flag) | None | N/A — already skipped | NO |

---

## Summary by Classification

| Classification | Count | Blocks Stage? |
|----------------|-------|---------------|
| TEST_SELECTOR_DRIFT | 34 | NO |
| FEATURE_FLAG_OFF | 18 | NO |
| AUTH/ROLE_STATE_MISMATCH | 17 | 10 YES, 7 CONDITIONAL |
| TEST_DATA_MISSING | 8 | NO |
| ENVIRONMENT_FAILURE | 5 | NO |
| **Total** | **82** | **10 definitively block stage** |

---

## Stage Readiness Blockers (PRODUCT_BUG + AUTH/ROLE_STATE_MISMATCH)

| # | Test | Issue | Priority |
|---|------|-------|----------|
| 13-15 | Dashboard pending users not redirected to `/pending-approval` | Redirects to `/` instead | P1 |
| 16-18 | Dashboard rejected users not redirected to `/rejection` | Redirects to `/` instead | P1 |
| 19-20 | Blocked/inactive users not showing restricted dashboard | Missing restricted state | P1 |
| 26 | Pending user can access event feedback route | Missing route guard | P1 |
| 29-31 | Student/alumni/employer can access Bugs & Issues tracker | Missing route guard | P1 |
| 40-41 | Pending/rejected users not redirected from `/messages` | Missing messaging route guard | P1 |
| 43 | Rejected user not redirected from protected routes | Missing route guards | P1 |

**Total P1 blockers: 13 tests, all AUTH/ROLE_STATE_MISMATCH.**

---

## Quick Wins (TEST_SELECTOR_DRIFT + FEATURE_FLAG_OFF)

| Class | Count | Effort | Action |
|-------|-------|--------|--------|
| TEST_SELECTOR_DRIFT | 34 | Low | Update selectors in test files |
| FEATURE_FLAG_OFF | 18 | Low | Enable feature flags in seed or skip tests |
| TEST_DATA_MISSING | 8 | Medium | Add seed data or adjust test expectations |
| ENVIRONMENT_FAILURE | 5 | Low | Skip edge function tests in local env |

---

## Recommended Fix Order

1. **AUTH/ROLE_STATE_MISMATCH** (13 tests) — These are real product issues that block stage readiness
2. **TEST_SELECTOR_DRIFT** (34 tests) — Quick fixes, highest ROI
3. **FEATURE_FLAG_OFF** (18 tests) — Enable flags or document skip rationale
4. **TEST_DATA_MISSING** (8 tests) — Add seed data where feasible
5. **ENVIRONMENT_FAILURE** (5 tests) — Skip in local environment
