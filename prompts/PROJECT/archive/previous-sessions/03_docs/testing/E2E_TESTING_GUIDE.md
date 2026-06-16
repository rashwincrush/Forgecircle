# ForgeCircle E2E Testing Guide

## Quick Start

```bash
# 1. Copy and fill in the env file
cp frontend/.env.e2e.example frontend/.env.e2e
# (edit .env.e2e with real test user credentials)

# 2. Run sales-demo smoke tests (fastest — ~2 min)
cd frontend && npm run test:e2e:smoke

# 3. Run all E2E tests
npm run test:e2e

# 4. View the HTML report
npm run test:e2e:report
```

---

## Architecture

```
frontend/
├── playwright.config.ts         # Root config — projects, baseURL, webServer
├── .env.e2e.example             # Template (safe to commit)
├── .env.e2e                     # Real secrets (gitignored)
├── tests/
│   ├── e2e/
│   │   ├── auth.setup.ts        # Saves auth state for 4 roles
│   │   ├── auth.spec.ts         # Login/logout/redirect tests
│   │   ├── sales-demo-smoke.spec.ts  # P0 — must pass before any demo
│   │   ├── directory.spec.ts
│   │   ├── jobs-candidate.spec.ts
│   │   ├── jobs-employer.spec.ts
│   │   ├── events.spec.ts
│   │   ├── groups.spec.ts
│   │   ├── mentorship.spec.ts
│   │   ├── messaging.spec.ts
│   │   ├── notifications.spec.ts
│   │   ├── admin.spec.ts
│   │   ├── profile.spec.ts
│   │   ├── connections.spec.ts
│   │   ├── cross-feature-regression.spec.ts
│   │   ├── visual-ui.spec.ts
│   │   └── accessibility.spec.ts
│   ├── fixtures/
│   │   ├── auth.ts              # loginAs(), logout(), etc.
│   │   ├── users.ts             # getTestUsers() — reads from .env.e2e
│   │   ├── routes.ts            # ROUTES constant
│   │   ├── selectors.ts         # SEL — all data-testid selectors
│   │   ├── test-data.ts         # E2E_ prefixed data generators
│   │   ├── cleanup.ts           # DB-level cleanup helpers
│   │   └── supabase-test-client.ts
│   └── utils/
│       ├── assertions.ts        # expectNoHorizontalOverflow, a11y, etc.
│       ├── wait.ts
│       ├── screenshots.ts       # maskDynamicContent for stable captures
│       └── accessibility.ts     # axe-core wrapper
```

---

## Test Users

All test users must be **pre-created in the test Supabase project** and fully approved (except `pending` and `rejected` edge-case users).

| Env Key | Role | Required? |
|---------|------|-----------|
| `E2E_STUDENT_EMAIL` | student | Yes |
| `E2E_ALUMNI_EMAIL` | alumni | Yes |
| `E2E_EMPLOYER_EMAIL` | employer (approved) | Yes |
| `E2E_ADMIN_EMAIL` | admin | Yes |
| `E2E_SUPER_ADMIN_EMAIL` | super_admin | Yes |
| `E2E_PENDING_EMAIL` | pending approval | No |
| `E2E_REJECTED_EMAIL` | rejected | No |

---

## Playwright Projects

| Project | Browser | Auth State | Used for |
|---------|---------|------------|----------|
| `setup` | Chromium | None | Saves auth storage states |
| `chromium` | Desktop Chrome | student | Full test suite |
| `firefox` | Desktop Firefox | student | Full test suite |
| `mobile-chrome` | Pixel 5 | student | Mobile layout |
| `no-auth` | Desktop Chrome | None | Auth tests + smoke (no setup dep) |

> **Note:** The `no-auth` project is used for `sales-demo-smoke.spec.ts` because each smoke test does its own login. This avoids a setup dependency that could cause false failures.

---

## Sales-Demo Smoke Tests (P0)

File: `tests/e2e/sales-demo-smoke.spec.ts`

Run before **every demo** and every **production deploy**:

```bash
npm run test:e2e:smoke
```

Covers:
1. All 4 roles can log in
2. Role-based navigation is correct (employer can't see directory, admin sees Admin Settings)
3. Directory loads
4. Connection request button visible
5. Messages page loads
6. Employer can access post-job page
7. Jobs page loads
8. Employer application management
9. Mentorship hub loads
10. Admin dashboard loads without errors, non-admin is blocked

---

## Environment Variables

| Variable | Description |
|----------|-------------|
| `E2E_BASE_URL` | App URL (default: `http://localhost:3000`) |
| `E2E_SUPABASE_URL` | Supabase project URL |
| `E2E_SUPABASE_ANON_KEY` | Supabase anon key |
| `E2E_SUPABASE_SERVICE_ROLE_KEY` | Service role key (for DB cleanup; optional) |
| `E2E_*_EMAIL/PASSWORD` | Per-role test credentials |

---

## CI/CD

### Workflows

| File | Trigger | What it runs |
|------|---------|--------------|
| `.github/workflows/e2e-tests.yml` | PR + push to main | Smoke → Full (sequential) |
| `.github/workflows/e2e-smoke-scheduled.yml` | Daily 3am UTC + manual | Smoke only |

### Required GitHub Secrets

Add all `E2E_*` variables as repository secrets in:
`Settings → Secrets and variables → Actions`

### Artifacts

- `playwright-report/` → Full HTML report (14-day retention)
- `test-results/` → Traces, screenshots, videos (on failure, 7 days)

---

## data-testid Reference

All selectors are documented in `tests/fixtures/selectors.ts` under the `SEL` object.

Key elements tagged:
- **Auth:** `login-email-input`, `login-password-input`, `login-submit-button`, `login-error-message`, `logout-button`, `rejection-message`
- **Nav:** `nav-dashboard`, `nav-directory`, `nav-jobs`, `nav-events`, `nav-groups`, `nav-mentorship`, `nav-messages`
- **Directory:** `directory-card`, `directory-search-input`, `connection-request-button`, `connection-accept-button`, `connection-reject-button`, `connection-remove-button`
- **Messages:** `messages-page`, `thread-row`, `message-input`, `message-send-button`
- **Jobs:** `job-card`, `apply-job-button`, `job-title-input`, `job-submit-button`
- **Admin:** `admin-page`, `admin-users-page`, `admin-analytics-page`

---

## Data Cleanup

All E2E-created data is prefixed with `E2E_`. The `tests/fixtures/cleanup.ts` helpers can purge it:

```ts
import { cleanupAll } from '../fixtures/cleanup';
// In a global teardown or per-test afterEach
await cleanupAll();
```

Requires `E2E_SUPABASE_SERVICE_ROLE_KEY` to be set.

---

## Debugging Failed Tests

```bash
# Run in headed mode to watch the browser
npm run test:e2e:headed

# Launch interactive debug mode
npm run test:e2e:debug

# Open UI mode (recommended for local development)
npm run test:e2e:ui
```

On CI failures, download the `*-test-failures` artifact — it contains:
- Screenshots at point of failure
- Video replay (first retry)
- Playwright traces (open with `npx playwright show-trace trace.zip`)
