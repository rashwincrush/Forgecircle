# Events + Groups Staging Deployment and 48-Hour Monitoring Plan

**Date:** 2026-06-13
**Repo:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Branch:** `12th-june`
**Mode:** STAGING DEPLOYMENT PREP + MONITORING ONLY — NO NEW FEATURE WORK
**Executor:** FADOS V4 Council (@FounderCEO @DebugDeep @SecurityAudit @DatabaseRLS @QAEngineer @RegressionTester @ReleaseManager @DocumentationOS)

---

## 1. Executive Summary

**Verdict: `EVENTS_GROUPS_READY_FOR_STAGING_DEPLOYMENT`**

All pre-deployment checks passed:
- **Repo:** Canonical, clean, no secrets touched
- **Build:** Exit code 0, zero new errors
- **E2E:** 30/30 tests passed (4.0m total)
- **Migrations:** 3 new RPCs verified — SECURITY DEFINER, search_path, role guards, audit logging
- **UAT:** 19 founder UAT scenarios + 11 regression tests all green
- **Accepted risks:** Documented and do not block deployment

**Action required:** Founder confirmation to proceed with staging deployment.

---

## 2. Repo Safety

| Check | Result |
|-------|--------|
| Path contains `/Backup/` | **No** — canonical repo confirmed |
| Branch | `12th-june` |
| Commits verified | `2765d3b` (Batch 4), `5a6370c` (Final Regression), `a14fefa` (Founder UAT) |
| Tracked deletions | None (unexpected) |
| Secrets/env files modified | None |
| FADOS/rules/prompts/AGENTS.md modified | None |
| Unrelated staged files | None |

**Hard stop passed.**

---

## 3. Final UAT Summary

| Gate | Tests | Passed | Failed | Time |
|------|-------|--------|--------|------|
| Founder UAT (`events-groups-founder-uat.spec.ts`) | 19 | **19** | **0** | 2.6m |
| Groups Lifecycle E2E | 5 | **5** | **0** | ~31s |
| Groups Posts/Comments E2E | 2 | **2** | **0** | ~21s |
| Events RSVP/Feedback E2E | 4 | **4** | **0** | ~31s |
| **Total** | **30** | **30** | **0** | **4.0m** |

**Key UAT Results:**
- Admin can access `/events`, `/events/new`, `/admin/events/moderation`
- Alumni can access `/events`, `/groups`, event/group detail pages
- Group detail shows 5 tabs (Posts, Members, Announcements, Polls, Resources, Campaigns)
- No `window.confirm()` or `alert()` dialogs in Events/Groups UI
- Alumni Giving boundary intact: `/alumni-giving` loads, no duplicate payment forms

---

## 4. Migration Inventory

### New Migrations Added During Batches 1–4

| # | Migration File | RPC/Function | Batch | Status |
|---|----------------|--------------|-------|--------|
| 1 | `20260613_admin_approve_reject_event_rpc.sql` | `admin_approve_event(p_event_id uuid)` | Batch 3 | **Ready** |
| 2 | `20260613_admin_approve_reject_event_rpc.sql` | `admin_reject_event(p_event_id uuid, p_reason text)` | Batch 3 | **Ready** |
| 3 | `20260613_delete_event_safe_rpc.sql` | `delete_event_safe(p_event_id uuid)` | Batch 4 | **Ready** |

### Pre-Existing Migration (Relevant Context)

| Migration File | RPC/Function | Status |
|----------------|--------------|--------|
| `20241208_admin_delete_event.sql` | `admin_delete_event(p_event_id uuid)` | **Already deployed** — super_admin only |

### Migration Verification Checklist

#### `admin_approve_event`
- [x] `SECURITY DEFINER` declared
- [x] `SET search_path TO public, pg_temp`
- [x] `auth.uid()` authentication check
- [x] Role guard: `admin` or `super_admin` only
- [x] State validation: event exists, not already approved
- [x] Audit log: inserts into `public.admin_actions`
- [x] `GRANT EXECUTE TO authenticated`
- [x] Idempotent: `CREATE OR REPLACE FUNCTION`

