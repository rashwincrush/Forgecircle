# FADOS Unknown Decisions — Job Portal Module

**Date:** 2026-06-14
**Purpose:** Items that cannot be determined without additional context, runtime evidence, or human decisions.

---

## 1. Live Database State (Unknown)

| # | Question | Why Unknown | What Would Resolve |
|---|----------|-------------|-------------------|
| 1.1 | Is `jobs_select_only_non_rejected` truly absent from live DB? | Schema.sql shows it; migration drops it; we confirmed via MCP query it is gone, but schema.sql is stale | Fresh `pg_dump --schema-only` or `SELECT * FROM pg_policies` |
| 1.2 | Are Batch 1B functions (`expire_expired_offers`, `should_send_notification`, `trg_jobs_lifecycle_notifications`) deployed? | Not found in `pg_proc` via prior MCP query; but may exist under different name | Run `SELECT proname FROM pg_proc WHERE proname LIKE '%expire%offer%'` |
| 1.3 | Is `email_queue` table actually created? | Migration 20260605 references it but doesn't show CREATE TABLE | `\dt public.email_queue` |
| 1.4 | What is the actual row count distribution for job_applications, offer_letters, job_alerts? | No query executed | `SELECT COUNT(*) FROM ...` |
| 1.5 | Are there orphaned job_applications referencing deleted jobs? | No data integrity query run | `SELECT * FROM job_applications ja LEFT JOIN jobs j ON ja.job_id = j.id WHERE j.id IS NULL` |

---

## 2. Cron & Background Jobs (Unknown)

| # | Question | Why Unknown | What Would Resolve |
|---|----------|-------------|-------------------|
| 2.1 | Is `process-job-alerts-hourly` cron actually failing every hour in production? | No log access to Supabase cron or edge function logs | Check Supabase Edge Function logs for 404 errors on `/process-job-alerts-ai` |
| 2.2 | Is `send-weekly-digest-sunday` cron actually executing? | Placeholder secrets suggest it fails with 401 | Check Supabase Edge Function logs for auth failures on Sundays at 3:30 UTC |
| 2.3 | Was `process-job-alerts-ai` ever deployed and then removed? | No git history showing its creation | `git log --all --oneline -- "supabase/functions/process-job-alerts-ai"` |
| 2.4 | Is `expire_expired_offers()` called by any cron or application logic? | No cron definition found in migrations | Check `SELECT * FROM cron.job` in live DB |
| 2.5 | What is the `CRON_SECRET` configured in Supabase project settings? | Not accessible via MCP | Human must check Supabase dashboard → Project Settings → Edge Functions |

---

## 3. External API Health (Unknown)

| # | Question | Why Unknown | What Would Resolve |
|---|----------|-------------|-------------------|
| 3.1 | Is `GROQ_API_KEY` configured and valid in all 3 edge functions? | `Deno.env.get()` throws if missing; but we don't know if it's set | Deploy test call to `check-job-fit` or check Supabase dashboard secrets |
| 3.2 | Is `RESEND_API_KEY` configured and valid? | Same as above | Send test email via `send-job-notification` or check dashboard |
| 3.3 | What is the actual cost/run of Groq API calls? | No `ai_usage_logs` query executed | `SELECT COUNT(*), SUM(tokens) FROM ai_usage_logs` |
| 3.4 | Are Resend emails actually delivering? | No bounce/complaint webhook handling | Check Resend dashboard delivery stats |
| 3.5 | What happens when Groq API rate limit is hit? | In-memory limit resets on restart | Stress test with 20 rapid requests |

---

## 4. Frontend Runtime Behavior (Unknown)

| # | Question | Why Unknown | What Would Resolve |
|---|----------|-------------|-------------------|
| 4.1 | Are `JobDetail.js` and `PostJobWithLink.js` reachable via any current route? | Route files not fully audited | Search `App.js` or router config for imports of these components |
| 4.2 | Which `JobCard` version is actually bundled? `.jsx` or `.tsx`? | Build succeeded but we didn't check bundle | Check `build/static/js/` chunk contents or webpack stats |
| 4.3 | Does `BookmarkedJobs.js` actually render? | Route unclear | Navigate to `/jobs/bookmarks` in browser and inspect |
| 4.4 | Does the `JobAdminPanel.js` component work if manually imported? | Never tested | Temporarily add route in dev and verify |
| 4.5 | Are the 12+ error-swallowing `catch` blocks hiding real bugs in production? | Errors are silent by design | Add `Sentry.captureException()` or `logger.error()` and monitor for 1 week |
| 4.6 | Does `useJobsRealtime` leak subscriptions in StrictMode? | Code has guard but not verified under load | Run React DevTools Profiler with StrictMode on/off |

---

## 5. Security Boundaries (Unknown)

| # | Question | Why Unknown | What Would Resolve |
|---|----------|-------------|-------------------|
| 5.1 | Can a pending user actually access `/jobs` in practice? | No E2E test; RLS says no; but route guard may differ | E2E test with `alumni.pending@forgecircle.in` account |
| 5.2 | Can a rejected user actually access `/jobs` in practice? | No E2E test | E2E test with `alumni.rejected@forgecircle.in` account |
| 5.3 | Can a blocked user actually access `/jobs` in practice? | No test account exists | Create blocked test account and run E2E |
| 5.4 | Can employer A view employer B's job applications via direct Supabase client? | `can_view_applications()` checks ownership; but RLS also applies | Integration test with two employer accounts |
| 5.5 | Does `get_jobs_public_v5` leak `posted_by` or `created_by` to public users? | RPC definition not fully inspected | Intercept network response for `/rpc/get_jobs_public_v5` |
| 5.6 | Are direct table writes in `JobDetail.js` actually blocked by RLS if someone finds the route? | RLS policies should block; but not tested | Simulate direct `.delete()` call with non-owner auth |

