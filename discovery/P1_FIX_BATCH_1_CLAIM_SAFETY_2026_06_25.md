# P1 Fix Batch 1 ClaimSafety Report

**Date:** 2026-06-25  
**Scope:** 5 P1 findings from the whole-app audit (P1.1–P1.5)  
**Evidence:** Targeted tests, build, lint, and MCP DB function inspection.

---

## Proven Claims

| Claim | Evidence | Confidence |
|-------|----------|------------|
| P1.1 — `TypeError: Failed to fetch` no longer appears as a console error in authenticated UI flows | `whole-app-ui-flow-and-error-harvest.spec.ts` passes for all 7 flows; no `[AUDIT_P1_ERRORS]` for profile fetch | High |
| P1.3 — `addNotification is not a function` no longer appears in employer UI flow | Employer UI flow passes; no pageerror logged; search of `EditCompanyProfile.js` shows no `addNotification` references | High |
| P1.4 — `profiles?select=company_id` 400 is gone from employer flow | Employer UI flow passes; no network entry matching `profiles?select=company_id` and status 400 | High |
| P1.5 — `fc_is_super_admin()` now returns false for admin | API black-box test asserts `admin → false` and `super_admin → true`; both pass | High |
| P1.2 — Employer is blocked from `mentorship_request_create` | API black-box test asserts employer call returns a role error; passes | High |
| P1.2 — Employer is blocked from `list_groups_for_current_user` | API black-box test asserts employer call returns a role error; passes | High |
| P1.2 — Student/employer only see role-allowed alumni giving items | API black-box test asserts returned items respect `allow_students`/`allow_employers`; passes | High |
| Build and lint are clean after the changes | `npm run build` and `npx eslint` exit 0 | High |
| 56 targeted tests pass | Whole-app + placement test runs show 56/56 passed | High |

---

## Assumed Claims

| Claim | Basis | Risk |
|-------|-------|------|
| The role guard changes do not break legitimate student/alumni/mentorship flows | Targeted tests pass; full mentorship lifecycle suite was not in the targeted set and has pre-existing failures | Medium |
| The `ensure_employer_company()` RPC creation of a company on first view is intended side effect | RPC name and implementation suggest it is designed to ensure a company exists | Low |
| No other frontend components call `addNotification` incorrectly | File search shows `addNotification` is no longer referenced in `EditCompanyProfile.js`; other components may still have similar mismatches but were not in the P1 findings | Medium |

---

## Unknown / Untested Claims

| Claim | Why Unknown |
|-------|-------------|
| Full regression of all E2E suites (messaging, jobs, groups, mentorship-lifecycle) | Not run as part of the targeted P1 validation |
| Whether the `fc_is_super_admin` fix changes any admin UI path that relied on the old behavior | No admin route in the current test set failed; the route crawl still passes |
| Whether the `list_active_alumni_giving_items_with_stats` filter hides items that should be visible to students/employers when `allow_*` is true | No test data currently has such items, so the permissive path is not exercised |
| Whether the `mentorship_request_create` role guard affects dual-role alumni/student accounts or pending/rejected alumni | Only approved alumni and students were tested; role guard checks `get_actor_role`, which falls back to `alumni` |
| Production deployability of the new migration set | Migrations were applied to the MCP-managed project; no staging/production deploy was performed |

---

## Forbidden Claims

- Not production-ready.
- Not enterprise-ready.
- Not fully secure.
- Not fully tested.
- Not compliant.
- Not sellable.
- Not RC-approved.
- Not ready to merge to `main`.
- Not ready to deploy.
- Not a complete fix for all console/network errors (only the P1 batch is addressed).

---

**ClaimSafety summary:** P1.1–P1.5 fixes are proven by the targeted test suite, but broader regression and deployment readiness remain unknown/untested. No forbidden claims are asserted.