#### `admin_reject_event`
- [x] `SECURITY DEFINER` declared
- [x] `SET search_path TO public, pg_temp`
- [x] `auth.uid()` authentication check
- [x] Role guard: `admin` or `super_admin` only
- [x] State validation: event exists, not already rejected
- [x] Audit log: inserts into `public.admin_actions` with rejection_reason
- [x] `GRANT EXECUTE TO authenticated`
- [x] Idempotent: `CREATE OR REPLACE FUNCTION`

#### `delete_event_safe`
- [x] `SECURITY DEFINER` declared
- [x] `SET search_path TO public, pg_temp`
- [x] `auth.uid()` authentication check
- [x] Role guard: `admin`, `super_admin`, **or event organizer**
- [x] State validation: event exists
- [x] Cascade: explicit deletion of `event_rsvps`, `event_attendees`, `event_groups`, `event_feedback`, `event_comments`, `event_payment_records`, `event_payment_settings`
- [x] Audit log: inserts into `public.admin_actions` with organizer_id and deleted_by_role
- [x] `GRANT EXECUTE TO authenticated`
- [x] Idempotent: `CREATE OR REPLACE FUNCTION`

### Staging Migration Application Plan

```bash
# Apply migrations in order
supabase db push --project-ref <STAGING_PROJECT_REF>
# Or manually via SQL Editor:
# 1. Run 20260613_admin_approve_reject_event_rpc.sql
# 2. Run 20260613_delete_event_safe_rpc.sql
```

### Rollback Strategy

Each migration uses `CREATE OR REPLACE FUNCTION`, so rollback is:
```sql
-- Rollback: drop new functions (restores previous state if backup exists)
DROP FUNCTION IF EXISTS public.admin_approve_event(uuid);
DROP FUNCTION IF EXISTS public.admin_reject_event(uuid, text);
DROP FUNCTION IF EXISTS public.delete_event_safe(uuid);
```

**Note:** If `admin_delete_event` existed before, dropping `delete_event_safe` means EventDetail.js delete will fail until reverted to direct write or `admin_delete_event` is updated. Rollback frontend first, then database.

### Verification Queries (Post-Migration)

```sql
-- Verify functions exist with correct signatures
SELECT proname, proargtypes, prosecdef
FROM pg_proc
WHERE proname IN (admin_approve_event, admin_reject_event, delete_event_safe);

-- Verify grants
SELECT grantee, privilege_type
FROM information_schema.routine_privileges
WHERE routine_name IN (admin_approve_event, admin_reject_event, delete_event_safe);

-- Verify admin_actions table has entries after test operations
SELECT * FROM public.admin_actions
WHERE action_type IN (approve_event, reject_event, delete_event)
ORDER BY created_at DESC
LIMIT 10;
```

---

## 5. Staging Environment Readiness

### Required Staging Configuration

| Requirement | Status | Notes |
|-------------|--------|-------|
| Staging Supabase project identified | **Needs founder confirmation** | Verify project ref is staging, not production |
| Production project NOT targeted | **Needs founder confirmation** | Double-check `SUPABASE_PROJECT_REF` |
| Staging database backup exists | **Recommended** | Snapshot before migration application |
| Staging feature flags known | **Needs verification** | `events_enabled`, `groups_enabled`, `alumni_giving_enabled` |
| Staging admin/super_admin account | **Required** | For smoke testing admin routes |
| Staging approved alumni test user | **Required** | For smoke testing alumni routes |
| Staging test event data | **Recommended** | At least 1 pending event for moderation testing |
| Staging test group data | **Recommended** | At least 1 group for management testing |

### Staging vs Production Safety Check

