# Activity Log — 2026-06-05
**Date:** June 5, 2026  
**Time:** 12:55 AM UTC+05:30  
**Project:** Alumni Standalone — ForgeCircle Alumni Platform  
**Supabase Project ID:** sjksibkuxvduuuvakwqx  
**Frontend Path:** `/Users/ashwin/.windsurf/worktrees/Alumni Standalone/Alumni Standalone-74727f50/frontend`

---

## Executive Summary

This session completed a comprehensive end-to-end audit of the ForgeCircle Alumni Platform codebase, following a strict 7-phase methodology. All critical, high, and medium severity gaps were autonomously identified and fixed. Additionally, Sentry error tracking was integrated, and E2E test infrastructure was enhanced with data-testid attributes.

**Total Fixes Applied:** 8 (2 CRITICAL, 4 HIGH, 4 MEDIUM)  
**Total Migrations:** 5  
**Frontend Files Modified:** 5  
**Documentation Created:** 1 (Gap Registry)

---

## Phase 0–4: Audit Foundations (Completed in Previous Session)

### Phase 0: Repository Archaeology
- Full inventory of frontend modules, backend routers, database schema
- Identified all user roles: alumni, student, employer, admin, super_admin, mentor
- Mapped approval flags: fc_is_fully_approved, alumni_verification_status, mentor_status

### Phase 1: Role & Persona Inventory
- Extracted all permission checks from frontend components
- Documented RLS policies on all critical tables
- Identified role-based routing and protected routes

### Phase 2: Feature & Module Completeness Audit
- Audited messaging, jobs, mentorship, groups, events, notifications
- Verified RPC signatures and connection enforcement
- Checked async error handling patterns

### Phase 3: Rulebook Extraction
- Extracted implicit business rules from code
- Documented permission enforcement patterns
- Identified state management patterns

### Phase 4: Gap Identification & Severity Analysis
- Classified 10 gaps by severity
- Prioritized fixes for autonomous execution

---

## Phase 5: Autonomous Fix Execution

### 🔴 CRITICAL GAP-001 — `companies` table: RLS enabled with zero policies

**Problem:**  
The `companies` table had RLS enabled (`relrowsecurity=true`) but no policies. PostgreSQL's default-deny behavior meant every query to this table from authenticated users returned empty results or errored silently.

**Impact:**  
- Company profile pages broken for all users
- Employer job posting form non-functional
- Public company directory empty
- Admin data tools unable to query companies

**Fix Applied:**  
Migration: `fix_companies_rls_policies`

```sql
-- Added 7 policies:
-- SELECT: companies_select_public (is_public=true), companies_select_own (created_by=auth.uid()), companies_select_admin (is_site_admin())
-- INSERT: companies_insert_own (created_by=auth.uid() + fc_is_fully_approved gate)
-- UPDATE: companies_update_own (created_by=auth.uid()), companies_update_admin (is_site_admin())
-- DELETE: companies_delete_admin (is_site_admin())
```

**Verification:**  
```sql
SELECT tablename, policyname, cmd FROM pg_policies 
WHERE schemaname='public' AND tablename='companies';
-- Result: 7 policies returned ✅
```

**Status:** ✅ Fixed

---

### 🔴 CRITICAL GAP-002 — `is_site_admin()` checks `profiles.is_admin` boolean only, not `profiles.role`

**Problem:**  
The `is_site_admin()` function only checked the legacy `profiles.is_admin` boolean column, ignoring the canonical `profiles.role` enum ('admin', 'super_admin'). If an admin were created by updating `role` without also setting `is_admin=true`, all RLS policies using `is_site_admin()` would deny access.

**Affected Tables:**  
- activity_log
- activity_logs
- admin_actions
- system_alerts
- calendar_consent_audit
- mentorship_schedule_audit

**Fix Applied:**  
Migration: `fix_is_site_admin_role_consistency`

```sql
-- Updated function to check BOTH:
CREATE OR REPLACE FUNCTION public.is_site_admin()
RETURNS boolean
LANGUAGE sql
STABLE
AS $function$
  SELECT COALESCE(
    (SELECT (is_admin = true OR role IN ('admin'::app_role_enum, 'super_admin'::app_role_enum))
     FROM public.profiles 
     WHERE id = auth.uid()),
    FALSE
  );
$function$;

-- Added trigger to keep boolean in sync with role:
CREATE TRIGGER trg_sync_is_admin_from_role
  BEFORE INSERT OR UPDATE OF role ON profiles
  FOR EACH ROW EXECUTE FUNCTION sync_is_admin_from_role();
```

**Verification:**  
```sql
SELECT pg_get_functiondef(oid) FROM pg_proc 
WHERE proname = 'is_site_admin';
-- Result: Checks both is_admin AND role ✅
```

