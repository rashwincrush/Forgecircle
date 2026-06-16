# P3 03A — Monitoring Baseline Snapshot

**Date:** 2026-06-07
**Phase:** 3.3A — Baseline (no code changes)
**Status:** COMPLETE

---

## Git State

| Check | Result |
|-------|--------|
| Branch | `audit/existing-feature-db-gap-fixes-2025-06-07` |
| HEAD | `e777793` |
| P2 certified tag | `forgecircle-p2-certified-2026-06-07` → `f056a1d` |
| P3 start tag | `forgecircle-p3-start-2026-06-07` → `245ec55` |
| Modified tracked files | `P3_00_SAFE_CONSOLIDATION_COMMIT.md`, `frontend/yarn.lock`, `supabase/.temp/cli-latest` |
| Untracked files | `Done till 11am backend supabase audit/` |

---

## Sentry Package Inventory

| Package | Version | Status | Note |
|---------|---------|--------|------|
| `@sentry/react` | `^10.56.0` | Installed | Current; includes built-in browser tracing |
| `@sentry/browser` | `10.56.0` (deduped) | Installed | Pulled in by `@sentry/react` |
| `@sentry/tracing` | `^7.120.4` | Installed | **DEPRECATED** — v7 is old; tracing now merged into `@sentry/browser` |
| `@sentry/cli` | — | **NOT installed** | Would be needed for source-map upload |
| `@vercel/analytics` | — | **NOT installed** | |
| `@vercel/speed-insights` | — | **NOT installed** | |

**Risk:** `@sentry/tracing` v7 may have API incompatibilities with `@sentry/react` v10. The code already notes `startTransaction` is disabled because it "requires newer @sentry/react version."

---

## Sentry Code Wiring Audit

### initSentry
| Aspect | Finding |
|--------|---------|
| Called in `index.js` | Yes, line 13 — before React render |
| Production gate | `isProd` check present |
| Dev enablement | `VITE_SENTRY_ENABLED_IN_DEV` — **broken** |
| DSN read | `import.meta.env.VITE_SENTRY_DSN` — **broken in CRA** |
| Sample rate | `VITE_SENTRY_TRACES_SAMPLE_RATE` — **broken in CRA** |
| Release | `VITE_APP_VERSION` — **broken in CRA** |

**Result:** `initSentry()` always exits early because `import.meta.env` is `undefined` in CRA. No Sentry initialization ever occurs.

### ErrorBoundary
| Aspect | Finding |
|--------|---------|
| Imported from `sentry.js` | Yes |
| Wrapped around app in `index.js` | Yes, line 59 |
| Fallback UI | `<div>Error loading application. Please refresh.</div>` |
| Functional? | Yes (React component works), but errors are never reported to Sentry |

### withProfiler
| Aspect | Finding |
|--------|---------|
| Imported from `sentry.js` | Yes |
| Wraps App component | Yes, `const SentryApp = withProfiler(App)` |
| Functional? | Component renders, but no profiling data sent (Sentry never initialized) |

---

## Environment Variable Audit

| Var in Code | CRA Equivalent | Found in Repo? | Found in vercel.json? | Status |
|-------------|---------------|----------------|----------------------|--------|
| `VITE_SENTRY_DSN` | `REACT_APP_SENTRY_DSN` | No | No | **MISSING** |
| `VITE_SENTRY_ENABLED_IN_DEV` | `REACT_APP_SENTRY_ENABLED_IN_DEV` | No | No | **MISSING** |
| `VITE_SENTRY_TRACES_SAMPLE_RATE` | `REACT_APP_SENTRY_TRACES_SAMPLE_RATE` | No | No | **MISSING** |
| `VITE_APP_VERSION` | `REACT_APP_APP_VERSION` | No | No | **MISSING** |
| `REACT_APP_SUPABASE_URL` | — | No | Yes (root vercel.json) | Present |
| `REACT_APP_SUPABASE_ANON_KEY` | — | No | Yes (root vercel.json) | Present |

