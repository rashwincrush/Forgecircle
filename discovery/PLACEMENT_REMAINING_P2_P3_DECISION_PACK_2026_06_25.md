# Remaining P2 / P3 Placement Decision Pack

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `da35e482948393255854d36442fdde8c964d510f`  

---

## Decision Rules

- **Analyze only.** Do not fix unless separately approved.
- Evidence comes from black-box API/UI tests and manual runbook gaps, not MCP SQL.

---

## 1. Should there be a placement reports UI route/screen?

| Aspect | Detail |
|--------|--------|
| Current evidence | RPCs `get_batch_placement_report` and `get_department_placement_report` exist, but no UI test navigates to `/admin/placement-reports`. |
| User-facing impact | Placement officers may expect a report view in the dashboard. Without it, they must rely on raw data or other tools. |
| Demo impact | Medium. If the demo includes reporting, this screen must exist. |
| Risk if not fixed | Demo gap; users may ask "where are the reports?" |
| Risk if fixed | Small. Requires adding a route, page, and permission gate. |
| Recommended decision | **product_decision_needed** — Confirm whether reports are in the demo scope. If yes, build the screen after manual demo. |

---

## 2. Should batch/department placement reports be accessible to placement officers?

| Aspect | Detail |
|--------|--------|
| Current evidence | RPCs currently allow only `admin`/`super_admin`. The API black-box test shows `get_placement_drive_summary` allows placement officers, but batch/department RPCs are untested at the app-facing level. |
| User-facing impact | Placement officers cannot view aggregate reports. |
| Demo impact | Medium. If a reports screen is built, these RPCs must allow placement officers. |
| Risk if not fixed | Placement officer role is incomplete. |
| Risk if fixed | Must ensure data scope is appropriate (no admin-only data). |
| Recommended decision | **product_decision_needed** — If reports are in scope, change RPC access to `fc_is_placement_admin()` and enforce `placements_enabled`. |

---

## 3. Are notifications needed for placement officers in current demo flow?

| Aspect | Detail |
|--------|--------|
| Current evidence | No UI test observes placement officer notifications. `notifications` RLS does not include `placement_officer`. |
| User-facing impact | Placement officers may miss offer/application updates. |
| Demo impact | Low for a single-user demo. High for real-world use. |
| Risk if not fixed | Inconsistent UX; users may expect notifications. |
| Risk if fixed | Requires RLS policy + UI notification list for placement officer. |
| Recommended decision | **hold_until_external_feedback** — Add notifications if users ask for them during demo. |

---

## 4. Should notifications RLS include placement_officer?

| Aspect | Detail |
|--------|--------|
| Current evidence | RLS policies allow only admin/super_admin or recipient. placement_officer is not included. |
| User-facing impact | If notifications are sent to placement officers, they cannot read them. |
| Demo impact | Low unless notifications are demoed. |
| Risk if not fixed | Silent notification gap. |
| Risk if fixed | Broadens read access if not scoped carefully. |
| Recommended decision | **fix_after_manual_demo** — Add a narrowly scoped policy after deciding the notification UX. |

---

## 5. Is placement_module_enabled obsolete, duplicate, or active?

| Aspect | Detail |
|--------|--------|
| Current evidence | `placements_enabled=true` and `placement_module_enabled=false`. The feature flag test checks `placements_enabled`. No code search was done for `placement_module_enabled`. |
| User-facing impact | If the UI checks `placement_module_enabled`, the module could be hidden. If not, the flag is dead. |
| Demo impact | Medium. Confusion between two flags is risky. |
| Risk if not fixed | Technical debt and potential UI confusion. |
| Risk if fixed | If used by other code, changing it could alter behavior unexpectedly. |
| Recommended decision | **product_decision_needed** — Search codebase and decide to remove or enable. |

---

## 6. Should list filtering/search be added before demo?

| Aspect | Detail |
|--------|--------|
| Current evidence | Companies and drives pages render lists, but no test exercises filtering/search. |
| User-facing impact | Easier navigation for large datasets. |
| Demo impact | Low. Can be shown as a basic list for internal demo. |
| Risk if not fixed | Minor UX friction with many companies/drives. |
| Risk if fixed | Low. Standard UI enhancement. |
| Recommended decision | **fix_after_manual_demo** — Nice to have, not demo-blocking. |

---

## 7. Should bulk applicant review be expanded before demo?

| Aspect | Detail |
|--------|--------|
| Current evidence | Lifecycle test covers single-applicant review, schedule, feedback, offer. Bulk actions are not tested. |
| User-facing impact | Placement officers can manage one applicant at a time. |
| Demo impact | Low for a single-applicant demo. |
| Risk if not fixed | Inefficient for real use. |
| Risk if fixed | Requires additional UI and RPC work. |
| Recommended decision | **fix_after_manual_demo** — Expand only after core demo is accepted. |

---

## 8. Should mobile responsive placement tests be added before external demo?

| Aspect | Detail |
|--------|--------|
| Current evidence | All tests run in desktop Chromium. No mobile viewport tests. |
| User-facing impact | Mobile users may experience layout issues. |
| Demo impact | Low for internal desktop demo. High if demoed on mobile. |
| Risk if not fixed | Mobile UX unknown. |
| Risk if fixed | Low. Add a mobile project in Playwright config. |
| Recommended decision | **fix_after_manual_demo** — Add mobile smoke tests before external demo. |

---

## 9. Should toast/notification assertions be added?

| Aspect | Detail |
|--------|--------|
| Current evidence | Tests verify page state and route changes, but do not explicitly assert toast messages. |
| User-facing impact | Users expect confirmation after create/apply/accept actions. |
| Demo impact | Medium. Toasts improve perceived quality. |
| Risk if not fixed | Tests may miss silent failures where form submits but no feedback is shown. |
| Risk if fixed | Low. Add toast assertions to existing tests. |
| Recommended decision | **fix_after_manual_demo** — Add toast assertions to lifecycle tests. |

---

## Decision Summary Table

| # | Item | Recommended Decision | Priority |
|---|------|---------------------|----------|
| 1 | Placement reports UI route | product_decision_needed | P2 |
| 2 | Batch/department reports access | product_decision_needed | P2 |
| 3 | Notifications for placement officers | hold_until_external_feedback | P3 |
| 4 | Notifications RLS for placement_officer | fix_after_manual_demo | P2 |
| 5 | placement_module_enabled flag | product_decision_needed | P2 |
| 6 | List filtering/search | fix_after_manual_demo | P3 |
| 7 | Bulk applicant review | fix_after_manual_demo | P3 |
| 8 | Mobile responsive tests | fix_after_manual_demo | P3 |
| 9 | Toast/notification assertions | fix_after_manual_demo | P3 |

---

## No Fixes Made

This is a decision pack only. No code, DB, RLS, or RPC changes were made.