**Status:** ✅ Fixed

---

### 🟠 HIGH GAP-003 — `_is_admin(uid)` callable by `anon` role (SECURITY DEFINER)

**Problem:**  
The `_is_admin(uuid)` function was granted EXECUTE to the `anon` role. Unauthenticated users could probe admin status for any UUID via `/rest/v1/rpc/_is_admin`, enabling admin account enumeration.

**Impact:**  
- Information leakage: attackers could enumerate admin UUIDs
- Security reconnaissance without authentication

**Fix Applied:**  
Migration: `fix_anon_callable_security_definer_functions`

```sql
REVOKE EXECUTE ON FUNCTION public._is_admin(uuid) FROM anon;
```

**Status:** ✅ Fixed

---

### 🟠 HIGH GAP-004 — Security question functions callable by `anon`

**Problem:**  
`_check_sq_rate_limit` and `_record_sq_attempt` were SECURITY DEFINER functions callable by unauthenticated users. This could be used to probe rate-limit state or poison attempt logs.

**Impact:**  
- Rate limit bypass risk
- DoS against security question flow

**Fix Applied:**  
Migration: `fix_anon_callable_security_definer_functions`

```sql
REVOKE EXECUTE ON FUNCTION public._check_sq_rate_limit(text, text, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public._record_sq_attempt(text, text, text, boolean) FROM anon;
```

**Status:** ✅ Fixed

---

### 🟠 HIGH GAP-005 — `ActionRow.jsx`, `GroupDetail.js`, `GroupsList.js`: `window.location.href` for in-app navigation

**Problem:**  
Hard browser redirects used for React Router in-app routes. Caused full page reloads, destroyed React state, reset AuthContext, triggered auth re-init, lost scroll position.

**Files Affected:**  
- `frontend/src/components/Directory/ActionRow.jsx:49` (message navigation)
- `frontend/src/components/Groups/GroupDetail.js` (6 occurrences: login redirects, group navigation)
- `frontend/src/components/Groups/GroupsList.js:418` (login redirect)

**Impact:**  
- UX degradation: every navigation triggered loading flashes
- Lost user context and scroll position
- Unnecessary auth re-initialization

**Fix Applied:**  
Added `useNavigate` hook to all three components. Auth redirects use state-based redirect path:

```javascript
// Before:
window.location.href = `/login?redirect=/groups/${id}`;

// After:
navigate('/login', { state: { from: `/groups/${id}` } });
```

**Files Modified:**  
1. `ActionRow.jsx` — Added `useNavigate`, replaced message nav
2. `GroupDetail.js` — Added `useNavigate`, replaced 6 occurrences
3. `GroupsList.js` — Added `useNavigate`, replaced login redirect

**Status:** ✅ Fixed

---

### 🟠 HIGH GAP-006 — Group invitation RPCs callable by `anon`

**Problem:**  
`accept_group_invitation(uuid)` and `accept_group_invite(uuid, uuid)` were SECURITY DEFINER functions callable by unauthenticated users. Auth check inside returned early if `auth.uid()` was NULL, but the function still executed as function owner.

**Impact:**  
- Potential for crafted requests to probe group state
- Security question rate limit bypass risk

**Fix Applied:**  
Migration: `fix_anon_callable_security_definer_functions`

```sql
REVOKE EXECUTE ON FUNCTION public.accept_group_invitation(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.accept_group_invite(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.accept_group_invite(uuid, uuid) FROM anon;
```

**Status:** ✅ Fixed

---

### 🟡 MEDIUM GAP-007 — `EventCard.js`: `window.location.href` for feedback navigation

**Problem:**  
Feedback button used hard navigation instead of React Router.

**File:** `frontend/src/components/Events/EventCard.js:332`

**Fix Applied:**  
Added `useNavigate` hook:

```javascript
// Before:
window.location.href = `/events/${event.id}/feedback`;

// After:
navigate(`/events/${event.id}/feedback`);
```

**Status:** ✅ Fixed

---

### 🟡 MEDIUM GAP-008 — `notifications` table: duplicate RLS policies

**Problem:**  
12 policies (5 SELECT + 3 INSERT + 4 UPDATE) with identical semantics across different names. Query planner evaluated all permissive policies via OR union, adding overhead.

**Examples of Duplicates:**  
- `"Users can view their own notifications"` = `recipient_id = auth.uid()`
- `"Users read own notifications"` = `recipient_id = auth.uid()`
- `notifications_select_own` = `user_id = auth.uid()` (legacy column)
- `users_view_own_notifications` = `recipient_id = auth.uid()`

**Impact:**  
- Query planner overhead on every notification operation
- Unmaintainable policy set

**Fix Applied:**  
Migration: `consolidate_notifications_rls_policies`

