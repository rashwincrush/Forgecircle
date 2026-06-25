# Phase 2 — Placement E2E Seed Fix Report

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Goal:** Fix the local placement officer E2E seed-data blocker.

---

## Changes Made

### 1. Created shared global setup

**New file:** `frontend/tests/e2e/global-setup.ts`

This file:
- Loads `frontend/.env.e2e.local` and root `.env.e2e.local`.
- Runs `scripts/seed-mentorship-e2e.js` (existing mentorship seed).
- Runs `scripts/seed-local-canonical-accounts.js --apply --run-id <run-id>` (canonical accounts including placement officer).
- Sets `E2E_TEST_MODE=true` and `RUN_ID` so seed safety guards pass.
- Does not print credentials.
- Does not throw on seed failures so tests can skip gracefully.

### 2. Updated default Playwright config

**Modified file:** `frontend/playwright.config.ts`

Changed:

```typescript
globalSetup: require.resolve('./tests/e2e/mentorship/global-setup.ts'),
```

to:

```typescript
globalSetup: require.resolve('./tests/e2e/global-setup.ts'),
```

The existing `frontend/tests/e2e/mentorship/global-setup.ts` is left unchanged for backward compatibility.

## Why This Fix

The default Playwright config previously only seeded mentorship data. The placement officer test account (`placement.officer@forgecircle.in`) is created by `scripts/seed-local-canonical-accounts.js`, but that script was never invoked by the test runner. This caused every placement officer test to timeout at login because the auth user did not exist.

## Safety Checks

- ✅ Placement Officer remains invite-only / controlled setup (no public registration path created).
- ✅ No hardcoded passwords in committed files.
- ✅ Credentials are read from gitignored `.env.e2e.local` files.
- ✅ `E2E_TEST_MODE=true` and `RUN_ID` are required by the seed safety guards.
- ✅ The canonical seed script refuses to run against production-like URLs (`circle.forgeash.in`, `forgeash.in`).
- ✅ The global setup does not print credentials.
- ✅ No new product features added.
- ✅ No admin/super_admin access granted to placement officer.

## Idempotency

Both seed scripts are idempotent:
- `seed-mentorship-e2e.js` finds existing auth users and reuses their IDs; it cleans and recreates mentorship data only.
- `seed-local-canonical-accounts.js` updates existing profiles or inserts new ones; it uses `resolution=merge-duplicates` for feature flags.

## Files Changed

| File | Change |
|------|--------|
| `frontend/tests/e2e/global-setup.ts` | Created |
| `frontend/playwright.config.ts` | Updated globalSetup path |

---

**Gate:** ✅ Phase 2 complete — seed fix applied.
