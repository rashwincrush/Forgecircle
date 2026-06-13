# Job Portal Documentation

**Current verdict:** `JOB_PORTAL_E2E_LOGIN_FIX_PARTIAL_ENV_DATA_REMAINING`

**Latest evidence:** [`evidence/20260613_051919/`](evidence/20260613_051919/INDEX.md)

**Canonical report:** [`JOB_PORTAL_PRODUCTION_READINESS_DISCOVERY_REPORT.md`](JOB_PORTAL_PRODUCTION_READINESS_DISCOVERY_REPORT.md)

---

## Safety Snapshot

- **Safety folder:** `/Users/ashwin/Desktop/AI Projects/_git_safety_snapshots/clean-rescue-20260613_150356`
- **Safety tag:** `safety/pre-jobs-e2e-login-fix-20260613_150356`
- **Worktree branch:** `fix/jobs-e2e-login-fix-20260613_150417`

---

## Login / Session Fix Applied

- **File changed:** `frontend/tests/e2e/jobs-lifecycle.spec.ts`
- **`logout()` helper:** Now clears `localStorage`, `sessionStorage`, and cookies before navigating to `/login`. This fixes test isolation caused by the previous `logout()` navigating to a missing `/logout` route without clearing auth state.
- **`attemptLogin()` helper:** Now uses `?test-mode=1` query parameter to prevent the Login component from auto-redirecting already-authenticated users, ensuring the login form is always reachable in tests.

---

## Build Result

- `npm run build` from worktree: **PASS**

## E2E Result (without credentials)

```
npx playwright test tests/e2e/jobs-lifecycle.spec.ts
  3 passed (public access + external URL safety)
  28 skipped (missing test credentials)
  0 failed unrelated to credentials
```

## E2E Result (STRICT mode, without credentials)

```
JOBS_E2E_STRICT=true npx playwright test tests/e2e/jobs-lifecycle.spec.ts
  3 passed (public access + external URL safety)
  28 failed — ALL failures are "Missing required test credentials"
  0 login/session/connection failures
```

**Interpretation:** The login/session fix is working. The only remaining failures are due to missing environment variables for test accounts. Once credentials are supplied, the tests should run with proper session isolation.

---

## E2E Result (STRICT mode, with credentials — 2026-06-13)

```
JOBS_E2E_STRICT=true npx playwright test tests/e2e/jobs-lifecycle.spec.ts
  22 passed
  1 skipped (documented/data-conditional)
  8 failed
```

### Failure Classification

| # | Test | Failure Type | Root Cause |
|---|------|-------------|------------|
| 1 | B. grid/list view toggle works | **UI/Interaction** | Click selector or timing issue |
| 2 | B. refresh button exists and is clickable | **UI/Interaction** | Click selector or timing issue |
| 3 | B. alumni can bookmark and unbookmark a job | **UI/Interaction** | Element intercepted by company link overlay |
| 4 | C. alumni can create an alert and it appears in the list | **UI/Interaction** | Selector or timing issue |
| 5 | D. employer can change application status | **UI/Interaction** | Selector or timing issue |
| 6 | D. employer offer letter flow respects feature flag | **Seed Data** | `E2E_TEST_IN_APP_JOB_APPLY` seed job not visible in listing |
| 7 | E. admin can approve and reject a job via RPC | **Database Constraint** | `chk_jobs_ready_when_active` check constraint violated when creating test job via RPC |
| 8 | H. full job lifecycle smoke | **UI/Interaction** | Element intercepted by company link overlay (120s timeout) |

**Summary:**
- 6 of 8 failures are **UI/Interaction** issues (selectors, timing, element overlays)
- 1 failure is **Seed Data** (missing E2E seed job in active DB)
- 1 failure is **Database Constraint** (`chk_jobs_ready_when_active` on admin job creation)
- Zero auth/session/login failures remain

### Progress vs Baseline

| Metric | Before Fix | After Fix | Change |
|--------|-----------|-----------|--------|
| Passed | 6 | 22 | +16 |
| Failed | 25 | 8 | -17 |
| Skipped | 0 | 1 | +1 |

---

## Next Required Action

1. **Seed the E2E test data** into the active Supabase project:
   - Run `supabase/migrations/20260613_seed_jobs_e2e_data.sql`
   - Verify `E2E_TEST_IN_APP_JOB_APPLY` job appears in the job listing
2. **Fix the admin RPC test job creation**:
   - The `admin_insert_job` RPC or test helper must populate all fields required by `chk_jobs_ready_when_active`
   - Or relax the constraint for test-context inserts
3. **Fix UI interaction selectors**:
   - Bookmark button: add `pointer-events-none` to overlapping company link, or use `force: true` click
   - Grid/list toggle: verify selector matches actual DOM after data loads
   - Refresh button: add explicit wait for data load before click
   - Alert creation: verify form submission flow and list refresh timing
   - Employer application status: verify selector and wait states
   - Full lifecycle smoke: same bookmark overlay fix
4. Re-run `JOBS_E2E_STRICT=true npx playwright test tests/e2e/jobs-lifecycle.spec.ts`
5. Target: ~31 discovered, ~29 passed, ~2 documented skips, 0 failed

---

**No production-ready claim is made.**
**No push or deploy.**