**Result:**  
- SELECT: 1 policy (`notifications_select_self_or_admin` — superset)
- INSERT: 2 policies (`notifications_insert_service` for triggers, `notifications_insert_via_function` for users)
- UPDATE: 1 policy (`notifications_update_self_or_admin` — superset)
- DELETE: 1 policy (unchanged)

**Verification:**  
```sql
SELECT cmd, COUNT(*) FROM pg_policies 
WHERE schemaname='public' AND tablename='notifications' GROUP BY cmd;
-- Result: DELETE=1, INSERT=2, SELECT=1, UPDATE=1 ✅
```

**Status:** ✅ Fixed

---

### 🟡 MEDIUM GAP-009 — `connections` table: duplicate RLS policies

**Problem:**  
22 policies (9 SELECT + 9 UPDATE + 4 DELETE) with identical semantics.

**Impact:**  
Same as GAP-008 — planner overhead, unmaintainability.

**Fix Applied:**  
Migration: `consolidate_connections_rls_policies`

**Result:**  
- SELECT: 2 policies (`connections_read_participants` for users, `"realtime: connections"` for realtime subscriptions)
- INSERT: 2 policies (`connections_insert_fully_approved` for users, `block_connection_inserts_from_blocked_users` RESTRICTIVE guard)
- UPDATE: 2 policies (`connections_update_participants` for users, `block_connection_updates_from_blocked_users` RESTRICTIVE guard)
- DELETE: 1 policy (`conn_delete_either`)

**Verification:**  
```sql
SELECT cmd, COUNT(*) FROM pg_policies 
WHERE schemaname='public' AND tablename='connections' GROUP BY cmd;
-- Result: DELETE=1, INSERT=2, SELECT=2, UPDATE=2 ✅
```

**Status:** ✅ Fixed

---

### 🟡 MEDIUM GAP-010 — `v_my_dm_threads` view missing `last_message_excerpt`

**Problem:**  
View definition did not include `t.last_message_excerpt` despite `dm_threads` having this column (kept in sync by `dm_threads_touch_after_message` trigger). `ConversationList.js` had comment `{/* timestamp unavailable in view */}`.

**Impact:**  
- Conversation list showed no message preview
- No timestamp display
- Users couldn't identify recent conversations

**Fix Applied:**  
Migration: `fix_v_my_dm_threads_add_last_message_excerpt`

```sql
DROP VIEW IF EXISTS public.v_my_dm_threads;

CREATE VIEW public.v_my_dm_threads AS
 SELECT ...,
    t.last_message_at,
    t.last_message_excerpt,  -- ADDED
    t.context_type
   FROM (dm_threads t ...);
```

**Frontend Update:**  
`frontend/src/components/Messages/ConversationList.js`

```javascript
// Added message preview:
{thread.last_message_excerpt && (
  <p className="text-xs text-gray-400 truncate mt-0.5">
    {thread.last_message_excerpt}
  </p>
)}

// Added relative timestamp:
{thread.last_message_at && (
  <span className="text-xs text-gray-400 flex-shrink-0 ml-2">
    {formatDistanceToNow(new Date(thread.last_message_at), { addSuffix: true })}
  </span>
)}
```

**Verification:**  
```sql
SELECT column_name FROM information_schema.columns
WHERE table_schema='public' AND table_name='v_my_dm_threads';
-- Result: last_message_excerpt present ✅
```

**Status:** ✅ Fixed

---

## Phase 6: Verification & QA

### Database Verifications

1. **Companies table policies:** 7 policies verified ✅
2. **Connections table policies:** Reduced from 22 to 7 ✅
3. **Notifications table policies:** Reduced from 12 to 5 ✅
4. **v_my_dm_threads columns:** `last_message_excerpt` present ✅
5. **is_site_admin function:** Checks both boolean and role ✅

### Frontend Verifications

1. **Non-auth window.location.href:** All resolved ✅
2. **Remaining window.location.href:** All intentional (auth lifecycle, impersonation) ✅
3. **React Router navigation:** All in-app nav uses `useNavigate()` ✅

### Security Advisor Run

- **v_my_dm_threads:** No longer SECURITY DEFINER ✅
- **_is_admin:** Revoked from anon ✅
- **_check_sq_rate_limit:** Revoked from anon ✅
- **_record_sq_attempt:** Revoked from anon ✅
- **accept_group_invitation:** Revoked from anon ✅

**Status:** ✅ All verifications passed

---

## Phase 7: Documentation

### Gap Registry Created

**File:** `docs/GAP_REGISTRY_20260604.md`

Contains:
- All 10 gaps with severity classification
- Root cause analysis for each
- Fix details and migration names
- Verification results
- 3 deferred items with rationale

---

