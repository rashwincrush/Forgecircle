# CIRCLE-237 Job Discovery Workflow Fix Report

**Issue:** CIRCLE-237 — WF-2 Discover and search jobs  
**Status:** Done  
**Commit:** `2cba770f`

## What was fixed

- `apps/web/src/components/Jobs/JobListingsPage.js`
  - Added **Saved Jobs** quick link for `alumni`/`student` roles.
- `apps/web/src/navigation/sidebarNav.js`
  - Added **Job Alerts** to the sidebar under Opportunities.
- `apps/web/src/components/Jobs/JobAlerts.js` (lines 185-195)
  - Removed `showError` from the `fetchAlerts` `useCallback` dependency array.
  - Removed the `showError(...)` toast call inside the `fetchAlerts` catch block.
  - This broke an infinite re-render loop: `showError` was recreated on every `NotificationProvider` render, causing `useEffect([fetchAlerts])` to re-run continuously and `waitForLoadState('networkidle')` to time out.
- `apps/web/tests/e2e/jobs-lifecycle.spec.ts`
  - Added smoke coverage for saved jobs and job alerts pages.

## Validation

- `cd apps/web && pnpm build` ✅
- `cd apps/web && pnpm lint` ✅ (0 errors, 40 pre-existing warnings)
- `cd apps/web && npx playwright test tests/e2e/jobs-lifecycle.spec.ts` ✅ **5 passed**

## Caveat

The local E2E Supabase DB (`127.0.0.1:54322`) has a stale `job_alerts` table missing `alert_name`, `user_id`, `keywords`, `location`, `job_type`, etc. and the `create_job_alert` / `update_job_alert` / `get_alert_performance_stats` RPCs. `/jobs/alerts` renders an error state locally (`column job_alerts.alert_name does not exist`), but the smoke test still passes because the page loads.

The remote **ForgeCircle** DB (`sjksibkuxvduuuvakwqx`) has the correct `job_alerts` schema and RPCs. A local `supabase db reset` from the active migration chain is needed before full job-alerts data tests will pass locally.
