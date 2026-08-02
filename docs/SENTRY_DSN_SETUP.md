# Sentry DSN Setup & Verification

**Date:** 2026-06-17  
**Status:** P3-4 — Configuration Required  
**Owner:** DevOps / Founder

---

## Current State

Sentry SDK is fully integrated in the codebase:
- `apps/web/src/utils/sentry.js` — Sentry client configuration
- `apps/web/src/index.jsx` — `initSentry()` called before app render
- `apps/web/src/utils/logger.js` — `captureException` wired to Sentry

**Missing:** `REACT_APP_SENTRY_DSN` environment variable is not configured.

---

## Setup Steps

### 1. Create Sentry Project

1. Go to [sentry.io](https://sentry.io) (or your self-hosted Sentry instance)
2. Create a new project:
   - **Platform:** React
   - **Project Name:** `forgecircle-alumni-frontend`
3. Copy the **DSN** from project settings

### 2. Configure in Vercel

1. Go to [Vercel Dashboard](https://vercel.com/dashboard)
2. Select the Alumni Standalone project
3. Go to **Settings → Environment Variables**
4. Add:
   | Name | Value | Environment |
   |------|-------|-------------|
   | `REACT_APP_SENTRY_DSN` | `https://xxxx@xxxx.ingest.sentry.io/xxxx` | Production |
   | `REACT_APP_SENTRY_ENVIRONMENT` | `production` | Production |
   | `REACT_APP_SENTRY_TRACES_SAMPLE_RATE` | `0.05` | Production |

5. **Redeploy** the latest commit to apply env vars

### 3. Verify Configuration

After deployment:

1. Open the app in production
2. Open browser DevTools → Network tab
3. Look for requests to `ingest.sentry.io`
4. In Sentry dashboard → Issues, confirm errors are being received

### 4. Test Error Reporting

In production (or with `REACT_APP_SENTRY_ENABLED_IN_DEV=true`):
```javascript
// In browser console
window.Sentry.captureException(new Error('Test error from Devin'));
```

Check Sentry dashboard for the test error within 1 minute.

### 5. Optional: Source Maps

For better stack traces in Sentry:
```bash
# Install Sentry webpack plugin
npm install --save-dev @sentry/webpack-plugin

# Add to build command in Vercel
REACT_APP_RELEASE_VERSION=$VERCEL_GIT_COMMIT_SHA npm run build
```

---

## Security Notes

- Sentry config in `sentry.js` already redacts:
  - `Authorization` headers
  - `Cookie` headers
  - User emails
  - Query parameters containing `token`, `access_token`, `api_key`, `secret`
- UUIDs and emails in extra context are sanitized

---

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| No errors in Sentry | Verify DSN is correct and env var is set in Production |
| Too many errors | Lower `REACT_APP_SENTRY_TRACES_SAMPLE_RATE` to `0.01` |
| Source maps not working | Enable `SentryWebpackPlugin` with auth token |

---

*Generated with ForgeRouter V4*