**No `.env` file exists.** `.gitignore` blocks `.env`, `.env.*`, `.env.local` etc. Only `.env.*.example` files are allowed.

---

## Data Redaction Audit

| Aspect | Finding | Risk |
|--------|---------|------|
| `beforeSend` hook | Present | Good |
| Authorization header deleted | Yes | Good |
| Cookie header deleted | Yes | Good |
| User email redacted | Yes | Good |
| Query string token redaction | Partial (checks for substring presence, not key extraction) | Low |
| `sanitizeContext` for extra data | Present (UUID, email, secrets) | Good |
| `ignoreErrors` list | Present (network, ResizeObserver, extensions) | Good |
| `denyUrls` list | Present (extensions, chrome://) | Good |

---

## Source Map Audit

| Aspect | Finding |
|--------|---------|
| CRA generates source maps | Yes, by default (`build/static/js/*.js.map`) |
| Source maps publicly served | Yes, if not removed from build output |
| Source map upload to Sentry | **NOT configured** |
| `sentry-cli` installed | **No** |
| Build scripts for upload | **None** |

---

## Vercel Analytics / Speed Insights Audit

| Aspect | Finding |
|--------|---------|
| `@vercel/analytics` installed | **No** |
| `@vercel/speed-insights` installed | **No** |
| Component mounted | **No** |
| Vercel dashboard enabled | Unknown (requires manual dashboard check) |

---

## Build Script Audit

```json
"scripts": {
  "start": "react-scripts start",
  "build": "CI=false react-scripts build",
  "test": "react-scripts test",
  "test:a11y": "vitest run tests/regression.test.jsx --reporter=verbose",
  "eject": "react-scripts eject"
}
```

No build hooks, no postbuild scripts, no sentry-cli integration.

---

## Secret Risk Assessment

| Risk | Status | Evidence |
|------|--------|----------|
| Sentry DSN committed | **SAFE** — not in repo | DSN would be public anyway, but it's not present |
| Sentry auth token committed | **SAFE** — not in repo | `SENTRY_AUTH_TOKEN` never referenced |
| `.env` files committed | **SAFE** — blocked by `.gitignore` | `.gitignore` has `.env`, `.env.*`, `.env.local` etc. |
| Real secrets in `vercel.json` | **PRESENT** | Root `vercel.json` contains `REACT_APP_SUPABASE_ANON_KEY` (this is a public client key, not a secret) |

---

## Summary Table

| Area | Current Finding | Risk | Fix Needed |
|------|-----------------|------|------------|
| Sentry package | `@sentry/react` v10 + deprecated `@sentry/tracing` v7 | Medium | Uninstall `@sentry/tracing`; rely on built-in browser tracing |
| Sentry init | Uses `import.meta.env.VITE_*` in CRA — **never initializes** | **High** | Replace with `process.env.REACT_APP_*` |
| ErrorBoundary | Wired in `index.js`, renders correctly | Low | Works as React component even without Sentry init |
| withProfiler | Wired in `index.js` | Low | No-op when Sentry not initialized |
| env vars | All missing; Vite conventions used | **High** | Add `REACT_APP_SENTRY_*` placeholders |
| source maps | Generated by CRA, not uploaded, potentially public | Medium | Configure upload + cleanup or block serving |
| data redaction | `beforeSend` and `sanitizeContext` present | Low | Already good; keep as-is |
| Vercel Analytics | **Not installed** | Low | Install `@vercel/analytics/react` |
| Vercel Speed Insights | **Not installed** | Low | Install `@vercel/speed-insights/react` |
| build scripts | Standard CRA, no postbuild hooks | Low | Add optional source-map upload scripts |
| secret risk | No Sentry secrets in repo | Low | Maintain `.gitignore` discipline |

---

## Next Step

Proceed to **P3.3B — Vercel Analytics + Speed Insights**.