**Before applying ANY migration:**
1. Confirm `SUPABASE_PROJECT_REF` in `.env` or `supabase/config.toml` points to staging
2. Confirm `NEXT_PUBLIC_SUPABASE_URL` or equivalent uses staging URL
3. Run `supabase status` and verify project name contains "staging" or equivalent
4. If unsure, STOP and ask founder for staging project reference

### Feature Flags for Staging

| Flag | Expected State | Verification |
|------|----------------|--------------|
| `events_enabled` | `true` | Events routes should be active |
| `groups_enabled` | `true` | Groups routes should be active |
| `alumni_giving_enabled` | `true` (for boundary testing) | Alumni Giving hub should be active |

---

## 6. Pre-Deploy Build and E2E Result

### Build Result

```
npm --prefix frontend run build
```

| Metric | Result |
|--------|--------|
| Exit code | **0** |
| Build status | **Success** |
| Errors | **0** |
| Warnings | Pre-existing lint warnings in unrelated files |
| Bundle size | 835.91 kB gzipped (main) |

### E2E Result (Combined Suite)

```
cd frontend && npx playwright test \
  tests/e2e/events-groups-founder-uat.spec.ts \
  tests/e2e/groups-lifecycle.spec.ts \
  tests/e2e/groups-posts-comments.spec.ts \
  tests/e2e/events-rsvp-feedback.spec.ts \
  --reporter=list
```

| Suite | Tests | Passed | Failed | Time |
|-------|-------|--------|--------|------|
| Founder UAT | 19 | **19** | **0** | ~2.6m |
| Groups Lifecycle | 5 | **5** | **0** | ~31s |
| Groups Posts/Comments | 2 | **2** | **0** | ~21s |
| Events RSVP/Feedback | 4 | **4** | **0** | ~31s |
| **Total** | **30** | **30** | **0** | **4.0m** |

**No product regressions detected.**

---

## 7. Staging Deployment Checklist

**Status:** Prepared, awaiting founder approval.

### Pre-Deployment
- [ ] Founder confirms: "Proceed with staging deployment"
- [ ] Confirm staging Supabase project reference
- [ ] Confirm staging Vercel/project target
- [ ] Verify staging database backup exists
- [ ] Verify no production environment variables are active
- [ ] Verify `12th-june` branch is clean and committed

### Database Deployment
- [ ] Apply `20260613_admin_approve_reject_event_rpc.sql` to staging
- [ ] Apply `20260613_delete_event_safe_rpc.sql` to staging
- [ ] Run verification queries (see Section 4)
- [ ] Confirm `admin_actions` table receives audit entries

### Frontend Deployment
- [ ] Build frontend (`npm run build`)
- [ ] Deploy build to staging Vercel/project
- [ ] Verify environment variables point to staging Supabase
- [ ] Verify feature flags are correct for staging

### Post-Deployment Verification
- [ ] Staging URL loads without 500 errors
- [ ] Login page renders
- [ ] Admin login succeeds
- [ ] Alumni login succeeds

---

## 8. Post-Staging Smoke Test Checklist

### Admin Smoke Tests

| # | Page/Action | Expected Result | Pass/Fail |
|---|-------------|-----------------|-----------|
| 1 | Navigate to `/events` | Events list renders without crash | |
| 2 | Navigate to `/events/new` | Create event form renders (admin-only) | |
| 3 | Navigate to `/admin/events/moderation` | Moderation panel loads, pending events visible | |
| 4 | Approve a pending event | Event status changes to approved, audit log created | |
| 5 | Reject a pending event with reason | Event status changes to rejected, reason saved | |
| 6 | Delete an event | Event deleted, cascade cleanup, audit log created | |
| 7 | Navigate to `/groups` | Groups list renders | |
| 8 | Navigate to `/admin/groups` | Admin groups panel loads | |
| 9 | Approve a pending group | Group approved, audit log created | |
| 10 | Archive a group | Group archived, audit log created | |
| 11 | Navigate to `/groups/:id/manage` | Group management page loads | |
| 12 | Navigate to `/admin/campaigns` | Campaign review queue loads | |
| 13 | Navigate to `/alumni-giving` | Alumni Giving hub loads (admin view) | |
| 14 | Navigate to `/admin/alumni-giving` | Admin verification queue loads | |

