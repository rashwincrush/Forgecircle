# Phase 4 — Local Validation Report

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d672b835010e4e8809c8bba3dfea2fd2d3138fc` (plus uncommitted fix)  
**Goal:** Validate that the seed fix allows placement E2E tests to run.

---

## Commands Run

| # | Command | Result |
|---|---------|--------|
| 1 | `cd frontend && npm run build` | ✅ PASS (warnings only, no errors) |
| 2 | `cd frontend && npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` | ✅ PASS (51 warnings, 0 errors) |
| 3 | `cd frontend && npx playwright test tests/e2e/placement-officer-role-closure.spec.ts` | ❌ BLOCKED — local Supabase not running |

## Build Result

```text
Compiled with warnings.
The build folder is ready to be deployed.
```

Exit code: 0  
**Status:** PASS

## Lint Result

```text
✖ 51 problems (0 errors, 51 warnings)
```

Exit code: 0  
**Status:** PASS (under 60-warning limit)

## E2E Test Result

**Test file:** `frontend/tests/e2e/placement-officer-role-closure.spec.ts`  
**Result:** Could not complete — blocked during global setup.

**What happened:**

The new shared global setup (`frontend/tests/e2e/global-setup.ts`) ran both seed scripts as intended:

1. `scripts/seed-mentorship-e2e.js` — completed successfully.
2. `scripts/seed-local-canonical-accounts.js --apply --run-id local-2026-06-24` — failed with:

```text
TypeError: fetch failed
  cause: Error: connect ECONNREFUSED 127.0.0.1:54321
```

**Root cause:** The local Supabase stack is not running. Docker daemon is not running on this machine, so nothing is listening on `127.0.0.1:54321`. The `REACT_APP_SUPABASE_URL` in `frontend/.env.e2e.local` points to the local Supabase endpoint, but the local stack is not available.

**Important note:** The existing mentorship seed uses `SUPABASE_URL` from the root `.env.e2e.local`, which points to a different endpoint than the local endpoint used by the canonical seed. This env mismatch means the two seeds target different environments. For fully local testing, both env URLs should point to the same local stack, and the local stack must be running.

## Code Fix Verification

| Fix | Verified |
|-----|----------|
| New global setup created | ✅ `frontend/tests/e2e/global-setup.ts` exists |
| Default Playwright config updated | ✅ `frontend/playwright.config.ts` uses `./tests/e2e/global-setup.ts` |
| Global setup runs both seeds | ✅ Log output shows both seeds attempted |
| Safety guards respected | ✅ `E2E_TEST_MODE=true` and `RUN_ID` passed to canonical seed |
| No hardcoded secrets | ✅ No credentials in changed files |

## What is Needed to Run E2E

One of the following:

1. **Start local Supabase:**
   ```bash
   supabase start
   # then re-run the tests
   cd frontend && npx playwright test tests/e2e/placement-officer-role-closure.spec.ts
   ```

2. **Align env URLs to the same remote/staging endpoint:**
   Ensure both `REACT_APP_SUPABASE_URL` (frontend env) and `SUPABASE_URL` (root env) point to the same Supabase project before running tests. This is only safe against a non-production, test-only project.

## Remaining Blockers

| Blocker | Severity | Notes |
|---------|----------|-------|
| Local Supabase not running | P0 | Blocks all E2E verification. |
| Env URL mismatch between mentorship and canonical seeds | P1 | Could cause inconsistent test environments. |
| E2E placement tests not yet run | P1 | Cannot verify seed fix without running stack. |
| 51 eslint warnings | P2 | Pre-existing. |
| Docker not running | P0 | Required for `supabase start`. |

## ClaimSafety Verdict

- ✅ **PROVEN:** Build and lint pass after the fix.
- ✅ **PROVEN:** The global setup now attempts to run the canonical seed, including the placement officer account.
- ⚠️ **NOT TESTED:** E2E runtime blocked by local Supabase not running.
- ⚠️ **UNKNOWN:** Whether the canonical seed succeeds against a running local stack.
- ❌ **NOT CLAIMED:** Tests pass, production-ready, or enterprise-ready.

---

**Gate:** ⚠️ Phase 4 complete — build/lint pass, but E2E verification blocked by local environment.