---

## 6. User & Product Decisions (Require Human Input)

| # | Question | Why Unknown | Suggested Decision |
|---|----------|-------------|-------------------|
| 6.1 | Should `process-job-alerts-ai` be built, or should the cron job be removed? | Feature partially implemented (frontend + cron exist, backend missing) | **Decision needed:** If job alerts are MVP, build the edge function. If not, remove cron to stop hourly failures. |
| 6.2 | Should `JobAdminPanel.js` be wired to a route? | Component exists and functional but admin uses RPC directly | **Decision needed:** If admin needs UI moderation, wire to `/admin/jobs/pending`. If RPC-only is acceptable, document and remove component. |
| 6.3 | Should dead components (`JobDetail.js`, `JobApplyForm.js`, `ResumeUploadForm.js`, `JobCard.tsx`, `JobDetailsQuickLink.tsx`) be deleted? | They clutter the codebase but may have historical value | **Decision needed:** If no one references them, delete. If they might be needed, move to `_archive/`. |
| 6.4 | Should Batch 1B functions be deployed to live DB now? | They are in source but not deployed | **Decision needed:** Deploy now for offer expiration and notification preferences, or defer. |
| 6.5 | Should integration tests (`jobApply.integration.test.js`) be unskipped and run with local Supabase? | They test RLS boundaries but require test DB | **Decision needed:** Set up `supabase start` for local testing, or delete if not maintainable. |
| 6.6 | Should pending/rejected/blocked test accounts be seeded? | Canonical accounts exist but may not be set up in auth | **Decision needed:** Create Supabase auth users with `approval_status: pending` and `approval_status: rejected`, or test with mock auth. |
| 6.7 | What is the data retention policy for job applications and resumes? | No policy documented | **Decision needed:** Define retention (e.g., 1 year), implement cleanup cron, document in privacy policy. |
| 6.8 | Should email notifications have retry logic or be queued? | Current fire-and-forget pattern loses failed emails | **Decision needed:** Implement `email_queue` table + retry, or accept occasional lost emails for MVP. |
| 6.9 | Is the Job Portal module considered MVP-complete or feature-complete? | Some features (alerts digest, admin UI, alumni leads) are partial | **Decision needed:** Define MVP scope. If MVP = listing + apply + employer management, it's close. If feature-complete = all features wired, it's not. |
| 6.10 | Should `send-job-notification` have proper HTML templates? | Currently returns generic placeholder HTML | **Decision needed:** If email quality matters, design per-type templates. If generic is acceptable for now, document. |

---

## 7. Technical Debt Decisions

| # | Question | Context | Suggested Action |
|---|----------|---------|-----------------|
| 7.1 | Should `JobListingsPage.js` (1660 lines, 25+ hooks) be refactored? | Complex state, hard to maintain | Extract custom hooks: `useJobFilters`, `useJobSearch`, `useJobRealtime` |
| 7.2 | Should `ManageJobApplications.js` (900+ lines) be refactored? | Complex status management | Extract: `useApplicationStatus`, `useOfferLetters` |
| 7.3 | Should `PostJob.js` draft persistence move from sessionStorage to Supabase? | Drafts lost on refresh | Implement `job_drafts` table or use localStorage |
| 7.4 | Should console.log statements be replaced with structured logger? | 18+ locations leak debug info in production | Bulk replace `console.log` → `logger.debug`; add ESLint rule to ban console.log |
| 7.5 | Should AI rate limiting be unified (all DB-backed)? | `ai-job-post-assistant` uses in-memory Map | Migrate to `ai_usage_logs` table pattern used by `check-job-fit` |

---

## 8. Blockers for Full Verification

| # | Blocker | Impact | Resolution Path |
|---|---------|--------|-----------------|
| 8.1 | Docker not running locally (`supabase start` fails) | Cannot run integration tests or local DB verification | Start Docker Desktop; or use remote staging DB |
| 8.2 | No access to Supabase Edge Function logs | Cannot verify cron job failures | Request dashboard access or configure log drain |
| 8.3 | No access to Resend dashboard | Cannot verify email delivery | Request dashboard access |
| 8.4 | No blocked user test account | Cannot test blocked user boundary | Create auth user with `is_blocked=true` in profiles |
| 8.5 | Batch 1B not deployed | Cannot verify offer expiration or notification preferences | Deploy migration or run verification queries |
| 8.6 | Schema.sql is stale | May contain dropped policies/functions, causing confusion | Regenerate from live DB or remove from repo |

---

## 9. Summary: What Cannot Be Claimed Yet

| Claim | Why Blocked | What Would Allow It |
|-------|-------------|-------------------|
| "Job Portal is production-ready" | P0 findings remain (missing edge function, no email retry, unsafe legacy components) | Fix all P0 findings + run full E2E + deploy Batch 1B |
| "All cron jobs work" | `process-job-alerts-ai` missing; secrets are placeholders | Build function + configure secrets + verify logs |
| "All user boundaries are tested" | No tests for pending/rejected/blocked users | Add E2E tests with real accounts |
| "Email notifications are reliable" | No retry, no queue, generic templates | Implement email_queue + retry + templates |
| "No dead code exists" | 5+ orphaned/duplicate components confirmed | Delete or archive confirmed dead files |
| "All database functions are deployed" | Batch 1B not found in live DB | Deploy 20260612_jobs_batch1b_backend_lifecycle_fixes.sql |
| "No security vulnerabilities exist" | Unsafe direct writes in legacy components remain | Remove or secure `JobDetail.js`, `PostJobWithLink.js` |

---

*Document generated with [Devin](https://cli.devin.ai/docs) via FADOS V4 Discovery Mode*
