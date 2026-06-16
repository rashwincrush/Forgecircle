# P3 04 — Load and Performance Test Plan

**Date:** 2026-06-07
**Phase:** 3.4
**Status:** PLAN ONLY — No approval to run production load tests

---

## Existing Test Infrastructure

| Tool | What Exists | Location |
|------|------------|----------|
| **k6** | Smoke, load, stress, spike, soak, RPC, job-application, high-concurrency-login tests | `k6/*.js` |
| **Playwright** | 40+ E2E specs covering auth, jobs, events, groups, messaging, mentorship, admin | `frontend/tests/e2e/*.spec.ts` |
| **GitHub Actions** | `performance.yml` — nightly smoke + load + stress + RPC tests | `.github/workflows/performance.yml` |
| **Cypress** | Disconnect flow test | `frontend/cypress/e2e/` |

---

## Critical Flows to Validate

| # | Flow | Why It Matters | Existing Test |
|---|------|-------------|---------------|
| 1 | Public directory browse/search | High-traffic, unauthenticated | k6 `smoke-test.js` (health check) |
| 2 | Public jobs browse/search | High-traffic, unauthenticated | k6 `load-test.js` (jobs fetch) |
| 3 | Login | Entry point for all users | k6 `high-concurrency-login-test.js` |
| 4 | Profile load | Core user experience | Playwright `profile.spec.ts` |
| 5 | Job application | Key alumni-student flow | k6 `job-application-flow.js` |
| 6 | Employer application dashboard | Revenue-critical | Playwright `jobs-employer.spec.ts` |
| 7 | Event RSVP | Engagement metric | Playwright `event_lifecycle.spec.ts` |
| 8 | Group feed | Community engagement | Playwright `group_lifecycle.spec.ts` |
| 9 | Messaging thread load/send | High-frequency, realtime | Playwright `messaging.spec.ts` |
| 10 | Admin pending approvals | Admin bottleneck | Playwright `admin.spec.ts` |

---

## Test Environment Strategy

| Environment | Allowed Tests | Why |
|-------------|---------------|-----|
| **Production** | Smoke only (1 VU, 1 min) | Avoid impacting real users; verify uptime |
| **Staging/Preview** | Smoke, load, stress | Vercel preview deployments; safe for heavier tests |
| **Local** | All tests | Full control; use for script validation |

---

## k6 Test Scripts Inventory

| Script | Type | Duration | VUs | Purpose |
|--------|------|----------|-----|---------|
| `smoke-test.js` | Smoke | 1 min | 1 | Verify API reachable, basic functionality |
| `load-test.js` | Load | 25 min | 50–100 | Simulate normal production traffic |
| `stress-test.js` | Stress | Variable | 100–500 | Find breaking point |
| `spike-test.js` | Spike | Variable | Sudden burst | Test recovery from traffic spikes |
| `soak-test.js` | Soak | 1–2 hours | 50 | Test for memory leaks, degradation |
| `rpc-functions-test.js` | RPC | Variable | Variable | Test Supabase RPC function performance |
| `job-application-flow.js` | Flow | Variable | Variable | End-to-end job application simulation |
| `high-concurrency-login-test.js` | Auth | Variable | Variable | Login under load |

---

## Supabase Limits to Respect

| Limit | Value | Risk |
|-------|-------|------|
| Free tier concurrent connections | ~200 | High-concurrency tests may hit this |
| Free tier requests/minute | ~5000 | Load tests need to stay below |
| Free tier bandwidth | ~2 GB/month | Soak tests may consume bandwidth |
| Auth rate limit | 30 requests / 5 min / IP | Login tests need IP rotation or throttling |

**Mitigation:** Use staging database for load/stress tests; keep production smoke tests minimal.

---

## Recommended Execution Order

1. **Smoke test** — Run first on any environment to verify basic connectivity
2. **Playwright E2E** — Run against preview deployment for functional coverage
3. **k6 load test** — Run against staging/preview only, not production
4. **k6 stress test** — Run against staging only, manual approval required

---

## Metrics to Track

| Metric | Target | Tool |
|--------|--------|------|
| p95 HTTP latency | < 500 ms | k6 |
| p99 HTTP latency | < 1000 ms | k6 |
| Error rate | < 5% | k6 |
| Login success rate | > 95% | k6 / Playwright |
| Job fetch time (p95) | < 300 ms | k6 |
| Application submit time (p95) | < 1000 ms | k6 |
| Playwright test pass rate | 100% | Playwright |
| DB RLS initplan warnings | 0 new | Supabase advisor |

---

## Safety Rules

- **Do not run stress tests against production without explicit human approval**
- **Use test accounts only** — never mutate real user data
- **Respect rate limits** — especially auth endpoints
- **Clean up test data** — after each test run if possible
- **Monitor Supabase dashboard** — during tests to catch resource exhaustion

---

## Current Status

| Check | Result |
|-------|--------|
| k6 installed | Yes — scripts present |
| Playwright installed | Yes — `@playwright/test` in devDependencies |
| GitHub Actions workflow | Yes — `performance.yml` exists |
| E2E test accounts configured | Yes — `.env.e2e` and `.env.e2e.example` present |
| Test data seed scripts | Yes — `frontend/tests/seed/` |
| Production smoke test approval | **NOT obtained** |
| Staging environment confirmed | **NOT verified** |

---

## Decision

**Status:** `P3_4_PLAN_ONLY_NO_APPROVAL_TO_RUN`

Load test scripts and infrastructure are ready. Smoke tests can be run safely. Load and stress tests require:
1. Confirmation of a staging/preview environment separate from production
2. Human approval to run against any live database
3. Monitoring of Supabase resource usage during test execution

**Do not run k6 load/stress tests against production without explicit human approval.**
