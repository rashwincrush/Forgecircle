# P3 03D — Sentry Source Map Upload Plan

**Date:** 2026-06-07
**Phase:** 3.3D
**Status:** PLAN COMPLETE — Optional scripts prepared, not wired into default build

---

## Problem

CRA generates `.map` files in `build/static/js/` by default. For Sentry to show readable stack traces, source maps must be uploaded. If left in the build output, source maps are publicly served, which can expose source code.

---

## Approaches Compared

| Approach | Pros | Cons | Recommended? |
|----------|------|------|--------------|
| **sentry-cli postbuild** | Works with CRA without eject; standard Sentry workflow | Requires secrets in CI/Vercel | **Yes** |
| **Webpack plugin** | Integrated into build | Requires CRA customization (craco or eject) | Maybe no |
| **Disable source maps** | Simple | Unreadable stack traces in Sentry | Fallback only |
| **Keep maps public** | Easy | Exposes source code; security risk | **No** |

---

## Recommended Implementation

Use `@sentry/cli` with a guard script that:
1. Checks for required env vars (fails gracefully if missing)
2. Injects debug IDs into source maps (required for Sentry v8+)
3. Uploads maps to Sentry with release name
4. Deletes `.map` files from build output after upload

---

## Files Created/Modified

| File | Purpose |
|------|---------|
| `frontend/scripts/upload-sentry-sourcemaps.js` | Guard script: checks env vars, injects, uploads, cleans up |
| `frontend/package.json` | Added optional `sentry:sourcemaps:*` scripts |
| `frontend/package-lock.json` | Added `@sentry/cli` dev dependency |

---

## Optional NPM Scripts (Not Wired to Default Build)

```json
{
  "sentry:sourcemaps:inject": "sentry-cli sourcemaps inject --output build/static/js build/static/js",
  "sentry:sourcemaps:upload": "node scripts/upload-sentry-sourcemaps.js",
  "sentry:sourcemaps:cleanup": "find build/static/js -name '*.map' -delete"
}
```

**These are NOT in the default `build` script.** They must be invoked manually or from CI after env vars are confirmed.

---

## Guard Script Behavior

`frontend/scripts/upload-sentry-sourcemaps.js`:

1. **Check env vars**: `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT`, `REACT_APP_RELEASE_VERSION`
2. **If missing**: Print warning, exit 0 (does NOT fail build)
3. **If present**:
   - Inject debug IDs: `sentry-cli sourcemaps inject`
   - Upload: `sentry-cli sourcemaps upload --release <version> build/static/js`
   - Cleanup: Delete `.map` files (unless `SENTRY_CLEANUP_MAPS=false`)

---

## Required Environment Variables

| Variable | Type | Where |
|----------|------|-------|
| `SENTRY_AUTH_TOKEN` | **Secret** | Vercel dashboard (secret) or GitHub Actions secret |
| `SENTRY_ORG` | Public-ish | Vercel dashboard |
| `SENTRY_PROJECT` | Public-ish | Vercel dashboard |
| `REACT_APP_RELEASE_VERSION` | Public | Vercel dashboard (public build var) |

**`SENTRY_AUTH_TOKEN` must never be committed.**

---

## Manual Activation Steps

1. Add `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, `SENTRY_PROJECT` to Vercel dashboard secrets
2. Ensure `REACT_APP_RELEASE_VERSION` is set as a public build var
3. In Vercel build settings or CI, add after the build step:
   ```bash
   npm run sentry:sourcemaps:upload
   ```
4. Re-deploy

---

## Safety

- Script exits 0 if env vars are missing → does not break builds
- Script is not in default `build` pipeline → no accidental uploads
- `.map` files deleted after upload → not publicly exposed
- No secrets in committed code → auth token only in Vercel dashboard
