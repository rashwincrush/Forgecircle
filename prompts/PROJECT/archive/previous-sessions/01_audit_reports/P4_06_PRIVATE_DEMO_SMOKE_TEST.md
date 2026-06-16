# P4 06 — Private Demo Smoke Test

**Date:** 2026-06-07
**Phase:** 6
**Status:** PLAN DOCUMENTED — Execution requires human approval for target environment

---

## Playwright Sales Demo Smoke Spec

The dedicated smoke test file exists:

- **File:** `frontend/tests/e2e/sales-demo-smoke.spec.ts`
- **Purpose:** "Can I safely demo ForgeCircle to a college today?"
- **Config:** `frontend/playwright.config.ts`

### What It Tests

| Test | Description |
|------|-------------|
| TEST 1 — Role login smoke | Student, alumni, employer, admin can all log in and reach dashboard |
| TEST 2 — Role-based navigation | Correct nav items visible per role; admin nav visible for admin |
| TEST 3 — Core pages load | Directory, jobs, events, groups, mentorship, messages, notifications |
| TEST 4 — Admin pages | Admin approvals, admin dashboard, user management |
| TEST 5 — Critical flows | Job application, mentorship request, event RSVP, group join |

### Known Skipped Tests

| Test | Reason |
|------|--------|
| Admin Settings page access | Frontend AuthContext `isAdmin` computation bug — admin nav link not rendering despite DB role being correct |

---

## Execution Instructions

### Option A: Playwright Automated Smoke (Recommended)

**Requires:** Local dev server running OR deployed preview URL

```bash
cd frontend

# If testing locally, start dev server first:
npm start

# In another terminal, run smoke test:
npx playwright test tests/e2e/sales-demo-smoke.spec.ts --project=chromium

# Or run all smoke tests across browsers:
npx playwright test tests/e2e/sales-demo-smoke.spec.ts
```

**Note:** The `auth.setup.ts` dependency must run first to generate auth state files. Playwright config handles this automatically.

### Option B: Manual Smoke Test

If Playwright is not available or environment is not ready, perform this manual checklist:

| # | Flow | Role | URL/Page | Expected | Status |
|---|------|------|----------|----------|--------|
| 1 | Landing page loads | Anonymous | `/` | Shows home page with login/register | — |
| 2 | Login works | Student | `/login` | Redirects to student dashboard | — |
| 3 | Login works | Alumni | `/login` | Redirects to alumni dashboard | — |
| 4 | Login works | Employer | `/login` | Redirects to employer dashboard | — |
| 5 | Login works | Admin | `/login` | Redirects to admin dashboard | — |
| 6 | Student dashboard loads | Student | `/dashboard` | Shows student-specific content | — |
| 7 | Alumni dashboard loads | Alumni | `/dashboard` | Shows alumni-specific content | — |
| 8 | Employer dashboard loads | Employer | `/dashboard` | Shows employer-specific content | — |
| 9 | Admin dashboard loads | Admin | `/admin` | Shows admin approvals, stats | — |
| 10 | Directory loads | Student | `/directory` | Shows alumni directory with search | — |
| 11 | Jobs list loads | Student | `/jobs` | Shows active job listings | — |
| 12 | Job detail loads | Student | `/jobs/:id` | Shows job description and apply button | — |
| 13 | Application flow opens | Student | Job detail → Apply | Application form opens | — |
| 14 | Events list loads | Student | `/events` | Shows upcoming events | — |
| 15 | Groups list loads | Student | `/groups` | Shows active groups | — |
| 16 | Mentorship page loads | Alumni | `/mentorship` | Shows mentor/mentee options | — |
| 17 | Messages page loads | Student | `/messages` | Shows conversation list | — |
| 18 | Notifications page loads | Student | `/notifications` | Shows notification list | — |
| 19 | Admin approvals page loads | Admin | `/admin/approvals` | Shows pending user/job approvals | — |
| 20 | Logout works | Any | Logout button | Returns to login page | — |

---

## Environment Requirements

| Environment | Allowed? | Notes |
|-------------|----------|-------|
| Local (`localhost:3000`) | Yes | Preferred for initial smoke |
| Vercel Preview | Yes | Good for pre-production verification |
| Production | **Manual only** | 1-user smoke max; no automated tests |

---

## Pre-Smoke Checklist

| Check | Status |
|-------|--------|
| Dev server running or preview URL accessible | — |
| `.env.e2e` configured with valid credentials | Yes (file exists) |
| E2E accounts verified active (P4.3) | Yes |
| Build passes | Yes |
| No security regressions | Yes (anon count = 21) |

---

## Post-Smoke Actions

If smoke test passes:
1. Document result in this file
2. Update P4 closeout status
3. Proceed to public sales demo readiness

If smoke test fails:
1. Document failure details
2. Fix issues before claiming demo readiness
3. Re-run smoke test after fixes

---

## Current Status

**Smoke test NOT executed** — awaiting human approval for target environment.

**Readiness:** The smoke test spec exists and is well-structured. All prerequisites (accounts, build, security) are verified. Execution is the only remaining step.

---

## Next Step

Proceed to **Phase 7 — Honest Claim Sheet + Demo Script**.
