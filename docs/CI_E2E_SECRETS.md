# CI E2E Secrets Guide

**Last updated:** 2026-06-09

This document explains which GitHub secrets are required for full E2E and performance testing, which tests are optional when secrets are missing, and how to configure them safely.

---

## Required Secrets for Full E2E Testing

The following secrets must be configured in your GitHub repository settings (Settings > Secrets and variables > Actions) for the E2E test workflows to run:

| Secret | Purpose | Used By |
|--------|---------|---------|
| `E2E_BASE_URL` | Base URL of the deployed app for Playwright to test against | `e2e-tests.yml`, `e2e-smoke-scheduled.yml`, `e2e-daily-tests.yml` |
| `E2E_SUPABASE_URL` | Supabase project URL for E2E tests | `e2e-tests.yml`, `e2e-smoke-scheduled.yml`, `e2e-daily-tests.yml` |
| `E2E_SUPABASE_ANON_KEY` | Supabase anon key for E2E authentication | `e2e-tests.yml`, `e2e-smoke-scheduled.yml`, `e2e-daily-tests.yml` |
| `E2E_SUPABASE_SERVICE_ROLE_KEY` | Service role key for test data setup/cleanup | `e2e-tests.yml`, `e2e-smoke-scheduled.yml`, `e2e-daily-tests.yml` |
| `E2E_STUDENT_EMAIL` | Test student account email | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_STUDENT_PASSWORD` | Test student account password | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_ALUMNI_EMAIL` | Test alumni account email | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_ALUMNI_PASSWORD` | Test alumni account password | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_EMPLOYER_EMAIL` | Test employer account email | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_EMPLOYER_PASSWORD` | Test employer account password | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_ADMIN_EMAIL` | Test admin account email | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_ADMIN_PASSWORD` | Test admin account password | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_SUPER_ADMIN_EMAIL` | Test super admin account email | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `E2E_SUPER_ADMIN_PASSWORD` | Test super admin account password | `e2e-tests.yml`, `e2e-smoke-scheduled.yml` |
| `DATABASE_URL` | PostgreSQL connection string for verification queries | `e2e-daily-tests.yml` |
| `BASE_URL` | Base URL for daily E2E tests | `e2e-daily-tests.yml` |

## Performance Test Secrets

| Secret | Purpose | Used By |
|--------|---------|---------|
| `SUPABASE_URL` | Supabase project URL for k6 RPC tests | `performance.yml` |
| `SUPABASE_ANON_KEY` | Supabase anon key for k6 authentication | `performance.yml` |

## Optional Slack Notification

| Secret | Purpose |
|--------|---------|
| `SLACK_WEBHOOK_URL` | Slack incoming webhook for daily test notifications |

---

## Tests That Are Optional When Secrets Are Missing

If any of the above secrets are not configured, the following tests are **gracefully skipped** rather than failing the workflow:

| Workflow | When Skipped | Behavior |
|----------|--------------|----------|
| `e2e-tests.yml` (PR) | Any E2E secret missing | Prints "E2E secrets not configured. Skipping optional E2E tests for this PR." Workflow succeeds. |
| `e2e-smoke-scheduled.yml` | Any E2E secret missing | Prints skip message. Workflow succeeds. |
| `e2e-daily-tests.yml` | Any daily secret missing | Prints skip message. Workflow succeeds. |
| `performance.yml` | `SUPABASE_URL` or `SUPABASE_ANON_KEY` missing | Prints skip message. All k6 jobs skipped. Workflow succeeds. |
| `performance.yml` compare-baseline | Baseline artifact not found | Skips comparison with warning. Does not fail PR. |

---

## Recommended Test Users

Create the following test accounts in your Supabase project for E2E testing:

| Role | Email Pattern | Permissions |
|------|---------------|-------------|
| Student | `e2e-student@yourdomain.com` | Basic student features |
| Alumni | `e2e-alumni@yourdomain.com` | Alumni features, mentorship |
| Employer | `e2e-employer@yourdomain.com` | Job posting, application review |
| Admin | `e2e-admin@yourdomain.com` | Admin dashboard, moderation |
| Super Admin | `e2e-superadmin@yourdomain.com` | Full system access |

**Important:** Use dedicated test accounts. Do not use production user credentials.

---

## How to Configure E2E_BASE_URL

1. Deploy your app to a staging environment (e.g., Vercel, Netlify, or Supabase hosting).
2. Copy the deployment URL (e.g., `https://staging.forgecircle.in`).
3. In GitHub repository settings, add `E2E_BASE_URL` with this value.

For PR previews, you can use Vercel/Netlify preview URLs by dynamically extracting them in the workflow. This is not implemented yet — contributions welcome.

---

## Security Warnings

- **Never commit credentials or `.env` files to git.** The `.gitignore` already excludes `.env`, `.env.local`, and `.env.*` (except `.env.example`).
- **Use GitHub Secrets only.** Do not hardcode credentials in workflow files.
- **Rotate test passwords regularly.** Treat E2E test accounts as you would production accounts.
- **Do not use production data for E2E tests.** The daily tests seed a "golden dataset" and clean it up afterward.
- **Scope service role keys carefully.** The `E2E_SUPABASE_SERVICE_ROLE_KEY` should have access only to test environments.

---

## Troubleshooting

### "E2E secrets not configured" message
This is expected if secrets are not set. The workflow will succeed but skip tests. Configure the secrets above to enable E2E testing.

### "Resource not accessible by integration" (baseline comparison)
This happens when a PR from a fork tries to download artifacts from the main branch. The compare-baseline job now uses `continue-on-error: true` and skips gracefully.

### k6 tests fail with 100% errors
This happens when `SUPABASE_URL` is set to the placeholder `https://your-project.supabase.co`. Configure the real `SUPABASE_URL` and `SUPABASE_ANON_KEY` secrets.

---

*Generated by FADOS V4 CI Fix — 2026-06-09*
