# P4 01 — Dashboard Environment Setup Runbook

**Date:** 2026-06-07
**Phase:** 1
**Status:** HUMAN ACTION REQUIRED — This is a runbook, not automated code changes

---

## Vercel Dashboard Environment Variables

### Frontend Public Build Variables

Add these to **Vercel Dashboard → Settings → Environment Variables**:

| Variable | Value | Environment Scope | Required? |
|----------|-------|-------------------|-----------|
| `REACT_APP_SENTRY_DSN` | `https://xxx@yyy.ingest.sentry.io/zzz` | Production, Preview | **HIGH** — enables error tracking |
| `REACT_APP_SENTRY_ENVIRONMENT` | `production` | Production | Optional — defaults to NODE_ENV |
| `REACT_APP_SENTRY_TRACES_SAMPLE_RATE` | `0.05` | Production | Optional — 5% transaction sampling |
| `REACT_APP_SENTRY_ENABLED_IN_DEV` | `false` | Development | Optional — keep false unless debugging Sentry |
| `REACT_APP_RELEASE_VERSION` | `1.0.0` or git tag | Production | Optional — used for release tracking |

**Important:** `REACT_APP_SENTRY_DSN` is a public client key. It is safe to expose in the frontend. Do not confuse it with `SENTRY_AUTH_TOKEN`.

### Sentry Source Map Upload Secrets (Build-only)

Add these to **Vercel Dashboard → Settings → Environment Variables** as **Secret** (not visible to frontend):

| Variable | Value | Required? |
|----------|-------|-----------|
| `SENTRY_AUTH_TOKEN` | `sntrys_...` | Only if uploading source maps |
| `SENTRY_ORG` | `forgecircle` or your org slug | Only if uploading source maps |
| `SENTRY_PROJECT` | `forgecircle-frontend` | Only if uploading source maps |
| `SENTRY_CLEANUP_MAPS` | `true` | Optional — deletes .map files after upload |

**Important:** `SENTRY_AUTH_TOKEN` is a **secret**. Never commit it. Never put it in `vercel.json`.

### How to Add in Vercel Dashboard

1. Go to [vercel.com](https://vercel.com) and log in
2. Navigate to your ForgeCircle project
3. Click **Settings** tab
4. Click **Environment Variables** in the left sidebar
5. For each variable:
   - Enter the **Name** (e.g., `REACT_APP_SENTRY_DSN`)
   - Enter the **Value**
   - Select environments: **Production**, **Preview** (and optionally **Development**)
   - Click **Save**
6. After all variables are added, trigger a **re-deploy** for them to take effect

---

## Vercel Dashboard Actions Checklist

| # | Item | How to Verify | Status | Human Action Needed |
|---|------|-------------|--------|-------------------|
| 1 | Project is linked | `vercel.json` exists in repo; project name matches in dashboard | — | Verify project URL in dashboard |
| 2 | Domain is attached | Check **Domains** tab in Vercel project settings | — | Verify `circle.forgeash.in` or custom domain |
| 3 | SSL is active | Vercel provides SSL automatically for all domains | — | Verify HTTPS in browser |
| 4 | Web Analytics is enabled | **Analytics → Web Analytics** in Vercel dashboard | — | Click **Enable** if not already active |
| 5 | Speed Insights is enabled | **Analytics → Speed Insights** in Vercel dashboard | — | Click **Enable** if not already active |
| 6 | Build command correct | **Settings → Build & Development Settings** | — | Verify: `cd frontend && CI=false npm run build` |
| 7 | Output directory correct | Same section | — | Verify: `frontend/build` |
| 8 | Env vars exist in Production | **Settings → Environment Variables** | — | Add all vars listed above |
| 9 | Framework preset correct | **Settings → General** | — | Verify: `Create React App` or `Other` |

---

## Supabase Dashboard Actions Checklist

| # | Item | How to Verify | Status | Human Action Needed |
|---|------|-------------|--------|-------------------|
| 1 | Project is active | [supabase.com/dashboard](https://supabase.com/dashboard) | — | Verify project `gvbtfolcizkzihforqte` is green |
| 2 | Auth redirect URLs include production domain | **Authentication → URL Configuration** | — | Add `https://circle.forgeash.in/**` to Redirect URLs |
| 3 | Auth redirect URLs include preview domains | Same section | — | Add `https://*.vercel.app/**` for preview deployments |
| 4 | Email provider configured | **Authentication → Providers → Email** | — | Verify SMTP or Supabase Auth email is configured |
| 5 | Backups enabled | **Database → Backups** | — | Verify automatic backups are scheduled |
| 6 | Storage buckets healthy | **Storage** | — | Verify `avatars`, `resumes`, `offer-letters`, `message-attachments`, `event-images` exist |
| 7 | Security advisor no unexpected warnings | **Advisors → Security** | — | Run advisor; verify no NEW warnings beyond known baseline |
| 8 | Performance advisor warnings are known | **Advisors → Performance** | — | Verify remaining `auth_rls_initplan` warnings match expected count (61) |
| 9 | Production anon key matches frontend | **Project Settings → API** | — | Verify `REACT_APP_SUPABASE_ANON_KEY` in Vercel matches dashboard |
| 10 | Service role key NOT exposed anywhere | **Project Settings → API** | — | Verify `SERVICE_ROLE_KEY` is NOT in any committed file |

---

## Summary Table

| Dashboard | Item | Status | Human Action Needed |
|-----------|------|--------|-------------------|
| Vercel | Add `REACT_APP_SENTRY_DSN` env var | **PENDING** | Add to dashboard |
| Vercel | Add optional Sentry config vars | **PENDING** | Add if desired |
| Vercel | Add Sentry source-map secrets | **PENDING** | Add if uploading source maps |
| Vercel | Enable Web Analytics | **PENDING** | Click enable in dashboard |
| Vercel | Enable Speed Insights | **PENDING** | Click enable in dashboard |
| Vercel | Verify build command | **PENDING** | Check settings |
| Vercel | Verify domain/SSL | **PENDING** | Check domains tab |
| Vercel | Re-deploy after env vars added | **PENDING** | Trigger manual deploy |
| Supabase | Verify auth redirect URLs | **PENDING** | Add production + preview URLs |
| Supabase | Verify email provider | **PENDING** | Check auth settings |
| Supabase | Verify backups | **PENDING** | Check database settings |
| Supabase | Verify storage buckets | **PENDING** | Check storage section |
| Supabase | Run security advisor | **PENDING** | Verify no new warnings |
| Supabase | Run performance advisor | **PENDING** | Verify known warnings only |

---

## Next Step

Proceed to **Phase 2 — Observability Activation Verification**.