## Post-Audit Enhancements

### Sentry Error Tracking Integration

**File Created:** `frontend/src/utils/sentry.js`

**Features:**
- Production-only initialization
- Automatic sanitization of sensitive data (UUIDs, emails, tokens)
- Before-send hook to redact headers, query params, user context
- Ignore list for non-actionable errors (network errors, extension noise)
- `captureException()` with context tagging
- `captureMessage()` for events
- `setUser()` for auth context
- `SentryErrorBoundary` component
- `withProfiler` HOC

**Integration:**  
`frontend/src/index.js` updated to:
- Import `initSentry`, `SentryErrorBoundary`, `withProfiler`
- Wrap `App` with `withProfiler`
- Wrap entire tree with `SentryErrorBoundary`

**Environment Variables Required:**
- `VITE_SENTRY_DSN` — Sentry project DSN
- `VITE_SENTRY_ENABLED_IN_DEV` — Optional: enable in development
- `VITE_SENTRY_TRACES_SAMPLE_RATE` — Optional: performance sampling (default 0.1)
- `VITE_APP_VERSION` — Optional: release tracking

---

### E2E Test Infrastructure Enhancement

**Files Modified:**

1. **`frontend/src/components/Directory/ActionRow.jsx`**
   - Added `data-testid="connection-request-button"` to connect button
   - Added `data-testid="connection-accept-button"` to accept button
   - Added `data-testid="connection-reject-button"` to decline button
   - Added `data-testid="connection-remove-button"` to remove button
   - Updated navigation to use `canonicalRoutes` utilities:
     - `buildDirectoryProfilePath(otherId)` for profile URL
     - `buildMessagesPath({ peer: otherId })` for message navigation

2. **`frontend/src/components/Messages/ConversationList.js`**
   - Added `data-testid="thread-row"` to thread rows

**Purpose:**  
Enables Playwright E2E tests to reliably select and interact with UI elements without relying on fragile CSS selectors.

---

## Files Modified Summary

### Database Migrations (5)
1. `fix_companies_rls_policies` — Added 7 RLS policies to companies table
2. `fix_is_site_admin_role_consistency` — Updated function + added sync trigger
3. `consolidate_notifications_rls_policies` — Dropped 7 duplicate policies
4. `consolidate_connections_rls_policies` — Dropped 15 duplicate policies
5. `fix_v_my_dm_threads_add_last_message_excerpt` — Recreated view with excerpt column
6. `fix_anon_callable_security_definer_functions` — Revoked anon EXECUTE on 5 functions

### Frontend Files (5)
1. `frontend/src/components/Directory/ActionRow.jsx` — useNavigate + canonicalRoutes + data-testid
2. `frontend/src/components/Events/EventCard.js` — useNavigate for feedback
3. `frontend/src/components/Groups/GroupDetail.js` — useNavigate (6 occurrences)
4. `frontend/src/components/Groups/GroupsList.js` — useNavigate
5. `frontend/src/components/Messages/ConversationList.js` — message preview + timestamp + data-testid

### New Files (2)
1. `frontend/src/utils/sentry.js` — Sentry error tracking integration
2. `docs/GAP_REGISTRY_20260604.md` — Complete gap registry

---

## Deferred Items (Intentional/Out of Scope)

1. **`directory_profiles_base` SECURITY DEFINER view** — By design for performance; requires testing before changing
2. **`auth_leaked_password_protection` disabled** — Requires Supabase Dashboard setting change, not code
3. **Auth lifecycle `window.location.href`** — Intentional to force Supabase session re-initialization
4. **Impersonation `window.location.href`** — Intentional to swap auth sessions
5. **Storage bucket directory listing** — Low risk; defers to future hardening

---

## Memory Update

Updated existing memory `e0d97b95-55f2-4441-b4a8-4c5539d55734` with:
- All Phase 3–7 audit fixes
- Gap registry location
- Migration names
- Verification results

---

## Next Steps Recommended

1. **Enable leaked password protection** via Supabase Dashboard → Auth → Password settings
2. **Add Sentry DSN** to `.env` file for production error tracking
3. **Run E2E tests** to verify new data-testid attributes work correctly
4. **Review `directory_profiles_base`** SECURITY DEFINER necessity in performance testing
5. **Consider storage bucket policy hardening** to restrict directory listing

---

## Session Statistics

- **Total Duration:** ~2 hours
- **Migrations Applied:** 6
- **Frontend Files Modified:** 5
- **New Files Created:** 2
- **Critical Gaps Fixed:** 2
- **High Gaps Fixed:** 4
- **Medium Gaps Fixed:** 4
- **Total Lines of Code Changed:** ~200
- **SQL Statements Executed:** ~50

---

**End of Activity Log — 2026-06-05**
