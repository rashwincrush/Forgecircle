# Whole-App Gap Classification and Fix Order

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  
**Source Reports:**
- `discovery/WHOLE_APP_STATIC_INVENTORY_2026_06_25.md`
- `discovery/WHOLE_APP_ROLE_PERSONA_WORKFLOW_MATRIX_2026_06_25.md`
- `discovery/WHOLE_APP_MODULE_LIFECYCLE_COMPLETENESS_AUDIT_2026_06_25.md`
- `discovery/WHOLE_APP_API_BLACK_BOX_VALIDATION_PLAN_2026_06_25.md`
- `discovery/WHOLE_APP_API_BLACK_BOX_EXECUTION_REPORT_2026_06_25.md`
- `discovery/WHOLE_APP_UI_ROUTE_CRAWL_2026_06_25.md`
- `discovery/WHOLE_APP_UI_FLOW_AND_ERROR_HARVEST_2026_06_25.md`
- `discovery/WHOLE_APP_UX_FRICTION_AUDIT_2026_06_25.md`

---

## Priority Legend

| Priority | Meaning |
|----------|---------|
| P0 | Blocks release/production; security, data loss, or complete feature failure |
| P1 | Major functional gap or security issue; should be fixed before next staging |
| P2 | Moderate gap; affects UX, completeness, or maintainability |
| P3 | Polish/documentation gap; fix in next sprint |

---

## P0 — No P0 gaps found in this audit

No complete feature failures, data loss paths, or unauthenticated admin access were observed. The most critical issues are P1.

---

## P1 — Critical Gaps

| # | Gap | Evidence | Recommended Fix | Owner |
|---|-----|----------|-----------------|-------|
| 1.1 | Profile fetch fails for every authenticated user with `TypeError: Failed to fetch` | Console error in all 7 UI flow tests | Trace the profile fetch call (likely Supabase query or RPC); fix CORS/network/column issue; add retry + toast | Backend + Frontend |
| 1.2 | `mentorship_request_create` RPC is not role-gated; employer can invoke it | API black-box test passes for employer | Add role check inside `mentorship_request_create` to reject `employer` role | Backend |
| 1.3 | `list_groups_for_current_user` RPC is not role-gated; employer can invoke it | API black-box test passes for employer | Add role check inside the RPC or RLS policy to reject `employer` role | Backend |
| 1.4 | `list_active_alumni_giving_items_with_stats` RPC is not role-gated; student and employer can invoke it | API black-box test passes for student/employer | Add role check inside the RPC to reject `student` and `employer` roles | Backend |
| 1.5 | Employer dashboard throws `addNotification is not a function` page errors | 2 page errors in employer UI flow | Fix import/definition of `addNotification` in employer dashboard | Frontend |
| 1.6 | Employer `/company/edit` gets 400 on `profiles?select=company_id` | Network harvest log | Verify `company_id` column exists; fix query or use company RPC | Backend + Frontend |
| 1.7 | `fc_is_super_admin()` aliases `is_site_admin()` and returns true for admin too | `pg_proc` inspection | Split into `fc_is_super_admin()` (super_admin only) and `fc_is_site_admin()` (admin + super_admin) | Backend |

---

## P2 — Moderate Gaps

| # | Gap | Evidence | Recommended Fix | Owner |
|---|-----|----------|-----------------|-------|
| 2.1 | Admin dashboard gets 406 on `dashboard_preferences?select=layout_json` | Network harvest log | Verify `layout_json` column and request format | Backend + Frontend |
| 2.2 | Feature Unavailable pages do not explain why (tier vs role) | UI route crawl observations | Add contextual copy explaining why the feature is unavailable | Frontend + Product |
| 2.3 | Sidebar shows navigation items for routes the user cannot access | UI route crawl observations | Filter sidebar items by role/permission | Frontend |
| 2.4 | Pending/Rejected state pages lack next-step guidance | UI route crawl observations | Add contact admin / support ticket links | Frontend + Product |
| 2.5 | Mentorship and Groups are tier-gated for alumni/student; unclear if intentional | UI route crawl shows "Feature Unavailable" | Document feature flag plan and default tiers | Product |

---

## P3 — Polish / UX Gaps

| # | Gap | Evidence | Recommended Fix | Owner |
|---|-----|----------|-----------------|-------|
| 3.1 | Blocked admin routes keep original URL while rendering dashboard | UI route crawl observations | Use React Router `Navigate` to redirect URL to `/dashboard` or `/access-denied` | Frontend |
| 3.2 | Toast/form save flow not tested end-to-end for profile update | UI flow test could not reliably locate bio field | Add stable selectors and test the save-to-toast flow | Frontend + QA |
| 3.3 | `mentor` role exists in DB enum but not in frontend role system | Earlier role catalog finding | Reconcile role enum between frontend and backend, or remove unused role | Backend + Frontend |
| 3.4 | No dedicated dashboards for student and employer roles | Earlier role catalog finding | Add role-specific landing pages or widgets | Product + Frontend |

---

## Suggested Fix Order (Next 2 Sprints)

### Sprint 1 — Security & Stability
1. Fix profile fetch failure (P1.1) — affects every user.
2. Fix `fc_is_super_admin` ambiguity (P1.7) — affects admin/super-admin permissions.
3. Add backend role checks to `mentorship_request_create`, `list_groups_for_current_user`, and `list_active_alumni_giving_items_with_stats` (P1.2–P1.4).
4. Fix employer `addNotification` page error (P1.5).
5. Fix employer `company_id` 400 error (P1.6).

### Sprint 2 — UX & Completeness
6. Fix admin dashboard `layout_json` 406 error (P2.1).
7. Improve Feature Unavailable messaging (P2.2).
8. Filter sidebar by role (P2.3).
9. Add next-step guidance on pending/rejected pages (P2.4).
10. Fix blocked route URL behavior (P3.1).

---

## Regression Tests to Add

| Gap | Test |
|-----|------|
| P1.2–P1.4 | Extend `whole-app-api-black-box-validation.spec.ts` to assert these RPCs return auth errors for disallowed roles once fixed. |
| P1.1 | Add a UI test that asserts profile data loads without console errors. |
| P1.5 | Add an employer dashboard test that asserts no `addNotification` page error. |
| P1.6 | Add a test that asserts employer can load `/company/edit` without 400 errors. |
| P2.1 | Add admin dashboard test that asserts `dashboard_preferences` request returns 200. |
| P3.1 | Update route crawl to assert URL changes on blocked routes once fixed. |

---

**Generated:** 2026-06-25
