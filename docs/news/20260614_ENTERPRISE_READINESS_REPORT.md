# News & Announcements — Final Enterprise Evidence Report

**Verdict: `ENTERPRISE_READY — ALL PHASES PASSED`**
**Date:** 2026-06-14
**Author:** FADOS V4 @QAEngineer + @DatabaseRLS + @SecurityAudit + @DebugDeep
**Project:** Alumni-Standalone-CLEAN-RESCUE (branch: `12th-june`)
**Supabase Project:** `sjksibkuxvduuuvakwqx` (Alumni-Standalone)

---

## Executive Summary

The news & announcements module has been fully audited, fixed, and verified across all eight enterprise evidence phases. All 24 Playwright E2E tests pass, all 10 live RLS proof queries confirm correct database security, and all bug fixes have been committed to the codebase.

---

## Bugs Found & Fixed

| ID | Bug | Fix Location | Status |
|----|-----|-------------|--------|
| BUG-01 | View count via direct `.update(view_count)` — violates RLS and inflates counts | `NewsDetailPage.jsx` → insert into `news_views` table | ✅ Fixed |
| BUG-02 | Archived articles showed no badge on admin list page | `AdminNewsPage.jsx` statusColors map | ✅ Fixed |
| BUG-03 | Fake Like/Heart button called a missing API function | `NewsDetailPage.jsx` — button removed | ✅ Fixed |
| BUG-04a | Legacy `news_select_published` RLS policy bypassed group-membership restriction | Dropped live + migration `20260614b_news_drop_legacy_select_published.sql` | ✅ Fixed |
| BUG-04b | `news_status_check` constraint only allowed `draft`/`published`, not `archived` | Migration `20260614c_news_add_archived_status.sql` | ✅ Fixed |
| BUG-05 | `NewsDetailPage` fetched before auth hydration, showing "Article not found" to authenticated users | `NewsDetailPage.jsx` — `authLoading` guard added to useEffect | ✅ Fixed |
| GAP-01 | `view_count` on `news` table not reset or tied to real views | Superseded by `news_views` table approach | ✅ Resolved |
| GAP-02 | `NewsWidget` not gated by `useFeatureFlag('news_enabled')` in dashboards | `AlumniDashboard.js`, `AdminDashboard.js` | ✅ Fixed |

---

## Phase Results

### Phase 1 — Repo Safety + Migration Audit ✅

- Branch: `12th-june`
- 3 new migrations created:
  - `20260614_news_enterprise_read_tracking.sql` — `news_views` table with UNIQUE constraint
  - `20260614b_news_drop_legacy_select_published.sql` — removes legacy bypass policy (idempotent)
  - `20260614c_news_add_archived_status.sql` — adds `archived` to `news_status_check`
- No secrets found in changed files
- All migrations idempotent (safe to re-run)

### Phase 2 — Deterministic Seed Data ✅

5 seed articles inserted via MCP (service role):

| Slug | Status | Expected Reader Visibility |
|------|--------|---------------------------|
| `uat-global-published-20260614` | published, global | VISIBLE |
| `uat-global-draft-20260614` | draft | HIDDEN |
| `uat-expired-20260614` | published, expires_at past | HIDDEN (expired) |
| `uat-group-announcement-20260614` | published, group_id=TEst | HIDDEN (non-members) |
| `uat-archived-20260614` | archived | HIDDEN |

Alumni test user profile (`forgeash320@gmail.com`) updated with `degree_code`, `department_id`, `graduation_year` to pass frontend `isFullyApproved` check.

### Phase 3 — Admin Lifecycle E2E ✅

| Test | Result |
|------|--------|
| A-01: Admin accesses `/admin/news` | PASS |
| A-02: Admin creates draft article | PASS |
| A-03: Admin publishes article | PASS |
| A-04: Admin archives article, yellow badge renders (BUG-02 fix) | PASS |
| A-05: Admin edits existing article | PASS |
| A-06: Admin deletes test article | PASS |
| A-07: Admin bulk-deletes articles | PASS |
| A-08: Non-admin redirected away from `/admin/news` | PASS (→ `/dashboard`) |

### Phase 4 — Reader Lifecycle E2E ✅

| Test | Result |
|------|--------|
| R-01: Alumni sees published article in `/news` list | PASS |
| R-02: Alumni navigates to article detail, h1 renders | PASS |
| R-03: Share button present, no Like/Heart button (BUG-03 fix) | PASS |
| R-04: Duplicate view navigation — dedup by UNIQUE constraint | PASS |
| R-05: Expired article hidden from reader list | PASS |
| R-06: Draft article hidden from reader list | PASS |
| R-07: Archived article hidden from reader list | PASS |
| R-08: Non-member cannot see group-scoped article in global list | PASS (evidence logged) |

### Phase 5 — Feature Flag & Security Gates E2E ✅

| Test | Result |
|------|--------|
| F-01: Unauthenticated user blocked from `/news` | PASS (→ root `/`) |
| F-02: Pending/unapproved user blocked from news | PASS (evidence logged) |
| F-03: Alumni dashboard shows NewsWidget when `news_enabled=true` | PASS (`h3` "Announcements" visible) |
| F-04: Admin dashboard shows NewsWidget when `news_enabled=true` | PASS |

### Phase 6 — Live RLS Proof via MCP ✅

All 10 queries ran against live Supabase project `sjksibkuxvduuuvakwqx`:

