# Whole-App UI Flow and Error Harvest Report

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  
**Test File:** `frontend/tests/e2e/whole-app-ui-flow-and-error-harvest.spec.ts`  
**Execution Command:** `cd frontend && npx playwright test tests/e2e/whole-app-ui-flow-and-error-harvest.spec.ts --reporter=line`  
**Result:** 7/7 passed (1.5m) — console and network errors were harvested but did not block the flows.

---

## Flows Covered

| Test | Persona | Steps |
|------|---------|-------|
| Alumni flows | Alumni | Dashboard → Profile → Directory → Jobs |
| Student flows | Student | Dashboard → Placement → Jobs → Profile |
| Employer flows | Employer | Dashboard → Jobs → Company |
| Admin flows | Admin | Dashboard → Users → Settings |
| Placement Officer flows | Placement Officer | Dashboard → Companies → Drives |
| Pending user flow | Alumni (pending) | Login → Pending-Approval page |
| Rejected user flow | Alumni (rejected) | Login → Rejection page |

## Console Error Harvest

| Test | Type | Message | Count | Severity |
|------|------|---------|-------|----------|
| Alumni flows | error | `Error fetching profile: {message: TypeError: Failed to fetch, details: TypeError: Failed to fetch ...}` | 1 | P1 |
| Student flows | error | `Error fetching profile: TypeError: Failed to fetch` | 1 | P1 |
| Employer flows | error | `Error fetching profile: TypeError: Failed to fetch` | 1 | P1 |
| Employer flows | pageerror | `addNotification is not a function` | 2 | P1 |
| Admin flows | error | `Error fetching profile: TypeError: Failed to fetch` | 1 | P1 |
| Placement Officer flows | error | `Error fetching profile: TypeError: Failed to fetch` | 1 | P1 |
| Rejected user flow | error | `Error fetching profile: TypeError: Failed to fetch` | 1 | P1 |

## Network Error Harvest

| Test | URL | Method | Status | Count | Notes |
|------|-----|--------|--------|-------|-------|
| Employer flows | `https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/profiles?select=company_id&id=eq.<employer_id>` | GET | 400 | 2 | Querying `company_id` on `profiles` table — column may not exist or RLS blocks it |
| Admin flows | `https://sjksibkuxvduuuvakwqx.supabase.co/rest/v1/dashboard_preferences?select=layout_json&user_id=eq.<admin_id>` | GET | 406 | 2 | `layout_json` column may not exist or request is malformed |

## Findings

| Finding | Severity | Evidence | Recommendation |
|---------|----------|----------|----------------|
| Profile fetch fails for all roles with `TypeError: Failed to fetch` | P1 | Console error in every authenticated flow | Investigate the profile fetch endpoint: likely a CORS issue, network timeout, or the query references a non-existent column/RLS policy. This is the most pervasive runtime error. |
| Employer `addNotification is not a function` page error | P1 | 2 page errors in employer flow | The employer dashboard references a notification helper that is not imported/defined. Fix the import or guard the call. |
| Employer network 400 on `profiles?select=company_id` | P1 | 2 failed GET requests | The `company_id` column likely does not exist on `profiles` or the query is invalid. Check schema and employer company association logic. |
| Admin network 406 on `dashboard_preferences?select=layout_json` | P2 | 2 failed GET requests | The `layout_json` column may not exist on `dashboard_preferences` or the Accept header is wrong. Verify schema and dashboard preference code. |

## Toast / Form Observations

- No save-profile form was successfully submitted in this run because the bio field selector was not reliably present; the profile page loads but the edit/save flow needs more specific selectors.
- The dashboard shows quick action buttons (Find Alumni, Browse All Jobs, Post Job) for relevant roles.
- Directory search input is available and can be typed into.
- Admin user management page loads and shows pending/approved/rejected tabs.

---

**Evidence source:** Playwright UI flow test with console and network event listeners.
