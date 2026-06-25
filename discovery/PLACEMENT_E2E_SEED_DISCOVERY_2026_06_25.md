# Phase 1 — Placement E2E Seed Discovery

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Goal:** Find why `placement-officer-role-closure.spec.ts` fails at login.

---

## Files Inspected

| File | Purpose |
|------|---------|
| `frontend/playwright.config.ts` | Default Playwright config used when running `npx playwright test ...` |
| `frontend/playwright.placement-smoke.config.ts` | Placement-specific config (no global setup) |
| `frontend/tests/e2e/mentorship/global-setup.ts` | Global setup used by default config |
| `frontend/tests/e2e/_lifecycle-helpers.ts` | Shared login helper for role tests |
| `frontend/tests/e2e/_canonical-accounts.ts` | Canonical account emails including `placementOfficer` |
| `frontend/tests/e2e/placement-officer-role-closure.spec.ts` | Placement officer role tests |
| `scripts/seed-mentorship-e2e.js` | Seed script run by global setup |
| `scripts/seed-local-canonical-accounts.js` | Seed script that creates `placement.officer@forgecircle.in` |
| `scripts/setup-placement-officer.js` | Invite-only placement officer setup helper |
| `scripts/lib/e2e-guards.js` | Safety guards for seed scripts |
| `frontend/package.json` | Test scripts |

## Root Cause

`placement-officer-role-closure.spec.ts` logs in as `placementOfficer`:

```typescript
await loginAs(page, 'placementOfficer');
```

which resolves to:

```typescript
CANONICAL_ACCOUNTS.placementOfficer = {
  email: 'placement.officer@forgecircle.in',
  role: 'placement_officer',
  label: 'Placement Officer'
};
```

The default `playwright.config.ts` uses:

```typescript
globalSetup: require.resolve('./tests/e2e/mentorship/global-setup.ts'),
```

That global setup only runs `scripts/seed-mentorship-e2e.js`, which creates the 5 canonical real accounts and the @forgecircle.in mentor test accounts, but **does NOT create `placement.officer@forgecircle.in`**.

The `scripts/seed-local-canonical-accounts.js` script exists and **does** create the placement officer account, but it is **not called** by any global setup or test runner. Therefore, when the placement test tries to log in, the account does not exist and the login page never redirects, causing a `page.waitForURL` timeout.

## Required Local-Only Seed Method

The safest local-only fix is to create a shared E2E global setup that runs both:

1. `scripts/seed-mentorship-e2e.js` (existing mentorship seed)
2. `scripts/seed-local-canonical-accounts.js --apply --run-id <run-id>` (canonical accounts including placement officer)

with:

- `E2E_TEST_MODE=true`
- `RUN_ID` set to a non-production value
- Both root and frontend `.env.e2e.local` files loaded

## Secret-Handling Plan

- No hardcoded passwords in committed files.
- `CANONICAL_TEST_PASSWORD` is read from `frontend/.env.e2e.local` (gitignored).
- Service-role keys are read from `.env.e2e.local` / `frontend/.env.e2e.local` (gitignored).
- The global setup will not print credentials.
- The placement officer seed creates an invite-only controlled account, not a public registration path.

## Exact Blocker

| Test | Failure | Reason |
|------|---------|--------|
| `placement-officer-role-closure.spec.ts` | `TimeoutError: page.waitForURL` at `_lifecycle-helpers.ts:25` | Auth user `placement.officer@forgecircle.in` does not exist in the local Supabase instance because the canonical seed script is not executed by the default Playwright global setup. |

---

**Gate:** ✅ Phase 1 complete — seed blocker understood.
