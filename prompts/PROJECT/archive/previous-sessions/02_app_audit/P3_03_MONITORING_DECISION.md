# P3 03 — Monitoring & Error Tracking Decision Document

**Date:** 2026-06-07
**Status:** DECISION REQUIRED — Do not implement until human approves direction

---

## Executive Summary

Sentry is already installed and wired into the codebase, but it is **completely non-functional** due to a critical env-var convention mismatch (Vite-style `import.meta.env.VITE_*` used in a Create React App project). This is a P3-launch blocker if error tracking is required.

We need a human decision on:
1. **Which tools**: Sentry, Vercel Analytics/Speed Insights, both, or neither?
2. **Env var strategy**: How to inject secrets into a CRA build on Vercel?
3. **Source maps**: Enable + upload to Sentry, or disable in production?

---

## Current State

### What Exists Today

| Component | Status | Details |
|-----------|--------|---------|
| `@sentry/react` v10.56.0 | Installed | Used in `src/utils/sentry.js` |
| `@sentry/tracing` v7.120.4 | Installed | **Deprecated version**; modern Sentry merged tracing into `@sentry/browser` |
| `initSentry()` | Called in `index.js` | Wraps app with `ErrorBoundary` + `withProfiler` |
| `captureException` / `captureMessage` | Implemented | Dev-only (guarded by `isProd` check) |
| `setUser` | Implemented | Strips email before sending |
| Data redaction | Implemented | Authorization, Cookie, email, query params |
| `denyUrls` / `ignoreErrors` | Configured | Extensions, ResizeObserver, network errors |

### Critical Finding: Sentry Is Completely Disabled

`src/utils/sentry.js` line 29:
```javascript
const dsn = import.meta.env.VITE_SENTRY_DSN;
```

**This is a Create React App (CRA) project.** CRA does not support `import.meta.env`. In CRA, env vars must be accessed via `process.env.REACT_APP_*`. Because `import.meta.env` is `undefined` in CRA:

- `VITE_SENTRY_DSN` is always `undefined`
- `initSentry()` returns early with a console warning
- **No errors are ever captured in production**
- The ErrorBoundary still renders, but nothing is reported

This appears to be a copy-paste from a Vite project that was never adapted for CRA.

### Env Var Audit

| Var Used in Code | CRA Equivalent | Where It Should Be Set | Current Status |
|------------------|---------------|------------------------|----------------|
| `import.meta.env.VITE_SENTRY_DSN` | `process.env.REACT_APP_SENTRY_DSN` | Vercel dashboard / `.env` | **MISSING** |
| `import.meta.env.VITE_SENTRY_ENABLED_IN_DEV` | `process.env.REACT_APP_SENTRY_ENABLED_IN_DEV` | Vercel dashboard / `.env` | **MISSING** |
| `import.meta.env.VITE_SENTRY_TRACES_SAMPLE_RATE` | `process.env.REACT_APP_SENTRY_TRACES_SAMPLE_RATE` | Vercel dashboard / `.env` | **MISSING** |
| `import.meta.env.VITE_APP_VERSION` | `process.env.REACT_APP_APP_VERSION` | Vercel dashboard / build script | **MISSING** |

No `.env` file exists in the repo (only `.env.e2e.example`). The root `vercel.json` sets `REACT_APP_SUPABASE_URL` and `REACT_APP_SUPABASE_ANON_KEY` but nothing for Sentry.

---

## Options Analysis

### Option A: Fix & Keep Sentry

**What:** Fix the env-var mismatch, update packages, wire source maps, add env vars to Vercel.

**Pros:**
- Already installed and partially wired
- Rich error tracking with stack traces, breadcrumbs, user context
- Performance profiling already attempted (`withProfiler`)
- Data redaction and ignore lists already configured
- Works well with React Error Boundaries

**Cons:**
- Requires source-map upload for readable stack traces (adds build complexity)
- `@sentry/tracing` v7 is deprecated; needs package update
- Adds ~30KB+ to bundle size
- DSN is a public token (safe, but must be rotated if leaked)

**Work required:**
1. Replace all `import.meta.env.VITE_*` with `process.env.REACT_APP_*`
2. Update `@sentry/tracing` → `@sentry/browser` or `@sentry/react` built-in tracing
3. Add `REACT_APP_SENTRY_DSN` etc. to Vercel dashboard
4. Integrate `@sentry/webpack-plugin` or `sentry-cli` for source-map upload
5. Verify build doesn't break

---

### Option B: Vercel Analytics + Speed Insights

**What:** Use Vercel's built-in analytics instead of/in addition to Sentry.

**Pros:**
- Zero bundle size (server-side)
- Zero config for Web Vitals (LCP, FID, CLS, etc.)
- Native Vercel integration (dashboard already there)
- No env vars or DSN needed

**Cons:**
- No error tracking / stack traces (performance only)
- No user context, breadcrumbs, or custom events
- Tied to Vercel platform (harder to migrate later)
- Paid tier for full retention

