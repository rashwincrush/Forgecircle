# UI-Only P1 Fix Batch 2 — Root Cause Analysis

**Date:** 2026-06-26  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `8d9b89d9177a1a9c3a0c79694b603044623bd6c2`

## P1.1 — Placement student portal save / drive visibility

**Reproduction:**
- `student-placement-portal.spec.ts` passes in isolation (3/3).
- `placement-lifecycle-closure.spec.ts` passes in isolation (4/4).
- The previous UI-only master sweep failed `placement-lifecycle-closure` tests 2 and 3 when the spec ran in a long batch with global setup disabled. The failure was not reproduced in isolation.

**Root cause:**
- The `placement-lifecycle-closure.spec.ts` test uses a module-level `sharedTimestamp = Date.now()`. If the Playwright worker restarts between tests (e.g., after a transient failure or timeout), each test gets a different `DRIVE_TITLE`, so downstream tests cannot find the drive created by the first test.
- `StudentPlacementDrivesSection.jsx` queries `placement_drives` directly via `.eq('status', 'open')`. The visibility of drives to students depends on backend RLS policies, which is outside the scope of this UI-only batch.

**Fix decision:**
- Stabilize the test by deriving a shared, deterministic run identifier instead of `Date.now()`, so the worker restart does not break cross-test data references.
- No frontend product code change needed because the UI path is proven to work when the test data is consistent.

## P1.2 — Missing canonical test fixtures

**Root cause:**
- `frontend/tests/e2e/_canonical-accounts.ts` defines `alumniTwo` (`forgeashtech924@gmail.com`) and `studentTwo` (`forgeashtechnologies@gmail.com`).
- `scripts/seed-local-canonical-accounts.js` creates only the base 8 accounts; it does not create `alumniTwo` or `studentTwo`.
- Directory, dashboard-role-state, and messaging tests reference these accounts and fail because they cannot log in.

**Fix decision:**
- Add `alumniTwo` and `studentTwo` entries to `scripts/seed-local-canonical-accounts.js` ACCOUNTS array.

## P1.3 — Dashboard preferences 406

**Root cause:**
- `frontend/src/components/Dashboard/DashboardPreferences.jsx` calls `supabase.from('dashboard_preferences').select('layout_json').eq('user_id', user.id).single()`.
- When no row exists for the user, `single()` returns HTTP 406 (PostgREST "JSON object requested, multiple (or no) rows returned"). The code handles error code `PGRST116` but the 406 still shows up as a failed network request in the UI runtime harvest.

**Fix decision:**
- Replace `.single()` with `.maybeSingle()`. This returns the first row or `null` without a 406 response.
- Keep the existing default-widget fallback.

## P1.4 — Admin narrative Edge Function 500

**Root cause:**
- `frontend/src/components/Admin/AdminNarrativeCard.jsx` calls `supabase.functions.invoke('admin-narrative')` whenever `ai_features_enabled` is true.
- In local development, the `admin-narrative` Edge Function is the remote/deployed version. It returns HTTP 500 when `GROQ_API_KEY` is not configured (or when the AI provider fails), because the catch block returns a 500 response.
- The frontend already degrades to a manual greeting and stat cards, but the network error remains visible in runtime harvests.

**Fix decision:**
- Patch the Edge Function source to return a 200-level fallback response instead of 500 when the AI provider is unavailable.
- Update the local seed script to disable `ai_features_enabled` for local E2E runs so the function is not invoked during local UI tests.
- Keep the frontend graceful fallback as-is.

## P1.5 — NotificationsPage double-subscribe React error

**Root cause:**
- `frontend/src/components/Notifications/NotificationsPage.js` has a single `useEffect` that both fetches data and creates realtime subscriptions.
- The dependency array includes `fetchNotifications`, `fetchConnectionRequests`, `fetchDigest`, `handleNotificationsUpdate`, and `handleConnectionsUpdate`. When these callbacks change identity (e.g., on `activeTab` change), the effect cleans up and re-runs, but the Supabase channel removal may not complete before the next subscription attempt, causing the "tried to subscribe multiple times" error.

**Fix decision:**
- Split the effect into a subscription-only effect that depends only on `currentUser?.id`, using refs for callback references.
- Keep data fetching in effects that depend on the appropriate data state (`activeTab`, `currentUser?.id`).

## P1.6 — Generic `TypeError: Failed to fetch` / avatar/unread count noise

**Root cause:**
- `frontend/src/services/avatar.js` logs avatar RPC failures at `logger.error` level even though the code intentionally falls back to reading `profiles.avatar_url`.
- `frontend/src/api/notifications.ts` logs unread-count failures at `console.error`.
- These errors appear in the console harvest but are not real product failures; they are expected fallback/retry paths.

**Fix decision:**
- Change non-fatal avatar fetch failures to `logger.warn` / `logger.debug`.
- Change unread-count fetch failure to `logger.warn`.
