# Whole-App Audit Run Manifest

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  
**Frontend Server:** `http://localhost:3000`  
**Audit Type:** Bottom-up AI-first product completeness audit (FADOS V4 Phases 0–10)

---

## Deliverables

### Reports

| # | Report | File | Format |
|---|--------|------|--------|
| 1 | Static App Inventory | `discovery/WHOLE_APP_STATIC_INVENTORY_2026_06_25.md` | Markdown |
| 2 | Role/Persona Workflow Matrix | `discovery/WHOLE_APP_ROLE_PERSONA_WORKFLOW_MATRIX_2026_06_25.md` + `.csv` | Markdown + CSV |
| 3 | Module Lifecycle Completeness Audit | `discovery/WHOLE_APP_MODULE_LIFECYCLE_COMPLETENESS_AUDIT_2026_06_25.md` + `.csv` | Markdown + CSV |
| 4 | API Black-Box Validation Plan | `discovery/WHOLE_APP_API_BLACK_BOX_VALIDATION_PLAN_2026_06_25.md` + `.csv` | Markdown + CSV |
| 5 | API Black-Box Execution Report | `discovery/WHOLE_APP_API_BLACK_BOX_EXECUTION_REPORT_2026_06_25.md` | Markdown |
| 6 | UI Route Crawl | `discovery/WHOLE_APP_UI_ROUTE_CRAWL_2026_06_25.md` + `.csv` | Markdown + CSV |
| 7 | UI Flow and Error Harvest | `discovery/WHOLE_APP_UI_FLOW_AND_ERROR_HARVEST_2026_06_25.md` | Markdown |
| 8 | UX Friction Audit | `discovery/WHOLE_APP_UX_FRICTION_AUDIT_2026_06_25.md` | Markdown |
| 9 | Gap Classification and Fix Order | `discovery/WHOLE_APP_GAP_CLASSIFICATION_AND_FIX_ORDER_2026_06_25.md` | Markdown |
| 10 | ClaimSafety Final Audit | `discovery/WHOLE_APP_CLAIM_SAFETY_AUDIT_2026_06_25.md` | Markdown |
| 11 | Run Manifest (this file) | `discovery/WHOLE_APP_AUDIT_RUN_MANIFEST_2026_06_25.md` | Markdown |

### Tests

| # | Test File | Tests | Status | Time |
|---|-----------|-------|--------|------|
| 1 | `frontend/tests/e2e/whole-app-api-black-box-validation.spec.ts` | 25 | Passed | ~55s |
| 2 | `frontend/tests/e2e/whole-app-ui-route-crawl.spec.ts` | 13 | Passed | ~1.7m |
| 3 | `frontend/tests/e2e/whole-app-ui-flow-and-error-harvest.spec.ts` | 7 | Passed | ~1.5m |
| 4 | `frontend/tests/e2e/placement-api-black-box.spec.ts` | 8 | Passed | ~50s |
| 5 | `frontend/tests/e2e/placement-ui-navigation-black-box.spec.ts` | 3 | Passed | ~50s |
| **Total** | | **56** | **All Passed** | **~4.6m** |

### Seed / Fixture Changes

| File | Change |
|------|--------|
| `scripts/seed-local-canonical-accounts.js` | Added super_admin account; fixed password updates for existing users; fixed `apikey` header |

---

## How to Reproduce

### Prerequisites
- Frontend server running on `http://localhost:3000`.
- Supabase project accessible.
- `.env.e2e.local` or equivalent with `CANONICAL_TEST_PASSWORD` set.

### Run all new audit tests
```bash
cd frontend
npx playwright test tests/e2e/whole-app-api-black-box-validation.spec.ts tests/e2e/whole-app-ui-route-crawl.spec.ts tests/e2e/whole-app-ui-flow-and-error-harvest.spec.ts --reporter=line
```

### Run all E2E tests (including placement)
```bash
cd frontend
npx playwright test tests/e2e/whole-app-api-black-box-validation.spec.ts tests/e2e/whole-app-ui-route-crawl.spec.ts tests/e2e/whole-app-ui-flow-and-error-harvest.spec.ts tests/e2e/placement-api-black-box.spec.ts tests/e2e/placement-ui-navigation-black-box.spec.ts --reporter=line
```

### Lint
```bash
cd frontend
npx eslint tests/e2e/whole-app-api-black-box-validation.spec.ts tests/e2e/whole-app-ui-route-crawl.spec.ts tests/e2e/whole-app-ui-flow-and-error-harvest.spec.ts --ext .ts --max-warnings 60
```

---

## Top P1 Findings (Must Fix Before Readiness Claims)

1. **Profile fetch fails for all roles** (`TypeError: Failed to fetch`).
2. **Backend role checks missing** for mentorship, groups, and alumni giving RPCs.
3. **Employer dashboard broken** (`addNotification is not a function`, `company_id` 400 error).
4. **`fc_is_super_admin()` incorrectly returns true for admin**.

---

## Rollback Notes

- The canonical seed script changes only affect local E2E environments. They do not touch production data.
- New test files are additive and do not modify existing tests.
- The only existing file edited beyond reports is `scripts/seed-local-canonical-accounts.js`.

---

## Handoff Checklist

- [x] All audit phases completed.
- [x] All new tests passing (56/56).
- [x] Lint passes (3 pre-existing jest/valid-title warnings allowed).
- [x] Evidence reports generated in `discovery/`.
- [x] Gap classification and fix order documented.
- [x] ClaimSafety audit separating proven from unproven claims.
- [x] Run manifest created.

