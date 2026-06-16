# P3 03E — Monitoring & Error Tracking Closeout

**Date:** 2026-06-07
**Phase:** 3.3E
**Status:** P3_3_COMPLETE_MONITORING_READY (with manual DSN step required)

---

## Closeout Matrix

| Area | Status | Evidence | Remaining Manual Step | Launch Impact |
|------|--------|----------|----------------------|---------------|
| **Vercel Analytics** | Installed, wired | `@vercel/analytics` imported from `/react`, mounted in `index.js` | Enable in Vercel dashboard → Analytics → Web Analytics | Low — zero code risk, dashboard-only activation |
| **Vercel Speed Insights** | Installed, wired | `@vercel/speed-insights` imported from `/react`, mounted in `index.js` | Enable in Vercel dashboard → Speed Insights | Low — zero code risk, dashboard-only activation |
| **Sentry initialization** | Fixed, functional | `sentry.js` uses `process.env.REACT_APP_SENTRY_DSN`; `initSentry()` called in `index.js`; `SentryErrorBoundary` and `withProfiler` wired | Add `REACT_APP_SENTRY_DSN` to Vercel dashboard env vars | Medium — error tracking inactive until DSN is set |
| **CRA env vars** | Fixed | All `import.meta.env.VITE_*` replaced with `process.env.REACT_APP_*`; `.env.sentry.example` created | Human copies example and fills in real DSN in Vercel dashboard | Low |
| **Source map upload** | Planned, optional scripts ready | Guard script `upload-sentry-sourcemaps.js` created; optional npm scripts added; NOT in default build | Add `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT` to Vercel secrets; run `npm run sentry:sourcemaps:upload` in CI | Low — stack traces readable only after upload; app works without it |
| **Data redaction** | Preserved | `beforeSend` hook: Authorization, Cookie, email, query tokens redacted; `sanitizeContext`: UUIDs, emails, secrets redacted; `ignoreErrors` and `denyUrls` configured | None | None — already secure |
| **Build** | Passes | `npm run build` completes with baseline warnings only | None | None |
| **Avatar tests** | Pass | 18/18 | None | None |
| **socialLinks tests** | Pass | 4/4 | None | None |
| **Anon SECURITY DEFINER count** | Stable | 21 (unchanged throughout P3.3) | None | None |

---

## P3.3 Final Status

**Status:** `P3_3_COMPLETE_MONITORING_READY`

**Rationale:**
- Vercel Analytics and Speed Insights are installed and mounted; only dashboard enablement remains
- Sentry is fixed for CRA and will initialize correctly once the DSN is provided
- Source map upload is prepared as an optional, guarded step
- No secrets are committed
- Build passes
- Tests pass
- Security count unchanged

**What is NOT blocking:**
- DSN not yet configured (Sentry gracefully skips init)
- Source maps not yet uploaded (app works without them)
- Vercel dashboard not yet enabled (components render harmlessly)

**What IS recommended before public launch:**
1. Add `REACT_APP_SENTRY_DSN` to Vercel dashboard
2. Optionally add `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT` for source map upload
3. Enable Vercel Analytics and Speed Insights in dashboard

---

## Commits in P3.3

| Commit | Phase | Description |
|--------|-------|-------------|
| `ee3df21` | 3.3B | Add Vercel Analytics and Speed Insights |
| `08c1561` | 3.3C | Fix Sentry initialization for Create React App |
| `d9085f6` | 3.3D | Prepare Sentry source map upload (optional, guarded) |

---

## Next Step

Proceed to **P3.4 — Load and Performance Testing Plan**.
