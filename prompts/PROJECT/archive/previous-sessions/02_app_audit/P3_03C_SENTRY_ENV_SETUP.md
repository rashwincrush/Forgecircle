# P3 03C — Sentry Environment Setup Guide

**Date:** 2026-06-07
**Status:** SETUP REQUIRED — Human action needed in Vercel dashboard

---

## Vercel Dashboard Environment Variables

Add these **Frontend/Public** environment variables in the Vercel dashboard:

| Variable | Value Example | Required | Notes |
|----------|--------------|----------|-------|
| `REACT_APP_SENTRY_DSN` | `https://xxx@yyy.ingest.sentry.io/zzz` | **Yes** | Public DSN from Sentry project settings. Not a secret — safe for frontend. |
| `REACT_APP_SENTRY_ENVIRONMENT` | `production` | No | Defaults to `NODE_ENV` |
| `REACT_APP_SENTRY_TRACES_SAMPLE_RATE` | `0.05` | No | Conservative 5% default. Range: 0.0–1.0 |
| `REACT_APP_SENTRY_ENABLED_IN_DEV` | `false` | No | Set to `true` only to test Sentry in local dev |
| `REACT_APP_RELEASE_VERSION` | `1.0.0` or git tag | No | Used for Sentry release tracking |

### How to add in Vercel:
1. Go to your project in the Vercel dashboard
2. Navigate to **Settings** → **Environment Variables**
3. Add each variable above with the appropriate value
4. Select **Production** and **Preview** scopes as needed
5. Re-deploy the project for variables to take effect

---

## Sentry Source Map Upload (Build-only secrets)

These are **private** and must NEVER be committed:

| Variable | Where to Set | Required for Source Maps |
|----------|-------------|--------------------------|
| `SENTRY_AUTH_TOKEN` | Vercel dashboard → Environment Variables (secret) | Yes |
| `SENTRY_ORG` | Vercel dashboard → Environment Variables | Yes |
| `SENTRY_PROJECT` | Vercel dashboard → Environment Variables | Yes |

**Do NOT add these to `vercel.json`.** Use the Vercel dashboard's secret environment variable storage.

### Creating a Sentry Auth Token:
1. Go to Sentry dashboard → **Settings** → **Auth Tokens**
2. Create a new token with scope: `project:releases` and `org:read`
3. Copy the token and paste into Vercel dashboard as a secret env var

---

## Local Development

For local testing, create `frontend/.env` (gitignored):

```bash
cd frontend
cp .env.example .env
```

Then fill in the values. The app will pick them up on the next `npm start`.

**Never commit `.env`.** It is already in `.gitignore`.

---

## Sentry Project Creation (if you don't have one)

1. Go to [sentry.io](https://sentry.io) and sign up/log in
2. Create a new project:
   - Platform: **React**
   - Name: `forgecircle-frontend`
3. Copy the **DSN** from the project settings → Client Keys
4. Paste the DSN into Vercel dashboard as `REACT_APP_SENTRY_DSN`

---

## Verification After Setup

After deploying with the DSN configured:

1. Open the deployed app in a browser
2. Open DevTools → Console
3. Trigger an error (or check Sentry dashboard)
4. Verify the error appears in Sentry within a few minutes

If Sentry does not receive events:
- Check that `REACT_APP_SENTRY_DSN` is set correctly in Vercel
- Check that the DSN URL is correct (no typos)
- Check browser console for `[Sentry]` messages
