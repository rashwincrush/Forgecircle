# P3 03C — Sentry CRA Env Var Fix Results

**Date:** 2026-06-07
**Phase:** 3.3C
**Status:** COMPLETE

---

## Changes Made

| File | Change |
|------|--------|
| `frontend/src/utils/sentry.js` | Replaced all `import.meta.env.VITE_*` with `process.env.REACT_APP_*`; replaced deprecated `BrowserTracing` from `@sentry/tracing` with `Sentry.browserTracingIntegration()`; added safe `getTracesSampleRate()` parser with bounds clamping; updated comments and docs |
| `frontend/package.json` | Removed `@sentry/tracing` dependency |
| `frontend/package-lock.json` | Updated after uninstall |
| `frontend/.env.example` | Created with placeholder `REACT_APP_SENTRY_*` variables |
| `P3_03C_SENTRY_ENV_SETUP.md` | Created setup guide for Vercel dashboard and Sentry project |

---

## Env Var Transformation

| Before (Broken) | After (Fixed) |
|-----------------|---------------|
| `import.meta.env.VITE_SENTRY_DSN` | `process.env.REACT_APP_SENTRY_DSN` |
| `import.meta.env.VITE_SENTRY_ENABLED_IN_DEV` | `process.env.REACT_APP_SENTRY_ENABLED_IN_DEV` |
| `import.meta.env.VITE_SENTRY_TRACES_SAMPLE_RATE` | `process.env.REACT_APP_SENTRY_TRACES_SAMPLE_RATE` |
| `import.meta.env.VITE_APP_VERSION` | `process.env.REACT_APP_RELEASE_VERSION` or `REACT_APP_APP_VERSION` |
| `import.meta.env.VITE_SENTRY_ENVIRONMENT` | `process.env.REACT_APP_SENTRY_ENVIRONMENT` |

---

## Tracing Integration Update

| Before | After |
|--------|-------|
| `import { BrowserTracing } from "@sentry/tracing"` | Removed |
| `new BrowserTracing()` | `Sentry.browserTracingIntegration()` |
| `@sentry/tracing` v7.120.4 | **Uninstalled** — deprecated, built into `@sentry/react` v10 |

---

## Safe Defaults

| Setting | Default | Behavior |
|---------|---------|----------|
| `tracesSampleRate` | `0.05` | 5% of transactions traced |
| Invalid sample rate | clamped to 0 or 1 | Prevents malformed env var from breaking init |
| Missing DSN | silent skip | Console warning in dev only; no throw |
| Dev mode | disabled | Unless `REACT_APP_SENTRY_ENABLED_IN_DEV=true` |

---

## Data Redaction Preserved

- `beforeSend` hook: Authorization header, Cookie header, user email, query string tokens
- `sanitizeContext`: UUIDs, emails, secrets in extra data
- `ignoreErrors`: Network errors, ResizeObserver, extensions
- `denyUrls`: chrome-extension, moz-extension
- `setUser`: Never sends email; uses user ID only

---

## Verification Results

| Check | Result |
|-------|--------|
| Vite env refs removed | **PASS** — no `import.meta.env` in `sentry.js` |
| CRA env refs added | **PASS** — all refs now `process.env.REACT_APP_*` |
| Sentry disabled safely when DSN absent | **PASS** — returns early with dev-only console warning |
| Deprecated `@sentry/tracing` removed | **PASS** — uninstalled from package.json |
| Modern `browserTracingIntegration` used | **PASS** — verified via `node -e` that v10 exports this function |
| Data redaction preserved | **PASS** — `beforeSend` and `sanitizeContext` unchanged |
| Build passes | **PASS** — `npm run build` completes successfully |
| Avatar tests | **PASS** — 18/18 |
| socialLinks tests | **PASS** — 4/4 |
| Anon SECURITY DEFINER count | **PASS** — 21 (unchanged) |
| No secrets committed | **PASS** — `.env.example` contains only placeholders; no real DSN |

---

## Remaining Manual Steps for Human

1. **Create Sentry project** (if not already done) — see `P3_03C_SENTRY_ENV_SETUP.md`
2. **Add `REACT_APP_SENTRY_DSN` to Vercel dashboard** — Settings → Environment Variables
3. **Optional**: Add `REACT_APP_SENTRY_ENVIRONMENT`, `REACT_APP_SENTRY_TRACES_SAMPLE_RATE`, `REACT_APP_RELEASE_VERSION`
4. **Re-deploy** after adding env vars for Sentry to activate

Sentry will remain silently disabled until the DSN is configured.

---

## Next Step

Proceed to **P3.3D — Sentry Source Map Upload Plan**.
