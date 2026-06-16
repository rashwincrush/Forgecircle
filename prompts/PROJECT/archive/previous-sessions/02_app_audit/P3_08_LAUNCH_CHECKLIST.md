# P3 08 — Launch Checklist

**Date:** 2026-06-07
**Phase:** 3.8
**Status:** IN PROGRESS

---

## Infrastructure

| # | Item | Status | Evidence | Notes |
|---|------|--------|----------|-------|
| 1 | Vercel project confirmed | — | `vercel.json` exists in root and frontend | Manual: verify project is linked in Vercel dashboard |
| 2 | Supabase project confirmed | — | `gvbtfolcizkzihforqte.supabase.co` | Manual: verify project is active |
| 3 | Domain configured | — | `BASE_URL` references `https://circle.forgeash.in` | Manual: verify DNS and SSL |
| 4 | SSL active | — | Vercel handles SSL automatically | Manual: verify HTTPS redirect |
| 5 | Build command confirmed | PASS | `CI=false react-scripts build` | Verified in `frontend/package.json` |
| 6 | Output directory confirmed | PASS | `frontend/build` | Verified in root `vercel.json` |
| 7 | Env vars configured | PARTIAL | `REACT_APP_SUPABASE_URL` and `REACT_APP_SUPABASE_ANON_KEY` in `vercel.json` | Manual: add Sentry vars when DSN ready |
| 8 | Redirect URLs configured | — | Supabase Auth redirect URLs | Manual: verify in Supabase dashboard |
| 9 | CORS/origin assumptions reviewed | — | Supabase CORS settings | Manual: verify allowed origins |
| 10 | Backups reviewed | — | Supabase automatic backups | Manual: verify backup schedule |
| 11 | Rollback route documented | — | P2 certified tag exists | `forgecircle-p2-certified-2026-06-07` |

---

## Security

| # | Item | Status | Evidence | Notes |
|---|------|--------|----------|-------|
| 1 | Anon-executable SECURITY DEFINER functions documented | PASS | 21 functions | Verified via SQL; unchanged throughout P3 |
| 2 | No admin/write anon function exposed | PASS | All 21 are read-only or internal helpers | Verified via SQL |
| 3 | Public bucket listing remains 0 | PASS | 0 warnings | Verified in P3 baseline |
| 4 | Mutable search_path remains 0 | PASS | 0 warnings | Verified in P3 baseline |
| 5 | Internal tables secured | PASS | RLS enabled on all user-facing tables | Verified in P0/P1 |
| 6 | Rate limits reviewed | PASS | `registration_rate_limits`, `group_rate_limits`, `user_rate_limits`, `email_rate_limits` | P3.6 review complete |
| 7 | Admin/super_admin accounts secured | PASS | Admin impersonation sessions table exists | P0 hardening complete |
| 8 | No real secrets committed | PASS | `.gitignore` blocks `.env`; no SENTRY_AUTH_TOKEN | Verified |
| 9 | Source maps not publicly exposed | PARTIAL | CRA generates `.map` files; upload script prepared | Manual: run `npm run sentry:sourcemaps:upload` post-build |

---

## Observability

| # | Item | Status | Evidence | Notes |
|---|------|--------|----------|-------|
| 1 | Vercel Analytics status | READY | `@vercel/analytics/react` installed and mounted | Manual: enable in Vercel dashboard |
| 2 | Speed Insights status | READY | `@vercel/speed-insights/react` installed and mounted | Manual: enable in Vercel dashboard |
| 3 | Sentry status | READY | `sentry.js` fixed for CRA; `.env.sentry.example` created | Manual: add `REACT_APP_SENTRY_DSN` to Vercel |
| 4 | Source map upload status | READY | Guard script created; optional npm scripts added | Manual: add secrets and run upload in CI |
| 5 | Uptime monitoring recommendation | — | Not configured | Recommend: UptimeRobot or Pingdom free tier |
| 6 | Supabase advisor review cadence | — | Not configured | Recommend: weekly advisor check |