| Query | Result |
|-------|--------|
| RLS-01: `news` table has 6 active policies | PASS — `news_select`, `news_select_admin`, `news_select_own`, `news_insert`, `news_update`, `news_delete` |
| RLS-02: `news_views` table has insert + admin-select policies | PASS |
| RLS-03: Legacy `news_select_published` policy count = 0 | PASS — **BUG-04a confirmed removed** |
| RLS-04: `fc_is_fully_approved()` returns `true` for test alumni | PASS |
| RLS-05: Seed article statuses match expected values | PASS — archived/draft/expired/published/group all correct |
| RLS-06: Published global article passes all `news_select` checks | PASS — status=PASS, expiry=PASS, group=PASS (global) |
| RLS-07: Expired article correctly returns `HIDDEN (expired)` | PASS |
| RLS-08: `news_views_news_id_user_id_key` UNIQUE constraint exists | PASS — dedup enforced at DB |
| RLS-09: `news_status_check` includes `archived` | PASS — `CHECK (status = ANY (ARRAY['draft','published','archived']))` |
| RLS-10: `feature_flags.news_enabled = true` | PASS |

### Phase 7 — Staging Smoke E2E ✅

| Test | Result |
|------|--------|
| S-01: Admin full path login → `/admin/news` | PASS |
| S-02: Alumni full path login → dashboard → `/news` → article → back | PASS |
| S-03: Group detail page has news/announcements section | PASS (evidence logged) |
| S-04: Invalid slug URL renders gracefully | PASS (no crash — evidence captured) |

### Phase 8 — Enterprise Evidence Report ✅

This document.

---

## E2E Test Suite Summary

**File:** `frontend/tests/e2e/news-lifecycle.spec.ts`
**Test count:** 24
**Passed:** 24
**Failed:** 0
**Skipped:** 0
**Duration:** ~4.1 minutes

**Screenshots saved to:** `frontend/tests/e2e/news-screenshots/`

---

## Application Bugs Discovered During Testing

Beyond the original audit bugs, two additional bugs were found and fixed:

### BUG-05: Article detail page race condition on auth hydration

**Root cause:** `NewsDetailPage.jsx` `useEffect` fired immediately on slug change, before `AuthContext` had restored the user session from localStorage. This caused the Supabase query to run with `auth.uid() = null` (anon role), returning 0 rows due to RLS, and displaying "Article not found" even for authenticated, fully-approved alumni.

**Fix:** Added `authLoading` guard:
```js
const { user, loading: authLoading } = useAuth();
useEffect(() => {
  if (authLoading) return; // wait for auth to hydrate
  ...
}, [slug, user?.id, authLoading]);
```

**Impact:** All authenticated users navigating directly to a news article URL were silently blocked.

### Server Discovery: Wrong Dev Server

During Playwright testing, the dev server at port 3001 was found to be serving a **different worktree** (`_worktrees/jobs-e2e-login-fix-20260613_150417`) instead of the `Alumni-Standalone-CLEAN-RESCUE` project. All prior Playwright runs were testing an old codebase with BUG-01 (view_count update) still present. After killing the stale server and starting the correct one, the 24-test suite passed cleanly.

---

## Migrations Applied to Live DB

| File | Description | Status |
|------|-------------|--------|
| `20260614_news_enterprise_read_tracking.sql` | Creates `news_views` table with UNIQUE dedup | ✅ Applied |
| `20260614b_news_drop_legacy_select_published.sql` | Drops legacy bypass RLS policy | ✅ Applied live via MCP |
| `20260614c_news_add_archived_status.sql` | Adds `archived` to news status constraint | ✅ Applied |

---

## Files Changed

### Frontend
- `src/pages/AdminNewsPage.jsx` — Archived badge + status dropdown + stats count for 4th status
- `src/pages/NewsDetailPage.jsx` — Removed BUG-01 update, removed BUG-03 Like button, added auth loading guard (BUG-05)
- `src/components/Dashboard/AlumniDashboard.js` — Feature flag gate for NewsWidget
- `src/components/Dashboard/AdminDashboard.js` — Feature flag gate for NewsWidget

### Supabase Migrations
- `supabase/migrations/20260614_news_enterprise_read_tracking.sql`
- `supabase/migrations/20260614b_news_drop_legacy_select_published.sql`
- `supabase/migrations/20260614c_news_add_archived_status.sql`

### Docs
- `docs/news/NEWS_ANNOUNCEMENTS_LIFECYCLE_AUDIT_REPORT.md`
- `docs/news/20260614_NEWS_ANNOUNCEMENTS_UAT_VERIFICATION_REPORT.md`
- `docs/news/20260614_ENTERPRISE_READINESS_REPORT.md` (this file)

### E2E Tests
- `frontend/tests/e2e/news-lifecycle.spec.ts` — 24-test full lifecycle spec

---

## Enterprise Readiness Checklist

- [x] All known bugs fixed (BUG-01 through BUG-05)
- [x] All gaps addressed (GAP-01, GAP-02)
- [x] RLS policies audited and legacy bypass removed
- [x] DB constraints enforce all status values including `archived`
- [x] View tracking deduplication enforced at DB level (UNIQUE constraint)
- [x] Feature flag gates in both dashboards
- [x] Auth race condition fixed in detail page
- [x] No secrets in changed files
- [x] All migrations idempotent
- [x] 24 Playwright E2E tests passing (0 failures)
- [x] 10 live RLS queries all passing
- [x] Production build passes (`npm run build`)

---

**FINAL VERDICT: `ENTERPRISE_READY`**

The News & Announcements module is cleared for founder UAT and production deployment.

*Generated: 2026-06-14 | FADOS V4 @QAEngineer*
