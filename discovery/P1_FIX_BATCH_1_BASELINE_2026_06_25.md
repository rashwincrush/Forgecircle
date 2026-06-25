# P1 Fix Batch 1 Baseline

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Phase:** 0 — Baseline

## Git State

| Check | Value |
|-------|-------|
| Branch | `local-source-of-truth-2026-06-25` |
| HEAD | `bb783dec9772f58df91688572d482bd79a6eea4a` |
| Working tree | Clean |
| Recent commits | `bb783de docs(audit): GitHub sync report for PR #4` |

## Build

```bash
cd frontend && npm run build
```

**Result:** PASS (build folder created, no errors).

## Lint

```bash
cd frontend && npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60
```

**Result:** PASS — 51 warnings, 0 errors (below 60 threshold).

## Current P1 Gaps (Batch 1 Scope)

1. Profile fetch fails for every authenticated role (`TypeError: Failed to fetch`).
2. Missing backend role enforcement for `mentorship_request_create`, `list_groups_for_current_user`, and `list_active_alumni_giving_items_with_stats`.
3. Employer dashboard `addNotification is not a function` page error.
4. Employer `profiles?select=company_id` query returns HTTP 400.
5. `fc_is_super_admin()` incorrectly returns true for admin because it delegates to `is_site_admin()`.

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

---

**Verdict:** Baseline is stable. Proceed to Phase 1 root-cause plan.