### Approved Alumni Smoke Tests

| # | Page/Action | Expected Result | Pass/Fail |
|---|-------------|-----------------|-----------|
| 1 | Navigate to `/events` | Events list renders | |
| 2 | Open event detail | Event detail loads, no 404 | |
| 3 | RSVP to an event | RSVP succeeds (if allowed) | |
| 4 | Cancel RSVP | RSVP cancelled | |
| 5 | Navigate to `/groups` | Groups list renders | |
| 6 | Open group detail | Group detail loads with tabs | |
| 7 | Join a public group | Join succeeds or request sent | |
| 8 | Create a group | Group created, pending approval | |
| 9 | Navigate to `/alumni-giving` | Alumni Giving hub loads | |
| 10 | Open linked event | Shows Alumni Giving widget, not legacy form | |
| 11 | Open linked group campaign | Routes to `/alumni-giving/:itemId` | |

### Alumni Giving Boundary Tests

| # | Scenario | Expected Result | Pass/Fail |
|---|----------|-----------------|-----------|
| 1 | Linked event with hub item | Shows `LinkedGivingWidget`, hides legacy payment | |
| 2 | Unlinked paid event | Shows legacy payment form as fallback | |
| 3 | Linked group campaign | CTA routes to `/alumni-giving/:itemId` | |
| 4 | Legacy campaign queue | Shows redirect banner to `/admin/alumni-giving/verification` | |
| 5 | No duplicate forms | Only one payment/contribution UI visible at a time | |

---

## 9. 48-Hour Monitoring Plan

### Monitoring Scope

Monitor the following for 48 hours after staging deployment:

| Category | What to Monitor | Tool/Method |
|----------|-----------------|-------------|
| Frontend errors | JavaScript console errors, 500 pages | Vercel logs, browser console |
| RPC errors | Failed `admin_approve_event`, `admin_reject_event`, `delete_event_safe` calls | Supabase logs, edge function logs |
| RLS errors | Permission denied on `events`, `groups` tables | Supabase logs |
| Auth errors | Failed logins, unauthorized access attempts | Supabase Auth logs |
| Alumni Giving boundary | Unexpected legacy payment forms, duplicate UIs | Manual spot checks |
| Audit logs | `admin_actions` entries for event/group mutations | Supabase SQL queries |
| User reports | Any manual bug reports from staging testers | Slack/email/feedback channel |

### Hourly Monitoring Checklist (First 24 Hours)

| Hour | Action | Owner |
|------|--------|-------|
| 0–1 | Deploy + run smoke tests (Section 8) | DevOps |
| 1–2 | Verify audit logs populated after smoke tests | QA |
| 2–4 | Monitor Supabase logs for RPC/RLS errors | DevOps |
| 4–8 | Monitor Vercel error rates | DevOps |
| 8–12 | Alumni Giving boundary spot check | QA |
| 12–24 | Full regression E2E run against staging | QA |

### Daily Monitoring Checklist (Hours 24–48)

| Day | Action | Owner |
|-----|--------|-------|
| Day 2 AM | Review overnight error logs | DevOps |
| Day 2 PM | Run admin + alumni smoke tests | QA |
| Day 2 PM | Review `admin_actions` audit log volume | Security |
| Hour 48 | Final go/no-go decision | Founder |

### Error Log Query (Supabase SQL)

```sql
-- Check for permission denied errors in last 24h
SELECT 
  timestamp,
  event_message,
  metadata->>user_id as user_id,
  metadata->>method as method,
  metadata->>path as path
FROM supabase_logs.http_logs
WHERE status_code >= 400
  AND timestamp > now() - interval 24