---

## Product/Demo

| # | Item | Status | Evidence | Notes |
|---|------|--------|----------|-------|
| 1 | Admin demo account | — | E2E admin credentials in `.env.e2e.example` | Manual: ensure account is active and unblocked |
| 2 | Super_admin demo account | — | E2E superadmin credentials in `.env.e2e.example` | Manual: ensure account is active |
| 3 | Student demo account | — | E2E student credentials in `.env.e2e.example` | Manual: ensure account is active |
| 4 | Alumni demo account | — | E2E alumni credentials in `.env.e2e.example` | Manual: ensure account is active |
| 5 | Employer demo account | — | E2E employer credentials in `.env.e2e.example` | Manual: ensure account is active |
| 6 | Mentor demo path | — | Mentorship lifecycle E2E tests exist | Manual: verify mentor registration flow |
| 7 | Scripted demo flow | — | `sales-demo-smoke.spec.ts` exists | Manual: run and verify |
| 8 | Known limitations list | — | Documented in P3 results | Manual: compile into single page |
| 9 | Honest claim sheet | — | Not created | Manual: create "What ForgeCircle does / does not do" doc |

---

## Data

| # | Item | Status | Evidence | Notes |
|---|------|--------|----------|-------|
| 1 | Demo data classified | PASS | E2E test data identified (E2E-prefixed companies) | P3.5 review complete |
| 2 | Test accounts classified | PASS | E2E accounts in `.env.e2e.example` | Manual: ensure they are tagged |
| 3 | Historical jobs reviewed | PASS | 8 active jobs with applications, 12 draft/closed with withdrawn apps | P3.5 review complete |
| 4 | Single-admin groups reviewed | PASS | 0 groups with single admin | P3.5 review complete |
| 5 | Seed data cleanup decision | — | Not decided | Manual: decide whether to delete E2E data before demo |
| 6 | Backup before launch | — | Supabase automatic backups | Manual: trigger manual backup before launch |

---

## Rollback

| # | Item | Status | Evidence | Notes |
|---|------|--------|----------|-------|
| 1 | P2 certified tag available | PASS | `forgecircle-p2-certified-2026-06-07` → `f056a1d` | Verified |
| 2 | P3 start tag available | PASS | `forgecircle-p3-start-2026-06-07` → `245ec55` | Verified |
| 3 | P3 commits listed | PASS | See commit log | Documented in results |
| 4 | DB rollback files available | PASS | Rollback migrations for all P3 batches | `*_rollback.sql` files exist |
| 5 | Vercel rollback target known | — | Previous production deployment | Manual: note deployment ID in Vercel |
| 6 | Emergency rollback steps documented | — | Not documented | Manual: add to runbook |

---

## Final Checklist Summary

| Section | Pass | Partial | Not Checked |
|---------|------|---------|-------------|
| Infrastructure | 3 | 3 | 5 |
| Security | 8 | 1 | 0 |
| Observability | 3 | 0 | 3 |
| Product/Demo | 0 | 0 | 9 |
| Data | 4 | 0 | 2 |
| Rollback | 4 | 0 | 2 |
| **Total** | **22** | **4** | **21** |

---

## Allowed Final Statuses

- [ ] `READY_FOR_PRIVATE_DEMO`
- [ ] `READY_FOR_SOFT_LAUNCH`
- [ ] `READY_FOR_PUBLIC_SALES_DEMO`
- [ ] `NOT_READY_ENV_VARS_MISSING`
- [ ] `NOT_READY_SECURITY_REGRESSION`
- [ ] `NOT_READY_BUILD_FAILURE`

**Current Assessment:** `NOT_READY_ENV_VARS_MISSING` — Sentry DSN not yet configured; Vercel Analytics/Speed Insights not yet dashboard-enabled; demo accounts and runbook need manual setup.

---

## Next Step

Proceed to **Final P3 Closeout**.