**Work required:**
1. Enable in Vercel dashboard (Analytics → Web Analytics)
2. Optional: add `import { SpeedInsights } from '@vercel/speed-insights/next'` (or react equivalent)
3. No code changes needed for basic setup

---

### Option C: Both Sentry + Vercel Analytics

**What:** Use Vercel Analytics for performance metrics + Sentry for error tracking.

**Pros:**
- Best of both worlds: Web Vitals from Vercel, deep error context from Sentry
- Performance trends from Vercel, actionable debugging from Sentry
- Vercel Analytics is essentially free for basic usage

**Cons:**
- Higher complexity (two tools to monitor)
- Source-map upload still required for Sentry
- Bundle size increase from Sentry

**Work required:**
- All work from Option A + Option B

---

### Option D: Neither (Deferred Post-Launch)

**What:** Skip monitoring for now; add it after launch when you have traffic.

**Pros:**
- Fastest path to launch
- No additional bundle size
- No additional env vars or build steps

**Cons:**
- Flying blind on production errors
- No performance baseline for comparison
- Harder to debug issues reported by users
- **NOT recommended for a production launch**

---

## Source Map Strategy

CRA generates source maps in production by default (`build/static/js/*.js.map`). For Sentry to show readable stack traces, source maps must be uploaded.

| Approach | Effort | Risk | Recommendation |
|----------|--------|------|----------------|
| **Upload to Sentry via sentry-cli** | Medium | Build step complexity | **Best for error tracking** |
| **Upload via `@sentry/webpack-plugin`** | Medium | CRA eject or craco config needed | Good if already customizing webpack |
| **Disable source maps in production** | Low | Unreadable stack traces in Sentry | Simple but hurts debugging |
| **Keep source maps in build + hide via headers** | Low | Maps exposed to anyone with URL | Security risk if source contains secrets |

Sentry's [CRA docs](https://docs.sentry.io/platforms/javascript/sourcemaps/uploading/create-react-app/) recommend:
1. Install `@sentry/cli`
2. Run `sentry-cli sourcemaps inject` and `sentry-cli sourcemaps upload` in CI/build
3. Set `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT` env vars

For Vercel, this would be a `postbuild` script or a GitHub Action step.

---

## Bundle Size Impact

| Package | Approx Size (gzipped) |
|---------|------------------------|
| `@sentry/react` + `@sentry/browser` | ~25-30 KB |
| `@sentry/tracing` (deprecated, included above) | ~0 (merged) |
| Vercel Speed Insights (`@vercel/speed-insights/react`) | ~1 KB |

Sentry is the biggest impact. Vercel Analytics is essentially free.

---

## Security Considerations

- **Sentry DSN is public**: Safe to embed in client-side code; it's not a secret. But rotate it if you see spam.
- **Source maps can expose code**: Use sentry-cli upload + delete from build output, or configure Vercel to block `.map` access.
- **User data redaction**: Already implemented in `sentry.js` (email, Authorization, Cookie). Good.

---

## Recommendation

**Recommended: Option C (Both)** — but implement in this order:

1. **Phase 1 (P3.3a): Vercel Analytics** — Enable in Vercel dashboard. Zero code changes. Gets you Web Vitals baseline immediately.
2. **Phase 2 (P3.3b): Fix Sentry** — Fix env vars, update packages, wire source maps. Gets you error tracking.

**Why both?**
- Vercel Analytics gives you performance trends with zero cost/complexity
- Sentry gives you actionable error debugging that no other tool can match
- They complement each other, not compete

---

## Decision Checklist for You (Human)

Please reply with your decisions on each item:

- [ ] **Tool choice**: A (Sentry only), B (Vercel only), C (both), or D (neither)?
- [ ] **Source maps**: Upload to Sentry, disable entirely, or keep in build?
- [ ] **Sentry env vars**: Do you have a Sentry DSN ready? If not, should I create a Sentry project?
- [ ] **Vercel env vars**: Should I add `REACT_APP_SENTRY_DSN` etc. to `vercel.json` or instruct you to add via dashboard?
- [ ] **Tracing sample rate**: What percentage of transactions should Sentry trace? (Default: 10%)
- [ ] **Priority**: Should P3.3 be completed before launch, or deferred post-launch?

---

## Files That Would Change (If Approved)

| File | Change |
|------|--------|
| `frontend/src/utils/sentry.js` | Replace `import.meta.env.VITE_*` with `process.env.REACT_APP_*`; update tracing import |
| `frontend/package.json` | Potentially update `@sentry/react`; add `@sentry/cli` or webpack plugin |
| `vercel.json` | Add Sentry env vars |
| Build pipeline | Add source-map upload step |

---

## Evidence

- Sentry packages confirmed in `frontend/package.json`
- Sentry code confirmed in `frontend/src/utils/sentry.js` and `frontend/src/index.js`
- Env-var mismatch confirmed: `import.meta.env` is not available in CRA
- No `.env` file exists with Sentry variables
- Vercel deployment confirmed via `vercel.json`
